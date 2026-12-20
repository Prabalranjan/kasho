/// What a parser understood from one notification (BLUEPRINT §7.4
/// "normalise {amount, direction, account hint, merchant, time, ref no.}").
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../ledger/ledger.dart';

/// The kind of movement a notification describes. It decides the
/// [TxnType] the mapper proposes (BLUEPRINT §4.1, ADR-0012 §5).
enum CaptureKind {
  /// Everyday debit from a bank account or wallet (UPI, debit card, POS).
  spend,

  /// Spend on a credit card; counts on the swipe day (BLUEPRINT D2).
  cardSpend,

  /// Money returned for an earlier spend (merchant refund).
  refund,

  /// A failed or reversed debit whose money came back. Undoes a spend.
  reversal,

  /// Money received that is not known to be pay (UPI from a person,
  /// cashback, interest).
  income,

  /// A credit that mentions salary (or looks like it); the mapper decides
  /// whether to ask "Is this your salary?" (B-19).
  salaryCandidate,

  /// Paying the credit-card bill: a transfer bank → card, never a spend
  /// (BLUEPRINT D2).
  cardBillPayment,

  /// Money moved between the user's own accounts.
  ownTransfer,

  /// Cash withdrawal: a transfer bank → cash (BLUEPRINT D5).
  atmWithdrawal,

  /// A mandate / NACH / standing-instruction debit (EMI, SIP, insurance).
  /// Settles a fixed cost when it matches one (BLUEPRINT §4.2).
  autoDebit,
}

/// Bank or app the notification names, used to match accounts. Stored by
/// name (fingerprints, learned hints), so values may be added, not renamed.
enum Institution {
  /// HDFC Bank (savings account and credit card).
  hdfc('HDFC', 'HDFC Bank', 'hdfc'),

  /// Tamilnad Mercantile Bank.
  tmb('TMB', 'TMB', 'tmb|tamilnad|mercantile'),

  /// Paytm Payments Bank / Paytm wallet.
  paytm('Paytm', 'Paytm', 'paytm'),

  /// State Bank of India (and SBI Card).
  sbi('SBI', 'SBI', r'\bsbi|state bank'),

  /// ICICI Bank.
  icici('ICICI', 'ICICI Bank', 'icici'),

  /// Axis Bank.
  axis('Axis', 'Axis Bank', r'\baxis'),

  /// Kotak Mahindra Bank.
  kotak('Kotak', 'Kotak Bank', 'kotak'),

  /// Punjab National Bank.
  pnb('PNB', 'PNB', r'\bpnb|punjab national'),

  /// Bank of Baroda (and BOBCARD).
  bankOfBaroda('Baroda', 'Bank of Baroda', r'baroda|\bbob'),

  /// Canara Bank.
  canara('Canara', 'Canara Bank', 'canara'),

  /// Union Bank of India (not City Union Bank).
  unionBank('Union Bank', 'Union Bank', r'(?<!city )\bunion'),

  /// Indian Bank (not Indian Overseas Bank).
  indianBank('Indian Bank', 'Indian Bank', r'\bindian bank'),

  /// Bank of India.
  bankOfIndia(
    'BOI',
    'Bank of India',
    r'(?<!union )(?<!state )(?<!central )\bbank of india|\bboi\b',
  ),

  /// Federal Bank (WP 1e-04: the banks below are read by the shared
  /// grammar, reviewed until real samples verify them).
  federal('Federal', 'Federal Bank', r'\bfederal'),

  /// IndusInd Bank.
  indusInd('IndusInd', 'IndusInd Bank', 'indusind'),

  /// Yes Bank.
  yes('Yes Bank', 'Yes Bank', r'\byes ?bank'),

  /// IDFC FIRST Bank.
  idfcFirst('IDFC First', 'IDFC First Bank', r'\bidfc'),

  /// AU Small Finance Bank.
  auSmallFinance('AU Bank', 'AU Small Finance Bank', r'\bau\b'),

  /// IDBI Bank.
  idbi('IDBI', 'IDBI Bank', r'\bidbi'),

  /// Central Bank of India.
  centralBank('Central Bank', 'Central Bank of India', r'\bcentral bank'),

  /// Indian Overseas Bank.
  iob('IOB', 'Indian Overseas Bank', r'\biob\b|indian overseas'),

  /// UCO Bank.
  uco('UCO', 'UCO Bank', r'\buco\b'),

  /// RBL Bank.
  rbl('RBL', 'RBL Bank', r'\brbl\b'),

  /// South Indian Bank.
  southIndian('SIB', 'South Indian Bank', r'south indian|\bsib\b'),

  /// Karnataka Bank.
  karnataka('Karnataka Bank', 'Karnataka Bank', r'karnataka bank|\bkbl\b'),

  /// Karur Vysya Bank.
  kvb('KVB', 'Karur Vysya Bank', r'\bkvb\b|karur vysya'),

  /// City Union Bank.
  cityUnion('CUB', 'City Union Bank', r'city union|\bcub\b'),

  /// Equitas Small Finance Bank.
  equitas('Equitas', 'Equitas Small Finance Bank', 'equitas'),

  /// Ujjivan Small Finance Bank.
  ujjivan('Ujjivan', 'Ujjivan Small Finance Bank', 'ujjivan'),

  /// Jana Small Finance Bank.
  jana('Jana', 'Jana Small Finance Bank', r'\bjana\b');

  const Institution(this.label, this.fullName, this._namePattern);

