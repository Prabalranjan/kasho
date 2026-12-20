/// Parser contract, the noise filter and the parser registry
/// (BLUEPRINT §7.4 "parser registry (per bank/app regex templates)",
/// ADR-0012 §5).
library;

import 'capture_packages.dart';
import 'capture_text.dart';
import 'parsed_transaction.dart';
import 'parsers/common_banks_parser.dart';
import 'parsers/fallback_parser.dart';
import 'parsers/hdfc_bank_parser.dart';
import 'parsers/hdfc_card_parser.dart';
import 'parsers/tmb_parser.dart';
import 'parsers/upcoming_debit_parser.dart';
import 'parsers/upi_app_parsers.dart';
import 'raw_notification.dart';

/// Why a notification produced no transaction.
enum IgnoreReason {
  /// One-time password or verification code.
  otp,

  /// Offer, reward, loan pitch.
  promotion,

  /// Balance enquiry or statement without a movement.
  balanceOnly,

  /// A payment that failed or was declined: no money moved, so it must not
  /// count as spend.
  failed,

  /// Something that has not happened yet: a collect request, a scheduled
  /// or upcoming debit, a due-date reminder, a mandate being set up.
  notYetHappened,

  /// "Your NEFT has been credited to the beneficiary": the account's own
  /// debit alert already reported it, and it is not money received.
  confirmationOnly,

  /// A card spend in another currency. The rupee amount isn't in the text,
  /// and the rupee figure that is there is the card limit.
  foreignCurrency,
}

/// The result of parsing one notification.
sealed class ParseOutcome {
  /// Base constructor.
  const ParseOutcome();
}

/// A transaction was read.
final class Parsed extends ParseOutcome {
  /// Creates the outcome.
  const Parsed(this.transaction);

  /// What was read.
  final ParsedTransaction transaction;
}

/// Deliberately not a transaction (OTP, promo, failed payment...).
final class Ignored extends ParseOutcome {
  /// Creates the outcome.
  const Ignored(this.reason);

  /// Why.
  final IgnoreReason reason;
}

/// A notice of a future debit (AutoPay, e-mandate): not a transaction
/// (REAL samples R9, R10).
final class Upcoming extends ParseOutcome {
  /// Creates the outcome.
  const Upcoming(this.notice);

  /// What will be debited.
  final UpcomingDebit notice;
}

/// No parser understood it and it has no amount with a money verb.
final class NotRecognised extends ParseOutcome {
  /// Creates the outcome.
  const NotRecognised();
}

/// One bank's or app's set of templates.
abstract interface class NotificationParser {
  /// Stable id, e.g. `hdfc-bank`.
  String get id;

  /// True if this parser should look at [n] (by package and/or wording).
  bool handles(RawNotification n);

  /// The transaction in [n], or null if no template matched.
  ParsedTransaction? parse(RawNotification n);
}

final _moneyVerb = pattern(
  r'\b(debited|credited|spent|deducted|withdrawn|withdrawal|deposited|sent|'
  r'received|paid|refund(?:ed)?|reversed|reversal|purchase|transferred|'
  r'redeemed)\b|\bcard [x*]*\d{4} done at\b|'
  r'\b(?:dr|cr)\.?\s*(?:rs|inr|₹)|[0-9]\s*(?:dr|cr)\.?\s*(?:from|to)\b',
);

final _beneficiary = pattern(r'\bcredited to (?:the )?beneficiary\b');

final _foreign = pattern(
  r'\b(?:usd|eur|gbp|aed|sgd|aud|cad|jpy|chf|thb|myr|sar|qar|lkr|npr)\s*'
  r'[0-9.,]*[0-9] (?:is |was |has been )?(?:spent|debited)\b|'
  r'\bspent (?:usd|eur|gbp|aed|sgd|aud|cad|jpy|chf|thb|myr|sar|qar|lkr|npr)\b',
);

final _failed = pattern(
  r'\b(failed|declined|unsuccessful|could not be (?:processed|completed)|'
  r'was not successful|has been rejected)\b',
);

final _cameBack = pattern(
  r'\b(revers(?:al|ed)|refunded|credited back|has been credited|'
  r'credited to)\b',
);

final _willComeBack = pattern(
  r'will be (?:credited|refunded|reversed|auto-?reversed)',
);

final _notYet = pattern(
  r'(collect request|requested (?:rs|inr|₹|money)|is requesting|'
  r'request(?:ed)? (?:to pay|for)|will be (?:auto-? ?)?(?:debited|deducted|charged)|'
  r'\bscheduled\b|\bis due\b|\bdue (?:on|by)\b|\bdue date\b|minimum amount due|'
  r'total amount due|statement (?:is |has been )?generated|'
  r'mandate (?:has been |is )?(?:successfully )?(?:created|registered|approved|set ?up)|'
  r'auto ?pay (?:has been |is )?(?:set ?up|registered|activated)|'
  r'\bupcoming\b|\breminder\b)',
);

