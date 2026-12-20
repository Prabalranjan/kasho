/// Text helpers for the purse's voice and for private amounts
/// (ui-direction v2 §1.3, §5).
library;

import '../../domain/persona/persona.dart';

/// The fixed-width mask shown instead of an amount while amounts are hidden.
/// Always four dots, whatever the amount, so the length never leaks how big
/// the number is. A no-break space keeps it on one line.
const amountMask = '₹\u00A0••••';

final _emoji = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}]',
  unicode: true,
);

final _rupees = RegExp(r'[-−]?₹\s?\d(?:[\d,]*\d)?(?:\.\d+)?');

/// The surprise goal's stand-in (D13, `Goal.publicName`).
const _surprise = '🎁';

/// 🎁 followed by a new sentence ("accomplished 🎁 I won't say") is only
/// decoration; anywhere else it stands for the hidden goal.
final _decorativeSurprise = RegExp('$_surprise(?=\\s+[A-Z])');

/// Words already saying whose it is ("your 🎁", "Unga secret 🎁").
const _owned = {
  'your',
  'the',
  'secret',
  'hidden',
  'aapka',
  'chhupa',
  'unga',
  'vecha',
  'mee',
  'daachina',
};

/// [raw] ready to show as the purse's voice: a surprise goal's 🎁 turned
/// into words in [language] ("your surprise"), other emoji removed (v2 has
/// no emoji anywhere), spaces tidied and, with [maskAmounts], every rupee
/// amount replaced by [amountMask].
String voiceText(
  String raw, {
  bool maskAmounts = false,
  PurseLanguage language = PurseLanguage.english,
}) {
  var s = _surpriseInWords(raw, language).replaceAll(_emoji, '');
  if (maskAmounts) s = maskRupees(s);
  return s
      .replaceAllMapped(RegExp(r'\s+([!?.,])'), (m) => m[1]!)
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();
}

/// [text] with every rupee amount (`₹1,669`, `-₹500`, `₹ 12.50`) replaced by
/// [amountMask].
String maskRupees(String text) => text.replaceAll(_rupees, amountMask);

/// Replaces each 🎁 that stands for a surprise goal with words, so the
/// sentence still reads once emoji are removed ("Saved ₹500 for 🎁." →
/// "Saved ₹500 for your surprise."). The goal's name never appears (D13).
String _surpriseInWords(String text, PurseLanguage language) {
  final yours = switch (language) {
    PurseLanguage.english => 'your surprise',
    PurseLanguage.hinglish => 'aapka surprise',
    PurseLanguage.tamlish => 'unga surprise',
    PurseLanguage.tenglish => 'mee surprise',
  };
  final s = text.replaceAll(_decorativeSurprise, '');
  final out = StringBuffer();
  var from = 0;
  for (var i = s.indexOf(_surprise); i >= 0; i = s.indexOf(_surprise, from)) {
    final before = s.substring(0, i);
    out.write(s.substring(from, i));
    final previous = RegExp(r'(\w+)\s*$').firstMatch(before)?[1];
    var words = _owned.contains(previous?.toLowerCase()) ? 'surprise' : yours;
    if (RegExp(r'(^|[.!?]\s+)$').hasMatch(before)) {
      words = words[0].toUpperCase() + words.substring(1);
    }
    out.write(words);
    from = i + _surprise.length;
  }
  out.write(s.substring(from));
  return out.toString();
}
