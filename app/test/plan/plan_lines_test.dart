// ADR-0013 §2: advice words.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/persona.dart';
import 'package:kasho/domain/plan/plan_lines.dart';
import 'package:kasho/domain/plan/plan_projection.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

void main() {
  String en(PlanOutcome o, [PlanScope s = PlanScope.untilSalary]) =>
      planAdvice(o, scope: s, language: PurseLanguage.english);
  String hi(PlanOutcome o, [PlanScope s = PlanScope.untilSalary]) =>
      planAdvice(o, scope: s, language: PurseLanguage.hinglish);

  test('every outcome has a line in English and Hinglish', () {
    const outcomes = <PlanOutcome>[
      OnTrack(),
      SaveMore(Money.rupees(1200)),
      LeavesLess(
        perDayAfter: Money.rupees(900),
        usualPerDay: Money.rupees(1700),
      ),
      SavingShort(Money.rupees(3000)),
      GoalShort(
        goalId: 'trip',
        publicName: 'NYE Trip',
        isSurprise: false,
        amount: Money.rupees(500),
      ),
    ];
    for (final o in outcomes) {
      expect(en(o), isNotEmpty);
      expect(hi(o), isNotEmpty);
      expect(en(o), isNot(hi(o)));
    }
    expect(en(const SaveMore(Money.rupees(1200))), contains('₹1,200'));
    expect(
      en(const SaveMore(Money.rupees(5)), PlanScope.today),
      contains('days ahead'),
    );
    expect(
      hi(const SaveMore(Money.rupees(5)), PlanScope.today),
      contains('Aaj'),
    );
  });

  test('a surprise goal is never named (D13)', () {
    const o = GoalShort(
      goalId: 'gift',
      publicName: '🎁',
      isSurprise: true,
      amount: Money.rupees(500),
    );
    expect(en(o), contains('your surprise'));
    expect(hi(o), contains('aapka surprise'));
    expect(en(o), isNot(contains('🎁')));
  });

  test('Tamlish and Tenglish fall back to English for now', () {
    for (final l in [PurseLanguage.tamlish, PurseLanguage.tenglish]) {
      expect(
        planAdvice(const OnTrack(), scope: PlanScope.today, language: l),
        en(const OnTrack()),
      );
    }
  });
}
