import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/features/home/activity_period.dart';

void main() {
  final today = CalendarDate(2026, 12, 18);

  test('each choice covers the right days', () {
    final week = ActivityPeriod.lastWeek(today);
    expect(week.contains(CalendarDate(2026, 12, 12)), isTrue);
    expect(week.contains(CalendarDate(2026, 12, 11)), isFalse);
    final last = ActivityPeriod.lastMonth(today);
    expect(last.from, CalendarDate(2026, 11, 1));
    expect(last.to, CalendarDate(2026, 11, 30));
    final jan = ActivityPeriod.lastMonth(CalendarDate(2027, 1, 5));
    expect(jan.from, CalendarDate(2026, 12, 1));
    expect(ActivityPeriod.thisMonth(today).from, CalendarDate(2026, 12, 1));
    expect(ActivityPeriod.any.contains(CalendarDate(2001, 1, 1)), isTrue);
  });

  test('a range picked backwards is put the right way round', () {
    final r = ActivityPeriod.range(today, CalendarDate(2026, 12, 1));
    expect(r.from, CalendarDate(2026, 12, 1));
    expect(r.to, today);
    for (final k in PeriodKind.values) {
      expect(ActivityPeriod.forKind(k, today).kind, k);
    }
  });
}
