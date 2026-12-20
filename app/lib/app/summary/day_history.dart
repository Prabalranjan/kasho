/// Past days against their fixed limits (WP 1e-03): the streak on home and
/// the days of Month in review read the same numbers.
///
/// A day's limit is the one fixed that morning (ADR-0005, the saved
/// snapshot), or the user's plan when it applied that day (ADR-0013 §1,
/// as `HomeSnapshot.limitDay`), recorded once when the day's limit was first
/// fixed (`KashoSettings.dayLimit`). A day with no record uses the snapshot.
/// A day with no snapshot (the app was not opened) is skipped: it neither counts nor breaks a streak (Manager
/// ruling 2026-12-18, BLUEPRINT decision log).
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/persona/streak_tracker.dart';
import '../../domain/repositories.dart';
import '../../domain/summary/month_review.dart';

/// Reads finished days with their fixed limits.
final class DayHistory {
  /// Creates the reader.
  DayHistory({
    required this.engine,
    required this.calendar,
    required this.loadInput,
    required this.snapshots,
    required this.trackingStart,
    this.dayLimit,
    Map<Cycle, BudgetInput> known = const {},
  }) {
    _inputs.addAll(known);
  }

  /// Budget engine (each day's spending).
  final BudgetEngine engine;

  /// Salary-day calendar.
  final CycleCalendar calendar;

  /// Engine input for a cycle (`BudgetInputAssembler.load`).
  final Future<BudgetInput> Function(Cycle cycle) loadInput;

  /// Saved start-of-day limits.
  final DailySnapshotRepository snapshots;

  /// First tracked day: nothing before it.
  final CalendarDate trackingStart;

  /// The limit recorded for a day when it was first fixed, if any. Past days
  /// use it; a day without one falls back to the snapshot allowance.
  final Future<Money?> Function(CalendarDate day)? dayLimit;

  /// Longest streak looked back for: more is still shown as this.
  static const maxStreak = 400;

  /// Inputs already loaded, by cycle (`known` seeds it).
  final Map<Cycle, BudgetInput> _inputs = {};

  Future<BudgetInput> _input(Cycle cycle) async =>
      _inputs[cycle] ??= await loadInput(cycle);

  /// [day] against its limit, or null when no limit was fixed that day.
  /// [input] is the day's cycle input, when the caller has it.
  Future<DayResult?> dayOf(CalendarDate day, {BudgetInput? input}) async {
    if (day.isBefore(trackingStart)) return null;
    final saved = await snapshots.allowanceFor(day);
    if (saved == null) return null;
    final cycle = calendar.cycleContaining(day);
    final cycleInput = input ?? await _input(cycle);
    final status = engine.dayStatus(cycleInput, day, persistedAllowance: saved);
    final recorded = await dayLimit?.call(day);
    return DayResult(
      day: day,
      limit: recorded ?? saved,
      spent: status.spentToday,
    );
  }

  /// Days from [from] through [through] that have a limit, oldest first.
  Future<List<DayResult>> between(
    CalendarDate from,
    CalendarDate through, {
    BudgetInput? input,
  }) async {
    final start = from.isBefore(trackingStart) ? trackingStart : from;
    return [
      for (var d = start; !d.isAfter(through); d = d.addDays(1))
        ?await dayOf(d, input: input),
    ];
  }

  /// Days in a row within their limit, ending yesterday (today is still in
  /// progress). Days without a limit are skipped. Zero after a day over.
  Future<int> streakBefore(CalendarDate today) async {
    final history = <DayRecord>[];
    var within = 0;
    for (
      var d = today.addDays(-1);
      !d.isBefore(trackingStart) && within < maxStreak;
      d = d.addDays(-1)
    ) {
      final r = await dayOf(d);
      if (r == null) continue;
      history.add(DayRecord(allowance: r.limit, spent: r.spent));
      if (!r.isWithin) break;
      within++;
    }
    return StreakTracker.evaluate(history.reversed.toList()).underBudget;
  }
}
