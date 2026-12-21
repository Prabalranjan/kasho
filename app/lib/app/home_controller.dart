/// State and actions behind the home screen (BLUEPRINT §6 home/purse v1).
///
/// One refresh does what the first app open of a day must do: close any
/// finished cycles (ADR-0010), fix today's allowance once (ADR-0005), and
/// let the purse pick a mood and a line (BLUEPRINT §5). Pure orchestration
/// over repositories and engines, so it is tested without a phone.
library;

import 'package:flutter/foundation.dart';

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/budget/cycle.dart';
import '../domain/budget/cycle_close.dart';
import '../domain/budget/cycle_close_service.dart';
import '../domain/capture/fingerprint.dart';
import '../domain/capture/typed_match.dart';
import '../domain/capture/unread_alert.dart';
import '../domain/categories/spend_categories.dart';
import '../domain/goals/goal.dart';
import '../domain/ledger/ledger.dart';
import '../domain/persona/companion_lines.dart';
import '../domain/persona/persona.dart';
import '../domain/plan/spending_plan.dart';
import '../domain/repositories.dart';
import 'budget_input_assembler.dart';
import 'capture/capture_review_controller.dart';
import 'capture/ledger_copy.dart';
import 'goal_capacity.dart';
import 'home_view.dart';
import 'kasho_settings.dart';
import 'onboarding.dart';
import 'plan/plan_store.dart';
import 'summary/day_history.dart';
import 'today_limit.dart';

/// Where an extra money in goes (CEO ruling B-90): asked when goals are
/// behind this cycle and would take [goalsTake] of [entry].
final class MoneyInQuestion {
  /// Creates a question.
  const MoneyInQuestion({
    required this.entry,
    required this.goalsTake,
    this.forSpending,
  });

  /// The money in.
  final LedgerTransaction entry;

  /// What goals first would put into goals (0 … the amount).
  final Money goalsTake;

  /// The part kept for spending now; null while never answered (goals
  /// first).
  final Money? forSpending;
}

/// Everything the home screen shows for one day.
final class HomeSnapshot {
  /// Creates a snapshot.
  const HomeSnapshot({
    required this.today,
    required this.cycle,
    required this.day,
    required this.budget,
    required this.mood,
    required this.greeting,
    required this.pendingLeftovers,
    required this.entries,
    this.review = const [],
    this.unread = const [],
    this.week = const [],
    this.billsDue = const [],
    this.goals = const [],
    this.accounts = const [],
    this.balance,
    this.categories = const SpendCategories(payees: [], totals: []),
    this.plan,
    this.raiseTo,
    this.freeNow,
    this.streak = 0,
    this.moneyInQuestion,
  });

  /// Extra money in that goals behind this cycle would take, not answered
  /// yet (CEO ruling B-90): home asks once where it goes.
  final MoneyInQuestion? moneyInQuestion;

  /// Days in a row, ending yesterday, within their fixed limit (WP 1e-03,
  /// `DayHistory.streakBefore`). Home says so from 2 days; 0 says nothing.
  final int streak;

  /// Free money now: this morning's plus what today's money in added (the
  /// breakdown's "Free money now"); null means the same as this morning.
  final Money? freeNow;

  /// Today's limit if it were worked out now, when that is higher than the
  /// one fixed this morning: money came in, or a balance was corrected
  /// (CEO 2026-12-18, ADR-0005 amendment). Home offers "Refresh to see your
  /// new limit"; [HomeController.applyRaise] takes it. Null otherwise.
  final Money? raiseTo;

  /// The user's own plan active today (ADR-0013 §1), if any.
  final SpendingPlan? plan;

  /// [day] against the effective daily limit: the plan when one is active,
  /// else Kasho's allowance (ADR-0013 §1). The hero, the tank, Lively and
  /// alerts use it; the breakdown and the engine keep [day].
  DayStatus get limitDay => switch (plan) {
    final p? => DayStatus(
      date: day.date,
      allowance: p.daily,
      spentToday: day.spentToday,
      daysLeft: day.daysLeft,
      remainingAtDayStart: day.remainingAtDayStart,
    ),
    null => day,
  };

  /// The day shown.
  final CalendarDate today;

  /// The running cycle.
  final Cycle cycle;

  /// Today's hero numbers (allowance fixed at start of day).
  final DayStatus day;

  /// Cycle breakdown ("every rupee has a job").
  final CycleBudget budget;

  /// Purse mood.
  final Mood mood;

  /// Purse line for the home screen.
  final PurseMessage greeting;

  /// Closed cycles whose leftover still waits for the user (D4).
  final List<ClosedCycle> pendingLeftovers;

  /// Every counted entry of today, typed or captured, newest first (a
  /// transfer pair once), with where it came from (ui-direction v3 §6).
  final List<DayEntry> entries;

  /// Captured items waiting for the user's answer (v3 §5).
  final List<ReviewItem> review;

  /// Alerts Kasho could not read, newest first (backlog B-60).
  final List<UnreadAlert> unread;

  /// Spending on each of the last seven days, oldest first (v3 §9).
  final List<DaySpend> week;

  /// Unpaid bills of this cycle by due date (the Bills page, v4 §4).
  final List<BillDue> billsDue;

  /// Active goals and yearly-bill pots with what is set aside (v3 §9).
  final List<GoalStanding> goals;

  /// Savings goals only (v4 §5): no yearly-bill pots.
  List<GoalStanding> get savingsGoals => [
    for (final g in goals)
      if (!g.isBillPot) g,
  ];

  /// The monthly pots behind quarterly and yearly bills (v4 §5).
  List<GoalStanding> get billPots => [
    for (final g in goals)
      if (g.isBillPot) g,
  ];

  /// Tracked balance of each open account (v3 §9).
  final List<AccountBalance> accounts;

  /// What the balance line shows; null when there is nothing to show.
  final BalanceView? balance;

  /// The Spend categories page, and the count beside its menu row.
  final SpendCategories categories;

  /// Today's entries as ledger transactions.
  List<LedgerTransaction> get todayEntries => [
    for (final e in entries) e.transaction,
  ];

