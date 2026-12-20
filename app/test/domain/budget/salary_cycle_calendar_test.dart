import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';

CalendarDate d(int y, int m, int day) => CalendarDate(y, m, day);

void main() {
  group('salary day 5 (Persona A)', () {
    const cal = SalaryCycleCalendar(salaryDay: 5);

    test('salary day starts a cycle that ends the day before the next', () {
      final c = cal.cycleContaining(d(2026, 12, 5));
      expect(c, Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4)));
      expect(c.lengthInDays, 31);
    });

    test('days before the salary day belong to the previous cycle', () {
      expect(
        cal.cycleContaining(d(2027, 1, 4)),
        Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4)),
      );
      expect(cal.cycleContaining(d(2027, 1, 1)).start, d(2026, 12, 5));
    });

    test('nextCycle rolls over the year', () {
      final dec = cal.cycleContaining(d(2026, 12, 14));
      final jan = cal.nextCycle(dec);
      expect(jan, Cycle(start: d(2027, 1, 5), end: d(2027, 2, 4)));
      expect(jan.lengthInDays, 31);
      expect(cal.nextCycle(jan).start, d(2027, 2, 5));
    });

    test('cyclesUntil: gift by 2027-05-20 from Jan 5 → 5 (A-22)', () {
      expect(cal.cyclesUntil(d(2027, 1, 5), d(2027, 5, 20)), 5);
    });

    test('cyclesUntil: deadline before May 5 → 4 (A-24)', () {
      expect(cal.cyclesUntil(d(2027, 1, 5), d(2027, 5, 3)), 4);
    });

    test('cyclesUntil: deadline inside the current cycle → 1', () {
      expect(cal.cyclesUntil(d(2026, 12, 14), d(2026, 12, 30)), 1);
      expect(cal.cyclesUntil(d(2026, 12, 5), d(2027, 1, 4)), 1);
      expect(cal.cyclesUntil(d(2026, 12, 14), d(2026, 12, 14)), 1);
    });

    test('cyclesUntil: deadline on the next salary day → 2', () {
      expect(cal.cyclesUntil(d(2026, 12, 14), d(2027, 1, 5)), 2);
    });

    test('cyclesUntil: from before the salary day counts that cycle', () {
      expect(cal.cyclesUntil(d(2027, 1, 2), d(2027, 1, 5)), 2);
    });

    test('cyclesUntil: deadline already passed → 0', () {
      expect(cal.cyclesUntil(d(2027, 1, 5), d(2026, 12, 30)), 0);
    });
  });

  group('short months', () {
    const cal = SalaryCycleCalendar(salaryDay: 31);

    test('a 30-day month starts its cycle on the 30th', () {
      expect(
        cal.cycleContaining(d(2027, 4, 30)),
        Cycle(start: d(2027, 4, 30), end: d(2027, 5, 30)),
      );
      expect(
        cal.cycleContaining(d(2027, 4, 29)),
        Cycle(start: d(2027, 3, 31), end: d(2027, 4, 29)),
      );
    });

    test('February starts on its last day (non-leap and leap)', () {
      expect(
        cal.cycleContaining(d(2027, 2, 10)),
        Cycle(start: d(2027, 1, 31), end: d(2027, 2, 27)),
      );
      expect(cal.cycleContaining(d(2027, 2, 28)).end, d(2027, 3, 30));
      expect(cal.cycleContaining(d(2028, 2, 29)).start, d(2028, 2, 29));
      expect(cal.cycleContaining(d(2028, 2, 28)).start, d(2028, 1, 31));
    });

    test('nextCycle walks a whole year without gaps or overlaps', () {
      var c = cal.cycleContaining(d(2027, 1, 31));
      for (var i = 0; i < 24; i++) {
        final next = cal.nextCycle(c);
        expect(next.start, c.end.addDays(1));
        expect(next.lengthInDays, greaterThanOrEqualTo(28));
        c = next;
      }
    });

    test('cyclesUntil across short months', () {
      expect(cal.cyclesUntil(d(2027, 1, 31), d(2027, 3, 31)), 3);
      expect(cal.cyclesUntil(d(2027, 1, 31), d(2027, 3, 30)), 2);
    });

    test('salary day 30 in February clamps to the 28th', () {
      const cal30 = SalaryCycleCalendar(salaryDay: 30);
      expect(cal30.cycleContaining(d(2027, 2, 28)).start, d(2027, 2, 28));
      expect(cal30.cycleContaining(d(2027, 2, 27)).end, d(2027, 2, 27));
    });
  });

  test('salary day 1 gives calendar months', () {
    const cal = SalaryCycleCalendar(salaryDay: 1);
    expect(
      cal.cycleContaining(d(2027, 2, 14)),
      Cycle(start: d(2027, 2, 1), end: d(2027, 2, 28)),
    );
    expect(
      cal.cycleContaining(d(2026, 12, 31)),
      Cycle(start: d(2026, 12, 1), end: d(2026, 12, 31)),
    );
    expect(cal.cyclesUntil(d(2026, 12, 31), d(2027, 1, 1)), 2);
  });

  test('salaryDay is exposed', () {
    expect(const SalaryCycleCalendar(salaryDay: 5).salaryDay, 5);
  });
}
