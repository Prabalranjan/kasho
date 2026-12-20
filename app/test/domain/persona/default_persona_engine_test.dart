import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/default_persona_engine.dart';
import 'package:kasho/domain/persona/message_bank.dart';
import 'package:kasho/domain/persona/persona.dart';

import 'tone_rules.dart';

const engine = DefaultPersonaEngine();
const secretName = 'Birthday gift for Priya';

/// One sample per event branch, so every bank kind is reachable.
final Map<String, PersonaEvent> sampleEvents = {
  'salary': const IncomeArrived(Money.rupees(150000), isSalary: true),
  'extraIncome': const IncomeArrived(Money.rupees(5000), isSalary: false),
  'spendOk': const SpendRecorded(
    amount: Money.rupees(450),
    leftToday: Money.rupees(870),
    merchant: 'Swiggy',
  ),
  'spendOkNoMerchant': const SpendRecorded(
    amount: Money.rupees(450),
    leftToday: Money.rupees(870),
  ),
  'spendAllUsed': const SpendRecorded(
    amount: Money.rupees(300),
    leftToday: Money.zero,
    categoryName: 'Food',
  ),
  'spendOver': const SpendRecorded(
    amount: Money.rupees(3000),
    leftToday: Money.rupees(-1073),
    merchant: 'Swiggy',
  ),
  'morning': const MorningBriefing(Money.rupees(1669)),
  'morningZero': const MorningBriefing(Money.zero),
  'nightZero': const NightRecap(
    spent: Money.zero,
    allowance: Money.rupees(943),
  ),
  'nightUnder': const NightRecap(
    spent: Money.rupees(300),
    allowance: Money.rupees(943),
  ),
  'nightNear': const NightRecap(
    spent: Money.rupees(900),
    allowance: Money.rupees(943),
  ),
  'nightOver': const NightRecap(
    spent: Money.rupees(3000),
    allowance: Money.rupees(1927),
  ),
  'goalReached': const GoalReached(goalName: 'Goa trip', isSurprise: false),
  'goalReachedSurprise': const GoalReached(
    goalName: secretName,
    isSurprise: true,
  ),
  'goalProgress': const GoalProgress(
    goalName: 'Goa trip',
    isSurprise: false,
    percent: 50,
    remaining: Money.rupees(8000),
  ),
  'goalProgressSurprise': const GoalProgress(
    goalName: secretName,
    isSurprise: true,
    percent: 25,
    remaining: Money.rupees(37500),
  ),
  'zeroSpend': const ZeroSpendDay(),
  'streak': const StreakMilestone(7),
  'leftover': const LeftoverAvailable(Money.rupees(2500)),
  'inactive': const Inactive(4),
  'lowCash': const LowCash(Money.rupees(150)),
};

PurseMessage say(
  PersonaEvent e, {
  Personality p = Personality.sassy,
  PurseLanguage l = PurseLanguage.english,
  MessageSurface surface = MessageSurface.home,
  int seed = 0,
}) => engine.messageFor(
  e,
  settings: PersonaSettings(personality: p, language: l),
  surface: surface,
  seed: seed,
);

