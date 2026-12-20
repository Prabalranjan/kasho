/// "Export payments (CSV)" (phase-1e WP 1e-02 task 9; ADR-0014 §CSV).
///
/// One row per counted entry, oldest first, RFC 4180 (comma separated,
/// CRLF line ends, fields with a comma, quote or line break in double
/// quotes). Amounts come from [Money] paise as rupees with two decimals,
/// never through a `double`. The file is **not encrypted**: the screen says
/// so before it is saved.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/categories/spend_categories.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/repositories.dart';

/// The header row.
const csvHeader = 'date,time,type,amount,account,payee,category,source';

/// Builds the CSV text for [transactions].
///
/// [accountNames] maps account id → name; [payeeCategories] is the user's
/// category per payee key (`KashoSettings.payeeCategories`), applied to
/// money out the way the activity list does. [toLocal] turns the stored UTC
/// instant into the phone's time (injectable for tests). Ignored entries
/// (duplicates, dismissed alerts) are not money and are left out.
String paymentsCsv(
  List<LedgerTransaction> transactions, {
  required Map<String, String> accountNames,
  required Map<String, String> payeeCategories,
  DateTime Function(DateTime utc) toLocal = _toLocal,
}) {
  final out = StringBuffer('$csvHeader\r\n');
  for (final t in transactions) {
    if (!t.isCounted) continue;
    final at = toLocal(t.timestamp);
    final payee = t.merchant ?? t.counterpartyName;
    final category =
        t.type == TxnType.transfer || t.direction == TxnDirection.credit
        ? null
        : payeeCategories[payeeKeyOf(t.merchant) ?? ''];
    final fields = [
      t.date.toString(),
      '${_two(at.hour)}:${_two(at.minute)}',
      _type(t),
      csvAmount(t.amount),
      _text(accountNames[t.accountId] ?? ''),
      _text(payee ?? ''),
      _text(category ?? ''),
      switch (t.source) {
        TxnSource.manual => 'typed',
        TxnSource.notification => 'bank alert',
      },
    ];
    out
      ..write(fields.map(_quote).join(','))
      ..write('\r\n');
  }
  return out.toString();
}

/// Every counted entry in [transactions], as [paymentsCsv].
Future<String> exportPaymentsCsv({
  required TransactionRepository transactions,
  required AccountRepository accounts,
  required Map<String, String> payeeCategories,
}) async {
  final all = await transactions.between(
    CalendarDate(1900, 1, 1),
    CalendarDate(9999, 12, 31),
  );
  return paymentsCsv(
    all,
    accountNames: {for (final a in await accounts.all()) a.id: a.name},
    payeeCategories: payeeCategories,
  );
}

/// The file name "Export payments" suggests for [day]:
/// `kasho-payments-YYYY-MM-DD.csv`.
String paymentsCsvFileName(DateTime day) =>
    'kasho-payments-${day.year.toString().padLeft(4, '0')}-'
    '${_two(day.month)}-${_two(day.day)}.csv';

/// [amount] as rupees with two-digit paise, e.g. `1234.50`; `-` before a
/// negative amount.
String csvAmount(Money amount) {
  final p = amount.paise;
  final abs = p.abs();
  return '${p < 0 ? '-' : ''}${abs ~/ 100}.${_two(abs % 100)}';
}

String _type(LedgerTransaction t) => switch (t.type) {
  TxnType.spend => 'spend',
  TxnType.income => 'income',
  TxnType.salary => 'salary',
  TxnType.refund => 'refund',
  TxnType.transfer =>
    t.direction == TxnDirection.debit ? 'transfer out' : 'transfer in',
  TxnType.goalSaving => 'goal saving',
  TxnType.goalSpending => 'goal spending',
  TxnType.fixedCostPayment => 'bill',
  TxnType.lent => 'lent',
  TxnType.lentRepaid => 'lent repaid',
  TxnType.borrowed => 'borrowed',
  TxnType.borrowedRepaid => 'borrowed repaid',
};

/// A spreadsheet would run a text field that starts like a formula
/// (`=`, `+`, `-`, `@`): a payee name from a bank alert must stay text.
String _text(String s) => s.isNotEmpty && '=+-@\t\r'.contains(s[0]) ? "'$s" : s;

String _quote(String field) => field.contains(RegExp('[",\r\n]'))
    ? '"${field.replaceAll('"', '""')}"'
    : field;

String _two(int n) => n.toString().padLeft(2, '0');

DateTime _toLocal(DateTime utc) => utc.toLocal();
