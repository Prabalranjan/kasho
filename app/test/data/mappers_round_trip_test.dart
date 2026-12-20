// Round-trip tests: every entity, every enum value, every nullable field
// both null and set, through the real repositories and SQLite.
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support/fixtures.dart';

void expectAccount(Account actual, Account expected) {
  expect(actual.id, expected.id);
  expect(actual.name, expected.name);
  expect(actual.kind, expected.kind);
  expect(actual.openingBalance, expected.openingBalance);
  expect(actual.openedOn, expected.openedOn);
  expect(actual.billDay, expected.billDay);
  expect(actual.dueDay, expected.dueDay);
  expect(actual.isArchived, expected.isArchived);
}

void expectTxn(LedgerTransaction actual, LedgerTransaction expected) {
  expect(actual.id, expected.id);
  expect(actual.accountId, expected.accountId);
  expect(actual.amount, expected.amount);
  expect(actual.direction, expected.direction);
  expect(actual.type, expected.type);
  expect(actual.date, expected.date);
  expect(actual.timestamp.isAtSameMomentAs(expected.timestamp), isTrue);
  expect(actual.source, expected.source);
  expect(actual.status, expected.status);
  expect(actual.categoryId, expected.categoryId);
  expect(actual.merchant, expected.merchant);
  expect(actual.note, expected.note);
  expect(actual.goalId, expected.goalId);
  expect(actual.fixedCostId, expected.fixedCostId);
  expect(actual.transferPairId, expected.transferPairId);
  expect(actual.refundOfId, expected.refundOfId);
  expect(actual.counterpartyName, expected.counterpartyName);
}

void expectGoal(Goal actual, Goal expected) {
  expect(actual.id, expected.id);
  expect(actual.name, expected.name);
  expect(actual.kind, expected.kind);
  expect(actual.priority, expected.priority);
  expect(actual.createdOn, expected.createdOn);
  expect(actual.targetMin, expected.targetMin);
  expect(actual.targetMax, expected.targetMax);
  expect(actual.recurringAmount, expected.recurringAmount);
  expect(actual.deadline, expected.deadline);
  expect(actual.savingStyle, expected.savingStyle);
  expect(actual.isSurprise, expected.isSurprise);
  expect(actual.status, expected.status);
  expect(actual.emoji, expected.emoji);
}

void expectFixedCost(FixedCost actual, FixedCost expected) {
  expect(actual.id, expected.id);
  expect(actual.name, expected.name);
  expect(actual.minAmount, expected.minAmount);
  expect(actual.maxAmount, expected.maxAmount);
  expect(actual.dueDayOfMonth, expected.dueDayOfMonth);
  expect(actual.accountId, expected.accountId);
  expect(actual.isActive, expected.isActive);
}

