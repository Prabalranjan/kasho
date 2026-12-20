import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/domain/persona/message_bank.dart';
import 'package:kasho/domain/persona/persona.dart';

import 'tone_rules.dart';

final RegExp _token = RegExp(r'\{(\w+)\}');

void main() {
  test('every kind has a placeholder whitelist', () {
    expect(MessageBank.placeholders.keys.toSet(), MessageKind.values.toSet());
  });

  test('unknown-merchant fallback exists for every language', () {
    for (final lang in PurseLanguage.values) {
      expect(MessageBank.unknownMerchant[lang], isNotEmpty);
    }
  });

  for (final kind in MessageKind.values) {
    for (final p in Personality.values) {
      for (final lang in PurseLanguage.values) {
        final cell = '${kind.name}/${p.name}/${lang.name}';
        test('$cell: ≥3 distinct, tone-safe variants', () {
          final list = MessageBank.variants(kind, p, lang);
          expect(list.length, greaterThanOrEqualTo(3));
          expect(list.toSet().length, list.length, reason: 'duplicates');
          for (final t in list) {
            expect(t.trim(), isNotEmpty);
            expect(bannedWordsIn(t), isEmpty, reason: t);
            expect(countEmojis(t), lessThanOrEqualTo(2), reason: t);
            expect(hasZwj(t), isFalse, reason: t);
            expect(t, isNot(contains('₹')), reason: 'amounts are injected');
            final used = _token.allMatches(t).map((m) => m[1]!).toSet();
            expect(
              used.difference(MessageBank.placeholders[kind]!),
              isEmpty,
              reason: t,
            );
            // Only well-formed tokens; no stray braces.
            final stripped = t.replaceAll(_token, '');
            expect(stripped, isNot(contains('{')), reason: t);
            expect(stripped, isNot(contains('}')), reason: t);
          }
        });
      }
    }
  }

  group('surprise kinds (D13)', () {
    const surpriseKinds = [
      MessageKind.goalReachedSurprise,
      MessageKind.goalProgressSurprise,
    ];
    for (final kind in surpriseKinds) {
      test('${kind.name} always shows 🎁 and never a name or hint', () {
        for (final p in Personality.values) {
          for (final lang in PurseLanguage.values) {
            for (final t in MessageBank.variants(kind, p, lang)) {
              expect(t, contains('🎁'));
              expect(t, isNot(contains('{goal}')));
              expect(t.toLowerCase(), isNot(contains('gift')));
              expect(t.toLowerCase(), isNot(contains('birthday')));
            }
          }
        }
      });
    }
  });

  test('regional languages cover every kind with their own lines', () {
    // Tamlish and Tenglish are real translations, not English copies.
    for (final kind in MessageKind.values) {
      for (final p in Personality.values) {
        final en = MessageBank.variants(kind, p, PurseLanguage.english);
        for (final lang in [PurseLanguage.tamlish, PurseLanguage.tenglish]) {
          final list = MessageBank.variants(kind, p, lang);
          expect(list.length, en.length, reason: '${kind.name}/${p.name}');
          for (final t in list) {
            expect(en, isNot(contains(t)), reason: t);
          }
        }
      }
    }
  });

  test('regional unknown-merchant fallback reads well in its slot', () {
    expect(MessageBank.unknownMerchant[PurseLanguage.tamlish], 'indha item');
    expect(MessageBank.unknownMerchant[PurseLanguage.tenglish], 'ee item');
  });

  test('pick is deterministic and wraps any seed', () {
    const k = MessageKind.morning;
    const p = Personality.sassy;
    const l = PurseLanguage.english;
    final list = MessageBank.variants(k, p, l);
    for (var seed = -10; seed < 10; seed++) {
      expect(MessageBank.pick(k, p, l, seed), MessageBank.pick(k, p, l, seed));
      expect(list, contains(MessageBank.pick(k, p, l, seed)));
    }
    expect(
      MessageBank.pick(k, p, l, list.length),
      MessageBank.pick(k, p, l, 0),
    );
  });

  test('tone checker itself catches banned words', () {
    expect(bannedWordsIn('That was a stupid buy'), ['stupid']);
    expect(bannedWordsIn('You FAILED today'), ['FAIL']);
    expect(bannedWordsIn('Badhiya! Baad mein milte hain'), isEmpty);
    expect(bannedWordsIn('Loosu maadhiri selavu'), ['Loosu']);
    expect(bannedWordsIn('Pichi kharchu'), ['Pichi']);
    expect(bannedWordsIn('Semma! Naalaikku paapom'), isEmpty);
    expect(bannedWordsIn('Keka! Repu kaluddam'), isEmpty);
    expect(countEmojis('PAYDAY! 💰 ₹1,669 😌'), 2);
  });
}
