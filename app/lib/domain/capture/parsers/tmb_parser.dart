/// Tamilnad Mercantile Bank alerts: SMS and the TMB MBank app (BLUEPRINT
/// §12 parser priority 3).
///
/// No real TMB sample exists yet, so this reads the general "A/c … is
/// debited/credited for Rs … on …" shape and always gives
/// [Confidence.medium] (reviewed by the user) until real samples arrive.
library;

import '../capture_packages.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'bank_grammar.dart';
import 'bank_text.dart';

/// TMB alerts.
final class TmbParser implements NotificationParser {
  /// Creates the parser.
  const TmbParser();

  @override
  String get id => 'tmb';

  @override
  bool handles(RawNotification n) {
    if (n.packageName == CapturePackages.tmbMbank) return true;
    if (!CapturePackages.isSms(n.packageName)) return false;
    final t = n.normalisedText;
    return RegExp(r'\btmb\b').hasMatch(t) ||
        t.contains('tamilnad mercantile') ||
        RegExp(r'\btmbank\b|\btmbbnk\b').hasMatch(t);
  }

  @override
  ParsedTransaction? parse(RawNotification n) =>
      // "... is debited with Rs.70.00 on 15-10-2026 01:23 PM and INDB A/c
      //  linked to shop@indus is credited (UPI Ref No.6000...)"
      (n.normalisedText.contains('linked to')
          ? readBankGrammar(
              n,
              parserId: id,
              confidence: Confidence.medium,
              institution: Institution.tmb,
            )
          : null) ??
      parseBankAlert(
        n,
        parserId: id,
        confidence: Confidence.medium,
        institution: Institution.tmb,
      );
}
