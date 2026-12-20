/// Words for the daily reminders and the streak line (WP 1e-03, BLUEPRINT
/// §5 touchpoints): encouraging, never shaming. English and Hinglish;
/// Tamlish and Tenglish fall back to English for now (backlog).
library;

import '../../core/money.dart';
import 'persona.dart';
import 'rupee_format.dart';

/// Which daily reminder.
enum ReminderKind {
  /// In the morning: today's limit.
  morning,

  /// At night: what today cost against the limit.
  night;

  /// The kind named [name], or null.
  static ReminderKind? parse(String? name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

/// A reminder's notification: [title] and [text] behind the lock screen,
/// [publicText] (no amounts) on it.
typedef ReminderMessage = ({String title, String text, String publicText});

/// The [kind] reminder for a day with [limit] (the day's limit, the user's
/// plan when set) and [spent] so far. [hideAmounts] ("Hide amounts" is on)
/// leaves every amount out, even behind the lock screen.
ReminderMessage reminderMessage(
  ReminderKind kind, {
  required Money limit,
  required Money spent,
  required PurseLanguage language,
  bool hideAmounts = false,
}) {
  final hi = language == PurseLanguage.hinglish;
  final l = formatRupees(limit);
  final s = formatRupees(spent);
  final within = spent <= limit;
  final publicText = switch (kind) {
    ReminderKind.morning =>
      hi ? 'Aaj ka number taiyaar hai' : 'Today’s number is ready',
    ReminderKind.night => hi ? 'Aaj ka hisaab dekh lo' : 'A look back at today',
  };
  final title = switch (kind) {
    ReminderKind.morning => 'Good morning',
    ReminderKind.night => hi ? 'Aaj ka din' : 'Your day',
  };
  final text = switch ((kind, hideAmounts)) {
    (ReminderKind.morning, false) =>
      hi ? 'Aaj aap $l kharch kar sakte ho.' : 'Today you can spend $l.',
    (ReminderKind.morning, true) =>
      hi
          ? 'Aaj ka number taiyaar hai. Kasho kholo.'
          : 'Today’s number is ready. Open Kasho to see it.',
    (ReminderKind.night, false) =>
      (hi
              ? 'Aaj aapne $l mein se $s kharch kiye.'
              : 'Today you spent $s of $l.') +
          (within
              ? (hi ? ' Badhiya.' : ' Nicely done.')
              : (hi ? ' Kal naya din hai.' : ' Tomorrow starts fresh.')),
    (ReminderKind.night, true) =>
      within
          ? (hi
                ? 'Aaj aap limit ke andar rahe. Badhiya.'
                : 'You stayed within today’s limit. Nicely done.')
          : (hi
                ? 'Aaj ka hisaab taiyaar hai. Kal naya din hai.'
                : 'Today is wrapped up. Tomorrow starts fresh.'),
  };
  return (title: title, text: text, publicText: publicText);
}

/// Fewest days in a row worth a line on home.
const streakShownFrom = 2;

/// Home's quiet streak line for [days] in a row within the limit, or null
/// below [streakShownFrom] (a broken streak says nothing).
String? streakLine(int days, PurseLanguage language) {
  if (days < streakShownFrom) return null;
  return language == PurseLanguage.hinglish
      ? '$days din se limit ke andar'
      : '$days days within your limit';
}
