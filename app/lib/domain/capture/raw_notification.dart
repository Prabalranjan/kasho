/// A notification as the Android listener saw it (BLUEPRINT §7.4,
/// ADR-0002, ADR-0012).
///
/// Raw text is personal financial data: it lives only in memory while it is
/// parsed and is never stored in the database or logged (ADR-0012 §3). Only
/// [normalisedText]'s hash is kept, for dedup.
library;

/// Turns Unicode "mathematical" letters and digits into plain ones: SBI Card
/// writes its alerts in sans-serif look-alikes ("𝗌𝗉𝖾𝗇𝗍 𝗈𝗇").
String foldStyledLetters(String s) {
  if (!s.runes.any((r) => r >= 0x1D400 && r <= 0x1D7FF)) return s;
  return String.fromCharCodes([
    for (final r in s.runes)
      if (r >= 0x1D400 && r <= 0x1D6A3)
        (r - 0x1D400) % 52 < 26
            ? 0x41 + (r - 0x1D400) % 52
            : 0x61 + (r - 0x1D400) % 52 - 26
      else if (r >= 0x1D7CE && r <= 0x1D7FF)
        0x30 + (r - 0x1D7CE) % 10
      else
        r,
  ]);
}

/// One allow-listed notification, drained from the encrypted queue.
final class RawNotification {
  /// Creates a notification.
  const RawNotification({
    required this.id,
    required this.packageName,
    required this.title,
    required this.text,
    required this.postedAt,
    this.key,
  });

  /// Queue item id (used to acknowledge the item once processed).
  final String id;

  /// Android package that posted it, e.g. `com.phonepe.app`.
  final String packageName;

  /// Notification title (for SMS: the sender, e.g. `AD-HDFCBK`).
  final String title;

  /// Notification body (big text when the app supplied one).
  final String text;

  /// When Android posted it. The local date of this instant is the fallback
  /// budget day when the text carries no date.
  final DateTime postedAt;

  /// Android notification key; the same key is reused when an app updates a
  /// notification in place.
  final String? key;

  /// Title and body joined, which is what the parsers read.
  String get fullText => title.isEmpty ? text : '$title\n$text';

  /// [fullText] with case folded and every run of whitespace (including line
  /// breaks) collapsed to one space. Notifications may arrive with the SMS's
  /// line breaks or with them joined; both normalise to the same string, so
  /// the same alert shown by two messaging apps has the same hash.
  String get normalisedText => normaliseText(fullText);

  /// Folds [s] the way [normalisedText] does.
  static String normaliseText(String s) =>
      foldStyledLetters(s).toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}
