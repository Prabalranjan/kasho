/// Salary cycles and fixed costs (BLUEPRINT §4.2).
///
/// A cycle runs from salary day to the day before the next salary day
/// (e.g. 5 Dec → 4 Jan). Calendar months are the fallback when no salary
/// day is set.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';

/// One budget period.
final class Cycle {
  /// Creates a cycle covering [start] through [end] inclusive.
  const Cycle({required this.start, required this.end});

  /// First day (salary day).
  final CalendarDate start;

  /// Last day, inclusive.
  final CalendarDate end;

  /// Number of days in the cycle.
  int get lengthInDays => start.inclusiveDaysThrough(end);

  /// True if [date] falls within this cycle.
  bool contains(CalendarDate date) =>
      !date.isBefore(start) && !date.isAfter(end);

  /// Days remaining from [date] through [end], including [date].
  int daysLeftFrom(CalendarDate date) => date.inclusiveDaysThrough(end);

  @override
  bool operator ==(Object other) =>
      other is Cycle && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'Cycle($start → $end)';
}

/// Every date inside [cycle] on which something due on [dueDay] of the
/// month falls, clamped to short months, in order (BLUEPRINT §4.2 fixed
/// costs). Usually one; two or none when clamping to a short month shifts
/// a due date across a cycle boundary (salary day 30: Feb 28 and Mar 29 in
/// one cycle; salary day 31, due 30: none in the cycle Jan 31 – Feb 27).
List<CalendarDate> dueDatesIn(Cycle cycle, int dueDay) {
  CalendarDate inMonth(int year, int month) {
    final first = CalendarDate(year, month, 1);
    return CalendarDate(
      first.year,
      first.month,
      dueDay.clamp(1, CalendarDate.daysInMonth(first.year, first.month)),
    );
  }

  return [
    for (var m = 0; m < 2; m++)
      if (inMonth(cycle.start.year, cycle.start.month + m) case final d
          when cycle.contains(d))
        d,
  ];
}

/// Maps dates to cycles.
abstract interface class CycleCalendar {
  /// The cycle containing [date].
  Cycle cycleContaining(CalendarDate date);

  /// The cycle immediately after [cycle].
  Cycle nextCycle(Cycle cycle);

  /// Number of cycle **starts** in the range [from] (inclusive) …
  /// [deadline] (inclusive), counting the cycle containing [from] as one.
  ///
  /// This is how many salaries a by-date goal can still draw on.
  /// Example (salary day 5): from 2027-01-05 to deadline 2027-05-20 → 5.
  /// A deadline inside the current cycle → 1.
  int cyclesUntil(CalendarDate from, CalendarDate deadline);
}

/// A recurring cost that is reserved before free-to-spend (rent, EMI,
/// subscriptions, bills).
///
/// Variable costs (e.g. home-loan EMI ₹8–12k) have `min < max`: the engine
/// reserves [maxAmount]; when the actual debit arrives the surplus is released
/// (BLUEPRINT §4.2).
final class FixedCost {
  /// Creates a fixed cost.
  const FixedCost({
    required this.id,
    required this.name,
    required this.minAmount,
    required this.maxAmount,
    required this.dueDayOfMonth,
    this.accountId,
    this.isActive = true,
    this.activeFrom,
  });
  // Invariant (validated by the data layer and tests): minAmount ≤ maxAmount.

  /// Stable identifier.
  final String id;

  /// Display name, e.g. "Home loan EMI".
  final String name;

  /// Lowest expected amount.
  final Money minAmount;

  /// Highest expected amount; this is what gets reserved.
  final Money maxAmount;

  /// Day of month it normally debits.
  final int dueDayOfMonth;

  /// Account it normally debits from.
  final String? accountId;

  /// Inactive costs are ignored.
  final bool isActive;

  /// First day this cost applies (the day it was added). A due date in a
  /// cycle before this day was settled before Kasho knew about the cost, so
  /// that cycle doesn't reserve it (BLUEPRINT §4.2; backlog B-18). Null means
  /// it always applied.
  final CalendarDate? activeFrom;

  /// True if this cost is reserved in [cycle]: active, and its due date in
  /// [cycle] is not before [activeFrom].
  bool appliesIn(Cycle cycle) {
    if (!isActive) return false;
    final from = activeFrom;
    if (from == null) return true;
    final dates = dueDatesIn(cycle, dueDayOfMonth);
    // A cycle with no due date still reserves the monthly bill, from the
    // first cycle that ends on or after the day it was added.
    return dates.isEmpty
        ? !cycle.end.isBefore(from)
        : dates.any((d) => !d.isBefore(from));
  }

  /// True when the amount varies.
  bool get isVariable => minAmount != maxAmount;
}