  /// This snapshot without the entry [id] (optimistic delete) and without
  /// the review item or unread alert [id].
  HomeSnapshot without(String id) => HomeSnapshot(
    today: today,
    cycle: cycle,
    day: day,
    budget: budget,
    mood: mood,
    greeting: greeting,
    pendingLeftovers: pendingLeftovers,
    entries: [
      for (final e in entries)
        if (e.id != id) e,
    ],
    review: [
      for (final r in review)
        if (r.transaction.id != id) r,
    ],
    unread: [
      for (final a in unread)
        if (a.key != id) a,
    ],
    week: week,
    billsDue: billsDue,
    goals: goals,
    accounts: accounts,
    balance: balance,
    categories: categories,
    plan: plan,
    raiseTo: raiseTo,
    freeNow: freeNow,
    streak: streak,
    moneyInQuestion: moneyInQuestion?.entry.id == id ? null : moneyInQuestion,
  );
}

/// What the home screen is showing (BLUEPRINT §6 home/purse v1): loading,
/// ready with a [HomeSnapshot], or failed with a safe message.
sealed class HomeState {
  /// Base constructor.
  const HomeState();
}

/// First load in progress.
final class HomeLoading extends HomeState {
  /// Creates the state.
  const HomeLoading();
}

/// Ready to show.
final class HomeReady extends HomeState {
  /// Creates the state.
  const HomeReady(this.snapshot);

  /// Data to show.
  final HomeSnapshot snapshot;
}

/// Something failed; the message is safe to show (no financial data).
final class HomeFailed extends HomeState {
  /// Creates the state.
  const HomeFailed(this.message);

  /// User-facing explanation.
  final String message;
}

/// Drives the home screen.
final class HomeController extends ChangeNotifier {
  /// Creates the controller.
  HomeController({
    required this.profile,
    required this.calendar,
    required this.engine,
    required this.persona,
    required this.assembler,
    required this.closeService,
    required this.transactions,
    required this.snapshots,
    required this.closes,
    required this.goals,
    required this.accounts,
    required this.fixedCosts,
    required this.today,
    required this.now,
    this.review,
    this.settings,
  });

  /// Onboarding answers.
  final KashoProfile profile;

  /// Salary-day calendar.
  final CycleCalendar calendar;

  /// Budget engine.
  final BudgetEngine engine;

  /// Purse.
  final PersonaEngine persona;

  /// Engine input loader.
  final BudgetInputAssembler assembler;

  /// Cycle close + leftover defaults.
  final CycleCloseService closeService;

  /// Ledger.
  final TransactionRepository transactions;

  /// Start-of-day allowances.
  final DailySnapshotRepository snapshots;

  /// Closed cycles.
  final CycleCloseRepository closes;

  /// Goals (leftover targets, the Goals card).
  final GoalRepository goals;

  /// Accounts (names, the Accounts card).
  final AccountRepository accounts;

  /// Bills (the Bills due soon card).
  final FixedCostRepository fixedCosts;

  /// Review of captured items; null when capture isn't available.
  final CaptureReviewController? review;

  /// Spending switches and the balance choice; null: defaults only.
  final KashoSettings? settings;

  /// Today's date (injected so tests control the clock).
  final CalendarDate Function() today;

  /// The current instant, for transaction timestamps.
  final DateTime Function() now;

  static const _savedOnly = PurseMessage(
    text: 'Saved. Pull down to refresh your numbers.',
    mood: Mood.nervous,
  );

  HomeState _state = const HomeLoading();
  int _seq = 0;
  int _generation = 0;
  bool _disposed = false;

  final _changedMonths = <Cycle>[];

  /// Closed months a late entry changed since the last call (ADR-0016 §6),
  /// oldest first, then forgotten: home says so once.
  List<Cycle> takeChangedMonths() {
    final result = [..._changedMonths];
    _changedMonths.clear();
    return result;
  }

  GoalCapCut? _capCut;
  String? _capNoted;

  /// The goal the spending floor cut this cycle (B-07 ruling), once per
  /// cycle and goal, then forgotten: home says so once.
  GoalCapCut? takeGoalCapCut() {
    final cut = _capCut;
    _capCut = null;
    return cut;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    // A refresh started before the screen was replaced may finish later.
    if (!_disposed) super.notifyListeners();
  }

  /// Current state.
  HomeState get state => _state;

  /// Reloads everything for today.
  ///
  /// Overlapping refreshes (resume, pull-to-refresh, after a save) may
  /// finish out of order; only the newest one is applied, so an older read
  /// can never bring back a deleted entry.
  /// How many times the app was opened: picks the companion line.
  int _opens = 0;

  /// The app was opened or came back to the front: counts it, so the
  /// companion line says something new (CEO 2026-12-18), then refreshes.
  Future<void> opened() async {
    try {
      _opens = await settings?.countOpen() ?? _opens + 1;
    } on Object catch (e) {
      debugPrint('Counting the open failed: ${e.runtimeType}');
      _opens++;
    }
    await refresh();
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    HomeState next;
    try {
      next = HomeReady(await _load());
    } on Object catch (e, stack) {
      debugPrint('Home refresh failed: ${e.runtimeType}');
      debugPrintStack(stackTrace: stack, maxFrames: 5);
      next = const HomeFailed(
        'Kasho could not load your numbers. Close and reopen the app; '
        'your data is safe on this phone.',
      );
    }
    if (generation != _generation || _disposed) return;
    _state = next;
    notifyListeners();
  }

  /// A counted spend from a bank alert that looks like the spend of
  /// [amount] about to be typed (today, or at [paidAt]): same amount, same
  /// day, within ±3 h (B-26, [findSamePayment]). The add sheet then asks
  /// "Already added from your bank alert?". Null: no such alert.
  Future<LedgerTransaction?> capturedLike({
    required Money amount,
    DateTime? paidAt,
  }) async {
    final at = paidAt ?? now();
    final day = paidAt == null ? today() : CalendarDate.fromDateTime(paidAt);
    final typed = LedgerTransaction(
      id: '',
      accountId: '',
      amount: amount,
      direction: TxnDirection.debit,
      type: TxnType.spend,
      date: day,
      timestamp: at,
      source: TxnSource.manual,
    );
    return findSamePayment(typed, await transactions.between(day, day));
  }