  /// Short name for the review list, e.g. "HDFC".
  final String label;

  /// Name for "Union Bank SMS" on the details sheet.
  final String fullName;

  final String _namePattern;

  /// True if the user's account [name] reads like this bank's.
  bool namedIn(String name) =>
      RegExp(_namePattern, caseSensitive: false).hasMatch(name);
}

/// How sure a parser is (ADR-0012 §6).
enum Confidence {
  /// Matched a template verified against real (anonymised) samples, with
  /// amount, direction and account all read from the text. May be
  /// auto-confirmed (BLUEPRINT D3).
  high,

  /// Matched a template written from publicly known formats (synthetic
  /// corpus only). Always reviewed until real samples verify it.
  medium,

  /// Generic fallback: an amount and a debit/credit word, nothing more.
  low,
}

/// Which of the user's accounts a notification points at.
final class AccountHint {
  /// Creates a hint.
  const AccountHint({this.institution, this.last4, this.isCard = false});

  /// Bank or app named in the text.
  final Institution? institution;

  /// Last digits of the account or card number shown in the text
  /// (usually 4).
  final String? last4;

  /// True when [last4] is a card number (credit or debit card), not an
  /// account number: the same bank account has a different card number.
  final bool isCard;

  /// True when the hint carries nothing.
  bool get isEmpty => institution == null && last4 == null;

  /// Stable key for learned hint → account mappings, e.g. `hdfc:card:5678`.
  /// Null when there are no digits to learn from.
  String? get key {
    final digits = last4;
    if (digits == null) return null;
    return '${institution?.name ?? 'any'}:${isCard ? 'card' : 'acct'}:$digits';
  }

  /// True if both hints can describe the same account: nothing known on
  /// either side contradicts the other.
  bool isCompatibleWith(AccountHint other) {
    final a = institution, b = other.institution;
    if (a != null && b != null && a != b) return false;
    final x = last4, y = other.last4;
    if (x != null && y != null && isCard == other.isCard && x != y) {
      return false;
    }
    return true;
  }

  /// Short label for the review list, e.g. "HDFC ··1234".
  String get label {
    final name = institution?.label ?? (isCard ? 'Card' : 'Account');
    final digits = last4;
    final card = isCard && institution != null ? ' card' : '';
    return digits == null ? '$name$card' : '$name$card ··$digits';
  }
}

/// A normalised transaction read from a notification.
final class ParsedTransaction {
  /// Creates a parse result.
  const ParsedTransaction({
    required this.kind,
    required this.amount,
    required this.direction,
    required this.confidence,
    required this.parserId,
    this.account = const AccountHint(),
    this.counterAccount,
    this.payee,
    this.reference,
    this.date,
    this.mentionsSalary = false,
    this.availableBalance,
    this.occurredAt,
  });

  /// What happened.
  final CaptureKind kind;

  /// Amount, always positive (integer paise, ADR-0004).
  final Money amount;

  /// Direction on [account].
  final TxnDirection direction;

  /// How sure the parser is.
  final Confidence confidence;

  /// Parser that produced this (for tests and debugging; never shown).
  final String parserId;

  /// Account the money moved in.
  final AccountHint account;

  /// The other side of a transfer when the text names it (e.g. the card
  /// being paid in a bill payment).
  final AccountHint? counterAccount;

  /// Merchant, payee or payer as written (a VPA is kept as written).
  final String? payee;

  /// UPI / bank reference number: the primary dedup key (ADR-0012 §4).
  final String? reference;

  /// Budget day written in the text; null when the text has none (the
  /// notification's posting day is used then).
  final CalendarDate? date;

  /// True when the text says it is salary (e.g. NEFT narration "SALARY").
  final bool mentionsSalary;

  /// Balance the bank reported after this movement (`Avl bal`). Read but
  /// not acted on yet (backlog B-27).
  final Money? availableBalance;

  /// Exact wall-clock time written in the text (HDFC card alerts carry
  /// one); null when the text has only a date. Preferred over the posting
  /// time for the transaction's timestamp.
  final DateTime? occurredAt;

  /// A copy with a different [kind] and [confidence].
  ParsedTransaction copyWith({CaptureKind? kind, Confidence? confidence}) =>
      ParsedTransaction(
        kind: kind ?? this.kind,
        amount: amount,
        direction: direction,
        confidence: confidence ?? this.confidence,
        parserId: parserId,
        account: account,
        counterAccount: counterAccount,
        payee: payee,
        reference: reference,
        date: date,
        mentionsSalary: mentionsSalary,
        availableBalance: availableBalance,
        occurredAt: occurredAt,
      );
}

/// A notice of a debit that has not happened yet: card-bill AutoPay, UPI
/// e-mandate (REAL samples R9, R10). Never a ledger entry; kept so the app
/// can later firm up a variable fixed cost or suggest a new one (backlog
/// B-25).
final class UpcomingDebit {
  /// Creates a notice.
  const UpcomingDebit({
    required this.amount,
    required this.parserId,
    this.account = const AccountHint(),
    this.card,
    this.payee,
    this.date,
  });

  /// Amount that will be debited.
  final Money amount;

  /// Parser that read it.
  final String parserId;

  /// Account the money will leave.
  final AccountHint account;

  /// Credit card whose bill it pays, for a card AutoPay.
  final AccountHint? card;

  /// Who will be paid (e.g. `NETFLIX COM`).
  final String? payee;

  /// Day of the debit.
  final CalendarDate? date;
}
