/// How much a new or edited goal may take each month without eating into
/// the spending floor (CEO ruling 2026-12-21, backlog B-07).
///
/// The engine never gives goals more than `goalCapFor` of what is left
/// after bills; this helper turns that into numbers the goal sheet shows
/// ("You can save up to ₹X a month — keeps about ₹Y a day for spending")
/// and into the one-time home note when the cap cut a goal this cycle.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/budget/cycle.dart';
import '../domain/budget/spending_floor.dart' as floor;
import '../domain/goals/goal.dart';

/// The room left for one goal this cycle (B-07 ruling).
final class GoalCapacity {
  /// Creates the numbers directly (tests; see [GoalCapacity.of]).
  const GoalCapacity({
    required this.freeAfterBills,
    required this.goalCap,
    required this.othersNeed,
    required this.cycle,
    required this.calendar,
    this.savedBefore = Money.zero,
  });

  /// The capacity in [budget]'s cycle for a new goal, or for the goal with
  /// id [editingId] (its own need is left out, and [savedBefore] is what it
  /// had saved before this cycle).
  factory GoalCapacity.of(
    CycleBudget budget, {
    required CycleCalendar calendar,
    String? editingId,
    Money savedBefore = Money.zero,
    int floorShare = floor.spendingFloorShare,
  }) {
    final free = floor.freeAfterBills(
      income: budget.income,
      fixedCostReserve: budget.fixedCostReserve,
      openingLiabilities: budget.openingLiabilities,
    );
    return GoalCapacity(
      freeAfterBills: free,
      goalCap: floor.goalCapFor(free, floorShare: floorShare),
      othersNeed: Money.sum(
        budget.goalPlan.allocations
            .where((a) => a.goalId != editingId)
            .map((a) => a.required),
      ),
      cycle: budget.cycle,
      calendar: calendar,
      savedBefore: savedBefore,
    );
  }

  /// What is left after bills this cycle (`freeAfterBills`).
  final Money freeAfterBills;

  /// The most all goals together may take this cycle (`goalCapFor`).
  final Money goalCap;

  /// What the other goals (yearly-bill pots included) need this cycle.
  final Money othersNeed;

  /// The cycle the numbers are for.
  final Cycle cycle;

  /// Cycle calendar, for by-date goals.
  final CycleCalendar calendar;

  /// What the edited goal had saved before this cycle (zero for a new one).
  final Money savedBefore;

  /// X: the most this goal may need a month, never negative.
  Money get monthlyMax => Money.max(goalCap - othersNeed, Money.zero);

  /// True when bills and current goals already use the whole savings share.
  bool get isFull => !monthlyMax.isPositive;

  /// Y: about what a day keeps for spending,
  /// `floorToRupee((freeAfterBills − goalCap) ÷ days in the cycle)`, ≥ 0.
  Money get dailyKept {
    final kept = freeAfterBills - goalCap;
    if (!kept.isPositive) return Money.zero;
    return kept.floorDiv(cycle.lengthInDays).floorToRupee();
  }

  /// Cycles a goal due on [deadline] can still draw on (the planner's own
  /// count, `CycleCalendar.cyclesUntil` from the cycle start).
  int cyclesUntil(CalendarDate deadline) =>
      calendar.cyclesUntil(cycle.start, deadline);

  /// What a [target] by [deadline] needs each month: the planner's formula,
  /// `ceil((target − savedBefore) ÷ cyclesUntil)`, ≥ 0.
  Money monthlyNeed(Money target, CalendarDate deadline) {
    final missing = target - savedBefore;
    if (!missing.isPositive) return Money.zero;
    final cycles = cyclesUntil(deadline);
    return cycles <= 0 ? missing : missing.ceilDiv(cycles);
  }

  /// True when a monthly [amount] fits.
  bool fitsMonthly(Money amount) => amount <= monthlyMax;

  /// True when a [target] by [deadline] fits.
  bool fitsByDate(Money target, CalendarDate deadline) =>
      monthlyNeed(target, deadline) <= monthlyMax;

  /// The biggest target by [deadline] that fits:
  /// `monthlyMax × cyclesUntil + savedBefore`.
  Money maxTargetBy(CalendarDate deadline) {
    final cycles = cyclesUntil(deadline);
    return monthlyMax.times(cycles < 1 ? 1 : cycles) + savedBefore;
  }

  /// The earliest date (a cycle's first day) by which [target] fits, or
  /// null when nothing fits ([isFull]) or it is more than [withinCycles]
  /// cycles away.
  CalendarDate? earliestDateFor(Money target, {int withinCycles = 36}) {
    if (isFull) return null;
    final missing = target - savedBefore;
    if (!missing.isPositive) return cycle.start;
    // Fewest cycles n with ceil(missing ÷ n) ≤ monthlyMax.
    final perCycle = monthlyMax.paise;
    final cycles = (missing.paise + perCycle - 1) ~/ perCycle;
    if (cycles > withinCycles) return null;
    var c = cycle;
    for (var i = 1; i < cycles; i++) {
      c = calendar.nextCycle(c);
    }
    return c.start;
  }
}

/// The cap cut a goal this cycle (B-07): home says so once.
final class GoalCapCut {
  /// Creates the note.
  const GoalCapCut({required this.goal, required this.less});

  /// The highest-priority goal that got less than it needs. Show only its
  /// public name (D13).
  final Goal goal;

  /// How much less it gets this cycle.
  final Money less;

  /// The name safe for home (D13): "Surprise" for a surprise goal.
  String get label => goal.isSurprise ? 'Surprise' : goal.publicName;

  /// The cut in [budget], if the goals ask for more than the cap allows and
  /// one is underfunded; null otherwise. [goals] supplies the goal for an
  /// allocation id.
  static GoalCapCut? of(
    CycleBudget budget,
    Iterable<Goal> goals, {
    int floorShare = floor.spendingFloorShare,
  }) {
    final cap = floor.goalCapFor(
      floor.freeAfterBills(
        income: budget.income,
        fixedCostReserve: budget.fixedCostReserve,
        openingLiabilities: budget.openingLiabilities,
      ),
      floorShare: floorShare,
    );
    final asked = Money.sum(budget.goalPlan.allocations.map((a) => a.required));
    if (asked <= cap) return null;
    final byId = {for (final g in goals) g.id: g};
    for (final a in budget.goalPlan.allocations) {
      final goal = byId[a.goalId];
      if (goal != null && a.isUnderfunded) {
        return GoalCapCut(goal: goal, less: a.shortfall);
      }
    }
    return null;
  }
}
