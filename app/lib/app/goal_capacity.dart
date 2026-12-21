/// What a new or edited goal does to the days (backlog B-07; CEO rulings
/// 2026-12-21 and 2026-12-22 "warn and allow", BLUEPRINT decision log).
///
/// Half of what is left after bills is the level Kasho keeps safe for daily
/// spending (`spending_floor.dart`); yearly-bill pots count as bills there
/// (B-167). The goal sheet never refuses a goal for it: it shows how much
/// fits ("You can save up to ₹X a month and keep about ₹Y a day") and, when
/// the goal would push today's limit below the safe level, warns with the
/// exact new limit, worked out by the engine itself ([GoalLimitPreview]).
/// All words and numbers live here so the sheet only renders them.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/budget/cycle.dart';
import '../domain/budget/spending_floor.dart' as floor;
import '../domain/goals/goal.dart';
import '../domain/persona/rupee_format.dart';
import 'onboarding.dart';

/// Today's limit as it would be re-priced with [draft] saved (a new goal,
/// or an edited one under its own id): `todayLimit` over the stored input
/// with the draft in it (`HomeController.goalLimitPreview`).
typedef GoalLimitPreview = Money Function(Goal draft);

/// [input] with [draft] in place of the goal with its id, or added: what
/// the engine sees once the goal sheet's goal is saved (B-07 warn and
/// allow, `HomeController.goalLimitPreview`).
BudgetInput withDraftGoal(BudgetInput input, Goal draft) => BudgetInput(
  cycle: input.cycle,
  calendar: input.calendar,
  expectedIncome: input.expectedIncome,
  accounts: input.accounts,
  fixedCosts: input.fixedCosts,
  goals: [
    for (final g in input.goals)
      if (g.id != draft.id) g,
    draft,
  ],
  goalSavedBeforeCycle: input.goalSavedBeforeCycle,
  transactions: input.transactions,
  salaries: input.salaries,
  carriedOver: input.carriedOver,
  accountBalancesAtCycleStart: input.accountBalancesAtCycleStart,
  openingFunds: input.openingFunds,
  moneyInForSpending: input.moneyInForSpending,
);

/// What the sheet shows under the amount: [text], and whether it is a
/// warning ([warn]: the goal pushes today below the safe level).
typedef GoalNote = ({String text, bool warn});

/// The goal sheet's numbers for one cycle (B-07, warn and allow).
final class GoalCapacity {
  /// Creates the numbers directly (tests; see [GoalCapacity.of]).
  const GoalCapacity({
    required this.freeAfterBills,
    required this.goalCap,
    required this.othersNeed,
    required this.cycle,
    required this.today,
    this.limitNow,
    this.preview,
    this.editing,
  });

  /// The numbers in [budget]'s cycle for a new goal, or for [editing] (its
  /// own need is left out). [limitNow] is today's limit as home shows it.
  factory GoalCapacity.of(
    CycleBudget budget, {
    required CalendarDate today,
    Money? limitNow,
    GoalLimitPreview? preview,
    Goal? editing,
    int floorShare = floor.spendingFloorShare,
  }) {
    final free = freeAfterAllBills(budget);
    return GoalCapacity(
      freeAfterBills: free,
      goalCap: floor.goalCapFor(free, floorShare: floorShare),
      othersNeed: Money.sum([
        for (final a in budget.goalPlan.allocations)
          if (a.goalId != editing?.id && !isBillPotId(a.goalId))
            // A goal whose date passed this cycle needs nothing more; what
            // it kept still counts.
            switch (budget.releasedByGoal[a.goalId]) {
              final released? => Money.max(a.allocated - released, Money.zero),
              null => a.required,
            },
      ]),
      cycle: budget.cycle,
      today: today,
      limitNow: limitNow,
      preview: preview,
      editing: editing,
    );
  }

  /// What is left after bills in [budget]'s cycle, with what yearly-bill
  /// pots take counted as a bill (B-167, decision log 2026-12-22):
  /// `freeAfterBills − (pots allocated − pots released)`.
  static Money freeAfterAllBills(CycleBudget budget) =>
      floor.freeAfterBills(
        income: budget.income,
        fixedCostReserve: budget.fixedCostReserve,
        openingLiabilities: budget.openingLiabilities,
      ) -
      Money.sum([
        for (final a in budget.goalPlan.allocations)
          if (isBillPotId(a.goalId))
            a.allocated - (budget.releasedByGoal[a.goalId] ?? Money.zero),
      ]);

  /// What is left after bills this cycle, yearly-bill pots included.
  final Money freeAfterBills;

  /// The goal half: the most savings goals take while the days keep the
  /// safe level (`goalCapFor` of [freeAfterBills]).
  final Money goalCap;