  /// Records a manual spend of [amount] from [accountId], today or at
  /// [paidAt] (an alert the user typed in), and returns the purse's reaction
  /// (BLUEPRINT §5 instant reaction).
  ///
  /// A bank alert for the same payment still waiting in To review (it
  /// counts provisionally) is held against this spend, so the payment
  /// counts once until the user answers (B-26, review of WP 1e-01);
  /// [separateFrom] is the alert the user said is another payment ("Add
  /// anyway").
  ///
  /// Throws [ArgumentError] for a zero or negative amount.
  Future<PurseMessage> addSpend({
    required Money amount,
    required String accountId,
    String? merchant,
    DateTime? paidAt,
    String? separateFrom,
  }) async {
    if (!amount.isPositive) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    final at = now();
    _touchPast(paidAt == null ? today() : CalendarDate.fromDateTime(paidAt));
    final typed = LedgerTransaction(
      id: 'm-${at.microsecondsSinceEpoch}-${_seq++}',
      accountId: accountId,
      amount: amount,
      direction: TxnDirection.debit,
      type: TxnType.spend,
      date: paidAt == null ? today() : CalendarDate.fromDateTime(paidAt),
      timestamp: paidAt ?? at,
      source: TxnSource.manual,
      merchant: (merchant?.trim().isEmpty ?? true) ? null : merchant!.trim(),
    );
    await transactions.upsert(typed);
    try {
      await _holdWaitingTwin(typed, separateFrom);
    } on Object catch (e) {
      // The spend is saved; the alert simply stays in To review.
      debugPrint('Holding the alert failed: ${e.runtimeType}');
    }
    await refresh();
    final left = switch (_state) {
      // The day's limit: the user's plan when set (ADR-0013 §1).
      HomeReady(:final snapshot) => snapshot.limitDay.leftToday,
      _ => null,
    };
    // Saved, but today's numbers couldn't be read back: don't guess.
    if (left == null) return _savedOnly;
    return persona.messageFor(
      SpendRecorded(amount: amount, leftToday: left, merchant: merchant),
      settings: profile.persona,
      surface: MessageSurface.home,
      seed: _seq,
    );
  }

  /// Records money received today (or at [paidAt]) into [accountId] and
  /// returns the purse's reaction. Pay is saved as [TxnType.salary] (it replaces the expected
  /// salary, BLUEPRINT §4.2, backlog B-19); anything else as
  /// [TxnType.income], which adds on top.
  ///
  /// Throws [ArgumentError] for a zero or negative amount.
  Future<PurseMessage> addIncome({
    required Money amount,
    required String accountId,
    required bool isSalary,
    String? note,
    DateTime? paidAt,
  }) async {
    if (!amount.isPositive) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    final at = now();
    _touchPast(paidAt == null ? today() : CalendarDate.fromDateTime(paidAt));
    await transactions.upsert(
      LedgerTransaction(
        id: 'm-${at.microsecondsSinceEpoch}-${_seq++}',
        accountId: accountId,
        amount: amount,
        direction: TxnDirection.credit,
        type: isSalary ? TxnType.salary : TxnType.income,
        date: paidAt == null ? today() : CalendarDate.fromDateTime(paidAt),
        timestamp: paidAt ?? at,
        source: TxnSource.manual,
        merchant: (note?.trim().isEmpty ?? true)
            ? (isSalary ? 'Salary' : null)
            : note!.trim(),
      ),
    );
    await refresh();
    if (_state is! HomeReady) return _savedOnly;
    return persona.messageFor(
      IncomeArrived(amount, isSalary: isSalary),
      settings: profile.persona,
      surface: MessageSurface.home,
      seed: _seq,
    );
  }

  /// Deletes the entry [id] (an undo for a mistyped spend or income) and
  /// refreshes. A spend leaves today's limit as it is (ADR-0005); "left
  /// today" moves back. Money in dated today re-prices today, so a raise it
  /// gave never outlives it (ADR-0005 amendment, Architect 2026-12-18).
  ///
  /// The entry leaves [HomeSnapshot.todayEntries] at once (so a swiped row
  /// never comes back mid-animation); returns false, and puts it back via a
  /// refresh, if the delete failed.
  Future<bool> deleteEntry(String id) async {
    if (_state case HomeReady(:final snapshot)) {
      if (!snapshot.todayEntries.any((e) => e.id == id)) _pastChanged();
      _state = HomeReady(snapshot.without(id));
      notifyListeners();
    } else {
      _pastChanged();
    }
    var reprice = false;
    try {
      reprice = await _isMoneyInToday(id);
      await _releaseHolds(id);
      await transactions.delete(id);
      if (reprice) await snapshots.forget(today());
      return true;
    } on Object catch (e) {
      debugPrint('Delete failed: ${e.runtimeType}');
      return false;
    } finally {
      await refresh();
    }
  }

  /// Puts back every bank alert held against the typed spend [typedId]
  /// before it is deleted (second review of WP 1e-01): a held alert is
  /// `ignored`, so without this the payment would count nowhere. Each one
  /// goes back to its own question ([CaptureHold.origin]) in To review, or
  /// counts at once when it had none; the hold is answered
  /// [HoldAnswer.other]. Covers waiting holds and "Same payment" answers.
  /// Returns whether any alert was put back.
  Future<bool> _releaseHolds(String typedId) async {
    final r = review;
    final s = settings;
    if (r == null || s == null) return false;
    final typed = await r.capture.transactionById(typedId);
    if (typed == null || typed.source != TxnSource.manual) return false;
    final candidates = [
      for (final t in await transactions.between(typed.date, typed.date))
        if (t.source == TxnSource.notification && t.status == TxnStatus.ignored)
          t,
    ];
    final holds = await s.captureHoldsFor(candidates.map((t) => t.id));
    var released = false;
    for (final t in candidates) {
      final hold = holds[t.id];
      if (hold == null || hold.typedId != typedId) continue;
      if (!hold.waiting && hold.answer != HoldAnswer.same) continue;
      final origin = hold.origin;
      await transactions.upsert(
        t.copyWith(
          status: origin == null ? TxnStatus.confirmed : TxnStatus.needsReview,
        ),
      );
      await r.capture.setReviewReason(t.id, origin);
      await s.setCaptureHold(t.id, hold.answered(HoldAnswer.other));
      released = true;
    }
    return released;
  }