void main() {
  late KashoDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('Account', () {
    test('every kind, nullable fields null and set', () async {
      final repo = DriftAccountRepository(db);
      final expected = <Account>[
        for (final kind in AccountKind.values) ...[
          Account(
            id: '${kind.name}-min',
            name: 'Min ${kind.name}',
            kind: kind,
            openingBalance: Money.zero,
            openedOn: dec5,
          ),
          Account(
            id: '${kind.name}-full',
            name: 'Full ${kind.name} ₹ हिंदी',
            kind: kind,
            openingBalance: const Money.paise(123456789),
            openedOn: CalendarDate(2027, 2, 28),
            billDay: 28,
            dueDay: 3,
            isArchived: true,
          ),
        ],
        // A negative opening balance (overdrawn) must survive too.
        Account(
          id: 'overdrawn',
          name: 'Overdrawn',
          kind: AccountKind.bank,
          openingBalance: const Money.paise(-1),
          openedOn: dec5,
        ),
      ];
      for (final a in expected) {
        await repo.upsert(a);
      }
      final byId = {for (final a in await repo.all()) a.id: a};
      expect(byId.length, expected.length);
      for (final e in expected) {
        expectAccount(byId[e.id]!, e);
      }
    });

    test('upsert updates in place', () async {
      final repo = DriftAccountRepository(db);
      await repo.upsert(hdfc());
      await repo.upsert(
        Account(
          id: 'hdfc',
          name: 'Renamed',
          kind: AccountKind.wallet,
          openingBalance: const Money.rupees(1),
          openedOn: dec5,
          isArchived: true,
        ),
      );
      final all = await repo.all();
      expect(all, hasLength(1));
      expect(all.single.name, 'Renamed');
      expect(all.single.kind, AccountKind.wallet);
      expect(all.single.isArchived, isTrue);
    });
  });

  group('LedgerTransaction', () {
    setUp(() async {
      await DriftAccountRepository(db).upsert(hdfc());
      await DriftGoalRepository(db).upsert(savingsGoal());
      await DriftFixedCostRepository(db).upsert(emi());
    });

    test('every type, direction, source and status', () async {
      final repo = DriftTransactionRepository(db);
      final expected = <LedgerTransaction>[];
      var n = 0;
      for (final type in TxnType.values) {
        for (final direction in TxnDirection.values) {
          for (final source in TxnSource.values) {
            for (final status in TxnStatus.values) {
              n++;
              expected.add(
                LedgerTransaction(
                  id: 't$n',
                  accountId: 'hdfc',
                  amount: Money.paise(n),
                  direction: direction,
                  type: type,
                  date: dec5.addDays(n % 7),
                  timestamp: DateTime.utc(2026, 12, 5, 10, 0, n, n, n),
                  source: source,
                  status: status,
                ),
              );
            }
          }
        }
      }
      for (final t in expected) {
        await repo.upsert(t);
      }
      final got = {
        for (final t in await repo.between(dec5, dec5.addDays(7))) t.id: t,
      };
      expect(got.length, expected.length);
      for (final e in expected) {
        expectTxn(got[e.id]!, e);
      }
    });

    test('all nullable fields set, microsecond timestamp kept', () async {
      final repo = DriftTransactionRepository(db);
      final local = DateTime(2026, 12, 5, 23, 59, 59, 999, 999);
      final full = LedgerTransaction(
        id: 'full',
        accountId: 'hdfc',
        amount: const Money.paise(4200050),
        direction: TxnDirection.credit,
        type: TxnType.goalSpending,
        date: dec5,
        timestamp: local,
        source: TxnSource.notification,
        status: TxnStatus.needsReview,
        categoryId: 'food',
        merchant: "Domino's \"Pizza\"",
        note: 'line1\nline2 😀',
        goalId: 'savings',
        fixedCostId: 'emi',
        transferPairId: 'other-leg',
        refundOfId: 'orig',
        counterpartyName: 'Ravi',
      );
      await repo.upsert(full);
      final got = (await repo.between(dec5, dec5)).single;
      expectTxn(got, full);
      expect(got.timestamp.isUtc, isTrue);
      expect(
        got.timestamp.microsecondsSinceEpoch,
        local.microsecondsSinceEpoch,
      );
    });
  });

  group('FixedCost', () {
    test('fixed and variable, account null and set, inactive', () async {
      await DriftAccountRepository(db).upsert(hdfc());
      final repo = DriftFixedCostRepository(db);
      final expected = [
        emi(),
        const FixedCost(
          id: 'netflix',
          name: 'Netflix',
          minAmount: Money.rupees(499),
          maxAmount: Money.rupees(499),
          dueDayOfMonth: 10,
        ),
        const FixedCost(
          id: 'zero',
          name: 'Free tier',
          minAmount: Money.zero,
          maxAmount: Money.zero,
          dueDayOfMonth: 31,
        ),
      ];
      for (final c in expected) {
        await repo.upsert(c);
      }
      final byId = {for (final c in await repo.active()) c.id: c};
      for (final e in expected) {
        expectFixedCost(byId[e.id]!, e);
      }
      expect(byId['emi']!.isVariable, isTrue);

      await repo.upsert(
        const FixedCost(
          id: 'netflix',
          name: 'Netflix',
          minAmount: Money.rupees(499),
          maxAmount: Money.rupees(499),
          dueDayOfMonth: 10,
          isActive: false,
        ),
      );
      final active = await repo.active();
      expect(active.map((c) => c.id), isNot(contains('netflix')));
      // The inactive row is kept, not deleted.
      final rows = await db.select(db.fixedCosts).get();
      expect(rows.where((r) => r.id == 'netflix').single.isActive, isFalse);
    });
  });

  group('Goal', () {
    test(
      'every kind, style and status; nullable fields null and set',
      () async {
        final repo = DriftGoalRepository(db);
        final expected = <Goal>[];
        var n = 0;
        for (final kind in GoalKind.values) {
          for (final style in SavingStyle.values) {
            for (final status in GoalStatus.values) {
              n++;
              expected.add(
                Goal(
                  id: 'g$n-min',
                  name: 'Goal $n',
                  kind: kind,
                  priority: n,
                  createdOn: dec5,
                  savingStyle: style,
                  status: status,
                ),
              );
              expected.add(
                Goal(
                  id: 'g$n-full',
                  name: 'Gift $n',
                  kind: kind,
                  priority: n,
                  createdOn: CalendarDate(2027, 1, 5),
                  targetMin: const Money.rupees(40000),
                  targetMax: const Money.paise(5000000),
                  recurringAmount: const Money.paise(1500001),
                  deadline: CalendarDate(2027, 5, 20),
                  savingStyle: style,
                  isSurprise: true,
                  status: status,
                  emoji: '🎁',
                ),
              );
            }
          }
        }
        for (final g in expected) {
          await repo.upsert(g);
        }
        final byId = {for (final g in await repo.all()) g.id: g};
        expect(byId.length, expected.length);
        for (final e in expected) {
          expectGoal(byId[e.id]!, e);
        }
        expect(byId['g1-full']!.publicName, '🎁');
      },
    );
  });
}
