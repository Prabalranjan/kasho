// WP 1e-02: "Export payments (CSV)".

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/backup/csv_export.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../../fixtures/persona_a.dart';

List<String> linesOf(String csv) {
  expect(csv, endsWith('\r\n'), reason: 'RFC 4180 line ends');
  return csv.substring(0, csv.length - 2).split('\r\n');
}

void main() {
  final names = {
    PersonaA.hdfcId: 'HDFC Salary',
    PersonaA.hdfcCardId: 'HDFC Card',
    PersonaA.cashId: 'Cash',
  };
  DateTime utc(DateTime d) => d;

  test('₹1,234.50 is 1234.50; a payee with a comma is quoted', () {
    final ledger = PersonaALedger()
      ..spend(
        const Money.paise(123450),
        on: PersonaA.dec(6),
        merchant: 'Ravi, Kumar',
      );
    final lines = linesOf(
      paymentsCsv(
        ledger.transactions,
        accountNames: names,
        payeeCategories: const {},
        toLocal: utc,
      ),
    );
    expect(lines.first, 'date,time,type,amount,account,payee,category,source');
    final t = ledger.transactions.single;
    final time =
        '${t.timestamp.hour.toString().padLeft(2, '0')}:'
        '${t.timestamp.minute.toString().padLeft(2, '0')}';
    expect(
      lines[1],
      '2026-12-06,$time,spend,1234.50,HDFC Salary,"Ravi, Kumar",,typed',
    );
  });

  test('amounts keep their paise exactly', () {
    expect(csvAmount(const Money.paise(5)), '0.05');
    expect(csvAmount(const Money.paise(100)), '1.00');
    expect(csvAmount(const Money.paise(7800000)), '78000.00');
    expect(csvAmount(const Money.paise(-1250)), '-12.50');
  });

  test('one row per counted entry; categories from payee answers', () {
    final ledger = PersonaALedger()
      ..salary(PersonaA.dec(5))
      ..spend(const Money.rupees(240), on: PersonaA.dec(5), merchant: 'Swiggy')
      ..cardSwipe(const Money.rupees(999), on: PersonaA.dec(6))
      ..spend(
        const Money.rupees(70),
        on: PersonaA.dec(6),
        merchant: 'Tea "stall"',
        source: TxnSource.notification,
      )
      ..spend(
        const Money.rupees(70),
        on: PersonaA.dec(6),
        status: TxnStatus.ignored,
      );
    final lines = linesOf(
      paymentsCsv(
        ledger.transactions,
        accountNames: names,
        payeeCategories: const {'swiggy': 'Food', 'salary': 'Never'},
        toLocal: utc,
      ),
    );
    expect(lines, hasLength(1 + 4), reason: 'the ignored one is not money');
    expect(lines[1], contains(',salary,78000.00,HDFC Salary,Salary,,typed'));
    expect(lines[2], endsWith(',spend,240.00,HDFC Salary,Swiggy,Food,typed'));
    expect(lines[3], endsWith(',spend,999.00,HDFC Card,,,typed'));
    expect(lines[4], endsWith(',"Tea ""stall""",,bank alert'));
  });

  test('a payee that looks like a formula stays text', () {
    final ledger = PersonaALedger()
      ..spend(
        const Money.rupees(1),
        on: PersonaA.dec(6),
        merchant: '=HYPERLINK("x")',
      );
    final lines = linesOf(
      paymentsCsv(
        ledger.transactions,
        accountNames: names,
        payeeCategories: const {},
        toLocal: utc,
      ),
    );
    expect(lines[1], contains(',"\'=HYPERLINK(""x"")",'));
  });

  test('transfers say which way', () {
    final out = LedgerTransaction(
      id: 'a',
      accountId: PersonaA.hdfcId,
      amount: const Money.rupees(500),
      direction: TxnDirection.debit,
      type: TxnType.transfer,
      date: PersonaA.dec(7),
      timestamp: DateTime.utc(2026, 12, 7, 8, 5),
      source: TxnSource.manual,
      transferPairId: 'b',
    );
    final csv = paymentsCsv(
      [out],
      accountNames: names,
      payeeCategories: const {},
      toLocal: utc,
    );
    expect(
      linesOf(csv)[1],
      '2026-12-07,08:05,transfer out,500.00,HDFC Salary,,,typed',
    );
  });

  test('file name', () {
    expect(
      paymentsCsvFileName(DateTime(2026, 1, 9)),
      'kasho-payments-2026-01-09.csv',
    );
  });

  test('exports every entry in the database', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final s = KashoServices(db);
    for (final a in PersonaA.accounts()) {
      await s.accounts.upsert(a);
    }
    final ledger = PersonaALedger()
      ..salary(PersonaA.dec(5))
      ..spendEveryDay(
        total: const Money.rupees(17000),
        from: PersonaA.dec(5),
        through: PersonaA.dec(13),
      );
    for (final t in ledger.transactions) {
      await s.transactions.upsert(t);
    }
    final csv = await exportPaymentsCsv(
      transactions: s.transactions,
      accounts: s.accounts,
      payeeCategories: const {},
    );
    final lines = linesOf(csv);
    expect(lines, hasLength(1 + ledger.transactions.length));
    // ₹17,000 over 9 days: ₹1,888 × 8 + ₹1,896 (PersonaALedger).
    expect(lines.where((l) => l.contains(',spend,1888.00,')), hasLength(8));
    expect(lines.where((l) => l.contains(',spend,1896.00,')), hasLength(1));
  });
}