  /// Holds a bank alert waiting in To review that is the same payment as
  /// [typed] (B-26): it stops counting, keeps its own question in the
  /// hold, and asks "Same payment" / "Different payment".
  Future<void> _holdWaitingTwin(LedgerTransaction typed, String? except) async {
    final r = review;
    final s = settings;
    if (r == null || s == null) return;
    final day = await transactions.between(typed.date, typed.date);
    final twin = findSamePayment(typed, [
      for (final t in day)
        if (t.source == TxnSource.notification &&
            t.status == TxnStatus.needsReview &&
            t.id != except)
          t,
    ]);
    if (twin == null) return;
    final origin = (await r.capture.forTransactions([
      twin.id,
    ]))[twin.id]?.reviewReason;
    await s.setCaptureHold(
      twin.id,
      CaptureHold(reason: HoldReason.typed, typedId: typed.id, origin: origin),
    );
    await transactions.upsert(twin.copyWith(status: TxnStatus.ignored));
    await r.capture.setReviewReason(twin.id, ReviewReason.looksLikeTyped);
  }

  /// Counted money in (income, refund, pay) in today's cycle: it may have
  /// raised today (on Refresh, a re-price, or the first load), so taking
  /// it away re-prices today (ADR-0005 amendment, review of WP 1e-01).
  bool _moneyInToday(LedgerTransaction t) =>
      t.isCounted &&
      !t.date.isAfter(today()) &&
      calendar.cycleContaining(today()).contains(t.date) &&
      (t.type == TxnType.income ||
          t.type == TxnType.refund ||
          t.type == TxnType.salary);

  Future<bool> _isMoneyInToday(String id) async {
    final cycle = calendar.cycleContaining(today());
    for (final t in await transactions.between(cycle.start, today())) {
      if (t.id == id) return _moneyInToday(t);
    }
    return false;
  }

  /// Re-prices today after a deliberate change (ADR-0005 amendment): the
  /// day's limit is worked out again by the first load, with today's money
  /// in ([_today]), so a raise already taken is kept.
  /// What goals first would put into goals out of the money in [entry]
  /// on [day] (B-90): goals planned with it against goals planned without
  /// it. Zero when goals are not behind.
  Money _goalsTake(
    BudgetInput input,
    LedgerTransaction entry,
    CalendarDate day,
  ) {
    Money allocated(Money kept) => engine
        .cycleBudget(
          input.withMoneyInForSpending({
            ...input.moneyInForSpending,
            entry.id: kept,
          }),
          day,
        )
        .goalPlan
        .totalAllocated;
    final take = allocated(Money.zero) - allocated(entry.amount);
    return take.isNegative ? Money.zero : take;
  }

  /// The newest counted extra money in this cycle not answered yet. One
  /// that goals would not touch is recorded as goals first at once, so it
  /// is never asked (CEO ruling B-90: no question when goals are not
  /// behind).
  Future<MoneyInQuestion?> _nextMoneyInQuestion(
    BudgetInput input,
    CalendarDate day,
  ) async {
    final store = settings;
    if (store == null) return null;
    final unanswered =
        input.transactions
            .where(
              (t) =>
                  t.type == TxnType.income &&
                  t.isCounted &&
                  !t.date.isAfter(day) &&
                  !input.moneyInForSpending.containsKey(t.id),
            )
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    for (final t in unanswered) {
      final take = _goalsTake(input, t, day);
      if (take.isPositive) return MoneyInQuestion(entry: t, goalsTake: take);
      await store.setMoneyInUse(t.id, Money.zero);
    }
    return null;
  }

  /// Where the money in [entry] goes, for changing it later from the
  /// entry (B-90). Null when [entry] is not extra money in of this cycle.
  Future<MoneyInQuestion?> moneyInChoice(LedgerTransaction entry) async {
    if (entry.type != TxnType.income) return null;
    final day = today();
    final cycle = calendar.cycleContaining(day);
    if (!cycle.contains(entry.date)) return null;
    final input = await assembler.load(cycle);
    return MoneyInQuestion(
      entry: entry,
      goalsTake: _goalsTake(input, entry, day),
      forSpending: input.moneyInForSpending[entry.id],
    );
  }

  /// Records the answer for the money in [entryId]: [forSpending] of it is
  /// kept for spending, the rest tops up goals (B-90). Today's number moves
  /// at once, like every change the user makes (ADR-0005 amendment).
  /// Returns false when there is nowhere to keep the answer.
  Future<bool> setMoneyInUse(String entryId, Money forSpending) async {
    final store = settings;
    if (store == null) return false;
    await store.setMoneyInUse(entryId, forSpending);
    await _reprice();
    return true;
  }

  Future<void> _reprice() async {
    await snapshots.forget(today());
    await refresh();
  }

  /// [day] as it went (CEO 2026-12-16): its limit as shown that day and
  /// what was spent. Null before tracking started (no limit existed).
  Future<PastDay?> pastDay(CalendarDate day) async {
    if (day.isBefore(profile.trackingStart)) return null;
    final cycle = calendar.cycleContaining(day);
    final input = await assembler.load(cycle);
    final persisted = await snapshots.allowanceFor(day);
    final status = engine.dayStatus(input, day, persistedAllowance: persisted);
    return PastDay(
      day: day,
      cycle: cycle,
      limit: status.allowance,
      spent: status.spentToday,
      recorded: persisted != null,
    );
  }

  /// Every counted entry of [day], typed or captured, newest first, with
  /// where it came from (ui-direction v3 §6).
  Future<List<DayEntry>> entriesOn(CalendarDate day) async {
    final txns = await transactions.between(day, day);
    return buildDayEntries(
      txns,
      prints: await _prints(txns),
      accountNames: await _accountNames(),
    );
  }

  /// Every counted entry up to today, newest
  /// first: paid and received, typed and captured, transfers once, items
  /// still waiting for review included (marked by [DayEntry.waitsForReview]).
  /// The activity view (WP 1b-UI-07 A).
  static final _beginning = CalendarDate(2000, 1, 1);

  Future<List<DayEntry>> activity() async {
    // From the very first entry (a salary can be dated before tracking
    // started), not only this cycle.
    final txns = await transactions.between(_beginning, today());
    return buildDayEntries(
      txns,
      prints: await _prints(txns),
      accountNames: await _accountNames(),
    );
  }

