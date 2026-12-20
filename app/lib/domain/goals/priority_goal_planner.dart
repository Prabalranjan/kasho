/// Priority-based goal planner (BLUEPRINT D6, §4.2; Persona A A-15…A-25).
library;

import '../../core/money.dart';
import 'goal.dart';
import 'goal_ordering.dart';

/// Implements [GoalPlanner]: funds goals in priority order.
///
/// - Recurring goals need their fixed amount every cycle.
/// - By-date goals need `ceil((targetMax − savedSoFar) ÷ cyclesUntil)` to the
///   paisa (phase-1a clarification "goal reserve rounding"); range goals
///   reserve toward the max (A-16, A-22).
/// - Open goals never reserve up front (they receive leftovers, D4).
/// - Money is handed out in priority order and never exceeds
///   [GoalPlanInput.availableForGoals]; lower priorities absorb any shortfall
///   and are reported underfunded (A-20, A-21).
/// - Goals created after [GoalPlanInput.asOf], and cancelled or completed
///   goals, are left out of the plan.
final class PriorityGoalPlanner implements GoalPlanner {
  /// Creates the planner.
  const PriorityGoalPlanner();

  @override
  GoalPlan plan(GoalPlanInput input) {
    final goals =
        input.goals
            .where((g) => isPlannable(g) && !g.createdOn.isAfter(input.asOf))
            .toList()
          ..sort(compareGoalsByPriority);

    var left = Money.max(input.availableForGoals, Money.zero);
    final allocations = <GoalAllocation>[];
    for (final goal in goals) {
      final required = _required(goal, input);
      final allocated = Money.min(required, left);
      left -= allocated;
      allocations.add(
        GoalAllocation(
          goalId: goal.id,
          required: required,
          allocated: allocated,
        ),
      );
    }
    return GoalPlan(allocations);
  }

  /// What [goal] needs this cycle; never negative.
  Money _required(Goal goal, GoalPlanInput input) {
    switch (goal.kind) {
      case GoalKind.recurring:
        return Money.max(goal.recurringAmount ?? Money.zero, Money.zero);
      case GoalKind.open:
        return Money.zero;
      case GoalKind.byDate:
        final target = goal.targetMax ?? goal.targetMin ?? Money.zero;
        final saved = input.savedSoFar[goal.id] ?? Money.zero;
        final missing = target - saved;
        if (!missing.isPositive) return Money.zero;
        final deadline = goal.deadline;
        // No deadline on a by-date goal: treat it as due this cycle, the
        // conservative choice (reported to the Architect as a contract gap).
        final cycles = deadline == null
            ? 1
            : input.calendar.cyclesUntil(input.cycle.start, deadline);
        // Deadline already passed before this cycle: nothing more to reserve;
        // the leftover/overflow flow takes over (A-16, A-18).
        if (cycles <= 0) return Money.zero;
        return missing.ceilDiv(cycles);
    }
  }
}
