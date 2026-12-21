/// Last resort for allow-listed notifications no template understood
/// (BLUEPRINT §7.4 "unknown formats (needs_review + 'teach me' flow)").
///
/// Needs a rupee amount and a money verb; always [Confidence.low], so the
/// result is only ever a suggestion in the review list, never a guess that
/// counts silently.
library;

import '../../../core/money.dart';
import '../../ledger/ledger.dart';
import '../capture_text.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'bank_grammar.dart';
import 'bank_text.dart';
import 'common_banks_parser.dart';

final _debitVerb = pattern(
  r'\b(debited|spent|paid|sent|withdrawn|deducted|purchase|transferred)\b',
);
final _creditVerb = pattern(r'\b(credited|received|deposited|refund(?:ed)?)\b');

/// "you" as the one paid: "Paid you ₹25", "sent ₹25 to you", "paid by
/// KIRAN". Money in, whatever verb comes first (CEO device, 2026-12-21).
final _paidToYou = pattern(
  r'\b(?:paid|sent|transferred) you\b|\bto you\b(?!r)|\b(?:paid|sent) by '
  r'(?!(?:your|card|debit|credit|upi|a/c|account|net ?banking|auto ?pay)\b)',
);

/// Balances, limits and dues with their amount: "Avl Limit: INR
/// 2,00,000.00", "Total due Rs 3,000". A bare "Amt Rs.250" is the payment
/// itself, so `amt` only counts as part of a due or total phrase.
final _figures = pattern(
  r'\b(?:(?:av[a-z]*\.?\s*|total\s*|credit\s*)?(?:bal(?:ance)?|limit|lmt)'
  r'|(?:total|min(?:imum)?)\s*(?:amt|amount)?\s*due|(?:total|due)\s*amt'
  r'|(?:amt|amount)\s*due)\b'
  r'\.?\s*(?:is\s*)?[:\-]?\s*'
  '$amountSource',
);

/// The first rupee amount in [n] that is not a balance or a card limit.
Money? statedAmount(RawNotification n) => parseAmount(
  pattern(amountSource).firstMatch(flatText(n).replaceAll(_figures, ' '))?[1],
);

/// Generic low-confidence reader.
final class FallbackParser implements NotificationParser {
  /// Creates the parser.
  const FallbackParser();

  @override
  String get id => 'fallback';

  @override
  bool handles(RawNotification n) => NoiseFilter.hasMoneyVerb(n);

  @override
  ParsedTransaction? parse(RawNotification n) {
    final structured = parseBankAlert(
      n,
      parserId: id,
      confidence: Confidence.low,
    );
    if (structured != null) return structured;
    final shaped = readBankGrammar(
      n,
      parserId: id,
      confidence: Confidence.low,
      institution: issuerOf(n) ?? institutionIn(flatText(n)),
    );
    if (shaped != null) return shaped;
    // A balance or card limit is never the amount that moved.
    final flat = flatText(n).replaceAll(_figures, ' ');
    final amount = statedAmount(n);
    if (amount == null) return null;
    final debit = _debitVerb.firstMatch(flat);
    final credit = _creditVerb.firstMatch(flat);
    if (debit == null && credit == null) return null;
    final isDebit =
        !_paidToYou.hasMatch(flat) &&
        (credit == null || (debit != null && debit.start < credit.start));
    return ParsedTransaction(
      kind: isDebit
          ? CaptureKind.spend
          : (pattern(r'refund|revers').hasMatch(flat)
                ? CaptureKind.refund
                : CaptureKind.income),
      amount: amount,
      direction: isDebit ? TxnDirection.debit : TxnDirection.credit,
      confidence: Confidence.low,
      parserId: id,
      account: AccountHint(
        institution: institutionIn(flat),
        last4: lastDigits(
          pattern(
            r'(?:a/c|acct|account|card)\s*(?:no\.?\s*)?(?:ending\s*(?:with\s*)?)?[x*]*(\d{4})\b',
          ).firstMatch(flat)?[1],
        ),
      ),
      reference: referenceIn(flat),
      date: parseDate(pattern(dateSource).firstMatch(flat)?[1]),
    );
  }
}
