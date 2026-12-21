/// Cycle close and the month-end leftover (ADR-0010, BLUEPRINT D4).
///
/// When a cycle ends, the engine produces a [CycleClose]: what each goal
/// gained, spent and released, and how much free money was left. The data
/// layer stores it as a frozen summary; the next cycle reads goal balances
/// and carried-over money from it.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../goals/goal.dart';
import '../goals/goal_ordering.dart';
import 'cycle.dart';

/// Days the purse waits for a leftover decision before applying the default
/// (BLUEPRINT D4 "default after ~2 days").
const int leftoverDecisionGraceDays = 2;

/// One goal's movement over a closed cycle.
final class GoalCycleResult {
  /// Creates a result.
  const GoalCycleResult({
    required this.goalId,
    required this.savedBefore,
    required this.credited,
    required this.spent,
    required this.released,
  });

  /// Goal id.
  final String goalId;

  /// Balance carried into the cycle.
  final Money savedBefore;

  /// Added this cycle: max(reserve allocated, real deposits) (ADR-0010 §4).
  final Money credited;

  /// Net goal spending covered by the goal (refunds into the goal reduce it).
  final Money spent;

  /// Unused envelope released to free money after the deadline (ADR-0010 §5).
  final Money released;

  /// Balance carried out of the cycle (before any leftover is added).
  Money get balanceAfter => savedBefore + credited - spent - released;
}

/// Frozen summary of a finished cycle (ADR-0010 §1).
final class CycleClose {
  /// Creates a summary.
  const CycleClose({
    required this.cycle,
    required this.leftover,
    required this.goals,
  });

  /// The closed cycle.
  final Cycle cycle;

  /// Remaining free money at the end of the cycle; negative when overspent.
  final Money leftover;

  /// One entry per goal the cycle knew about.
  final List<GoalCycleResult> goals;

  /// True when the purse must ask what to do with the leftover (D4).
  /// A zero or negative leftover is carried over without asking.
  bool get needsDecision => leftover.isPositive;
}

/// What the user chose for a positive leftover (BLUEPRINT D4).
sealed class LeftoverDecision {
  const LeftoverDecision();
}

/// Everything goes to one goal.
final class LeftoverToGoal extends LeftoverDecision {
  /// Creates the decision.
  const LeftoverToGoal(this.goalId);

  /// Receiving goal.
  final String goalId;
}

/// Everything becomes free money in the next cycle.
final class LeftoverCarryOver extends LeftoverDecision {
  /// Creates the decision.
  const LeftoverCarryOver();
}

/// [toGoal] goes to a goal; the rest carries over.
final class LeftoverSplit extends LeftoverDecision {
  /// Creates the decision.
  const LeftoverSplit({required this.goalId, required this.toGoal});

  /// Receiving goal.
  final String goalId;

  /// Part sent to the goal; must be within 0 … leftover.
  final Money toGoal;
}

/// Where the leftover ended up.
final class LeftoverOutcome {
  /// Creates an outcome.
  const LeftoverOutcome({
    required this.goalId,
    required this.toGoal,
    required this.carriedOver,
  });

  /// Goal that received money, if any.
  final String? goalId;

  /// Amount added to [goalId] (zero when none).
  final Money toGoal;

  /// Amount added to the next cycle's free pool; negative for a deficit.
  final Money carriedOver;
}

/// A stored [CycleClose] with its leftover outcome (null while pending).
final class ClosedCycle {
  /// Creates a record.
  const ClosedCycle({
    required this.cycle,
    required this.closedOn,
    required this.leftover,
    this.outcome,
    this.decidedOn,
  });

  /// The closed cycle.
  final Cycle cycle;

  /// Day the close ran.
  final CalendarDate closedOn;

  /// Remaining free money at the end of the cycle.
  final Money leftover;

  /// Null while the user has not decided (positive leftover only).
  final LeftoverOutcome? outcome;

  /// Day the outcome was recorded.
  final CalendarDate? decidedOn;

  /// True while the purse is still waiting for a decision.
  bool get isPending => outcome == null;

  /// First day the default decision may be applied: the grace period counts
  /// from the close, so a phone that was off at month end still gets asked.
  CalendarDate get defaultDecisionDay =>
      closedOn.addDays(leftoverDecisionGraceDays);
}

/// Applies [decision] to [leftover].
///
/// A zero or negative leftover always carries over, whatever the decision
/// (ADR-0010 §6: goals are never cut to cover overspending). Throws
/// [ArgumentError] for a split outside 0 … leftover.
LeftoverOutcome resolveLeftover(Money leftover, LeftoverDecision decision) {
  if (!leftover.isPositive) {
    return LeftoverOutcome(
      goalId: null,
      toGoal: Money.zero,
      carriedOver: leftover,
    );
  }
  switch (decision) {
    case LeftoverToGoal(:final goalId):
      return LeftoverOutcome(
        goalId: goalId,
        toGoal: leftover,
        carriedOver: Money.zero,
      );
    case LeftoverCarryOver():
      return LeftoverOutcome(
        goalId: null,
        toGoal: Money.zero,
        carriedOver: leftover,
      );
    case LeftoverSplit(:final goalId, :final toGoal):
      if (toGoal.isNegative || toGoal > leftover) {
        throw ArgumentError.value(toGoal, 'toGoal', 'must be 0 … $leftover');
      }
      return LeftoverOutcome(
        goalId: toGoal.isZero ? null : goalId,
        toGoal: toGoal,
        carriedOver: leftover - toGoal,
      );
  }
}

/// The user's earlier leftover decision applied to a re-closed cycle's new
/// [leftover] (ADR-0016 §4, CEO 2026-12-21: the goal keeps its money).
///
/// - Money that went to a goal stays there, the same amount; the
///   difference, more or less, is carried over (possibly negative).
/// - A carry-over carries the whole new leftover.
/// - A decision still pending stays pending (null), as does one never
///   made; a zero or negative leftover then carries over on save.
LeftoverOutcome? replayLeftover(Money leftover, ClosedCycle previous) {
  final old = previous.outcome;
  if (old == null) return null;
  if (old.toGoal.isPositive) {
    return LeftoverOutcome(
      goalId: old.goalId,
      toGoal: old.toGoal,
      carriedOver: leftover - old.toGoal,
    );
  }
  return LeftoverOutcome(
    goalId: null,
    toGoal: Money.zero,
    carriedOver: leftover,
  );
}

/// True if [goal] can receive leftover money decided on [asOf]: it is active
/// or reached and, for a by-date goal, its deadline is after [asOf] (money
/// sent to a goal past its deadline would only be released again).
bool canTakeLeftover(Goal goal, CalendarDate asOf) {
  if (!isPlannable(goal)) return false;
  final deadline = goal.deadline;
  return goal.kind != GoalKind.byDate ||
      deadline == null ||
      deadline.isAfter(asOf);
}

/// Default decision after the grace period (BLUEPRINT D4, ADR-0010 §6):
/// the top-priority goal that can still take money on [asOf], else carry
/// over.
LeftoverDecision defaultLeftoverDecision(CalendarDate asOf, List<Goal> goals) {
  final candidates = goals.where((g) => canTakeLeftover(g, asOf)).toList()
    ..sort(compareGoalsByPriority);
  return candidates.isEmpty
      ? const LeftoverCarryOver()
      : LeftoverToGoal(candidates.first.id);
}
