/// UPI app notifications: Google Pay, PhonePe, Paytm, BHIM and CRED
/// (BLUEPRINT §12 parser priorities 4–8).
///
/// No real UPI-app sample exists yet: every template is written from
/// publicly known wording (SYNTHETIC corpus) and gives [Confidence.medium].
/// UPI apps rarely name the bank account, so these usually need the user to
/// pick the account once; Kasho then remembers it per app (ADR-0012 §7).
library;

import '../../ledger/ledger.dart';
import '../capture_packages.dart';
import '../capture_text.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'bank_text.dart';
import 'template.dart';

const _end =
    r'(?=\s+(?:using|from|via|with|on|ref|upi|through|for|in your|'
    r'successful(?:ly)?|was|is|has)\b|\s*[.!,(]|$)';

/// Bank and last digits a UPI app mentions ("from TMB a/c xx1234").
AccountHint _hintIn(String flat) => AccountHint(
  institution: institutionIn(flat),
  last4: lastDigits(
    pattern(
      r'(?:a/c|account|acct|bank)\s*(?:no\.?\s*)?(?:ending\s*(?:with\s*)?)?[-:]?\s*[x*]+(\d{3,})',
    ).firstMatch(flat)?[1],
  ),
);

/// The sender a money-in title names ("KIRAN SAMPLE", "Money received –
/// KIRAN SAMPLE"), or null when the title is the app's name or a status.
String? _senderInTitle(String title) {
  final name = title
      .replaceFirst(
        pattern(r'^\s*(?:money|payment)\s+received\s*[-–—:]\s*'),
        '',
      )
      .trim();
  if (name.isEmpty || pattern(r'[0-9₹]').hasMatch(name)) return null;
  if (pattern(
    r'\b(?:received|payment|paid|sent|google pay|gpay|phonepe|paytm|bhim|'
    r'cred|upi|bank|alert|money)\b',
  ).hasMatch(name)) {
    return null;
  }
  return cleanPayee(name);
}

List<Template> _upiTemplates(String parserId) {
  // Null when the amount is unreadable or zero: the match is rejected.
  ParsedTransaction? build(
    RegExpMatch m,
    String flat,
    RawNotification n,
    CaptureKind kind,
    TxnDirection direction,
  ) {
    final amount = parseAmount(groupOf(m, 'amt'));
    if (amount == null) return null;
    return ParsedTransaction(
      kind: kind,
      amount: amount,
      direction: direction,
      confidence: Confidence.medium,
      parserId: parserId,
      account: _hintIn(flat),
      payee:
          cleanPayee(groupOf(m, 'payee')) ??
          (direction == TxnDirection.credit ? _senderInTitle(n.title) : null),
      reference: referenceIn(flat),
    );
  }

  Template debit(String source) => Template(
    source,
    (m, flat, n) => build(m, flat, n, CaptureKind.spend, TxnDirection.debit),
  );
  Template credit(
    String source, [
    CaptureKind kind = CaptureKind.income,
    bool textOnly = false,
  ]) => Template(
    source,
    (m, flat, n) => build(m, flat, n, kind, TxnDirection.credit),
    textOnly: textOnly,
  );

  return [
    credit(
      r'\brefund of '
      '$amt'
      r'(?: for .+?)? (?:has been )?(?:credited|received|processed)',
      CaptureKind.refund,
    ),
    credit(
      r'\bcashback of '
      '$amt'
      r' (?:has been )?(?:credited|received|added)',
    ),
    // Someone else paid the user: "KIRAN SAMPLE has sent ₹25 to your bank
    // account ICICI Bank - 1234" (tester, 2026-12-19). Before the "sent ₹N
    // to …" payments, which would read it as the user paying "your bank
    // account". "You sent … to your …" stays a payment.
    credit(
      '^(?!you\\b)(?!has\\b)(?<payee>[^\\s].*?) (?:has )?(?:sent|paid|transferred) '
      '$amt to your (?:bank )?(?:account|a/c|acc)',
      CaptureKind.income,
      true,
    ),
    // The sender's name in the title, the body starting with the verb:
    // "Money received – KIRAN" / "has sent ₹50 to your bank account ...".
    credit(
      '^(?:has )?(?:sent|paid|transferred) $amt to your (?:bank )?'
      '(?:account|a/c|acc)',
      CaptureKind.income,
      true,
    ),
    // Google Pay names the sender in the title and writes "Paid you ₹25" /
    // "Sent you ₹25" (CEO device, 2026-12-21: read as a −₹25 payment while
    // the bank SMS gave +₹25). "you" as the object is always money in.
    credit(
      '^(?:(?<payee>[^\\s].*?) )?(?:has )?(?:sent|paid|transferred) you $amt',
      CaptureKind.income,
      true,
    ),
    // "KIRAN sent ₹25 to you", "KIRAN paid ₹25 to you".
    credit(
      '^(?!you\\b)(?<payee>[^\\s].*?) (?:has )?(?:sent|paid|transferred) '
      '$amt to you\\b(?!r)',
      CaptureKind.income,
      true,
    ),
    // "₹25 paid by KIRAN".
    credit(
      '$amt (?:was |has been )?(?:paid|sent) by '
      r'(?!(?:your|card|debit|credit|upi|a/c|account|auto ?pay)\b)'
      '(?<payee>.+?)$_end',
    ),
    // Jupiter: "₹1,000 credited to your Jupiter account from A KUMAR".
    credit(
      '$amt (?:has been )?credited to your (?:\\S+ ){0,3}?'
      '(?:account|a/c|wallet)(?: from (?<payee>.+?)$_end)?',
    ),
    // PhonePe: "You've paid Rs.3 via PhonePe gift card to SHOP on ...".
    debit(
      "\\b(?:you've|you have) paid $amt (?:via [^.]+? )?to (?<payee>.+?)$_end",
    ),
    debit('\\bpayment of $amt to (?<payee>.+?)$_end'),
    debit('\\b(?:you )?(?:paid|sent|transferred) $amt to (?<payee>.+?)$_end'),
    debit('$amt (?:paid|sent|transferred) to (?<payee>.+?)$_end'),
    debit('\\bmoney sent:? $amt to (?<payee>.+?)$_end'),
    credit('\\b(?:you )?received $amt from (?<payee>.+?)$_end'),
    credit('$amt received from (?<payee>.+?)$_end'),
    credit(
      '^(?<payee>[^\\s].*?) (?:sent|paid) you $amt',
      CaptureKind.income,
      true,
    ),
  ];
}

