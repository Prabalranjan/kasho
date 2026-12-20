/// Shared tone checks for purse messages (BLUEPRINT §5: never shame, never
/// fear). Used by the message bank and engine tests.
library;

/// Words (and their stems) the purse must never say, in English,
/// Hinglish, Tamlish and Tenglish. Matched case-insensitively at the start of a word, so `fail`
/// also catches `failed`/`failure` and `guilt` catches `guilty`.
const List<String> bannedWords = [
  // English: shaming
  'stupid', 'terrible', 'waste', 'broke', 'fail', 'shame', 'idiot', 'dumb',
  'loser', 'pathetic', 'irresponsible', 'careless', 'reckless', 'guilt',
  'lazy', 'useless', 'disappoint', 'embarrass', 'foolish', 'silly',
  // English: fear
  'disaster', 'ruin', 'danger', 'warning', 'panic', 'scary', 'bankrupt',
  'debt trap', 'doom',
  // Hinglish
  'bewakoof', 'bekaar', 'nalayak', 'kanjoos', 'sharam', 'pagal', 'dhakkan',
  'barbaad', 'gadha',
  // Tamlish: shaming (fool, crazy, disgraceful, useless, miser, beggar)
  'muttaal', 'loosu', 'kevalam', 'asingam', 'thendam', 'vetti', 'kanjan',
  'pichai', 'mokka',
  // Tamlish: fear (fear, danger, ruin)
  'bayam', 'payam', 'aabathu', 'naasam',
  // Tenglish: shaming (crazy, stupid, scoundrel, shame, insult, useless,
  // miser, donkey)
  'pichi', 'pichodu', 'erri', 'vedhava', 'siggu', 'avamanam', 'panikiraani',
  'pisinari', 'gaadida', 'mental',
  // Tenglish: fear (fear, danger, ruin)
  'bhayam', 'pramadam', 'nashanam',
];

final RegExp _banned = RegExp(
  '\\b(${bannedWords.map(RegExp.escape).join('|')})',
  caseSensitive: false,
);

/// The banned words found in [text], empty when clean.
List<String> bannedWordsIn(String text) =>
    _banned.allMatches(text).map((m) => m[0]!).toList();

/// Counts emoji code points (ignoring variation selectors and the ₹ sign).
int countEmojis(String text) {
  var n = 0;
  for (final r in text.runes) {
    final isEmoji =
        (r >= 0x1F000 && r <= 0x1FAFF) || // pictographs, emoticons, symbols
        (r >= 0x2600 && r <= 0x27BF) || // misc symbols, dingbats
        (r >= 0x2B00 && r <= 0x2BFF); // arrows, stars
    if (isEmoji) n++;
  }
  return n;
}

/// True when [text] contains a zero-width joiner (multi-code-point emoji,
/// which renders inconsistently on older Android).
bool hasZwj(String text) => text.contains('‍');
