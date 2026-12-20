/// Salary-day based cycle calendar (BLUEPRINT §4.2 "Cycle = salary date →
/// next salary date").
///
/// Every calendar month holds exactly one cycle start: the salary day, or the
/// month's last day when the month is shorter than the salary day (e.g. salary
/// day 31 → 30 Apr, 28/29 Feb). That one-start-per-month property lets cycle
/// counting be plain month arithmetic.
library;

import '../../core/calendar_date.dart';
import 'cycle.dart';

/// Cycles run from [salaryDay] to the day before the next salary day.
/// If a month is shorter than [salaryDay], the cycle starts on its last day.
final class SalaryCycleCalendar implements CycleCalendar {
  /// Creates a calendar for a salary credited on [salaryDay] (1–31).
  ///
  /// Values outside 1–31 are a programming error (asserted in debug); in
  /// release they are clamped into range so the budget never crashes.
  const SalaryCycleCalendar({required this.salaryDay})
    : assert(salaryDay >= 1 && salaryDay <= 31, 'salaryDay must be 1–31');

  /// Day of month salary is credited.
  final int salaryDay;

  @override
  Cycle cycleContaining(CalendarDate date) {
    var start = _startIn(date.year, date.month);
    if (date.isBefore(start)) {
      start = _startIn(date.year, date.month - 1);
    }
    final nextStart = _startIn(start.year, start.month + 1);
    return Cycle(start: start, end: nextStart.addDays(-1));
  }

  @override
  Cycle nextCycle(Cycle cycle) => cycleContaining(cycle.end.addDays(1));

  /// Counts salary cycles that start in the window, plus the one already
  /// running at [from] (BLUEPRINT §4.2 goal reserve = remaining ÷ cycles left).
  ///
  /// Returns 0 when [deadline] is before [from]: the goal has no salaries
  /// left to draw on.
  @override
  int cyclesUntil(CalendarDate from, CalendarDate deadline) {
    if (deadline.isBefore(from)) return 0;
    final first = cycleContaining(from).start;
    final last = cycleContaining(deadline).start;
    // One cycle start per calendar month, so month distance + 1 is the count.
    return _monthIndex(last) - _monthIndex(first) + 1;
  }

  /// Cycle start in the given month; [month] may be out of range (it is
  /// normalised, e.g. 0 → December of the previous year).
  CalendarDate _startIn(int year, int month) {
    final firstOfMonth = CalendarDate(year, month, 1);
    final last = CalendarDate.daysInMonth(
      firstOfMonth.year,
      firstOfMonth.month,
    );
    final wanted = salaryDay.clamp(1, 31);
    return CalendarDate(
      firstOfMonth.year,
      firstOfMonth.month,
      wanted > last ? last : wanted,
    );
  }

  static int _monthIndex(CalendarDate d) => d.year * 12 + d.month;
}
