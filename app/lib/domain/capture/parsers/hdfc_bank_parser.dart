/// HDFC Bank savings-account alerts: SMS (via the messaging app's
/// notification) and the HDFC Bank app (BLUEPRINT §12 parser priority 1).
///
/// Templates marked REAL are verified against the CEO's anonymised samples
/// (test/capture/corpus/hdfc_real_anonymised.dart) and give
/// [Confidence.high]. The rest are written from publicly known formats and
/// give [Confidence.medium] until real samples verify them (ADR-0012 §6).
library;

import '../../ledger/ledger.dart';
import '../capture_packages.dart';
import '../capture_text.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'bank_grammar.dart';
import 'template.dart';

const _acct = r'a/c\.?\s*(?:no\.?\s*)?(?<acct>[*x]*\d{3,})';

/// HDFC Bank account alerts.
final class HdfcBankParser implements NotificationParser {
  /// Creates the parser.
  const HdfcBankParser();

  @override
  String get id => 'hdfc-bank';

  @override
  bool handles(RawNotification n) =>
      (CapturePackages.isSms(n.packageName) ||
          n.packageName == CapturePackages.hdfcBank) &&
      n.normalisedText.contains('hdfc');

  @override
  ParsedTransaction? parse(RawNotification n) =>
      firstMatch(_templates, n) ??
      // Wordings not verified yet ("Received! INR 5,000.00 in HDFC Bank A/c",
      // "IMPS INR ... sent from HDFC Bank A/c"): the shared grammar, reviewed
      // (WP 1e-04). Only for HDFC's own alerts, not one that names HDFC.
      (_hdfcSender.hasMatch(n.title) || _hdfcAccount.hasMatch(flatText(n))
          ? readBankGrammar(
              n,
              parserId: id,
              confidence: Confidence.medium,
              institution: Institution.hdfc,
            )
          : null);

  static final _hdfcSender = pattern(r'(?:^|[-\s])hdfcbk');
  static final _hdfcAccount = pattern(
    r'\b(?:in|from|to) hdfc bank a/c\b|^hdfc bank\s*:',
  );

  /// Null when the amount is unreadable or zero (`Rs.0.00`): the match is
  /// rejected instead of throwing.
  static ParsedTransaction? _tx(
    RegExpMatch m,
    String flat,
    CaptureKind kind,
    TxnDirection direction,
    Confidence confidence, {
    String? payee,
    String? reference,
    bool card = false,
    AccountHint? counter,
    bool mentionsSalary = false,
  }) {
    final amount = parseAmount(groupOf(m, 'amt'));
    if (amount == null) return null;
    return ParsedTransaction(
      kind: kind,
      amount: amount,
      direction: direction,
      confidence: confidence,
      parserId: 'hdfc-bank',
      account: AccountHint(
        institution: Institution.hdfc,
        last4: lastDigits(groupOf(m, 'acct')),
        isCard: card,
      ),
      counterAccount: counter,
      payee: cleanPayee(payee ?? groupOf(m, 'payee')),
      reference: reference ?? groupOf(m, 'ref'),
      date: parseDate(groupOf(m, 'date')),
      mentionsSalary: mentionsSalary,
      availableBalance: availableBalanceIn(flat),
    );
  }

  /// A debit to a payee: a card-bill payment when the payee is a credit
  /// card, else a spend.
  static ParsedTransaction? _debitTo(
    RegExpMatch m,
    String flat,
    Confidence confidence,
  ) {
    final payee = groupOf(m, 'payee') ?? '';
    if (pattern(r'credit\s*card').hasMatch(payee)) {
      return _tx(
        m,
        flat,
        CaptureKind.cardBillPayment,
        TxnDirection.debit,
        confidence,
        reference: groupOf(m, 'ref') ?? referenceIn(flat),
        counter: AccountHint(
          institution: institutionIn(payee),
          last4: lastDigits(pattern(r'[x*]*\d{4}\b').firstMatch(payee)?[0]),
          isCard: true,
        ),
      );
    }
    return _tx(
      m,
      flat,
      CaptureKind.spend,
      TxnDirection.debit,
      confidence,
      reference: groupOf(m, 'ref') ?? referenceIn(flat),
    );
  }

