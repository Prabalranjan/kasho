/// The sentence shapes Indian bank SMS alerts share (BLUEPRINT §7.4,
/// WP 1c-03): a head naming the amount, direction and account, then details
/// (date, payee, reference, balance) read from the text after it.
///
/// Used by `CommonBanksParser` with the sender's bank, and by the fallback
/// (low confidence) for banks Kasho doesn't know.
library;

import '../../ledger/ledger.dart';
import '../capture_text.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';

/// "A/c X1234", "A/c*1234", "Acct XX123", "A/c No.XXXX1111", "A/c ...5494",
/// "your account"; the digits are optional.
const _account =
    r'(?<![a-z])(?:a/?c|acct?|account)(?=[\s.:*x\d-])\.?\s*(?:no\.?\s*)?[.\s]*'
    r'(?<acct>[*x]*\d{3,})?';

/// "SBI Credit Card ending with 1234", "Card no. XX1238", "BOBCARD ending
/// 1234", "Kotak Debit Card XX01111"; the digits are optional.
const _card =
    r'(?<card>(?:[a-z0-9]+ ){0,4}?(?:bob|credit ?|debit ?|prepaid ?)?card)\s*'
    r'(?:account\s*)?(?:no\.?\s*)?(?:ending\s*(?:with\s*|in\s*)?)?'
    r'(?:[x*\d]*?(?<acct>\d{4,})\b)?';

const _is = r'(?:(?:is|has been|was)\s+)?(?:successfully\s+)?';

final _mandate = pattern('\\bmandate of $amt raised by (?<payee>.+?) on $dt');

final _cardSpends = [
  // "Rs.259.00 spent on your SBI Credit Card ending with 1234 on 15Jan26"
  pattern('$amt\\s+${_is}spent (?:using|on|via) (?:your )?$_card'),
  // "Spent INR 131 Axis Bank Card no. XX1238 05-10-25 09:43:27 IST Swiggy"
  pattern('\\bspent $amt (?:using |on )?$_card'),
  // "Spent Card no. XX7441 INR 562 01-09-25 12:04:18 AVENUE SUPE"
  pattern('\\bspent $_card\\s+$amt'),
  // "INR 1,222.65 is debited on ICICI Bank Credit Card XX0000 on 17-Jan-22"
  pattern('$amt\\s+${_is}debited (?:on|from) (?:your )?$_card'),
  // "PNB Credit Card 1234 debited with Rs.270"
  pattern('\\b$_card\\s+${_is}debited (?:with|for|by) $amt'),
  // "for Rs.383.00 by SBI Debit Card 0000 done at merchant on 13Sep25"
  pattern('\\bfor $amt by (?:your )?$_card'),
];

final _cardPayments = [
  // "Payment of Rs 26,266.00 has been received on your ICICI Bank Credit
  //  Card XX9006", "Your payment of Rs.1,644.55 has been credited to your
  //  SBI Credit Card ending with 5667"
  pattern(
    '\\bpayment of $amt\\b.{0,70}?\\b(?:on|for|towards|to) (?:your )?$_card',
  ),
  // "Rs.668.79/- has been received as payment towards your PNB credit card"
  pattern(
    '$amt\\s*(?:/-)?\\s*${_is}received as payment towards (?:your )?$_card',
  ),
];

final _cardRefunds = [
  // ICICI: "SHOP refund of Rs 202.00 credited to ICICI Bank Card XX1234"
  pattern(
    '(?<payee>[^.;]+?) refund of $amt (?:has been )?(?:credited|refunded) '
    'to (?:your )?$_card',
  ),
  // "INR 2 from Airport Lounge refunded to your Kotak Credit Card x8848"
  pattern(
    '$amt\\s+(?:from (?<payee>.+?) )?$_is(?:credited|refunded) to (?:your )?'
    '$_card',
  ),
  // "Txn reversal of INR 2499 at SHOP was successful. Card no. XX0000"
  pattern('\\breversal of $amt at (?<payee>.+?) was successful\\.?\\s*$_card'),
];

final _cardWithdrawal = pattern('$amt\\s+${_is}withdrawn (?:via|using) $_card');

final _atmWithdrawal = pattern('$amt\\s+${_is}withdrawn\\b.{0,20}?\\batm\\b');