void main() {
  group('moodFor thresholds (BLUEPRINT §5)', () {
    Mood mood(int allowance, int spent, {int away = 0, Money? cash}) =>
        engine.moodFor(
          allowance: Money.rupees(allowance),
          spentToday: Money.rupees(spent),
          daysSinceLastOpen: away,
          cashBalance: cash,
        );

    test('happy below 80%', () {
      expect(mood(1000, 0), Mood.happy);
      expect(mood(1000, 799), Mood.happy);
      expect(
        engine.moodFor(
          allowance: const Money.rupees(1000),
          spentToday: const Money.paise(79999),
        ),
        Mood.happy,
      );
    });

    test('nervous at exactly 80% up to 100%', () {
      expect(mood(1000, 800), Mood.nervous);
      expect(mood(1000, 999), Mood.nervous);
      expect(mood(1000, 1000), Mood.nervous);
    });

    test('dizzy when over', () {
      expect(
        engine.moodFor(
          allowance: const Money.rupees(1000),
          spentToday: const Money.paise(100001),
        ),
        Mood.dizzy,
      );
      expect(mood(1927, 3000), Mood.dizzy); // A-13
    });

    test('zero allowance: zero spend is happy, any spend is dizzy', () {
      expect(mood(0, 0), Mood.happy);
      expect(
        engine.moodFor(allowance: Money.zero, spentToday: const Money.paise(1)),
        Mood.dizzy,
      );
    });

    test('missingYou from 3 days, over every other mood', () {
      expect(mood(1000, 0, away: 2), Mood.happy);
      expect(mood(1000, 0, away: 3), Mood.missingYou);
      expect(mood(1000, 5000, away: 3), Mood.missingYou);
      expect(mood(1000, 0, away: 10, cash: Money.zero), Mood.missingYou);
    });

    test('lowCash below ₹200 unless dizzy', () {
      expect(mood(1000, 0, cash: const Money.rupees(200)), Mood.happy);
      expect(mood(1000, 0, cash: const Money.paise(19999)), Mood.lowCash);
      expect(mood(1000, 900, cash: const Money.rupees(50)), Mood.lowCash);
      expect(mood(1000, 1500, cash: const Money.rupees(50)), Mood.dizzy);
      expect(mood(1000, 0), Mood.happy, reason: 'no cash account');
    });

    test('thresholds are named constants', () {
      expect(DefaultPersonaEngine.nervousAtPercent, 80);
      expect(DefaultPersonaEngine.missingYouAfterDays, 3);
      expect(DefaultPersonaEngine.lowCashBelow, const Money.rupees(200));
    });
  });

  group('every event × personality × language × surface', () {
    for (final entry in sampleEvents.entries) {
      test(entry.key, () {
        for (final p in Personality.values) {
          for (final l in PurseLanguage.values) {
            for (final s in MessageSurface.values) {
              for (var seed = 0; seed < 4; seed++) {
                final m = say(entry.value, p: p, l: l, surface: s, seed: seed);
                expect(m.text.trim(), isNotEmpty);
                expect(m.text, isNot(contains('{')), reason: m.text);
                expect(m.text, isNot(contains('}')), reason: m.text);
                expect(bannedWordsIn(m.text), isEmpty, reason: m.text);
                expect(countEmojis(m.text), lessThanOrEqualTo(2));
              }
            }
          }
        }
      });
    }
  });

  group('determinism', () {
    test('same seed, same message', () {
      for (final e in sampleEvents.values) {
        for (var seed = 0; seed < 5; seed++) {
          expect(say(e, seed: seed).text, say(e, seed: seed).text);
        }
      }
    });

    test('different seeds reach different variants', () {
      final texts = {
        for (var seed = 0; seed < 3; seed++)
          say(sampleEvents['morning']!, seed: seed).text,
      };
      expect(texts.length, 3);
    });

    test('negative and huge seeds are valid', () {
      expect(say(sampleEvents['morning']!, seed: -7).text, isNotEmpty);
      expect(say(sampleEvents['morning']!, seed: 1 << 40).text, isNotEmpty);
    });
  });

  group('voice', () {
    test('matches the reference sassy lines', () {
      expect(
        say(sampleEvents['salary']!).text,
        "PAYDAY! I'm so full I can barely zip! 💰",
      );
      expect(
        say(sampleEvents['spendOver']!).text,
        "Ouch! Swiggy hurt a little 🥲 Let's go easy tomorrow?",
      );
      expect(
        say(sampleEvents['spendOk']!, seed: 1).text,
        "Easy day! I'm feeling full and comfy 😌 ₹870 left for today.",
      );
      expect(
        say(sampleEvents['spendOk']!, l: PurseLanguage.hinglish).text,
        'Aaj toh mast day hai! ₹870 aur bache hain 😌',
      );
    });

    test('amounts use Indian grouping in whole rupees', () {
      final m = say(sampleEvents['salary']!, seed: 1);
      expect(m.text, contains('₹1,50,000'));
      final g = say(
        sampleEvents['goalProgress']!,
        p: Personality.calm,
        surface: MessageSurface.goalDetail,
      );
      expect(g.text, 'Goa trip: 50% funded, ₹8,000 remaining.');
    });

    test('overspend states the absolute amount over, never a minus', () {
      final m = say(sampleEvents['spendOver']!, p: Personality.calm);
      expect(m.text, contains('₹1,073'));
      expect(m.text, isNot(contains('-₹')));
      final n = say(sampleEvents['nightOver']!, p: Personality.sweet);
      expect(n.text, contains('₹1,073'));
    });

    group('shortfalls round up, never show ₹0 (ADR-0004/0005)', () {
      const allLangs = PurseLanguage.values;
      const allPersonalities = Personality.values;

      void expectEverywhere(
        PersonaEvent e,
        void Function(PurseMessage m) check,
      ) {
        for (final p in allPersonalities) {
          for (final l in allLangs) {
            for (var seed = 0; seed < 3; seed++) {
              check(say(e, p: p, l: l, seed: seed));
            }
          }
        }
      }

      test('spend 58 paise over shows ₹1 over', () {
        const e = SpendRecorded(
          amount: Money.rupees(300),
          leftToday: Money.paise(-58),
          merchant: 'Swiggy',
        );
        final texts = <String>[];
        expectEverywhere(e, (m) {
          expect(m.mood, Mood.dizzy);
          expect(m.text, isNot(contains('₹0')));
          texts.add(m.text);
        });
        // Not every template names the amount; those that do say ₹1.
        expect(texts.where((t) => t.contains('₹1 ')), isNotEmpty);
        expect(texts.where((t) => t.contains('{over}')), isEmpty);
      });

      test('night recap under a rupee over shows ₹1', () {
        const e = NightRecap(
          spent: Money.rupees(1670),
          allowance: Money.paise(166933),
        );
        expectEverywhere(e, (m) {
          expect(m.mood, Mood.dizzy);
          expect(m.text, contains('₹1'));
          expect(m.text, isNot(contains('₹0')));
        });
        expect(
          say(e, p: Personality.calm).text,
          'Today: ₹1,670 spent, ₹1 over. The coming days adjust a little.',
        );
      });

      test('goal 40 paise short shows ₹1 to go', () {
        final texts = <String>[];
        for (final surface in MessageSurface.values) {
          for (final isSurprise in [false, true]) {
            final e = GoalProgress(
              goalName: 'Goa trip',
              isSurprise: isSurprise,
              percent: 99,
              remaining: const Money.paise(40),
            );
            for (final p in allPersonalities) {
              for (final l in allLangs) {
                for (var seed = 0; seed < 3; seed++) {
                  final m = engine.messageFor(
                    e,
                    settings: PersonaSettings(personality: p, language: l),
                    surface: surface,
                    seed: seed,
                  );
                  expect(m.text, isNot(contains('₹0')));
                  texts.add(m.text);
                }
              }
            }
          }
        }
        // Not every template names the amount; those that do say ₹1.
        expect(texts.where((t) => t.contains('₹1 ')), isNotEmpty);
      });

      test('money the user has still truncates', () {
        const e = SpendRecorded(
          amount: Money.paise(45099),
          leftToday: Money.paise(87099),
          merchant: 'Swiggy',
        );
        final t = say(e, p: Personality.calm).text;
        expect(t, contains('₹450'));
        expect(t, contains('₹870'));
      });

      test('under a rupee left reads as all used, not ₹0 left', () {
        const e = SpendRecorded(
          amount: Money.rupees(300),
          leftToday: Money.paise(99),
          merchant: 'Swiggy',
        );
        expectEverywhere(e, (m) {
          expect(m.mood, Mood.nervous);
          expect(m.text, isNot(contains('₹0')));
        });
        expect(
          say(
            const SpendRecorded(
              amount: Money.rupees(300),
              leftToday: Money.rupees(1),
              merchant: 'Swiggy',
            ),
          ).mood,
          Mood.happy,
        );
      });
    });

    test('merchant falls back to category, then a neutral word', () {
      const withCategory = SpendRecorded(
        amount: Money.rupees(300),
        leftToday: Money.zero,
        categoryName: 'Food',
      );
      expect(
        say(withCategory, p: Personality.calm).text,
        "₹300 on Food. Today's allowance is now fully used.",
      );
      expect(
        say(sampleEvents['spendOkNoMerchant']!, p: Personality.calm).text,
        'Recorded ₹450 on this one. ₹870 remains for today.',
      );
      expect(
        say(
          sampleEvents['spendOkNoMerchant']!,
          p: Personality.calm,
          l: PurseLanguage.hinglish,
        ).text,
        'Is cheez pe ₹450 record kiya. Aaj ₹870 baaki hai.',
      );
      const blankMerchant = SpendRecorded(
        amount: Money.rupees(300),
        leftToday: Money.rupees(-5),
        merchant: '  ',
      );
      expect(say(blankMerchant).text, contains('this one'));
    });

    test('user text with braces is not re-expanded', () {
      const e = GoalReached(goalName: '{amount} fund', isSurprise: false);
      expect(say(e).text, '{amount} fund: DONE! Look at us go 🎉');
    });
  });

  group('message moods', () {
    Mood moodOf(String key) => say(sampleEvents[key]!).mood;
    test('map events to moods', () {
      expect(moodOf('salary'), Mood.excited);
      expect(moodOf('extraIncome'), Mood.happy);
      expect(moodOf('spendOk'), Mood.happy);
      expect(moodOf('spendAllUsed'), Mood.nervous);
      expect(moodOf('spendOver'), Mood.dizzy);
      expect(moodOf('morning'), Mood.happy);
      expect(moodOf('nightZero'), Mood.proud);
      expect(moodOf('nightUnder'), Mood.happy);
      expect(moodOf('nightNear'), Mood.nervous);
      expect(moodOf('nightOver'), Mood.dizzy);
      expect(moodOf('goalReached'), Mood.celebrating);
      expect(moodOf('goalReachedSurprise'), Mood.celebrating);
      expect(moodOf('zeroSpend'), Mood.proud);
      expect(moodOf('streak'), Mood.proud);
      expect(moodOf('inactive'), Mood.missingYou);
      expect(moodOf('lowCash'), Mood.lowCash);
    });

    test('night recap picks the right bank entry', () {
      const allowance = Money.rupees(943);
      String night(int spent) => say(
        NightRecap(spent: Money.rupees(spent), allowance: allowance),
        p: Personality.calm,
      ).text;
      expect(
        MessageBank.variants(
          MessageKind.nightZero,
          Personality.calm,
          PurseLanguage.english,
        ),
        contains(night(0)),
      );
      expect(night(300), 'Today: ₹300 spent, ₹643 under the allowance.');
      expect(
        night(900),
        'Today: ₹900 spent, ₹43 under the allowance. Close, and fine.',
      );
      expect(
        night(955),
        'Today: ₹955 spent, ₹12 over. '
        'The coming days adjust a little.',
      );
    });
  });

  group('surprise mode (D13, A-26)', () {
    const publicSurfaces = [
      MessageSurface.home,
      MessageSurface.notification,
      MessageSurface.review,
    ];
    const surpriseEvents = [
      GoalReached(goalName: secretName, isSurprise: true),
      GoalProgress(
        goalName: secretName,
        isSurprise: true,
        percent: 25,
        remaining: Money.rupees(37500),
      ),
    ];

    test('public surfaces show 🎁 and never the real name', () {
      for (final e in surpriseEvents) {
        for (final s in publicSurfaces) {
          for (final p in Personality.values) {
            for (final l in PurseLanguage.values) {
              for (var seed = 0; seed < 6; seed++) {
                final t = say(e, p: p, l: l, surface: s, seed: seed).text;
                expect(t, contains('🎁'));
                expect(t.toLowerCase(), isNot(contains('priya')));
                expect(t.toLowerCase(), isNot(contains('birthday')));
                expect(t.toLowerCase(), isNot(contains('gift')));
              }
            }
          }
        }
      }
    });

    test('a one-word name that is a common word is scrubbed too', () {
      for (final name in ['Secret', 'goal', 'Your']) {
        for (final s in publicSurfaces) {
          for (final p in Personality.values) {
            for (final l in PurseLanguage.values) {
              for (var seed = 0; seed < 3; seed++) {
                final t = say(
                  GoalReached(goalName: name, isSurprise: true),
                  p: p,
                  l: l,
                  surface: s,
                  seed: seed,
                ).text;
                expect(
                  RegExp(
                    '(?<!\\w)$name(?!\\w)',
                    caseSensitive: false,
                  ).hasMatch(t),
                  isFalse,
                  reason: t,
                );
                expect(t, contains('🎁'));
              }
            }
          }
        }
      }
    });

    test('goal detail shows the real name', () {
      for (final e in surpriseEvents) {
        for (final p in Personality.values) {
          for (final l in PurseLanguage.values) {
            final t = say(
              e,
              p: p,
              l: l,
              surface: MessageSurface.goalDetail,
            ).text;
            expect(t, contains(secretName));
          }
        }
      }
    });

    test('non-surprise goals show their name everywhere', () {
      for (final s in MessageSurface.values) {
        expect(
          say(sampleEvents['goalReached']!, surface: s).text,
          contains('Goa trip'),
        );
        expect(
          say(sampleEvents['goalProgress']!, surface: s).text,
          contains('Goa trip'),
        );
      }
    });

    test('surprise progress keeps numbers (they do not reveal the name)', () {
      final t = say(
        surpriseEvents[1],
        p: Personality.calm,
        surface: MessageSurface.notification,
      ).text;
      expect(t, '🎁 goal: 25% funded, ₹37,500 remaining.');
    });
  });
}
