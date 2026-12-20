/// Shared ordering rules for goals (helper for the goal planner and the
/// budget engine; not part of the Architect's contract).
library;

import 'goal.dart';

/// Orders goals the way money is handed out under a shortfall
/// (BLUEPRINT §4.2 shortfall rule, [GoalPlanner] contract): ascending
/// [Goal.priority] (1 first), ties broken by earlier [Goal.createdOn], then by
/// [Goal.id] so the result is fully deterministic.
int compareGoalsByPriority(Goal a, Goal b) {
  final byPriority = a.priority.compareTo(b.priority);
  if (byPriority != 0) return byPriority;
  final byCreated = a.createdOn.compareTo(b.createdOn);
  if (byCreated != 0) return byCreated;
  return a.id.compareTo(b.id);
}

/// True if [goal] can still receive reserves: cancelled and completed goals
/// never do. Reached goals stay in the plan (they may still be spent from;
/// a reached by-date goal simply requires nothing more).
bool isPlannable(Goal goal) =>
    goal.status == GoalStatus.active || goal.status == GoalStatus.reached;
