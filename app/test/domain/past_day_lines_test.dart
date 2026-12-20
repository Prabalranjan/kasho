// CEO 2026-12-16: the purse looks back at a picked past day instead of
// repeating this morning's briefing.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/past_day_lines.dart';
import 'package:kasho/domain/persona/persona.dart';

void main() {
  String line(int spent, int limit, {int seed = 0, PurseLanguage? lang}) =>
      pastDayLine(
        spent: Money.rupees(spent),
        limit: Money.rupees(limit),
        language: lang ?? PurseLanguage.english,
        seed: seed,
      );

  test('under, near, over and zero read differently', () {
    expect(line(300, 1000), 'That day: ₹300 out, ₹700 kept for later 😌');
    expect(line(950, 1000), contains('only ₹50 spare'));
    expect(line(1200, 1000), contains('₹200 over that day'));
    expect(line(0, 1000), contains('Not a rupee out that day'));
  });

  test('the seed picks a variant; every language has every case', () {
    expect(line(300, 1000, seed: 1), contains('Under the limit by ₹700'));
    for (final lang in PurseLanguage.values) {
      for (final (s, l) in [(0, 10), (3, 10), (95, 100), (12, 10)]) {
        for (final seed in [0, 1]) {
          final text = line(s, l, seed: seed, lang: lang);
          expect(text, isNot(contains('{')), reason: '$lang $s/$l');
          expect(text.toLowerCase(), isNot(contains('today')));
        }
      }
    }
  });
}