  /// What the other savings goals need this cycle (pots are bills).
  final Money othersNeed;

  /// The cycle the numbers are for.
  final Cycle cycle;

  /// Today (a new goal starts today).
  final CalendarDate today;

  /// Today's limit as home shows it; null: no warning is worked out.
  final Money? limitNow;

  /// Works out today's limit with a draft goal; null: no warning.
  final GoalLimitPreview? preview;

  /// The goal being edited, or null for a new one.
  final Goal? editing;

  /// X: what still fits in the goal half a month, never negative.
  Money get monthlyMax => Money.max(goalCap - othersNeed, Money.zero);

  /// True when the other goals already use the whole goal half.
  bool get isFull => !monthlyMax.isPositive;

  /// Y, the safe level: about what a day keeps when goals take no more than
  /// the goal half, `floorToRupee((freeAfterBills − goalCap) ÷ days in the
  /// cycle)`, ≥ 0.
  Money get dailyKept {
    final kept = freeAfterBills - goalCap;
    if (!kept.isPositive) return Money.zero;
    return kept.floorDiv(cycle.lengthInDays).floorToRupee();
  }

  /// The goal the sheet would save for [amount] (a target by [deadline], or
  /// a month's amount when [deadline] is null), shaped like
  /// `GoalsEditor.addGoal`/`updateGoal` make it: a new goal is created
  /// today after every other goal.
  Goal draft(Money amount, CalendarDate? deadline) {
    final e = editing;
    return Goal(
      id: e?.id ?? 'goal-draft',
      name: e?.name ?? 'Draft',
      kind: deadline == null ? GoalKind.recurring : GoalKind.byDate,
      priority: e?.priority ?? 1 << 30,
      createdOn: e?.createdOn ?? today,
      targetMin: deadline == null ? null : amount,
      targetMax: deadline == null ? null : amount,
      recurringAmount: deadline == null ? amount : null,
      deadline: deadline,
      savingStyle: e?.savingStyle ?? SavingStyle.virtual,
      isSurprise: e?.isSurprise ?? false,
      status: e?.status ?? GoalStatus.active,
    );
  }

  /// Today's limit with [amount] by [deadline] saved, or null when there is
  /// no [preview] or no amount.
  Money? limitWith(Money? amount, CalendarDate? deadline) {
    final p = preview;
    if (p == null || amount == null || !amount.isPositive) return null;
    return p(draft(amount, deadline));
  }

  /// The line under the amount for what is typed: [amount] (null or zero
  /// before one is typed) by [deadline] (null: every month).
  ///
  /// - Below the safe level: "This lowers your daily spend from ₹A to ₹B,
  ///   below the ₹Y a day Kasho keeps safe. You can still save it." (₹0:
  ///   "…to ₹0 for the rest of this month…"). A warning, never a block.
  /// - Otherwise the plain numbers: "You can save up to ₹X a month and keep
  ///   about ₹Y a day", or what the goals already ask when they use the
  ///   whole goal half.
  ///
  /// Amounts always show here, even when hidden elsewhere: the user is
  /// typing one.
  GoalNote noteFor(Money? amount, CalendarDate? deadline) {
    final now = limitNow;
    final after = limitWith(amount, deadline);
    if (now != null && after != null && after < now) {
      final from = formatRupees(now);
      if (!after.isPositive) {
        return (
          text:
              'This lowers your daily spend from $from to ₹0 for the rest of '
              'this month. You can still save it.',
          warn: true,
        );
      }
      if (after < dailyKept) {
        return (
          text:
              'This lowers your daily spend from $from to '
              '${formatRupees(after)}, below the ${formatRupees(dailyKept)} '
              'a day Kasho keeps safe. You can still save it.',
          warn: true,
        );
      }
      if (isFull) {
        return (
          text:
              'This lowers your daily spend from $from to '
              '${formatRupees(after)}.',
          warn: false,
        );
      }
    }
    return (text: caption, warn: false);
  }

  /// The plain line before anything is typed (or when it stays safe).
  String get caption {
    final kept = formatRupees(dailyKept);
    if (!freeAfterBills.isPositive) {
      return 'Bills use all of this month’s money, so a goal now makes your '
          'days tighter. You can still add one.';
    }
    if (isFull) {
      final over = othersNeed > goalCap ? 'more than' : 'all of';
      return 'Your goals already ask ${formatRupeesUp(othersNeed)} a month, '
          '$over the ${formatRupees(goalCap)} that keeps about $kept a day '
          'safe. You can still add one; your days get tighter.';
    }
    return 'You can save up to ${formatRupees(monthlyMax)} a month and keep '
        'about $kept a day';
  }
}
