// CEO 2026-12-16 item 5: a past day shows what was spent against its limit
// and what the difference did to the days after it.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';

void main() {
  // Cycle 5 Dec – 4 Jan; 14 Dec leaves 21 days after it.
  final cycle = Cycle(
    start: CalendarDate(2026, 12, 5),
    end: CalendarDate(2027, 1, 4),
  );
  PastDay on(CalendarDate day, int limit, int spent) => PastDay(
    day: day,
    cycle: cycle,
    limit: Money.rupees(limit),
    spent: Money.rupees(spent),
    recorded: true,
  );

  test('money left over is shared by the days after', () {
    final d = on(CalendarDate(2026, 12, 14), 943, 313);
    expect(d.daysAfter, 21);
    expect(d.difference, const Money.rupees(630));
    expect(d.perDayAfter, const Money.rupees(30));
    expect(d.used, closeTo(313 / 943, 1e-9));
    expect(
      d.effectLine,
      '₹630 unspent: about ₹30 more a day for the 21 days after.',
    );
  });

  test('an overspend takes from the days after', () {
    final d = on(CalendarDate(2026, 12, 14), 943, 1363);
    expect(d.used, 1);
    expect(
      d.effectLine,
      '₹420 over: about ₹20 less a day for the 21 days after.',
    );
  });

  test('the last day of the cycle goes to the leftover', () {
    final d = on(CalendarDate(2027, 1, 4), 900, 600);
    expect(d.daysAfter, 0);
    expect(d.effectLine, '₹300 unspent went to this month’s leftover.');
    expect(
      on(CalendarDate(2027, 1, 4), 900, 1000).effectLine,
      '₹100 over came out of this month’s leftover.',
    );
  });

  test('on the limit, and amounts too small to share per day', () {
    expect(
      on(CalendarDate(2026, 12, 14), 943, 943).effectLine,
      'Right on the limit.',
    );
    final small = PastDay(
      day: CalendarDate(2026, 12, 14),
      cycle: cycle,
      limit: const Money.paise(1000),
      spent: Money.zero,
      recorded: true,
    );
    expect(small.effectLine, '₹10 unspent, shared by the 21 days after.');
    expect(
      on(CalendarDate(2027, 1, 3), 900, 800).effectLine,
      '₹100 unspent: about ₹100 more a day for the day after.',
    );
  });

  test('no limit: any spending counts as all of it', () {
    expect(on(CalendarDate(2026, 12, 14), 0, 10).used, 1);
    expect(on(CalendarDate(2026, 12, 14), 0, 0).used, 0);
  });
}
