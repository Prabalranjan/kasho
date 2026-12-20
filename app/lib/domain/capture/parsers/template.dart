/// Regex template building block shared by the bank/app parsers
/// (BLUEPRINT §7.4 "per bank/app regex templates").
library;

import '../capture_text.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';

/// Builds a transaction from a template match; null rejects the match.
typedef TemplateBuilder = ParsedTransaction? Function(
  RegExpMatch m,
  String flat,
  RawNotification n,
);

/// One notification wording.
final class Template {
  /// Creates a template over a case-insensitive [source] pattern. With
  /// [textOnly] the pattern sees the body without the title (for wordings
  /// that start with a name, where the title is the app's name).
  Template(String source, this.build, {this.textOnly = false})
    : regex = pattern(source);

  /// Match the body only.
  final bool textOnly;

  /// The wording, matched against the flattened text (see `flatText`).
  final RegExp regex;

  /// Turns a match into a transaction.
  final TemplateBuilder build;

  /// Tries this template on [n].
  ParsedTransaction? tryParse(RawNotification n) {
    final flat = textOnly
        ? n.text.replaceAll(RegExp(r'\s+'), ' ').trim()
        : flatText(n);
    final m = regex.firstMatch(flat);
    return m == null ? null : build(m, flat, n);
  }
}

/// Tries [templates] in order; the first that builds wins.
ParsedTransaction? firstMatch(List<Template> templates, RawNotification n) {
  for (final t in templates) {
    final result = t.tryParse(n);
    if (result != null) return result;
  }
  return null;
}
