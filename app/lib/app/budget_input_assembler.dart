/// Builds the engine input for a cycle from storage: the one place that
/// knows every piece `BudgetInput` needs (BLUEPRINT §4, ADR-0010, B-02,
/// B-03). Screens and the cycle-close service both use it, so they can never
/// disagree about the numbers.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/budget/cycle.dart';
import '../domain/budget/salary_attribution.dart';
import '../domain/ledger/ledger.dart';
import '../domain/repositories.dart';
import 'kasho_settings.dart';
import 'onboarding.dart';

/// Loads [BudgetInput] for any cycle.
final class BudgetInputAssembler {
  /// Creates the assembler.
  const BudgetInputAssembler({
    required this.profile,
    required this.calendar,
    required this.accounts,
    required this.transactions,
    required this.fixedCosts,
    required this.goals,
    required this.closes,
    this.spendingAccounts,
    this.firstMonthMovedIn,
    this.moneyInUse,
  });

  /// The user's answer per extra money in (B-90,
  /// `KashoSettings.moneyInUse`); none: goals first for all.
  final Future<Map<String, Money>> Function()? moneyInUse;

  /// Onboarding answers.
  final KashoProfile profile;

  /// Salary-day calendar.
  final CycleCalendar calendar;

  /// Accounts.
  final AccountRepository accounts;

  /// Ledger.
  final TransactionRepository transactions;

  /// Fixed costs.
  final FixedCostRepository fixedCosts;

  /// Goals.
  final GoalRepository goals;

  /// Closed cycles (carry-over).
  final CycleCloseRepository closes;

  /// The user's daily-spending switches by account id; none: the defaults.
  final Future<Map<String, bool>> Function()? spendingAccounts;

  /// Money moved in from other known accounts during the first month, by
  /// account id (B-63, `KashoSettings.firstMonthMovedIn`); none: nothing.
  final Future<Map<String, Money>> Function()? firstMonthMovedIn;

  /// True when [cycle] is the first one and setup happened after its start,
  /// so the balances entered fund it (BLUEPRINT §6, B-63): the only cycle
  /// where the first-month moved-in amounts matter.
  bool fundsFromBalances(Cycle cycle) =>
      firstMonthFromBalances(profile.trackingStart, calendar, cycle);

  /// Input for [cycle] as stored right now.
  ///
  /// Goal balances need every earlier cycle closed: run
  /// `CycleCloseService.catchUp` first (balancesBefore refuses a gap).
  ///
  /// The first cycle, when setup happened after its start (BLUEPRINT §6):
  /// the money entered at setup funds the rest of it, the salary counts only
  /// if it hasn't arrived yet. Bills due before setup are skipped by the
  /// engine (`FixedCost.activeFrom`).
  Future<BudgetInput> load(Cycle cycle) async {
    final salaries = attributeSalaries(
      salaries: await transactions.salaries(),
      calendar: calendar,
      expectedSalary: profile.expectedSalary,
      trackingStart: profile.trackingStart,
      firstCycleAlreadyPaid: profile.firstCycleAlreadyPaid,
    );
    final allAccounts = await accounts.all();
    final start = profile.trackingStart;
    final midCycleStart = fundsFromBalances(cycle);
    final choices = midCycleStart
        ? await spendingAccounts?.call() ?? const <String, bool>{}
        : const <String, bool>{};
    // B-63: money moved in from an account Kasho already counts is in both
    // opening balances; count it once.
    final movedIn = midCycleStart
        ? await firstMonthMovedIn?.call() ?? const <String, Money>{}
        : const <String, Money>{};
    return BudgetInput(
      cycle: cycle,
      moneyInForSpending: await moneyInUse?.call() ?? const {},
      calendar: calendar,
      expectedIncome: midCycleStart && profile.firstCycleAlreadyPaid
          ? Money.zero
          : profile.expectedSalary,
      openingFunds: midCycleStart
          ? Money.sum(
              allAccounts
                  .where(
                    // Only accounts for daily spending fund the first
                    // month; the rest are a cushion. One added after this
                    // month never reaches back into it.
                    (a) =>
                        usedForSpending(a, choices) &&
                        !a.openedOn.isAfter(cycle.end),
                  )
                  .map(
                    (a) => switch (movedIn[a.id]) {
                      // Only an account added after setup can hold money
                      // moved from a setup account; never below zero.
                      final moved? when a.openedOn.isAfter(start) => Money.max(
                        a.openingBalance - moved,
                        Money.zero,
                      ),
                      _ => a.openingBalance,
                    },
                  ),
            )
          : Money.zero,
      accounts: allAccounts,
      // Bills carry their own start (FixedCost.activeFrom, B-18).
      fixedCosts: await fixedCosts.active(),
      goals: await goals.all(),
      goalSavedBeforeCycle: await goals.balancesBefore(cycle.start),
      transactions: await transactions.between(cycle.start, cycle.end),
      // Mid-month setup with the salary already in: pay dated up to setup
      // is inside the balance entered (openingFunds), so it isn't counted
      // again.
      salaries: [
        for (final t in salaries[cycle.start] ?? const <LedgerTransaction>[])
          if (!(midCycleStart &&
              profile.firstCycleAlreadyPaid &&
              !t.date.isAfter(start)))
            t,
      ],
      carriedOver: await closes.carriedInto(cycle.start),
      accountBalancesAtCycleStart: await accounts.balancesAt(cycle.start),
    );
  }
}

/// Checks a first-month moved-in amount (B-63): from zero up to the
/// account's [openingBalance]. Throws [ArgumentError] otherwise; a higher
/// amount is refused, never clipped silently.
void checkMovedIn(Money amount, Money openingBalance) {
  if (amount.isNegative || amount > openingBalance) {
    throw ArgumentError.value(amount, 'movedIn', 'must be 0 to the balance');
  }
}

/// True when [cycle] is the first one, from [trackingStart], and setup
/// happened after its start: the balances entered fund it (BLUEPRINT §6,
/// B-63).
bool firstMonthFromBalances(
  CalendarDate trackingStart,
  CycleCalendar calendar,
  Cycle cycle,
) =>
    cycle == calendar.cycleContaining(trackingStart) &&
    trackingStart.isAfter(cycle.start);

/// True when [account] can be asked how much of its balance was moved in
/// from accounts Kasho already counts (B-63): added after setup
/// ([trackingStart]), not a credit card. Setup accounts never are.
bool asksMovedIn(Account account, CalendarDate trackingStart) =>
    account.kind != AccountKind.creditCard &&
    account.openedOn.isAfter(trackingStart);