/// One UPI app's notifications.
final class UpiAppParser implements NotificationParser {
  /// Creates a parser for [package].
  UpiAppParser(this.id, this.package) : _templates = _upiTemplates(id);

  /// Google Pay.
  factory UpiAppParser.googlePay() =>
      UpiAppParser('google-pay', CapturePackages.googlePay);

  /// PhonePe (the CEO's is linked to TMB).
  factory UpiAppParser.phonePe() =>
      UpiAppParser('phonepe', CapturePackages.phonePe);

  /// Paytm.
  factory UpiAppParser.paytm() => UpiAppParser('paytm', CapturePackages.paytm);

  /// BHIM (the CEO's is linked to TMB).
  factory UpiAppParser.bhim() => UpiAppParser('bhim', CapturePackages.bhim);

  @override
  final String id;

  /// Package this parser reads.
  final String package;

  final List<Template> _templates;

  @override
  bool handles(RawNotification n) => n.packageName == package;

  @override
  ParsedTransaction? parse(RawNotification n) =>
      firstMatch(_templates, n) ??
      parseBankAlert(n, parserId: id, confidence: Confidence.medium);
}

final _credBill = <String>[
  r'\b(?:bill )?payment of '
      '$amt'
      r' (?:for|towards|to) (?:your )?(?<payee>[^.]*?credit\s*card[^.]*?)'
      r'(?=\s+(?:is|was|has been)\b|\s+successful|\s+received|\.|$)',
  '$amt'
      r' (?:paid|payment) (?:to|towards|for) (?:your )?'
      r'(?<payee>[^.]*?credit\s*card[^.]*?)(?=\s+(?:is|was|has been)\b|\s+successful|\.|$)',
];

/// CRED: credit-card bill payments (a transfer bank → card, never a spend,
/// BLUEPRINT D2) and CRED UPI payments.
final class CredParser implements NotificationParser {
  /// Creates the parser.
  const CredParser();

  static final _bills = [
    for (final source in _credBill)
      Template(source, (m, flat, n) {
        final card = groupOf(m, 'payee') ?? '';
        final amount = parseAmount(groupOf(m, 'amt'));
        if (amount == null) return null;
        return ParsedTransaction(
          kind: CaptureKind.cardBillPayment,
          amount: amount,
          direction: TxnDirection.debit,
          confidence: Confidence.medium,
          parserId: 'cred',
          counterAccount: AccountHint(
            institution: institutionIn(card),
            last4: lastDigits(pattern(r'[x*]*\d{4}\b').firstMatch(card)?[0]),
            isCard: true,
          ),
          payee: cleanPayee(card),
          reference: referenceIn(flat),
        );
      }),
  ];

  static final _upi = _upiTemplates('cred');

  @override
  String get id => 'cred';

  @override
  bool handles(RawNotification n) => n.packageName == CapturePackages.cred;

  @override
  ParsedTransaction? parse(RawNotification n) =>
      firstMatch(_bills, n) ?? firstMatch(_upi, n);
}
