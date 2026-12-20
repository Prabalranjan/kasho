import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'generated_migrations/schema.dart';
import 'support/fixtures.dart';

void main() {
  late KashoDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  test('schema version is 4', () async {
    expect(db.schemaVersion, 4);
    expect(KashoDatabase.latestSchemaVersion, 4);
    final row = await db.customSelect('PRAGMA user_version').getSingle();
    expect(row.read<int>('user_version'), 4);
  });

  for (final from in [1, 2, 3]) {
    test('v$from → v4 migration matches the v4 schema', () async {
      // v2: cycle-close tables (ADR-0010); v3: fixed_costs.active_from (B-18);
      // v4: capture_fingerprints (ADR-0012).
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(from);
      final migrated = KashoDatabase(schema.newConnection());
      await verifier.migrateAndValidate(migrated, 4);
      await migrated.close();
    });
  }

  test('v3 → v4 keeps every transaction and adds no fingerprints', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(3);
    schema.rawDatabase
      ..execute(
        'INSERT INTO accounts (id, name, kind, opening_balance_paise, '
        "opened_on, is_archived) VALUES ('hdfc', 'HDFC', 'bank', 100, "
        "'2026-12-05', 0)",
      )
      ..execute(
        'INSERT INTO transactions (id, account_id, amount_paise, direction, '
        'type, date, timestamp_us, source, status) VALUES '
        "('t1', 'hdfc', 5000, 'debit', 'spend', '2026-12-15', 0, 'manual', "
        "'confirmed')",
      );
    final migrated = KashoDatabase(schema.newConnection());
    await verifier.migrateAndValidate(migrated, 4);
    final txns = await migrated.select(migrated.transactions).get();
    expect(txns.single.id, 't1');
    expect(await migrated.select(migrated.captureFingerprints).get(), isEmpty);
    await migrated.close();
  });

  test('v2 → v3 gives existing bills the setup day as their start', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase
      ..execute(
        "INSERT INTO settings (key, value) VALUES ('tracking_start', "
        "'2026-12-14')",
      )
      ..execute(
        'INSERT INTO fixed_costs (id, name, min_paise, max_paise, '
        "due_day_of_month, is_active) VALUES ('bill-0', 'EMI', 800000, "
        '1200000, 10, 1)',
      );
    final migrated = KashoDatabase(schema.newConnection());
    await verifier.migrateAndValidate(migrated, 4);
    final bill = (await DriftFixedCostRepository(migrated).active()).single;
    expect(bill.activeFrom, CalendarDate(2026, 12, 14));
    await migrated.close();
  });

  test('created schema matches the Drift definitions', () async {
    // Compares the live sqlite_master against what the generated code expects
    // (tables, columns, types, constraints).
    await db.validateDatabaseSchema();
  });

  test('has exactly the expected tables', () async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    expect(rows.map((r) => r.read<String>('name')), [
      'accounts',
      'capture_fingerprints',
      'categories',
      'cycle_closes',
      'daily_snapshots',
      'fixed_costs',
      'goal_cycle_entries',
      'goals',
      'merchant_rules',
      'settings',
      'transactions',
    ]);
  });

  test('foreign keys are enabled', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.read<int>('foreign_keys'), 1);
  });

  test('money is INTEGER paise, dates ISO text, enums by name', () async {
    await DriftAccountRepository(db).upsert(hdfc());
    await DriftGoalRepository(db).upsert(savingsGoal());
    await DriftTransactionRepository(db).upsert(
      LedgerTransaction(
        id: 't',
        accountId: 'hdfc',
        amount: const Money.paise(166950),
        direction: TxnDirection.credit,
        type: TxnType.borrowedRepaid,
        date: CalendarDate(2027, 1, 4),
        timestamp: DateTime.utc(2027, 1, 4, 10),
        source: TxnSource.notification,
        status: TxnStatus.needsReview,
      ),
    );

    final txn = await db
        .customSelect(
          'SELECT amount_paise, typeof(amount_paise) AS t, date, direction, '
          'type, source, status FROM transactions',
        )
        .getSingle();
    expect(txn.data, {
      'amount_paise': 166950,
      't': 'integer',
      'date': '2027-01-04',
      'direction': 'credit',
      'type': 'borrowedRepaid',
      'source': 'notification',
      'status': 'needsReview',
    });

    final account = await db
        .customSelect('SELECT kind, opened_on FROM accounts')
        .getSingle();
    expect(account.data, {'kind': 'bank', 'opened_on': '2026-12-05'});

    final goal = await db
        .customSelect(
          'SELECT kind, saving_style, status, recurring_amount_paise, '
          'target_max_paise FROM goals',
        )
        .getSingle();
    expect(goal.data, {
      'kind': GoalKind.recurring.name,
      'saving_style': SavingStyle.virtual.name,
      'status': GoalStatus.active.name,
      'recurring_amount_paise': 1500000,
      'target_max_paise': null,
    });
  });

  test(
    'unknown enum names in storage fail loudly instead of guessing',
    () async {
      await DriftAccountRepository(db).upsert(hdfc());
      await db.customStatement("UPDATE accounts SET kind = 'crypto'");
      await expectLater(DriftAccountRepository(db).all(), throwsArgumentError);
    },
  );

  test('an upgrade with no migration step fails loudly', () async {
    // A v4 file opened by a build that claims v5 but has no 4 -> 5 step must
    // throw rather than run against a stale schema.
    final executor = NativeDatabase.memory(
      setup: (raw) => raw.execute('PRAGMA user_version = 4'),
    );
    final future = _FutureVersionDb(executor);
    await expectLater(
      future.customSelect('SELECT 1').get(),
      throwsA(
        isA<UnsupportedSchemaVersion>()
            .having((e) => e.from, 'from', 4)
            .having((e) => e.to, 'to', 5),
      ),
    );
    await future.close();
  });

  test('downgrade is refused', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) => raw.execute('PRAGMA user_version = 99'),
    );
    final newer = KashoDatabase(executor);
    await expectLater(
      newer.customSelect('SELECT 1').get(),
      throwsA(isA<UnsupportedSchemaVersion>()),
    );
    await newer.close();
  });
}

/// Pretends to be a later build with schema v5 but no migration step.
final class _FutureVersionDb extends KashoDatabase {
  _FutureVersionDb(super.executor);

  @override
  int get schemaVersion => 5;
}
