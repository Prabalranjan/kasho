/// Reads a bank alert phrased as "account X is debited/credited for amount
/// on date … tail" without a fixed template. Used by the TMB parser (formats
/// not yet verified) and the generic fallback (BLUEPRINT §7.4 "unknown
/// formats → needs_review").
library;

import '../../ledger/ledger.dart';
import '../capture_text.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';

const _acct = r'a/c\.?\s*(?:no\.?\s*)?(?<acct>[*x]*\d{3,})';

final _accountFirst = pattern(
  '$_acct (?:is|has been|was) (?<verb>debited|credited) (?:for|with|by) '
  '$amt(?: on $dt)?(?<tail>.*)\$',
);

final _amountFirst = pattern(
  '$amt (?:has been |is |was )?(?<verb>debited|credited) (?:from|to|in|into) '
  '(?:your )?(?:[a-z]+ )?(?:bank )?$_acct(?: on $dt)?(?<tail>.*)\$',
);

final _payee = pattern(
  r'\b(?:to|from|towards|at|by)\s+(?:vpa\s+)?(?:a/c linked to\s+)?'
  r'(?<p>[^.()]+?)\s*(?=\.|\(|\s-\s|\s+avl\b|\s+ref\b|\s+upi\b|\s+on\b|$)',
);

/// Parses a structured debit/credit alert, or null.
ParsedTransaction? parseBankAlert(
  RawNotification n, {
  required String parserId,
  required Confidence confidence,
  Institution? institution,
}) {
  final flat = flatText(n);
  final m = _accountFirst.firstMatch(flat) ?? _amountFirst.firstMatch(flat);
  if (m == null) return null;
  final amount = parseAmount(groupOf(m, 'amt'));
  if (amount == null) return null;
  final debit = groupOf(m, 'verb')!.toLowerCase() == 'debited';
  final tail = groupOf(m, 'tail') ?? '';
  final lower = tail.toLowerCase();
  var payee = cleanPayee(_payee.firstMatch(tail)?.namedGroup('p'));
  if (payee != null && pattern(r'^(?:upi|neft|imps|rtgs)\b').hasMatch(payee)) {
    // "by UPI Ref No 123 to x@ybl": the name comes after the reference.
    final rest = tail.substring(tail.toLowerCase().indexOf(' to ') + 1);
    payee = lower.contains(' to ')
        ? cleanPayee(_payee.firstMatch(rest)?.namedGroup('p'))
        : null;
  }
  final CaptureKind kind;
  AccountHint? counter;
  if (debit) {
    if (pattern(r'\batm\b|cash withdrawal').hasMatch(lower)) {
      kind = CaptureKind.atmWithdrawal;
    } else if (pattern(r'credit\s*card').hasMatch(lower)) {
      kind = CaptureKind.cardBillPayment;
      counter = AccountHint(institution: institutionIn(tail), isCard: true);
    } else if (pattern(r'\b(?:nach|ecs|mandate|umrn|emi)\b').hasMatch(lower)) {
      kind = CaptureKind.autoDebit;
    } else {
      kind = CaptureKind.spend;
    }
  } else {
    kind = pattern(r'revers|refund').hasMatch(lower)
        ? CaptureKind.reversal
        : CaptureKind.income;
  }
  return ParsedTransaction(
    kind: kind,
    amount: amount,
    direction: debit ? TxnDirection.debit : TxnDirection.credit,
    confidence: confidence,
    parserId: parserId,
    account: AccountHint(
      institution: institution ?? institutionIn(flat),
      last4: lastDigits(groupOf(m, 'acct')),
    ),
    counterAccount: counter,
    payee: payee,
    reference: referenceIn(flat),
    date: parseDate(groupOf(m, 'date')),
    mentionsSalary: !debit && pattern(r'\bsal(?:ary)?\b').hasMatch(lower),
  );
}
