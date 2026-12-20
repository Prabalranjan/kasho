/// Time-zone-free calendar dates.
///
/// Budget logic works on whole days (salary day, allowance day, deadlines).
/// Using `DateTime` for those invites midnight and DST bugs, so the domain
/// uses [CalendarDate] instead. Convert from a local `DateTime` only at the
/// edges (UI, capture).
library;

/// An immutable date (year, month, day) with no time and no time zone.
final class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a date. Out-of-range values are normalised like `DateTime`
  /// (e.g. month 13 → January next year).
  factory CalendarDate(int year, int month, int day) {
    final utc = DateTime.utc(year, month, day);
    return CalendarDate._(utc.year, utc.month, utc.day);
  }

  const CalendarDate._(this.year, this.month, this.day);

  /// The local calendar date of [dateTime].
  factory CalendarDate.fromDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return CalendarDate._(local.year, local.month, local.day);
  }

  /// Year, e.g. 2026.
  final int year;

  /// Month 1–12.
  final int month;

  /// Day of month 1–31.
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// This date plus [days] (may be negative).
  CalendarDate addDays(int days) => CalendarDate(year, month, day + days);

  /// The same day-of-month [months] later, clamped to the last day of the
  /// target month (e.g. Jan 31 + 1 month → Feb 28/29).
  CalendarDate addMonths(int months) {
    final target = DateTime.utc(year, month + months);
    final last = daysInMonth(target.year, target.month);
    return CalendarDate(target.year, target.month, day > last ? last : day);
  }

  /// Whole days from this date to [other]; positive if [other] is later.
  int daysUntil(CalendarDate other) => other._utc.difference(_utc).inDays;

  /// Inclusive count of days from this date through [end].
  /// Returns 0 if [end] is before this date.
  int inclusiveDaysThrough(CalendarDate end) {
    final d = daysUntil(end) + 1;
    return d < 0 ? 0 : d;
  }

  /// True if this date is before [other].
  bool isBefore(CalendarDate other) => compareTo(other) < 0;

  /// True if this date is after [other].
  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  /// Number of days in the given month.
  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// ISO-8601 form, e.g. `2026-12-05`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
