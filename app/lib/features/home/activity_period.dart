/// The date filter of All activity (CEO 2026-12-18): any time, today,
/// yesterday, the last 7 days, this month, last month, or a chosen range.
library;

import '../../core/calendar_date.dart';

/// A span of days to show, both ends included; open ends are unbounded.
final class ActivityPeriod {
  const ActivityPeriod._(this.kind, this.from, this.to);

  /// Every entry.
  static const any = ActivityPeriod._(PeriodKind.any, null, null);

  /// [today] only.
  factory ActivityPeriod.today(CalendarDate today) =>
      ActivityPeriod._(PeriodKind.today, today, today);

  /// The day before [today].
  factory ActivityPeriod.yesterday(CalendarDate today) {
    final y = today.addDays(-1);
    return ActivityPeriod._(PeriodKind.yesterday, y, y);
  }

  /// [today] and the six days before it.
  factory ActivityPeriod.lastWeek(CalendarDate today) =>
      ActivityPeriod._(PeriodKind.lastWeek, today.addDays(-6), today);

  /// The calendar month of [today], up to today.
  factory ActivityPeriod.thisMonth(CalendarDate today) => ActivityPeriod._(
    PeriodKind.thisMonth,
    CalendarDate(today.year, today.month, 1),
    today,
  );

  /// The calendar month before [today]'s.
  factory ActivityPeriod.lastMonth(CalendarDate today) {
    final first = CalendarDate(today.year, today.month, 1).addMonths(-1);
    return ActivityPeriod._(
      PeriodKind.lastMonth,
      first,
      CalendarDate(
        first.year,
        first.month,
        CalendarDate.daysInMonth(first.year, first.month),
      ),
    );
  }

  /// From [from] to [to], swapped if given the wrong way round.
  factory ActivityPeriod.range(CalendarDate from, CalendarDate to) =>
      to.isBefore(from)
      ? ActivityPeriod._(PeriodKind.range, to, from)
      : ActivityPeriod._(PeriodKind.range, from, to);

  /// Which choice this is.
  final PeriodKind kind;

  /// First day shown; null: from the beginning.
  final CalendarDate? from;

  /// Last day shown; null: up to today.
  final CalendarDate? to;

  /// Whether [day] is inside.
  bool contains(CalendarDate day) =>
      (from == null || !day.isBefore(from!)) &&
      (to == null || !day.isAfter(to!));

  /// The period [kind] means on [today]; [PeriodKind.range] needs
  /// [from] and [to].
  static ActivityPeriod forKind(
    PeriodKind kind,
    CalendarDate today, {
    CalendarDate? from,
    CalendarDate? to,
  }) => switch (kind) {
    PeriodKind.any => any,
    PeriodKind.today => ActivityPeriod.today(today),
    PeriodKind.yesterday => ActivityPeriod.yesterday(today),
    PeriodKind.lastWeek => ActivityPeriod.lastWeek(today),
    PeriodKind.thisMonth => ActivityPeriod.thisMonth(today),
    PeriodKind.lastMonth => ActivityPeriod.lastMonth(today),
    PeriodKind.range => ActivityPeriod.range(from ?? today, to ?? today),
  };
}

/// The date filter's choices, in menu order.
enum PeriodKind {
  /// Every entry.
  any('Any date'),

  /// Today.
  today('Today'),

  /// Yesterday.
  yesterday('Yesterday'),

  /// Today and the six days before.
  lastWeek('Last 7 days'),

  /// This calendar month.
  thisMonth('This month'),

  /// Last calendar month.
  lastMonth('Last month'),

  /// Picked on a calendar.
  range('Pick dates…');

  const PeriodKind(this.label);

  /// Shown in the menu.
  final String label;
}