  /// Puts [entry] back exactly as it was before [removeEntry] (Undo, CEO
  /// 2026-12-16): a deleted typed entry is written again, an ignored
  /// captured one gets its status back; a transfer pair as a whole.
  Future<bool> restoreEntry(DayEntry entry) async {
    _touchPast(entry.transaction.date);
    try {
      await transactions.upsert(entry.transaction);
      if (entry.partner case final partner?) {
        await transactions.upsert(partner);
      }
      return true;
    } on Object catch (e) {
      debugPrint('Restore failed: ${e.runtimeType}');
      return false;
    } finally {
      await refresh();
    }
  }

  /// Entries the user ignored (swiped away or answered "ignore"), newest
  /// first, shaped as they would count again: [restoreEntry] on one of
  /// these counts it (CEO 2026-12-16: bring back a mistaken swipe).
  Future<List<DayEntry>> ignoredEntries() async {
    // Held captures wait in To review instead (B-26).
    final all = await transactions.between(_beginning, today());
    final holds =
        await settings?.captureHoldsFor([
          for (final t in all)
            if (t.status == TxnStatus.ignored &&
                t.source == TxnSource.notification)
              t.id,
        ]) ??
        const {};
    final txns = [
      for (final t in all)
        if (t.status == TxnStatus.ignored && !(holds[t.id]?.waiting ?? false))
          t.copyWith(status: TxnStatus.confirmed),
    ];
    return buildDayEntries(
      txns,
      prints: await _prints(txns),
      accountNames: await _accountNames(),
    );
  }

  /// Removes [entry] from the ledger: a typed entry is deleted, a captured
  /// one is ignored (kept, so the same alert never comes back, ADR-0012),
  /// a transfer pair goes as a whole. Optimistic like [deleteEntry].
  Future<bool> removeEntry(DayEntry entry) async {
    if (!entry.isCaptured) {
      final ok = await deleteEntry(entry.id);
      final partner = entry.partner;
      if (ok && partner != null) {
        try {
          await transactions.delete(partner.id);
        } on Object catch (e) {
          debugPrint('Delete failed: ${e.runtimeType}');
          return false;
        } finally {
          await refresh();
        }
      }
      return ok;
    }
    _hide(entry.id);
    _touchPast(entry.transaction.date);
    try {
      await transactions.upsert(
        entry.transaction.copyWith(status: TxnStatus.ignored),
      );
      final partner = entry.partner;
      if (partner != null) {
        await transactions.upsert(partner.copyWith(status: TxnStatus.ignored));
      }
      if (_moneyInToday(entry.transaction) ||
          (partner != null && _moneyInToday(partner))) {
        await snapshots.forget(today());
      }
      return true;
    } on Object catch (e) {
      debugPrint('Ignore failed: ${e.runtimeType}');
      return false;
    } finally {
      await refresh();
    }
  }

  /// Answers a review item (or changes a captured entry): [choice] in
  /// [accountId], for the bill [fixedCostId]. Kasho learns from it
  /// (ADR-0012 §7). Returns false if it couldn't be saved.
  Future<bool> resolve(
    ReviewItem item,
    ReviewChoice choice, {
    String? accountId,
    String? fixedCostId,
  }) async {
    final r = review;
    if (r == null) return false;
    _hide(item.transaction.id);
    try {
      await r.resolve(
        item,
        choice,
        accountId: accountId,
        fixedCostId: fixedCostId,
      );
      // Counted money in of today changed into something else: today must
      // not keep a raise it gave (ADR-0005 amendment).
      if (_moneyInToday(item.transaction) &&
          choice.type != item.transaction.type) {
        await snapshots.forget(today());
      }
      return true;
    } on Object catch (e) {
      debugPrint('Review save failed: ${e.runtimeType}');
      return false;
    } finally {
      await refresh();
    }
  }

  /// Marks [alert] as typed in or dismissed ([handled] false: Undo).
  /// Returns false if it couldn't be saved.
  Future<bool> setUnreadHandled(
    UnreadAlert alert, {
    bool handled = true,
  }) async {
    final r = review;
    if (r == null) return false;
    if (handled) _hide(alert.key);
    try {
      await r.setUnreadHandled(alert, handled: handled);
      return true;
    } on Object catch (e) {
      debugPrint('Unread alert save failed: ${e.runtimeType}');
      return false;
    } finally {
      await refresh();
    }
  }

  /// Today's limit and the free money it comes from, worked out now with
  /// the money that came in today (CEO 2026-12-18): the engine's start-of-
  /// day free money leaves today's entries out, so what today's income,
  /// refunds and pay above the expected salary add to the month's free
  /// money is put back. Today's spending stays out (ADR-0005). Never below
  /// the engine's start-of-day number.
  ({Money limit, Money freeNow}) _today(BudgetInput input, CalendarDate day) =>
      todayLimit(engine, input, day);

  /// The smallest rise worth offering.
  static const _raiseStep = Money.rupees(1);

  /// Takes [HomeSnapshot.raiseTo]: today's limit is worked out again from
  /// the money there is now (CEO 2026-12-18, ADR-0005 amendment). Only ever
  /// raises: when the new number would not be higher, nothing changes.
  /// Returns the limit before and after, or null when there was no rise.
  Future<(Money, Money)?> applyRaise() async {
    // Read again: the offer on screen may be stale.
    await refresh();
    final (before, to) = switch (_state) {
      HomeReady(:final snapshot) => (snapshot.day.allowance, snapshot.raiseTo),
      _ => (null, null),
    };
    if (before == null || to == null || to <= before) return null;
    // One write, so a load in between can't put the lower number back.
    await snapshots.replace(today(), to);
    await refresh();
    final saved = switch (_state) {
      HomeReady(:final snapshot) => snapshot.day.allowance,
      _ => to,
    };
    return (before, saved);
  }

  /// Puts every payment to the payee [key] in [category]; null takes it out.
  Future<void> setCategory(String key, String? category) async {
    await settings?.setPayeeCategory(key, category);
    await refresh();
  }

  /// Switches the account [id] on or off for daily spending. A setup
  /// change: today's limit is re-priced at once, both ways (ADR-0005
  /// amendment, B-64).
  Future<void> setForSpending(String id, {required bool on}) async {
    await settings?.setSpendingAccount(id, on: on);
    await _reprice();
  }

  /// True while today is in the first month funded by the balances entered
  /// at setup: the only time the first-month moved-in amount counts (B-63).
  bool get inFirstMonth =>
      assembler.fundsFromBalances(calendar.cycleContaining(today()));

