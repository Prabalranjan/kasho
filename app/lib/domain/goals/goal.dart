/// Goals contract (BLUEPRINT D6, D13, §4.2).
///
/// A goal is a virtual envelope. The planner decides how much each goal
/// needs reserved in a cycle and how to share money under a shortfall.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../budget/cycle.dart';

/// Goal shape.
enum GoalKind {
  /// Same amount every cycle, no end (e.g. "Savings ₹15,000/month").
  recurring,

  /// A target by a date, possibly spanning many cycles
  /// (e.g. "Gift ₹40–50k by May 2027", "NYE trip ₹12–16k by Dec 30").
  byDate,

  /// Receives leftovers only; never reserved up front.
  open,
}

/// How money is set aside.
enum SavingStyle {
  /// Money stays in the account; the app just reserves it (default).
  virtual,

  /// User moves money to a separate account; detected as a transfer.
  real,
}

/// Lifecycle of a goal.
enum GoalStatus {
  /// Being saved for.
  active,

  /// Target reached (may still be spent from).
  reached,

  /// Spent / finished.
  completed,

  /// Abandoned by the user.
  cancelled,
}

/// A savings goal.
final class Goal {
  /// Creates a goal.
  const Goal({
    required this.id,
    required this.name,
    required this.kind,
    required this.priority,
    required this.createdOn,
    this.targetMin,
    this.targetMax,
    this.recurringAmount,
    this.deadline,
    this.savingStyle = SavingStyle.virtual,
    this.isSurprise = false,
    this.status = GoalStatus.active,
    this.emoji,
  });

  /// Stable identifier.
  final String id;

  /// User's name for it. **Must never be shown when [isSurprise] is true**
  /// outside the goal's own screen (D13).
  final String name;

  /// Shape.
  final GoalKind kind;

  /// 1 = highest. Protected first under shortfall.
  final int priority;

  /// Date the goal was created (mid-cycle creation matters, §4.2).
  final CalendarDate createdOn;

  /// For [GoalKind.byDate]: lower end of a range target (equal to
  /// [targetMax] for a single amount).
  final Money? targetMin;

  /// For [GoalKind.byDate]: upper end; **this is what gets reserved**.
  final Money? targetMax;

  /// For [GoalKind.recurring]: amount per cycle.
  final Money? recurringAmount;

  /// For [GoalKind.byDate]: date the money must be ready.
  final CalendarDate? deadline;

  /// Virtual or real separation.
  final SavingStyle savingStyle;

  /// Surprise mode (D13): name hidden behind 🎁 on home screen,
  /// notifications, review list, widgets.
  final bool isSurprise;

  /// Lifecycle.
  final GoalStatus status;

  /// Optional emoji shown instead of a name in surprise mode or as decoration.
  final String? emoji;

  /// True if the target is a range.
  bool get isRange =>
      targetMin != null && targetMax != null && targetMin != targetMax;

  /// Name safe to show in public surfaces (home, notifications, widgets).
  String get publicName => isSurprise ? '🎁' : name;
}

/// Planner input for one cycle.
final class GoalPlanInput {
  /// Creates planner input.
  const GoalPlanInput({
    required this.cycle,
    required this.asOf,
    required this.goals,
    required this.savedSoFar,
    required this.availableForGoals,
    required this.calendar,
  });

  /// Cycle being planned.
  final Cycle cycle;

  /// Planning date (goals created after cycle start plan from here).
  final CalendarDate asOf;

  /// Active goals.
  final List<Goal> goals;

  /// Amount already reserved/saved per goal id **before** this cycle's
  /// reserve (goal savings + reserves − goal spending to date).
  final Map<String, Money> savedSoFar;

  /// Money that can be allocated to goals this cycle (income − fixed-cost
  /// reserves − opening liabilities, or remaining free money for a goal
  /// created mid-cycle).
  final Money availableForGoals;

  /// Cycle calendar for multi-cycle goals.
  final CycleCalendar calendar;
}

/// Planner output for one goal.
final class GoalAllocation {
  /// Creates an allocation.
  const GoalAllocation({
    required this.goalId,
    required this.required,
    required this.allocated,
  });

  /// Goal id.
  final String goalId;

  /// What the goal needs this cycle:
  /// recurring → recurringAmount;
  /// byDate → ceil((targetMax − savedSoFar) ÷ cyclesUntil(deadline)), ≥ 0;
  /// open → 0.
  final Money required;

  /// What it actually gets after priority allocation (≤ [required]).
  final Money allocated;

  /// True if it got less than it needs.
  bool get isUnderfunded => allocated < required;

  /// Gap to cover.
  Money get shortfall => required - allocated;
}

/// Planner result for one cycle.
final class GoalPlan {
  /// Creates a plan.
  const GoalPlan(this.allocations);

  /// One entry per active goal, in priority order.
  final List<GoalAllocation> allocations;

  /// Sum of allocated reserves.
  Money get totalAllocated => Money.sum(allocations.map((a) => a.allocated));
}

/// Decides each goal's reserve for a cycle.
///
/// Rules (BLUEPRINT §4.2, Persona A A-15…A-25):
/// - Allocate in ascending [Goal.priority] (1 first); ties by createdOn.
/// - Never allocate more than [GoalPlanInput.availableForGoals] in total.
/// - Under shortfall, higher priority is funded fully before lower ones.
/// - Range goals reserve toward [Goal.targetMax].
abstract interface class GoalPlanner {
  /// Computes the plan.
  GoalPlan plan(GoalPlanInput input);
}
