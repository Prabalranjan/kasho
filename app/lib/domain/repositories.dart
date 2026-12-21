/// Persistence contracts implemented by the data layer (ADR-0003).
///
/// The domain depends only on these interfaces; `lib/data/` provides the
/// Drift + SQLCipher implementations. All money is stored as integer paise
/// and all budget dates as ISO `CalendarDate` strings.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import 'budget/cycle.dart';
import 'budget/cycle_close.dart';
import 'goals/goal.dart';
import 'ledger/ledger.dart';

/// Accounts.
abstract interface class AccountRepository {
  /// All accounts, including archived.
  Future<List<Account>> all();

  /// Live updates.
  Stream<List<Account>> watchAll();

  /// Insert or replace.
  Future<void> upsert(Account account);

  /// Per account opened before [day]: its balance at the start of [day]
  /// (opening balance + counted credits − debits dated from `openedOn` up to
  /// the day before), in the [Account.openingBalance] convention (a credit
  /// card's value is the amount owed). Accounts opened on or after [day] are
  /// left out: their opening balance is already their start (B-03).
  Future<Map<String, Money>> balancesAt(CalendarDate day);
}

/// Transactions.
abstract interface class TransactionRepository {
  /// Transactions dated within [start]..[end] inclusive.
  Future<List<LedgerTransaction>> between(CalendarDate start, CalendarDate end);

  /// Live updates for a date range.
  Stream<List<LedgerTransaction>> watchBetween(
    CalendarDate start,
    CalendarDate end,
  );

  /// Every [TxnType.salary] transaction, any status, in date order. Input to
  /// `attributeSalaries` (BLUEPRINT §4.2, B-02), which needs the whole sequence: a handful
  /// of rows per year.
  Future<List<LedgerTransaction>> salaries();

  /// Items waiting in the review list.
  Future<List<LedgerTransaction>> needingReview();

  /// Insert or replace.
  Future<void> upsert(LedgerTransaction txn);

  /// Insert both legs of a transfer atomically.
  Future<void> upsertTransferPair(LedgerTransaction a, LedgerTransaction b);

  /// Delete by id.
  Future<void> delete(String id);
}

/// Fixed costs.
abstract interface class FixedCostRepository {
  /// Active fixed costs.
  Future<List<FixedCost>> active();

  /// Insert or replace.
  Future<void> upsert(FixedCost cost);
}

/// Goals.
abstract interface class GoalRepository {
  /// All goals.
  Future<List<Goal>> all();

  /// Live updates.
  Stream<List<Goal>> watchAll();

  /// Insert or replace.
  Future<void> upsert(Goal goal);

  /// Balance per goal id carried into the cycle starting [cycleStart], from
  /// the closed-cycle summaries of earlier cycles (ADR-0010 §2):
  /// Σ (credited − spent − released) + leftover sent to the goal.
  Future<Map<String, Money>> balancesBefore(CalendarDate cycleStart);
}

/// Closed-cycle summaries and leftover decisions (ADR-0010).
abstract interface class CycleCloseRepository {
  /// The most recently closed cycle, if any.
  Future<ClosedCycle?> latest();

  /// The closed cycle starting on [cycleStart], with the leftover frozen when
  /// it closed (ADR-0010 §1); null when that cycle has not been closed.
  Future<ClosedCycle?> forCycle(CalendarDate cycleStart);

  /// Stores [close] and one entry per goal atomically.
  ///
  /// Cycles close in order with no gaps: throws [StateError] if the cycle is
  /// already closed or does not start the day after the latest closed one.
  /// A zero or negative leftover is carried over at once (no decision).
  /// A re-close (ADR-0016 §4) passes the replayed [outcome] and its
  /// [decidedOn]; it is stored as is, whatever the leftover's sign.
  Future<ClosedCycle> save(
    CycleClose close, {
    required CalendarDate closedOn,
    LeftoverOutcome? outcome,
    CalendarDate? decidedOn,
  });

  /// Start of the oldest closed cycle a late edit changed (ADR-0016 §1):
  /// a transaction saved, edited or deleted on a day a close covers. Null
  /// when every close is up to date.
  Future<CalendarDate?> staleFrom();

  /// Removes the close (and goal entries) of the cycle starting
  /// [cycleStart] and of every later cycle, clears [staleFrom], and returns
  /// what was removed, oldest first, so the leftover decisions can be
  /// replayed when the cycles close again (ADR-0016 §3).
  Future<List<ClosedCycle>> reopenFrom(CalendarDate cycleStart);

  /// Every close [reopenFrom] removed since the last call, as it was before
  /// its first re-close (oldest first), then forgotten (ADR-0016 §6).
  Future<List<ClosedCycle>> takeReopened();

  /// Closed cycles whose positive leftover is still undecided, oldest first.
  Future<List<ClosedCycle>> pending();

  /// Records [outcome] for the cycle starting [cycleStart].
  ///
  /// Throws [StateError] if that cycle is not closed or already decided.
  Future<ClosedCycle> decide(
    CalendarDate cycleStart,
    LeftoverOutcome outcome, {
    required CalendarDate decidedOn,
  });

  /// Free money carried into the cycle starting [cycleStart]: the decided
  /// carry-over of the closed cycle that ended the day before (zero when
  /// there is none or it is still pending).
  Future<Money> carriedInto(CalendarDate cycleStart);
}

/// Stable start-of-day allowance (ADR-0005).
abstract interface class DailySnapshotRepository {
  /// Persisted allowance for [day], if computed already.
  Future<Money?> allowanceFor(CalendarDate day);

  /// Persist the allowance for [day]. Never overwrites an existing value.
  Future<void> saveIfAbsent(CalendarDate day, Money allowance);

  /// Sets the allowance for [day] in one write, replacing any value: only
  /// for a rise the user took with Refresh (money in, ADR-0005 amendment
  /// 2026-12-18). Architect-approved contract addition, WP 1d-07.
  Future<void> replace(CalendarDate day, Money allowance);

  /// Drops the allowance for [day], so the next load computes it again.
  /// Only for a change to the plan itself, such as a goal added, changed or
  /// removed (CEO 2026-12-16); spending never re-prices the day (ADR-0005).
  Future<void> forget(CalendarDate day);
}

/// Simple key/value settings (salary day, expected income, persona, etc.).
abstract interface class SettingsRepository {
  /// Read a string value.
  Future<String?> read(String key);

  /// Write a string value.
  Future<void> write(String key, String value);
}