final _accountHeads = [
  // "ASHA has sent Rs.250.00 to your bank account XX1234", "RAVI sent you
  //  Rs.100 using UPI": money in, however much "sent" sounds like a spend.
  (
    pattern('\\bsent $amt to your (?:\\S+\\s+){0,3}?$_account'),
    TxnDirection.credit,
  ),
  (pattern('\\bsent you $amt'), TxnDirection.credit),
  // Axis: "Debit INR 120.00 Axis Bank A/c XX1234 05-12-26 ...",
  //  "Credit INR 800.00 Axis Bank A/c XX1234 ..."
  (pattern('\\bdebit $amt\\s+(?:\\S+\\s+){0,3}?$_account'), TxnDirection.debit),
  (
    pattern('\\bcredit $amt\\s+(?:\\S+\\s+){0,3}?$_account'),
    TxnDirection.credit,
  ),
  // "Sent Rs.15.00 from Kotak Bank AC X1234 to", "Sent Rs.51.00 from
  //  XXXXXX9722 to"
  (
    pattern(
      '\\bsent $amt from (?:your )?(?:\\S+\\s+){0,4}?(?<acct>[*x]*\\d{3,})\\b',
    ),
    TxnDirection.debit,
  ),
  // "Received Rs.250.00 in your Kotak Bank AC X3333 from", "Received
  //  Rs.100.00 from RAVI in your Kotak811 a/c XX1234"
  (
    pattern(
      '\\breceived $amt (?<before>(?:(?!\\bin your\\b).)*)in your '
      '(?:\\S+\\s+){0,3}?$_account',
    ),
    TxnDirection.credit,
  ),
  // HDFC: "Received! INR 5,000.00 in HDFC Bank A/c xx1234"
  (
    pattern('\\breceived!?\\s+$amt in (?:your )?(?:\\S+\\s+){0,3}?$_account'),
    TxnDirection.credit,
  ),
  // HDFC: "IMPS INR 10,000.00 sent from HDFC Bank A/c XX1234"
  (
    pattern('$amt\\s+sent from (?:your )?(?:\\S+\\s+){0,4}?$_account'),
    TxnDirection.debit,
  ),
  // AU: "Debited INR 450.00 from AU Bank A/c X1234", "Credited INR 900.00
  //  to AU Bank A/c X1234"
  (
    pattern(
      '^(?:\\S+\\s+)?(?<verb>debited|credited) $amt (?:from|to|in(?:to)?) '
      '(?:your )?(?:\\S+\\s+){0,4}?$_account',
    ),
    null,
  ),
  // SBI: "Your A/C XXXXX101234 has credit for UPI/REVERSAL/600.../0112 of
  //  Rs 2.00"
  (
    pattern('$_account\\s+has credit for (?<before>\\S+) of $amt'),
    TxnDirection.credit,
  ),
  // "A/c *0976 Credited for Rs:20.00", "Acct XX123 Dr. INR 260.00", "A/C
  //  X1234 debited by 150.0" (SBI writes no currency after "by"), Canara:
  //  "A/C XXXX1234 linked to card XXXX5678 debited Rs INR 5,000.00"
  (
    pattern(
      '$_account(?:\\s+linked to (?:debit )?card\\s*[x*]*\\d+)?[-\\s]*$_is'
      '(?<verb>debited|credited|dr|cr)\\b[.:]?\\s*'
      '(?:(?:by|for|with)\\s*(?:$currency\\s*){0,2}|(?:$currency\\s*){1,2})'
      r'(?<amt>[0-9][0-9,]*(?:\.[0-9]{1,2})?)(?![\d/-])',
    ),
    null,
  ),
  // "Rs.500 debited from A/c X1234", "Rs.80.00 Dr. from A/c XX123456",
  // "INR 1500.00 credited A/c no. XX1234", "credited to XXXX6785"
  (
    pattern(
      '$amt\\s*$_is(?<verb>debited|credited|deposited|received|'
      r'transferred(?=\s+from)|sent(?=\s+to your)|(?:dr|cr)(?=\.?\s*(?:from|to)\b))'
      r'\b\.?\s*(?:(?!(?:debited|credited)\b)\S+\s+){0,5}?'
      // IOB: "Debited to SB-xxx1234".
      '(?:$_account|(?:[a-z]{2}-)?(?<masked>x{2,}\\d{3,}))',
    ),
    null,
  ),
  // No account named: Federal Bank's "Rs 150.00 debited via UPI on ...".
  (
    pattern(
      '$amt\\s*$_is(?<verb>debited|credited)\\b'
      '(?=\\s+(?:via|through|thru|using|by)\\s+(?:upi|imps|neft|rtgs)\\b)',
    ),
    null,
  ),
];

const _debitVerbs = {'debited', 'dr', 'transferred'};

/// A date with the words and time around it. Replaced by `|`, which ends a
/// payee name.
final _when = pattern(
  r'(?:\b(?:on|dt|at)\s+(?:date\s+)?)?'
  '$dateSource'
  r'(?:[:,\s]+\d{1,2}:\d{2}(?::\d{2})?(?:\s*[ap]m\b)?)?(?:\s*ist\b)?',
);

