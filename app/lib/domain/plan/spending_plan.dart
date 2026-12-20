/// The user's own spending plan (ADR-0013 §1; CEO ruling 2026-12-15).
///
/// A preference, not an engine input: the safe-to-spend number (BLUEPRINT
/// §4.2, ADR-0005) never changes because of it. It sets the **effective
/// daily limit** that alerts and the home tank use.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../budget/cycle.dart';

/// How long a plan lasts.
enum PlanScope {
  /// Only the day it was set; it expires at the end of that day.
  today,

  /// Every day from the day it was set to the end of that salary cycle.
  untilSalary,
}

/// "I plan to spend [daily] a day" ([PlanScope.today] or
/// [PlanScope.untilSalary]), set on [setOn].
final class SpendingPlan {
  /// Creates a plan. [daily] must not be negative.
  SpendingPlan({required this.daily, required this.scope, required this.setOn})
    : assert(!daily.isNegative, 'a plan cannot be negative');

  /// Planned spending per day.
  final Money daily;

  /// How long it lasts.
  final PlanScope scope;

  /// The day it was set.
  final CalendarDate setOn;

  /// Whether the plan applies on [day], whose salary cycle is [cycle].
  bool isActiveOn(CalendarDate day, Cycle cycle) => switch (scope) {
    PlanScope.today => day == setOn,
    PlanScope.untilSalary =>
      cycle.contains(setOn) && cycle.contains(day) && !day.isBefore(setOn),
  };

  @override
  bool operator ==(Object other) =>
      other is SpendingPlan &&
      other.daily == daily &&
      other.scope == scope &&
      other.setOn == setOn;

  @override
  int get hashCode => Object.hash(daily, scope, setOn);
}

/// The limit for [day] (ADR-0013 §1): the plan when one is active on [day],
/// otherwise the engine's [allowance].
Money effectiveDailyLimit({
  required Money allowance,
  required SpendingPlan? plan,
  required CalendarDate day,
  required Cycle cycle,
}) => plan != null && plan.isActiveOn(day, cycle) ? plan.daily : allowance;