  /// Money moved into each account from other known accounts in the first
  /// month, by account id (B-63).
  Future<Map<String, Money>> firstMonthMovedIn() async =>
      await settings?.firstMonthMovedIn() ?? const {};

  /// Sets how much of the account [id]'s opening balance came from other
  /// accounts Kasho already counts (B-63) and re-prices today (ADR-0005
  /// amendment). Throws [ArgumentError] for a negative amount or one above
  /// the opening balance (never clipped silently), or for an account from
  /// setup (only accounts added later are asked, review of WP 1e-01).
  Future<void> setFirstMonthMovedIn(String id, Money amount) async {
    final account = (await accounts.all()).firstWhere((a) => a.id == id);
    if (!asksMovedIn(account, profile.trackingStart)) {
      throw ArgumentError.value(id, 'id', 'a setup account');
    }
    checkMovedIn(amount, account.openingBalance);
    await settings?.setFirstMonthMovedIn(id, amount);
    await _reprice();
  }

  /// Sets the tracked balance of the account [id] to [target] (for a credit
  /// card, the amount owed) without recording any spending: the opening
  /// balance takes the difference. In the first month that also corrects
  /// the money the daily limit is built from (ADR-0005 amendment): less
  /// money re-prices today at once; more money is offered through
  /// [HomeSnapshot.raiseTo] and Refresh, like money in. Undo re-prices
  /// today back.
  ///
  /// A card that owes less than it ever opened with has had a payment Kasho
  /// missed: that is recorded as a transfer, which never counts as spending
  /// (BLUEPRINT §4.1). Returns an undo, or null if nothing changed.
  Future<Future<void> Function()?> correctBalance(
    String id,
    Money target,
  ) async {
    final account = (await accounts.all()).firstWhere((a) => a.id == id);
    final tracked =
        (await accounts.balancesAt(today().addDays(1)))[id] ??
        account.openingBalance;
    final change = target - tracked;
    if (change == Money.zero) return null;
    // Less money: a lower balance, or more owed on a card.
    final less = account.kind == AccountKind.creditCard
        ? change.isPositive
        : change.isNegative;
    final opening = account.openingBalance + change;
    final Future<void> Function() undo;
    if (account.kind == AccountKind.creditCard && opening.isNegative) {
      final at = now();
      final txn = LedgerTransaction(
        id: 'm-${at.microsecondsSinceEpoch}-${_seq++}',
        accountId: id,
        amount: -change,
        direction: TxnDirection.credit,
        type: TxnType.transfer,
        date: today(),
        timestamp: at,
        source: TxnSource.manual,
        merchant: 'Balance correction',
      );
      await transactions.upsert(txn);
      undo = () => transactions.delete(txn.id);
    } else {
      await accounts.upsert(_withOpening(account, opening));
      undo = () => accounts.upsert(account);
    }
    if (less) {
      await _reprice();
    } else {
      await refresh();
    }
    return () async {
      await undo();
      await _reprice();
    };
  }

  static Account _withOpening(Account a, Money opening) => Account(
    id: a.id,
    name: a.name,
    kind: a.kind,
    openingBalance: opening,
    openedOn: a.openedOn,
    billDay: a.billDay,
    dueDay: a.dueDay,
    isArchived: a.isArchived,
  );

  /// Accounts a captured item can be moved to.
  Future<List<Account>> pickableAccounts() async => [
    for (final a in await accounts.all())
      if (!a.isArchived) a,
  ];

  /// Bills a captured debit can be for.
  Future<List<FixedCost>> activeBills() => fixedCosts.active();

  void _hide(String id) {
    if (_state case HomeReady(:final snapshot)) {
      _state = HomeReady(snapshot.without(id));
      notifyListeners();
    }
  }

  Future<Map<String, String>> _accountNames() async => {
    for (final a in await accounts.all()) a.id: a.name,
  };

  Future<Map<String, CaptureFingerprint>> _prints(
    List<LedgerTransaction> txns,
  ) async {
    final r = review;
    final captured = [
      for (final t in txns)
        if (t.source == TxnSource.notification) t.id,
    ];
    if (r == null || captured.isEmpty) return const {};
    return r.capture.forTransactions(captured);
  }

  /// Goals that can take a leftover today, top priority first
  /// (BLUEPRINT D4; repository order is priority order).
  Future<List<Goal>> leftoverGoals() async {
    final day = today();
    return [
      for (final g in await goals.all())
        if (canTakeLeftover(g, day)) g,
    ];
  }

  /// Records the user's leftover choice (BLUEPRINT D4, ADR-0010 §6) and
  /// re-prices today (ADR-0005 amendment, Architect 2026-12-18), so the
  /// money shows up in the goal or in today's limit at once.
  Future<void> decideLeftover(
    ClosedCycle pending,
    LeftoverDecision decision,
  ) async {
    await closeService.decide(pending, decision, today: today());
    await _reprice();
  }

