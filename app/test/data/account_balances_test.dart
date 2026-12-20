// AccountRepository.balancesAt (backlog B-03): start-of-cycle balances for
// the truth check, summed in SQL.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support/fixtures.dart';

void main() {
  late KashoDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txns;

  final jan5 = CalendarDate(2027, 1, 5);
  final card = Account(
    id: 'card',
    name: 'HDFC Card',
    kind: AccountKind.creditCard,
    openingBalance: const Money.rupees(3000),
    openedOn: dec5,
  );

  LedgerTransaction credit(String id, String account, CalendarDate on, int r) =>
      LedgerTransaction(
        id: id,
        accountId: account,
        amount: Money.rupees(r),
        direction: TxnDirection.credit,
        type: TxnType.income,
        date: on,
        timestamp: DateTime.utc(on.year, on.month, on.day, 9),
        source: TxnSource.manual,
      );

  setUp(() async {
    db = openTestDatabase();
    accounts = DriftAccountRepository(db);
    txns = DriftTransactionRepository(db);
    await accounts.upsert(hdfc()); // opening ₹20,000 on Dec 5
    await accounts.upsert(card); // owes ₹3,000 on Dec 5
  });
  tearDown(() => db.close());

  test('opening + credits − debits before the day', () async {
    await txns.upsert(credit('sal', 'hdfc', dec5, 78000));
    await txns.upsert(spend('s1', CalendarDate(2026, 12, 20), rupees: 30000));
    await txns.upsert(
      spend('ign', dec5, rupees: 999, status: TxnStatus.ignored),
    );
    await txns.upsert(spend('on-day', jan5, rupees: 500));
    await txns.upsert(
      spend('pre', CalendarDate(2026, 12, 1), rupees: 700),
    ); // history before tracking: already inside the opening balance
    expect(
      (await accounts.balancesAt(jan5))['hdfc'],
      const Money.rupees(68000),
    );
  });

  test('a card balance is what is owed: swipes add, payments reduce', () async {
    await txns.upsert(spend('swipe', dec5, rupees: 2000, accountId: 'card'));
    await txns.upsert(credit('pay', 'card', CalendarDate(2026, 12, 20), 3000));
    expect((await accounts.balancesAt(jan5))['card'], const Money.rupees(2000));
  });

  test('accounts opened on or after the day are left out', () async {
    await accounts.upsert(hdfc(id: 'new'));
    final balances = await accounts.balancesAt(dec5);
    expect(balances.keys, isEmpty, reason: 'all opened on Dec 5');
    expect((await accounts.balancesAt(dec5.addDays(1))).keys.toSet(), {
      'hdfc',
      'card',
      'new',
    });
  });

  test('keeps paise exact', () async {
    await txns.upsert(
      LedgerTransaction(
        id: 'p',
        accountId: 'hdfc',
        amount: const Money.paise(1),
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: dec5,
        timestamp: DateTime.utc(2026, 12, 5),
        source: TxnSource.manual,
      ),
    );
    expect(
      (await accounts.balancesAt(jan5))['hdfc'],
      const Money.paise(1999999),
    );
  });
}