/// Where the details stop: balance, limit, "Not you?", helpline.
final _rest = pattern(
  r'\b(?:av[a-z]{1,8}\.?\s*(?:bal|amt|lmt|limit)|(?:total |updated )?bal\b|'
  r'not (?:u|you|done)\b|if not\b|trxn\b|call \d|sms block|to dispute|'
  r'helpline|for any details|never share|don.t share|revised total)',
);

/// Where a payee name stops. A dot ends it only after a whole word, so "M.
/// K. STORES" and "SAMPLE Q. USER" stay whole.
const _end =
    r'(?=\s*(?:[|;,(]|(?<=\w{3}|\s)\.(?:\s|$)|$|'
    r'\.(?:rrn|upi|not|info)\b|/\s*upi\b|/\s*$|'
    r'\b(?:thru|via|through|in your|rrn|upi|imps|neft|rtgs|ref|refno|utr|'
    r'for autopay|is credited|with utr|info)\b|'
    r'-\s*(?:sbi|icici|axis|kotak|pnb|bob|canara|boi|indian ?bank|'
    r'union bank|bank of)\b))';

final _debitPayees = [
  pattern(r'\bto vpa\s+(?<p>[\w.\-]+@[a-z]+)'),
  pattern('\\btrf to (?<p>.+?)$_end'),
  pattern(r'\bupi/p2[am]/\d+/(?<p>[^/|]+?)(?=/|\s-\s|\s*\||\s*$)'),
  pattern(r';\s*(?<p>[^;|]+?) credited\b'),
  pattern(r'\blinked to (?:vpa )?(?<p>\S+@\w+)'),
  pattern('\\bcr(?:edited|\\.) to (?<p>.+?)$_end'),
  pattern(r'\bby mb \d+ (?:fvg?[.:]?\s*)?(?<p>[^,|]+?)\s*(?=,|\||$)'),
  pattern('\\bfvg?[.:]\\s*(?<p>.+?)$_end'),
  pattern(
    r'\binfo\s*[:\-]?\s*(?:(?:n?ach|bil|inft|ecs|upi)\*)?(?<p>[^*|]+?)\s*'
    r'(?=\.|\||$)',
  ),
  pattern('\\b(?:to|towards|at|on)\\b[:\\s]\\s*(?!\\d|your\\b)(?<p>.+?)$_end'),
];

final _creditPayees = [
  pattern(r'\bfrom vpa\s+(?<p>[\w.\-]+@[a-z]+)'),
  pattern(r'\bby mb \d+ (?<p>[^,|]+?)\s*(?=,|\||$)'),
  pattern(r'\bupi/p2[am]/\d+/(?<p>[^/|]+?)(?=/|\s-\s|\s*\||\s*$)'),
  pattern(r'\binfo\s+(?:neft|rtgs|imps)-[^-]*-\s*(?<p>[^.|]+)'),
  pattern(r'\binfo\s+[a-z]+\*(?:\d+\*)?(?<p>[^*.|]+)'),
  pattern('\\blinked to mobile\\s+[x\\d]+\\s*[-–]\\s*(?<p>.+?)$_end'),
  pattern(r'\blinked to (?:vpa )?(?<p>\S+@\w+)'),
  pattern(r'/neft/(?<p>[^/|]+?)\s*(?=/|\||$)'),
  pattern('\\bneftinward \\S+?/(?<p>.+?)$_end'),
  pattern(r'\bby sender (?<p>[^,|]+)'),
  pattern('\\bfrom[:\\s]\\s*(?:beneficiary )?(?!\\d)(?<p>.+?)$_end'),
  pattern('\\bby (?!\\d)(?<p>.+?)$_end'),
];

/// Channels and own-account words that are never a payee.
final _notPayee = pattern(
  r'^(?:(?:mob|mobile|mb|upi|imps|neft|rtgs|inft|branch|a/?c|acct|account|'
  r'your|linked|date)\b|merchant$|[x*\d\s.]+$|\d)',
);

String? _payeeIn(String details, List<RegExp> patterns) {
  for (final p in patterns) {
    final found = cleanPayee(p.firstMatch(details)?.namedGroup('p'));
    if (found != null && !_notPayee.hasMatch(found)) return found;
  }
  return null;
}