  Future<HomeSnapshot> _load() async {
    final day = today();
    await closeService.catchUp(day);
    for (final c in await closeService.takeChanged()) {
      _changedMonths.add(c.after.cycle);
    }
    final cycle = calendar.cycleContaining(day);
    final input = await assembler.load(cycle);
    final budget = engine.cycleBudget(input, day);

    // ADR-0005: the allowance is fixed by the first computation of the day.
    // A re-price (bills, goals, accounts: ADR-0005 amendment) also starts
    // here, so it keeps money that came in today (review of WP 1d-06).
    final now = _today(input, day);
    var persisted = await snapshots.allowanceFor(day);
    if (persisted == null) {
      await snapshots.saveIfAbsent(day, now.limit);
      persisted = await snapshots.allowanceFor(day);
    }
    final fresh = now.limit;
    // Money in (or a corrected balance) may raise today; spending never
    // does, and nothing lowers today mid-day (ADR-0005 amendment).
    final raiseTo = persisted != null && fresh - persisted >= _raiseStep
        ? fresh
        : null;
    final status = engine.dayStatus(input, day, persistedAllowance: persisted);
    final moneyInQuestion = await _orNull(
      'money in',
      () => _nextMoneyInQuestion(input, day),
    );
    final balances = await _orEmpty('accounts', () => _balances(day));
    final week = await _orEmpty('week', () => _week(day));
    final goalStandings = await _orEmpty(
      'goals',
      () => _goalProgress(cycle, budget),
    );
    // B-07: when the spending floor cuts a goal, home says so once a cycle.
    await _orNull('goal cap', () async {
      final cut = GoalCapCut.of(budget, [
        for (final g in goalStandings) g.goal,
      ]);
      final key = cut == null ? null : '${cycle.start}|${cut.goal.id}';
      if (key == null || key == _capNoted) return null;
      _capNoted = key;
      if (await settings?.goalCapNoteShown() == key) return null;
      await settings?.setGoalCapNoteShown(key);
      _capCut = cut;
      return null;
    });
    final plan = await _orNull('plan', () async {
      final store = settings?.store;
      return store == null ? null : PlanStore(store).activeOn(day, cycle);
    });
    final limitDay = switch (plan) {
      final p? => DayStatus(
        date: status.date,
        allowance: p.daily,
        spentToday: status.spentToday,
        daysLeft: status.daysLeft,
        remainingAtDayStart: status.remainingAtDayStart,
      ),
      null => status,
    };
    // The day's effective limit is recorded once, so the streak and Month in
    // review judge this day against it later (WP 1e-03 review).
    await _orNull('day limit', () async {
      final s = settings;
      if (s != null && await s.dayLimit(day) == null) {
        await s.setDayLimit(day, limitDay.allowance);
      }
      return null;
    });
    // Judged against the day's limit, the user's plan when set (ADR-0013 §1).
    final mood = persona.moodFor(
      allowance: limitDay.allowance,
      spentToday: limitDay.spentToday,
    );
    final morning = persona.messageFor(
      MorningBriefing(status.allowance),
      settings: profile.persona,
      surface: MessageSurface.home,
      seed: day.day,
    );
    return HomeSnapshot(
      today: day,
      cycle: cycle,
      day: status,
      budget: budget,
      mood: mood,
      greeting: PurseMessage(
        text: _companionLine(limitDay, cycle, week, goalStandings),
        mood: morning.mood,
      ),
      pendingLeftovers: await closes.pending(),
      entries: await entriesOn(day),
      // The cards are extras: one that fails to load is left empty, and
      // today's number still shows.
      review: await _orEmpty('review', _reviewItems),
      unread: await _orEmpty('unread', _unreadAlerts),
      week: week,
      billsDue: await _orEmpty('bills', () => _billsDue(cycle, day)),
      goals: goalStandings,
      accounts: balances,
      // Always the total of the spending accounts (CEO 2026-12-18: a
      // picker on home only changed this line, never the limit, and
      // confused); each account's balance is on the Accounts page.
      balance: BalanceView.of(balances, null),
      categories:
          (await _orEmpty(
            'categories',
            () async => [await _categories(cycle, day)],
          )).firstOrNull ??
          const SpendCategories(payees: [], totals: []),
      plan: plan,
      raiseTo: raiseTo,
      moneyInQuestion: moneyInQuestion,
      freeNow: now.freeNow,
      streak: await _orNull('streak', () => _streak(day, cycle, input)) ?? 0,
    );
  }

  /// Home's line for this opening: today's pace, yesterday, a goal, the
  /// month's saving or the days to salary, in the user's language.
  String _companionLine(
    DayStatus status,
    Cycle cycle,
    List<DaySpend> week,
    List<GoalStanding> goals,
  ) {
    final savings = [
      for (final g in goals)
        if (!g.goal.id.startsWith(OnboardingIds.billFundPrefix) &&
            g.goal.status == GoalStatus.active)
          g,
    ];
    final goal = savings.isEmpty ? null : savings[_opens % savings.length];
    final yesterday = status.date.addDays(-1);
    Money? spentYesterday;
    if (!yesterday.isBefore(profile.trackingStart)) {
      for (final d in week) {
        if (d.date == yesterday) spentYesterday = d.spent;
      }
    }
    return companionLine(
      CompanionFacts(
        allowance: status.allowance,
        spentToday: status.spentToday,
        daysToSalary: status.daysLeft,
        spentYesterday: spentYesterday,
        savingThisMonth: Money.sum(savings.map((g) => g.plannedThisMonth)),
        goalName: goal?.goal.publicName,
        goalSaved: goal?.setAside ?? Money.zero,
        goalTarget: goal?.target,
      ),
      profile.persona.language,
      open: _opens,
    );
  }

  /// [load], or null if it fails (logged by part and error type only).
  static Future<T?> _orNull<T>(String part, Future<T?> Function() load) async {
    try {
      return await load();
    } on Object catch (e) {
      debugPrint('Home $part failed to load: ${e.runtimeType}');
      return null;
    }
  }

  /// [load], or nothing if it fails (logged by part and error type only,
  /// never the data).
  static Future<List<T>> _orEmpty<T>(
    String part,
    Future<List<T>> Function() load,
  ) async {
    try {
      return await load();
    } on Object catch (e) {
      debugPrint('Home $part failed to load: ${e.runtimeType}');
      return const [];
    }
  }

  Future<List<ReviewItem>> _reviewItems() async {
    final r = review;
    if (r == null) return const [];
    // Newest first on home.
    return (await r.load()).reversed.toList();
  }

  Future<List<UnreadAlert>> _unreadAlerts() async =>
      (await review?.loadUnread() ?? const []).reversed.toList();

  Future<SpendCategories> _categories(Cycle cycle, CalendarDate day) async {
    final back = day.addDays(1 - categoryLookbackDays);
    return SpendCategories.of(
      await transactions.between(
        back.isBefore(cycle.start) ? back : cycle.start,
        day,
      ),
      answers: await settings?.payeeCategories() ?? const {},
      monthStart: cycle.start,
    );
  }

  Future<List<DaySpend>> _week(CalendarDate day) async {
    final start = day.addDays(-6);
    final txns = await transactions.between(start, day);
    final limits = [
      for (var i = 0; i < 7; i++)
        await snapshots.allowanceFor(start.addDays(i)),
    ];
    return [
      for (var i = 0; i < 7; i++)
        () {
          final d = start.addDays(i);
          var spent = Money.zero;
          for (final t in txns) {
            if (t.date != d || !t.isCounted) continue;
            if (t.type == TxnType.spend) spent += t.amount;
            if (t.type == TxnType.refund) spent -= t.amount;
          }
          return DaySpend(
            d,
            spent.isNegative ? Money.zero : spent,
            limit: limits[i],
          );
        }(),
    ];
  }

