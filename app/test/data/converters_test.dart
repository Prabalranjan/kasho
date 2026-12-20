import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/database/converters.dart';

void main() {
  group('parseIsoCalendarDate', () {
    test('round-trips CalendarDate.toString', () {
      for (final d in [
        CalendarDate(2026, 12, 5),
        CalendarDate(2027, 1, 4),
        CalendarDate(2028, 2, 29),
        CalendarDate(1, 1, 1),
        CalendarDate(9999, 12, 31),
      ]) {
        expect(parseIsoCalendarDate(d.toString()), d);
      }
    });

    test('rejects malformed and impossible dates', () {
      for (final bad in [
        '',
        '2026-2-05',
        '2026-12-5',
        '26-12-05',
        '2026/12/05',
        '2026-12-05T00:00:00',
        ' 2026-12-05',
        '2026-02-30',
        '2026-13-01',
        '2026-00-10',
      ]) {
        expect(
          () => parseIsoCalendarDate(bad),
          throwsFormatException,
          reason: bad,
        );
      }
    });
  });

  test('MoneyConverter keeps paise exactly', () {
    const c = MoneyConverter();
    for (final paise in [0, 1, -1, 166900, 9007199254740991]) {
      expect(c.fromSql(c.toSql(Money.paise(paise))), Money.paise(paise));
    }
  });

  test('UtcMicrosConverter keeps the instant to the microsecond', () {
    const c = UtcMicrosConverter();
    final local = DateTime(2026, 12, 5, 23, 59, 59, 123, 456);
    final back = c.fromSql(c.toSql(local));
    expect(back.isUtc, isTrue);
    expect(back.isAtSameMomentAs(local), isTrue);
    expect(back.microsecondsSinceEpoch, local.microsecondsSinceEpoch);
  });
}
