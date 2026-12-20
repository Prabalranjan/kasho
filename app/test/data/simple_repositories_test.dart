import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';

import 'support/fixtures.dart';

void main() {
  late KashoDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('DailySnapshotRepository (ADR-0005)', () {
    test('returns null for an unknown day', () async {
      final repo = DriftDailySnapshotRepository(db);
      expect(await repo.allowanceFor(dec5), isNull);
    });

    test('saveIfAbsent never overwrites (A-01 ₹1,669, then ₹943)', () async {
      final repo = DriftDailySnapshotRepository(db);
      await repo.saveIfAbsent(dec5, const Money.rupees(1669));
      await repo.saveIfAbsent(dec5, const Money.rupees(943));
      await repo.saveIfAbsent(dec5, Money.zero);
      expect(await repo.allowanceFor(dec5), const Money.rupees(1669));

      final dec14 = CalendarDate(2026, 12, 14);
      await repo.saveIfAbsent(dec14, const Money.rupees(943));
      expect(await repo.allowanceFor(dec14), const Money.rupees(943));
      expect(await repo.allowanceFor(dec5), const Money.rupees(1669));
    });

    test('concurrent saves keep exactly the first committed value', () async {
      final repo = DriftDailySnapshotRepository(db);
      await Future.wait([
        for (var i = 1; i <= 20; i++) repo.saveIfAbsent(dec5, Money.rupees(i)),
      ]);
      final rows = await db.select(db.dailySnapshots).get();
      expect(rows, hasLength(1));
      expect(await repo.allowanceFor(dec5), const Money.rupees(1));
    });

    test('stores paise exactly, including zero', () async {
      final repo = DriftDailySnapshotRepository(db);
      await repo.saveIfAbsent(dec5, const Money.paise(166999));
      await repo.saveIfAbsent(dec5.addDays(1), Money.zero);
      expect(await repo.allowanceFor(dec5), const Money.paise(166999));
      expect(await repo.allowanceFor(dec5.addDays(1)), Money.zero);
    });
  });

  group('SettingsRepository', () {
    test('read missing, write, overwrite', () async {
      final repo = DriftSettingsRepository(db);
      expect(await repo.read('salaryDay'), isNull);
      await repo.write('salaryDay', '5');
      expect(await repo.read('salaryDay'), '5');
      await repo.write('salaryDay', '6');
      expect(await repo.read('salaryDay'), '6');
      await repo.write('empty', '');
      expect(await repo.read('empty'), '');
    });
  });

  group('FixedCostRepository', () {
    test('active() is ordered by due day', () async {
      final repo = DriftFixedCostRepository(db);
      await DriftAccountRepository(db).upsert(hdfc());
      await repo.upsert(
        const FixedCost(
          id: 'claude',
          name: 'Claude',
          minAmount: Money.rupees(2000),
          maxAmount: Money.rupees(2000),
          dueDayOfMonth: 25,
        ),
      );
      await repo.upsert(emi());
      expect((await repo.active()).map((c) => c.id), ['emi', 'claude']);
    });

    test('rejects min > max, negative min and bad due day', () {
      final repo = DriftFixedCostRepository(db);
      for (final bad in [
        const FixedCost(
          id: 'x',
          name: 'x',
          minAmount: Money.rupees(2),
          maxAmount: Money.rupees(1),
          dueDayOfMonth: 1,
        ),
        const FixedCost(
          id: 'x',
          name: 'x',
          minAmount: Money.paise(-1),
          maxAmount: Money.rupees(1),
          dueDayOfMonth: 1,
        ),
        const FixedCost(
          id: 'x',
          name: 'x',
          minAmount: Money.zero,
          maxAmount: Money.zero,
          dueDayOfMonth: 0,
        ),
        const FixedCost(
          id: 'x',
          name: 'x',
          minAmount: Money.zero,
          maxAmount: Money.zero,
          dueDayOfMonth: 32,
        ),
      ]) {
        expect(() => repo.upsert(bad), throwsArgumentError);
      }
    });

    test('enforces the account foreign key', () async {
      await expectLater(
        DriftFixedCostRepository(db).upsert(emi()),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