  Future<List<BillDue>> _billsDue(Cycle cycle, CalendarDate day) async =>
      billsDueIn(
        cycle,
        await fixedCosts.active(),
        await transactions.between(cycle.start, day),
        limit: null,
      );

  Future<List<GoalStanding>> _goalProgress(
    Cycle cycle,
    CycleBudget budget,
  ) async {
    final before = await goals.balancesBefore(cycle.start);
    final reserved = {
      for (final a in budget.goalPlan.allocations) a.goalId: a.allocated,
    };
    return [
      for (final g in await goals.all())
        if (g.status == GoalStatus.active || g.status == GoalStatus.reached)
          GoalStanding(
            goal: g,
            setAside:
                (before[g.id] ?? Money.zero) + (reserved[g.id] ?? Money.zero),
            target: g.targetMax ?? g.targetMin,
            plannedThisMonth: reserved[g.id] ?? Money.zero,
          ),
    ];
  }

  Future<List<AccountBalance>> _balances(CalendarDate day) async {
    // Balances at the start of tomorrow: everything up to today counts.
    final balances = await accounts.balancesAt(day.addDays(1));
    final choices = await settings?.spendingAccounts() ?? const {};
    return [
      for (final a in await accounts.all())
        if (!a.isArchived)
          AccountBalance(
            a,
            balances[a.id] ?? a.openingBalance,
            forSpending: usedForSpending(a, choices),
          ),
    ];
  }
  // WP 1e-03: streak and changing a typed entry.

  /// Past days against their fixed limits (streak, Month in review).
  DayHistory dayHistory({Map<Cycle, BudgetInput> known = const {}}) {
    return DayHistory(
      engine: engine,
      calendar: calendar,
      loadInput: assembler.load,
      snapshots: snapshots,
      trackingStart: profile.trackingStart,
      dayLimit: settings?.dayLimit,
      known: known,
    );
  }

  CalendarDate? _streakDay;
  int _streakValue = 0;

  /// The streak is cached for the day; it is worked out again only when the
  /// day changes or an entry dated before today changes (WP 1e-03 review).
  Future<int> _streak(CalendarDate day, Cycle cycle, BudgetInput input) async {
    if (_streakDay == day) return _streakValue;
    final value = await dayHistory(known: {cycle: input}).streakBefore(day);
    _streakDay = day;
    _streakValue = value;
    return value;
  }

  void _pastChanged() => _streakDay = null;

  void _touchPast(CalendarDate date) {
    if (date.isBefore(today())) _pastChanged();
  }

  static bool _isMoneyIn(TxnType t) =>
      t == TxnType.income || t == TxnType.refund || t == TxnType.salary;

  /// Whether [entry] can be changed in the add sheet (B-36): a spend or
  /// money in the user typed; not salary, a transfer or a captured entry.
  static bool canEdit(DayEntry entry) =>
      !entry.isCaptured &&
      entry.partner == null &&
      entry.transaction.source == TxnSource.manual &&
      (entry.transaction.type == TxnType.spend ||
          entry.transaction.type == TxnType.income);

  /// Replaces the typed entry [old] with [updated], under the same id
  /// (B-36). A spend counts like any spending (ADR-0005): today's limit
  /// stays as it was fixed this morning and "left today" moves; a change to
  /// an earlier day flows into the days after it through the engine. Money
  /// in dated today whose amount or day changes re-prices today (Architect
  /// ruling, WP 1e-01), as deleting it does.
  ///
  /// Returns an undo that puts [old] back exactly, or null when the change
  /// could not be saved. Throws [ArgumentError] when [old] cannot be changed
  /// this way or [updated] changes its id or type or is not positive.
  Future<Future<bool> Function()?> editEntry(
    LedgerTransaction old,
    LedgerTransaction updated,
  ) async {
    if (old.source != TxnSource.manual ||
        old.transferPairId != null ||
        (old.type != TxnType.spend && old.type != TxnType.income)) {
      throw ArgumentError.value(old.id, 'old', 'not a typed spend or income');
    }
    if (updated.id != old.id || updated.type != old.type) {
      throw ArgumentError.value(updated.id, 'updated', 'id or type changed');
    }
    if (!updated.amount.isPositive) {
      throw ArgumentError.value(updated.amount, 'amount', 'must be positive');
    }
    final merchant = updated.merchant?.trim();
    final saved = LedgerTransaction(
      id: old.id,
      accountId: updated.accountId,
      amount: updated.amount,
      direction: old.direction,
      type: old.type,
      date: updated.date,
      timestamp: updated.timestamp,
      source: TxnSource.manual,
      status: old.status,
      categoryId: old.categoryId,
      merchant: (merchant?.isEmpty ?? true) ? null : merchant,
      note: old.note,
      goalId: old.goalId,
      fixedCostId: old.fixedCostId,
      refundOfId: old.refundOfId,
      counterpartyName: old.counterpartyName,
    );
    // Money in dated today may have raised today's limit (applyRaise): a
    // change to its amount or day works today out again, so today is never
    // left overstated (Architect, WP 1e-01). Spending never re-prices today.
    final day = today();
    final moneyInToday =
        _isMoneyIn(old.type) && (old.date == day || saved.date == day);
    final repriced =
        moneyInToday &&
        (old.amount != saved.amount ||
            old.date != saved.date ||
            old.type != saved.type);
    if (old.date.isBefore(day) || saved.date.isBefore(day)) _pastChanged();
    try {
      await transactions.upsert(saved);
      if (repriced) {
        try {
          await snapshots.forget(day);
        } on Object {
          await transactions.upsert(old); // keep the two writes all-or-nothing
          rethrow;
        }
      }
    } on Object catch (e) {
      debugPrint('Change failed: ${e.runtimeType}');
      return null;
    } finally {
      await refresh();
    }
    return () async {
      try {
        await transactions.upsert(old);
        if (repriced) {
          try {
            await snapshots.forget(day);
          } on Object {
            await transactions.upsert(saved);
            rethrow;
          }
        }
        return true;
      } on Object catch (e) {
        debugPrint('Undo failed: ${e.runtimeType}');
        return false;
      } finally {
        await refresh();
      }
    };
  }
}
