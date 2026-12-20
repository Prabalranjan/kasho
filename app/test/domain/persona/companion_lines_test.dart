// CEO 2026-12-18: home says something new each time the app opens, from
// the user's own numbers, and never shames.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/companion_lines.dart';
import 'package:kasho/domain/persona/persona.dart';

const _facts = CompanionFacts(
  allowance: Money.rupees(800),
  spentToday: Money.rupees(200),
  daysToSalary: 12,
  spentYesterday: Money.rupees(650),
  savingThisMonth: Money.rupees(5000),
  goalName: 'Goa trip',
  goalSaved: Money.rupees(8000),
  goalTarget: Money.rupees(20000),
);

void main() {
  test('each opening moves on to a new topic, then comes round again', () {
    final lines = {
      for (var open = 0; open < 5; open++)
        companionLine(_facts, PurseLanguage.english, open: open),
    };
    expect(lines, hasLength(5));
    expect(
      lines,
      containsAll([
        'Nice pace. ₹200 spent, ₹600 still free today.',
        'Yesterday you spent ₹650, well within the plan. Nicely done.',
        'Goa trip: ₹8,000 of ₹20,000 set aside. 40% there.',
        'This month you’re putting ₹5,000 towards your goals. Future you '
            'says thanks.',
        '12 days to salary. Steady days get you there.',
      ]),
    );
    expect(
      companionLine(_facts, PurseLanguage.english, open: 5),
      companionLine(_facts, PurseLanguage.english, open: 0),
    );
  });

  test('today’s line follows the pace, kindly', () {
    String today(int spent) => companionLine(
      CompanionFacts(
        allowance: const Money.rupees(800),
        spentToday: Money.rupees(spent),
        daysToSalary: 1,
      ),
      PurseLanguage.english,
      open: 0,
    );
    expect(today(0), 'A fresh day: ₹800 is yours to spend today.');
    expect(today(500), startsWith('Gently now: ₹300 left'));
    expect(today(760), startsWith('Today’s limit is nearly used'));
    expect(today(900), startsWith('A little over today'));
  });

  test('every language has every line', () {
    for (final language in PurseLanguage.values) {
      for (var open = 0; open < 5; open++) {
        final line = companionLine(_facts, language, open: open);
        expect(line, isNotEmpty);
        if (language != PurseLanguage.english) {
          expect(
            line,
            isNot(companionLine(_facts, PurseLanguage.english, open: open)),
          );
        }
      }
    }
  });

  test('topics with nothing to say are skipped', () {
    const bare = CompanionFacts(
      allowance: Money.rupees(800),
      spentToday: Money.zero,
      daysToSalary: 1,
    );
    for (var open = 0; open < 3; open++) {
      expect(
        companionLine(bare, PurseLanguage.english, open: open),
        'A fresh day: ₹800 is yours to spend today.',
      );
    }
  });
}
