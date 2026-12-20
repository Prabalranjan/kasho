/// HDFC Bank credit-card alerts (BLUEPRINT §12 parser priority 2; D2:
/// spending counts on the swipe day, the bill payment is a transfer).
///
/// The two spend wordings are verified against REAL anonymised samples (R7,
/// R8) and give [Confidence.high]; the others are written from publicly
/// known formats (SYNTHETIC corpus) and give [Confidence.medium] until real
/// samples verify them (ADR-0012 §6).
library;

import '../../ledger/ledger.dart';
import '../capture_packages.dart';
import '../capture_text.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'template.dart';

const _card =
    r'(?:hdfc bank )?(?:credit )?card\s*(?:no\.?\s*)?(?:ending\s*(?:with\s*)?)?[x*]*(?<acct>\d{4})';

/// The exact card wording of the REAL samples: "HDFC Bank Card 9876" or
/// "HDFC Bank Card x9876".
const _real = r'hdfc bank card x?(?<acct>\d{4})';

/// HDFC credit-card alerts.
final class HdfcCardParser implements NotificationParser {
  /// Creates the parser.
  const HdfcCardParser();

  @override
  String get id => 'hdfc-card';

  @override
  bool handles(RawNotification n) =>
      (CapturePackages.isSms(n.packageName) ||
          n.packageName == CapturePackages.hdfcBank) &&
      n.normalisedText.contains('hdfc') &&
      n.normalisedText.contains('card') &&
      !n.normalisedText.contains('debit card');

  @override
  ParsedTransaction? parse(RawNotification n) => firstMatch(_templates, n);

  /// Null when the amount is unreadable or zero: the match is rejected.
  static ParsedTransaction? _tx(
    RegExpMatch m,
    String flat,
    CaptureKind kind,
    TxnDirection direction, {
    Confidence confidence = Confidence.medium,
  }) {
    final amount = parseAmount(groupOf(m, 'amt'));
    if (amount == null) return null;
    final date = parseDate(groupOf(m, 'date'));
    return ParsedTransaction(
      kind: kind,
      amount: amount,
      direction: direction,
      confidence: confidence,
      parserId: 'hdfc-card',
      account: AccountHint(
        institution: Institution.hdfc,
        last4: lastDigits(groupOf(m, 'acct')),
        isCard: true,
      ),
      payee: cleanPayee(groupOf(m, 'payee')),
      reference: referenceIn(flat),
      date: date,
      occurredAt: timeAfterDate(flat, date),
      availableBalance: availableBalanceIn(flat),
    );
  }

  static final List<Template> _templates = [
    // Tried first so the REAL "Spent …" template below can't claim it.
    // "ALERT: You've spent Rs.1,234.00 on CREDIT Card xx5678 at AMAZON on
    //  2026-12-15:10:22:11.Avl bal - Rs.50,000.00"
    Template(
      "you(?:'|’)?ve spent $amt on $_card at (?<payee>.+?) on $dt",
      (m, flat, n) => _tx(m, flat, CaptureKind.cardSpend, TxnDirection.debit),
    ),
    // REAL (R8): "Spent Rs.760 On HDFC Bank Card 9876 At SWIGGY PVT LTD
    //  FOOD1 On 2026-11-23:15:58:59.Not You? ..."
    Template(
      '\\bspent $amt on $_real at (?<payee>.+?) on $dt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.cardSpend,
        TxnDirection.debit,
        confidence: Confidence.high,
      ),
    ),
    // REAL (R7): "Rs.275 spent on HDFC Bank Card x9876 at Swiggy on
    //  2026-12-12:13:40:38.Not U? ..."
    Template(
      '$amt spent on $_real at (?<payee>.+?) on $dt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.cardSpend,
        TxnDirection.debit,
        confidence: Confidence.high,
      ),
    ),
    // "Payment of Rs 5,000.00 received towards your HDFC Bank Credit Card
    //  ending 5678 on 03-12-26"
    Template(
      'payment of $amt (?:has been )?received (?:towards|on|for) (?:your )?'
      '$_card(?: on $dt)?',
      (m, flat, n) =>
          _tx(m, flat, CaptureKind.cardBillPayment, TxnDirection.credit),
    ),
    // "Refund of Rs.500.00 from AMAZON credited to your HDFC Bank Credit
    //  Card xx5678 on 16-12-26"
    Template(
      r'(?:refund|reversal) of '
      '$amt (?:from (?<payee>.+?) )?(?:has been )?credited to (?:your )?'
      '$_card(?: on $dt)?',
      (m, flat, n) => _tx(m, flat, CaptureKind.refund, TxnDirection.credit),
    ),
  ];
}