/// Reads [n] as one of the shared shapes, or null.
ParsedTransaction? readBankGrammar(
  RawNotification n, {
  required String parserId,
  required Confidence confidence,
  Institution? institution,
}) {
  final flat = flatText(n);

  ParsedTransaction? build(
    RegExpMatch m,
    CaptureKind kind,
    TxnDirection direction, {
    required String tail,
    bool isCard = false,
    String? payee,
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
      parserId: parserId,
      account: AccountHint(
        institution: institution,
        last4: lastDigits(groupOf(m, 'acct') ?? groupOf(m, 'masked')),
        isCard: isCard,
      ),
      counterAccount: counter,
      payee: payee,
      reference: referenceIn(flat),
      date: parseDate(
        groupOf(m, 'date') ?? pattern(dateSource).firstMatch(tail)?[1],
      ),
      mentionsSalary: mentionsSalary,
      availableBalance: availableBalanceIn(tail),
    );
  }

  String details(String tail) {
    final text = tail
        .replaceAll(_when, ' | ')
        // Kotak: "at UPI-600000000136-CORN".
        .replaceAll(pattern(r'\bupi-\d+-'), '');
    final stop = _rest.firstMatch(text);
    return stop == null ? text : text.substring(0, stop.start);
  }

  if (_mandate.firstMatch(flat) case final m?) {
    return build(
      m,
      CaptureKind.autoDebit,
      TxnDirection.debit,
      tail: flat.substring(m.end),
      payee: cleanPayee(groupOf(m, 'payee')),
    );
  }
  if (_cardWithdrawal.firstMatch(flat) ?? _atmWithdrawal.firstMatch(flat)
      case final m?) {
    return build(
      m,
      CaptureKind.atmWithdrawal,
      TxnDirection.debit,
      tail: flat.substring(m.end),
      isCard: groupOf(m, 'card') != null,
    );
  }
  for (final head in _cardPayments) {
    final m = head.firstMatch(flat);
    if (m == null) continue;
    return build(
      m,
      CaptureKind.cardBillPayment,
      TxnDirection.credit,
      tail: flat.substring(m.end),
      isCard: true,
    );
  }
  for (final head in _cardSpends) {
    final m = head.firstMatch(flat);
    if (m == null) continue;
    final tail = flat.substring(m.end);
    final text = details(tail);
    final payee =
        _payeeIn(text, _debitPayees) ??
        // Axis puts the shop on a line of its own after the date.
        _payeeIn(text, [pattern('^[\\s|]*(?<p>[^\\[].*?)$_end')]);
    final debitCard = pattern(r'debit|prepaid').hasMatch(groupOf(m, 'card')!);
    return build(
      m,
      debitCard ? CaptureKind.spend : CaptureKind.cardSpend,
      TxnDirection.debit,
      tail: tail,
      isCard: true,
      payee: payee,
    );
  }
  for (final head in _cardRefunds) {
    final m = head.firstMatch(flat);
    if (m == null) continue;
    final tail = flat.substring(m.end);
    // A name that starts the text follows the title (the sender id).
    var named = groupOf(m, 'payee');
    final title = n.title.trim();
    if (named != null && title.isNotEmpty && named.startsWith(title)) {
      named = named.substring(title.length);
    }
    return build(
      m,
      CaptureKind.refund,
      TxnDirection.credit,
      tail: tail,
      isCard: true,
      payee: cleanPayee(named) ?? _payeeIn(details(tail), _creditPayees),
    );
  }
  for (final (head, fixed) in _accountHeads) {
    final m = head.firstMatch(flat);
    if (m == null) continue;
    final verb = groupOf(m, 'verb')?.toLowerCase();
    final direction =
        fixed ??
        (_debitVerbs.contains(verb) ? TxnDirection.debit : TxnDirection.credit);
    final before = groupOf(m, 'before') ?? '';
    final tail = '$before ${flat.substring(m.end)}'.trim();
    final text = details(tail);
    if (direction == TxnDirection.credit) {
      return build(
        m,
        pattern(r'\b(?:revers(?:al|ed)|refund(?:ed)?)\b').hasMatch(text)
            ? CaptureKind.reversal
            : CaptureKind.income,
        direction,
        tail: tail,
        payee: _payeeIn(text, _creditPayees),
        mentionsSalary: pattern(r'\bsal(?:ary)?\b').hasMatch(text),
      );
    }
    if (pattern(r'\batm\b|cash withdrawal|cash wdl|\bcam\*').hasMatch(text)) {
      return build(m, CaptureKind.atmWithdrawal, direction, tail: tail);
    }
    final payee = _payeeIn(text, _debitPayees);
    if (pattern(r'credit ?card|\bbobcard\b').hasMatch(text)) {
      return build(
        m,
        CaptureKind.cardBillPayment,
        direction,
        tail: tail,
        payee: payee,
        counter: AccountHint(
          institution: institutionIn(text),
          last4: lastDigits(
            pattern(r'card\s*(?:no\.?\s*)?([x*]*\d{4})\b').firstMatch(text)?[1],
          ),
          isCard: true,
        ),
      );
    }
    final mandate = pattern(
      r'\b(?:nach|ach|ecs|emi|mandate|umrn|auto ?pay|standing instruction|'
      r'loan)\b|\binfo\s*n?ach\b',
    ).hasMatch(text);
    return build(
      m,
      mandate ? CaptureKind.autoDebit : CaptureKind.spend,
      direction,
      tail: tail,
      payee: payee,
    );
  }
  return null;
}
