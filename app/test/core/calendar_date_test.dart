import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';

void main() {
  test('normalises out-of-range values like DateTime', () {
    expect(CalendarDate(2026, 13, 1), CalendarDate(2027, 1, 1));
    expect(CalendarDate(2027, 2, 29), CalendarDate(2027, 3, 1));
    expect(CalendarDate(2027, 1, 0), CalendarDate(2026, 12, 31));
    final d = CalendarDate(2026, 12, 5);
    expect([d.year, d.month, d.day], [2026, 12, 5]);
  });

  test('fromDateTime takes the local calendar date', () {
    final local = DateTime(2026, 12, 14, 23, 59);
    expect(CalendarDate.fromDateTime(local), CalendarDate(2026, 12, 14));
  });

  test('addDays crosses months and years', () {
    expect(CalendarDate(2026, 12, 31).addDays(1), CalendarDate(2027, 1, 1));
    expect(CalendarDate(2027, 1, 5).addDays(-1), CalendarDate(2027, 1, 4));
    expect(CalendarDate(2028, 2, 28).addDays(1), CalendarDate(2028, 2, 29));
  });

  test('addMonths clamps to the last day', () {
    expect(CalendarDate(2027, 1, 31).addMonths(1), CalendarDate(2027, 2, 28));
    expect(CalendarDate(2028, 1, 31).addMonths(1), CalendarDate(2028, 2, 29));
    expect(CalendarDate(2026, 12, 5).addMonths(1), CalendarDate(2027, 1, 5));
    expect(CalendarDate(2027, 3, 31).addMonths(-1), CalendarDate(2027, 2, 28));
    expect(
      CalendarDate(2027, 1, 15).addMonths(-13),
      CalendarDate(2025, 12, 15),
    );
  });

  test('daysUntil and inclusiveDaysThrough', () {
    final dec5 = CalendarDate(2026, 12, 5);
    expect(dec5.daysUntil(CalendarDate(2027, 1, 4)), 30);
    expect(CalendarDate(2027, 1, 4).daysUntil(dec5), -30);
    expect(dec5.inclusiveDaysThrough(CalendarDate(2027, 1, 4)), 31);
    expect(dec5.inclusiveDaysThrough(dec5), 1);
    expect(dec5.inclusiveDaysThrough(CalendarDate(2026, 12, 4)), 0);
    expect(dec5.inclusiveDaysThrough(CalendarDate(2026, 11, 1)), 0);
    // Spans the Northern-hemisphere DST change without drift (UTC maths).
    expect(CalendarDate(2027, 3, 1).daysUntil(CalendarDate(2027, 4, 1)), 31);
  });

  test('ordering', () {
    final a = CalendarDate(2026, 12, 31);
    final b = CalendarDate(2027, 1, 1);
    expect(a.isBefore(b), isTrue);
    expect(b.isAfter(a), isTrue);
    expect(a.isAfter(a), isFalse);
    expect(a.isBefore(a), isFalse);
    expect(CalendarDate(2026, 11, 30).compareTo(CalendarDate(2026, 12, 1)), -1);
    expect(CalendarDate(2026, 12, 2).compareTo(CalendarDate(2026, 12, 1)), 1);
    expect(a.compareTo(CalendarDate(2026, 12, 31)), 0);
  });

  test('daysInMonth', () {
    expect(CalendarDate.daysInMonth(2027, 2), 28);
    expect(CalendarDate.daysInMonth(2028, 2), 29);
    expect(CalendarDate.daysInMonth(2100, 2), 28);
    expect(CalendarDate.daysInMonth(2026, 12), 31);
    expect(CalendarDate.daysInMonth(2027, 4), 30);
  });

  test('equality, hashCode, toString', () {
    expect(CalendarDate(2026, 12, 5), CalendarDate(2026, 12, 5));
    expect(
      CalendarDate(2026, 12, 5).hashCode,
      CalendarDate(2026, 12, 5).hashCode,
    );
    expect(CalendarDate(2026, 12, 5) == CalendarDate(2026, 12, 6), isFalse);
    // ignore: unrelated_type_equality_checks
    expect(CalendarDate(2026, 12, 5) == '2026-12-05', isFalse);
    expect(CalendarDate(2026, 1, 5).toString(), '2026-01-05');
    expect(CalendarDate(987, 3, 9).toString(), '0987-03-09');
  });
}