  static final List<Template> _templates = [
    // REAL (R1–R3): UPI debit.
    // "Sent Rs.50.00 From HDFC Bank A/C *1234 To <payee> On 15/12/26
    //  Ref 600000000001 Not You? ..."
    Template(
      '\\bsent $amt from hdfc bank $_acct to (?<payee>.+?) on $dt'
      r'(?:\s*ref(?:\s*no)?\.?\s*(?<ref>\d{6,}))?',
      (m, flat, n) => _debitTo(m, flat, Confidence.high),
    ),
    // REAL (R4): NACH / mandate auto-debit. Parsed on the prefix only (the
    // tail may be cut). "Hoam Loan PAYMENT ALERT! INR 9420.00 deducted from
    // HDFC Bank A/C No 1234 towards HDFC LTD UMRN: ..."
    Template('$amt deducted from hdfc bank $_acct'
        r'(?:\s+towards\s+(?<payee>.+?))?(?=\s*(?:umrn\b|,|\.|$))', (
      m,
      flat,
      n,
    ) {
      final mandate = pattern(
        r'payment alert|umrn|nach|mandate|\becs\b|standing instruction|auto ?pay',
      ).hasMatch(flat);
      return _tx(
        m,
        flat,
        mandate ? CaptureKind.autoDebit : CaptureKind.spend,
        TxnDirection.debit,
        mandate && flat.toLowerCase().contains('payment alert')
            ? Confidence.high
            : Confidence.medium,
      );
    }),
    // Synthetic: debit-card ATM withdrawal.
    Template(
      r'hdfc bank debit card (?:ending|xx|x)\s*(?<acct>\d{4})\s+for atm '
      'withdrawal (?:for )?$amt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.atmWithdrawal,
        TxnDirection.debit,
        Confidence.medium,
        card: true,
      ),
    ),
    // Synthetic: debit-card purchase. "Thank you for using your HDFC Bank
    // Debit Card ending 4321 for Rs 500.00 at AMAZON on 2026-12-15:10:22:11"
    Template(
      r'hdfc bank debit card (?:ending|xx|x)\s*(?<acct>\d{4})\s+for '
      '$amt at (?<payee>.+?) on $dt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.spend,
        TxnDirection.debit,
        Confidence.medium,
        card: true,
      ),
    ),
    // Synthetic: newer debit-card form. "Spent Rs.500 From HDFC Bank Card
    // x4321 At AMAZON On 2026-12-15:10:22:11"
    Template(
      '\\bspent $amt from hdfc bank (?:debit )?card [x*]*(?<acct>\\d{4}) '
      'at (?<payee>.+?) on $dt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.spend,
        TxnDirection.debit,
        Confidence.medium,
        card: true,
      ),
    ),
    // Synthetic: reversal of a failed/reversed debit.
    // "Rs.250.00 credited to HDFC Bank A/c XX1234 on 15-12-26 towards
    //  reversal of UPI txn Ref 600000000009"
    Template(
      '$amt (?:has been )?(?:credited|reversed|refunded) (?:to|in) '
      '(?:your )?hdfc bank $_acct(?: on $dt)?'
      r'.*?\b(?:revers(?:al|ed)|refund)',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.reversal,
        TxnDirection.credit,
        Confidence.medium,
        reference: referenceIn(flat),
      ),
    ),
    // Synthetic: UPI credit, newer form. "Received Rs.500.00 in your HDFC
    // Bank A/c xx1234 from ravi@okicici on 15-12-26 (UPI Ref No ...)"
    Template(
      '\\breceived $amt in your hdfc bank $_acct from (?<payee>.+?) on $dt',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.income,
        TxnDirection.credit,
        Confidence.medium,
        reference: referenceIn(flat),
      ),
    ),
    // REAL (R6): UPI credit from a VPA. "Credit Alert! Rs.150.00 credited to
    // HDFC Bank A/c XX1234 on 13-12-26 from VPA *x100@axl (UPI
    // 600000000004)"
    Template(
      '$amt credited to (?:your )?hdfc bank $_acct on $dt from '
      r'(?:vpa\s+)?(?<payee>\S+?)\s*\((?:upi\s*)?(?:ref\s*(?:no\.?)?\s*)?'
      r'(?<ref>\d{6,})\)',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.income,
        TxnDirection.credit,
        Confidence.high,
      ),
    ),
    // Synthetic: UPI credit, older form. "Rs.500.00 credited to HDFC Bank
    // A/c XX1234 on 15-12-26 by a/c linked to VPA ravi@okicici (UPI Ref No
    // 600000000010)."
    Template(
      '$amt credited to (?:your )?hdfc bank $_acct on $dt by '
      r'(?:a/c linked to )?(?:vpa )?(?<payee>.+?)\s*(?:\(|\.|$)',
      (m, flat, n) => _tx(
        m,
        flat,
        CaptureKind.income,
        TxnDirection.credit,
        Confidence.medium,
        reference: referenceIn(flat),
      ),
    ),
    // REAL (R5): NEFT/IMPS/RTGS deposit, where salary arrives. "Update! INR
    // 78,000.00 deposited in HDFC Bank A/c XX1234 on 05-DEC-26 for NEFT
    // Cr-ICIC0000001-SAMPLE EMPLOYER LIMITED-ArunKumarS-INXX0000.Avl bal
    // INR 90,000.00. Cheque deposits in A/C are subject to clearing"
    Template('$amt deposited (?:in|to) (?:your )?hdfc bank $_acct on $dt'
        r'(?: for (?<narr>.+?))?(?=\.\s*avl|\s*avl|\.?$)', (m, flat, n) {
      final narration = groupOf(m, 'narr') ?? '';
      final parts = narration.split('-');
      final payer =
          pattern(r'^(?:neft|imps|rtgs)\s*cr$').hasMatch(parts.first.trim())
          ? (parts.length > 2 ? parts[2] : null)
          : (narration.isEmpty ? null : narration);
      return _tx(
        m,
        flat,
        CaptureKind.income,
        TxnDirection.credit,
        Confidence.high,
        payee: payer,
        mentionsSalary: pattern(r'\bsal(?:ary)?\b').hasMatch(narration),
      );
    }),
    // Synthetic: generic debit. "Rs.250.00 debited from a/c **1234 on
    // 15-12-26 to VPA swiggy@ybl (UPI Ref No 600000000011)."
    Template(
      '$amt (?:has been )?debited from (?:your )?(?:hdfc bank )?$_acct'
      '(?: on $dt)?(?: (?:to|towards|for) (?:vpa )?(?<payee>.+?))?'
      r'\s*(?:\(|\.\s|\.$|$|avl)',
      (m, flat, n) => _debitTo(m, flat, Confidence.medium),
    ),
  ];
}