final _balance = pattern(r'\b(available balance|avl\.? bal|a/c bal|balance)\b');

final _promo = pattern(
  r'\b(offer|offers|win|won|pre-?approved|eligible|apply now|'
  r'limited period|congratulations|voucher|discount|upgrade|'
  r'reward points?|scratch card|invite)\b',
);

/// Sorts out notifications that are not money movements, before any
/// parser runs (BLUEPRINT §7.4; brief: "OTP/promo/balance-only messages are
/// ignored", "failed/reversed UPI must not count as spend").
abstract final class NoiseFilter {
  /// The reason to ignore [n], or null if it may be a transaction.
  static IgnoreReason? classify(RawNotification n) {
    final t = n.normalisedText;
    final hasVerb = _moneyVerb.hasMatch(t);
    // The listener's own rule (CapturePackages.kt), so what it lets through
    // as a payment is read as one here.
    if (CaptureFilter.isOtpOnly(t)) return IgnoreReason.otp;
    if (_failed.hasMatch(t) &&
        (_willComeBack.hasMatch(t) || !_cameBack.hasMatch(t))) {
      return IgnoreReason.failed;
    }
    if (_notYet.hasMatch(t)) return IgnoreReason.notYetHappened;
    if (_beneficiary.hasMatch(t)) return IgnoreReason.confirmationOnly;
    if (_foreign.hasMatch(t)) return IgnoreReason.foreignCurrency;
    if (!hasVerb && _promo.hasMatch(t)) return IgnoreReason.promotion;
    if (!hasVerb && _balance.hasMatch(t)) return IgnoreReason.balanceOnly;
    return null;
  }

  /// True if [n] has a money verb (used by the fallback and the registry).
  static bool hasMoneyVerb(RawNotification n) =>
      _moneyVerb.hasMatch(n.normalisedText);

  /// True if [n] reads like a promotion.
  static bool looksPromotional(RawNotification n) =>
      _promo.hasMatch(n.normalisedText);
}

/// Runs the noise filter, then the first parser that handles and
/// understands a notification, then the low-confidence fallback.
final class ParserRegistry {
  /// Creates a registry over [parsers] (tried in order) and [fallback].
  const ParserRegistry(this.parsers, {this.fallback});

  /// The parsers for the CEO's banks and apps, in priority order (BLUEPRINT
  /// §12, 2026-12-14): HDFC Bank → HDFC Credit Card → TMB → Google Pay →
  /// PhonePe → Paytm → BHIM → CRED, then the ten other common banks
  /// (WP 1c-03) and the generic fallback.
  ///
  /// App-specific parsers only handle their own package, so a CRED alert
  /// that mentions "HDFC Bank credit card" is read by the CRED parser.
  factory ParserRegistry.standard() => ParserRegistry([
    const CredParser(),
    UpiAppParser.googlePay(),
    UpiAppParser.phonePe(),
    UpiAppParser.paytm(),
    UpiAppParser.bhim(),
    // Amazon Pay, Navi, super.money, Jupiter, Fi, slice, MobiKwik (WP 1e-04).
    for (final app in CapturePackages.otherUpiApps)
      UpiAppParser('upi-app:$app', app),
    // Before HDFC: chosen by sender, so an SBI alert paying "HDFC ERGO" stays
    // SBI. It never takes an alert HDFC or TMB sent.
    const CommonBanksParser(),
    const HdfcCardParser(),
    const HdfcBankParser(),
    const TmbParser(),
  ], fallback: const FallbackParser());

  /// Parsers tried in order.
  final List<NotificationParser> parsers;

  /// Tried last; produces only low-confidence results.
  final NotificationParser? fallback;

  /// Parses [n]. Notifications from packages outside the allow-list are
  /// never parsed ([NotRecognised]).
  ParseOutcome parse(RawNotification n) {
    if (!CapturePackages.isAllowed(n.packageName)) {
      return const NotRecognised();
    }
    final noise = NoiseFilter.classify(n);
    if (noise == IgnoreReason.notYetHappened) {
      final notice = parseUpcomingDebit(n);
      if (notice != null) return Upcoming(notice);
    }
    if (noise != null) return Ignored(noise);
    for (final p in parsers) {
      if (!p.handles(n)) continue;
      final result = p.parse(n);
      if (result != null) return Parsed(result);
    }
    final f = fallback;
    final result = f != null && f.handles(n) ? f.parse(n) : null;
    if (result != null) return Parsed(result);
    if (NoiseFilter.looksPromotional(n)) {
      return const Ignored(IgnoreReason.promotion);
    }
    return const NotRecognised();
  }
}

/// True if [text] has a rupee amount (helper for parsers' quick checks).
bool hasAmount(String text) => pattern(amountSource).hasMatch(text);
