import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/data/database/kasho_database.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support/fixtures.dart';

LedgerTransaction leg(
  String id,
  String pairId,
  String accountId,
  TxnDirection direction,
) => LedgerTransaction(
  id: id,
  accountId: accountId,
  amount: const Money.rupees(2000),
  direction: direction,
  type: TxnType.transfer,
  date: dec5,
  timestamp: DateTime.utc(2026, 12, 5, 8),
  source: TxnSource.manual,
  transferPairId: pairId,
);

LedgerTransaction _salary(String id, CalendarDate date, TxnStatus status) =>
    LedgerTransaction(
      id: id,
      accountId: 'hdfc',
      amount: const Money.rupees(78000),
      direction: TxnDirection.credit,
      type: TxnType.salary,
      date: date,
      timestamp: DateTime.utc(date.year, date.month, date.day, 9),
      source: TxnSource.notification,
      status: status,
    );

void main() {
  late KashoDatabase db;
  late DriftTransactionRepository repo;

  setUp(() async {
    db = openTestDatabase();
    repo = DriftTransactionRepository(db);
    await DriftAccountRepository(db).upsert(hdfc());
    await DriftAccountRepository(db).upsert(
      Account(
        id: 'cash',
        name: 'Cash',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
        openedOn: dec5,
      ),
    );
  });
  tearDown(() => db.close());

  group('between', () {
    test('is inclusive on both ends and ordered by date, time, id', () async {
      await repo.upsert(spend('before', dec5.addDays(-1)));
      await repo.upsert(spend('b', dec5, at: DateTime.utc(2026, 12, 5, 9)));
      await repo.upsert(spend('a', dec5, at: DateTime.utc(2026, 12, 5, 9)));
      await repo.upsert(spend('early', dec5, at: DateTime.utc(2026, 12, 5, 1)));
      await repo.upsert(spend('end', dec5.addDays(30)));
      await repo.upsert(spend('after', dec5.addDays(31)));

      final got = await repo.between(dec5, dec5.addDays(30));
      expect(got.map((t) => t.id), ['early', 'a', 'b', 'end']);
    });

    test('works across a year boundary (ISO text ordering)', () async {
      await repo.upsert(spend('dec', CalendarDate(2026, 12, 31)));
      await repo.upsert(spend('jan', CalendarDate(2027, 1, 4)));
      await repo.upsert(spend('next', CalendarDate(2027, 1, 5)));
      final got = await repo.between(dec5, CalendarDate(2027, 1, 4));
      expect(got.map((t) => t.id), ['dec', 'jan']);
    });

    test(
      'returns ignored transactions too (caller filters isCounted)',
      () async {
        await repo.upsert(spend('x', dec5, status: TxnStatus.ignored));
        expect(await repo.between(dec5, dec5), hasLength(1));
      },
    );
  });

  test('watchBetween emits on change', () async {
    final stream = repo.watchBetween(dec5, dec5.addDays(1));
    final expectation = expectLater(
      stream.map((l) => l.map((t) => t.id).toList()),
      emitsInOrder([
        <String>[],
        ['s1'],
      ]),
    );
    await pumpEventQueue();
    await repo.upsert(spend('s1', dec5));
    await repo.upsert(spend('outside', dec5.addDays(5)));
    await expectation;
  });

  test('needingReview returns only needsReview', () async {
    await repo.upsert(spend('c', dec5));
    await repo.upsert(spend('r', dec5, status: TxnStatus.needsReview));
    await repo.upsert(spend('i', dec5, status: TxnStatus.ignored));
    expect((await repo.needingReview()).map((t) => t.id), ['r']);
  });

  test('upsert replaces by id and keeps raw_text_hash', () async {
    await repo.upsert(spend('s', dec5, rupees: 100));
    await (db.update(db.transactions)..where((t) => t.id.equals('s'))).write(
      const TransactionsCompanion(rawTextHash: Value('hash')),
    );
    await repo.upsert(spend('s', dec5, rupees: 250));
    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(1));
    expect(rows.single.amountPaise, const Money.rupees(250));
    expect(rows.single.rawTextHash, 'hash');
  });

  test('rejects zero or negative amounts (contract invariant)', () async {
    for (final paise in [0, -100]) {
      final bad = LedgerTransaction(
        id: 'bad',
        accountId: 'hdfc',
        amount: Money.paise(paise),
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: dec5,
        timestamp: DateTime.utc(2026),
        source: TxnSource.manual,
      );
      expect(() => repo.upsert(bad), throwsArgumentError);
    }
    // The CHECK constraint is a second line of defence.
    await expectLater(
      db.customStatement(
        'INSERT INTO transactions (id, account_id, amount_paise, direction, '
        'type, date, timestamp_us, source, status) VALUES '
        "('raw', 'hdfc', 0, 'debit', 'spend', '2026-12-05', 0, 'manual', "
        "'confirmed')",
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('enforces the account foreign key', () async {
    await expectLater(
      repo.upsert(spend('s', dec5, accountId: 'missing')),
      throwsA(isA<SqliteException>()),
    );
  });

  test('account upsert does not cascade-delete its transactions', () async {
    await repo.upsert(spend('s', dec5));
    await DriftAccountRepository(db).upsert(hdfc());
    expect(await repo.between(dec5, dec5), hasLength(1));
  });

  group('transfer pairs (A-11 ATM withdrawal)', () {
    final debit = leg('atm-out', 'atm-in', 'hdfc', TxnDirection.debit);
    final credit = leg('atm-in', 'atm-out', 'cash', TxnDirection.credit);

    test('inserts both legs', () async {
      await repo.upsertTransferPair(debit, credit);
      final got = await repo.between(dec5, dec5);
      expect(got.map((t) => t.id).toSet(), {'atm-out', 'atm-in'});
      expect(got.every((t) => t.type == TxnType.transfer), isTrue);
    });

    test('validates linkage and direction', () {
      expect(
        () => repo.upsertTransferPair(
          debit,
          leg('atm-in', 'wrong', 'cash', TxnDirection.credit),
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.upsertTransferPair(
          debit,
          leg('atm-in', 'atm-out', 'cash', TxnDirection.debit),
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.upsertTransferPair(
          leg('same', 'same', 'hdfc', TxnDirection.debit),
          leg('same', 'same', 'cash', TxnDirection.credit),
        ),
        throwsArgumentError,
      );
    });

    test('is atomic: a failing second leg writes nothing', () async {
      final orphan = leg('atm-in', 'atm-out', 'missing', TxnDirection.credit);
      await expectLater(
        repo.upsertTransferPair(debit, orphan),
        throwsA(isA<SqliteException>()),
      );
      expect(await repo.between(dec5, dec5), isEmpty);
    });

    test('delete removes both legs', () async {
      await repo.upsertTransferPair(debit, credit);
      await repo.upsert(spend('other', dec5));
      await repo.delete('atm-in');
      expect((await repo.between(dec5, dec5)).map((t) => t.id), ['other']);
    });
  });

  test('delete removes a single transaction; unknown id is a no-op', () async {
    await repo.upsert(spend('a', dec5));
    await repo.upsert(spend('b', dec5));
    await repo.delete('a');
    await repo.delete('does-not-exist');
    expect((await repo.between(dec5, dec5)).map((t) => t.id), ['b']);
  });

  test('salaries() returns every salary, any status, in date order', () async {
    await repo.upsert(
      _salary('jan', CalendarDate(2027, 1, 2), TxnStatus.confirmed),
    );
    await repo.upsert(_salary('dec', dec5, TxnStatus.ignored));
    await repo.upsert(spend('x', dec5));
    expect([for (final t in await repo.salaries()) t.id], ['dec', 'jan']);
  });
}
