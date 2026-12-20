// WP 1e-02: back up → erase → restore (ADR-0014), over the real database.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/backup/backup_crypto.dart';
import 'package:kasho/app/backup/backup_key.dart';
import 'package:kasho/app/backup/backup_service.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:path/path.dart' as p;

import '../../data/generated_migrations/schema.dart';
import '../../data/support/fixtures.dart' show openTestDatabase;
import '../../fixtures/persona_a.dart';
import 'backup_crypto_test.dart' show fastCrypto, throwsBackup;
import 'fake_backup_key_bridge.dart';

const _pass = 'purse-and-paise';

/// Every row of every table, sorted, as raw SQL values.
Future<Map<String, List<String>>> rowsOf(KashoDatabase db) async {
  final out = <String, List<String>>{};
  for (final table in db.allTables) {
    final name = table.actualTableName;
    final rows = await db.customSelect('SELECT * FROM "$name"').get();
    out[name] = [for (final r in rows) jsonEncode(r.data)]..sort();
  }
  return out;
}

BackupService serviceOf(KashoDatabase db) => BackupService(
  db,
  now: () => DateTime.utc(2026, 12, 14, 9, 30),
  crypto: fastCrypto(),
);

/// Persona A on Dec 14: salary, ₹17,000 spent Dec 5–13, Savings + the NYE
/// trip created that day (A-15).
Future<void> seedPersonaA(KashoServices s, KashoProfile profile) async {
  for (final a in PersonaA.accounts()) {
    await s.accounts.upsert(a);
  }
  for (final c in PersonaA.fixedCosts()) {
    await s.fixedCosts.upsert(c);
  }
  await s.goals.upsert(PersonaA.savingsGoal());
  await s.goals.upsert(PersonaA.nyeTripGoal());
  final ledger = PersonaALedger()..salary(PersonaA.dec(5));
  ledger.spendEveryDay(
    total: const Money.rupees(17000),
    from: PersonaA.dec(5),
    through: PersonaA.dec(13),
  );
  for (final t in ledger.transactions) {
    await s.transactions.upsert(t);
  }
  await s.settings.save(profile);
  await s.settings.setHideAmounts(false);
  await s.settings.setPayeeCategories({'swiggy': 'Food'});
}

extension on KashoSettings {
  Future<void> setPayeeCategories(Map<String, String> all) async {
    for (final MapEntry(:key, :value) in all.entries) {
      await setPayeeCategory(key, value);
    }
  }
}

/// Rows in the tables Persona A's setup leaves empty, written as raw SQL
/// so every table is covered (closes, carry-overs, fingerprints, rules).
Future<void> seedOtherTables(KashoDatabase db) async {
  for (final sql in [
    "INSERT INTO categories (id, name, icon) VALUES ('food', 'Food', NULL)",
    'INSERT INTO merchant_rules (pattern, category_id, learned_from_user) '
        "VALUES ('swiggy', 'food', 1)",
    'INSERT INTO cycle_closes (cycle_start, cycle_end, closed_on, '
        'leftover_paise, leftover_goal_id, leftover_to_goal_paise, '
        'carried_over_paise, decided_on) VALUES '
        "('2026-11-05', '2026-12-04', '2026-12-05', 123450, 'savings', "
        "123450, 0, '2026-12-05')",
    'INSERT INTO goal_cycle_entries (cycle_start, goal_id, '
        'saved_before_paise, credited_paise, spent_paise, released_paise) '
        "VALUES ('2026-11-05', 'savings', 0, 1500000, 0, 0)",
    'INSERT INTO capture_fingerprints (text_hash, ref_hash, key_hash, '
        'package_name, posted_at_us, amount_paise, direction, kind, '
        'account_hint, transaction_id, review_reason) VALUES '
        "('h1', NULL, NULL, 'com.bank', 1765700000000000, 25000, 'debit', "
        "'spend', 'hdfc', NULL, NULL)",
  ]) {
    await db.customStatement(sql);
  }
}

void main() {
  final profile = KashoProfile(
    salaryDay: 5,
    expectedSalary: const Money.rupees(78000),
    trackingStart: PersonaA.dec(5),
    firstCycleAlreadyPaid: false,
  );
  final dec14 = PersonaA.dec(14);

  HomeController homeOf(KashoServices s) => s.home(
    profile,
    today: () => dec14,
    now: () => DateTime.utc(2026, 12, 14, 12),
  );

  Future<Money> todaysLimit(KashoServices s) async {
    final home = homeOf(s);
    await home.refresh();
    final state = home.state;
    home.dispose();
    return switch (state) {
      HomeReady(:final snapshot) => snapshot.day.allowance,
      final other => fail('expected ready, got $other'),
    };
  }

  group('round trip', () {
    late KashoDatabase db;
    late KashoServices services;

    setUp(() async {
      db = openTestDatabase();
      services = KashoServices(db);
      await seedPersonaA(services, profile);
    });
    tearDown(() => db.close());

    test('a version 2 file (Password Manager secret) round-trips; a '
        'version 1 file (typed password) still restores', () async {
      final before = await rowsOf(db);
      final secret = BackupKeyManager(
        auth: FakeAuth(),
        bridge: FakeBackupKeyBridge(),
      ).generate();
      final v2 = await serviceOf(db).create(secret, managedKey: true);
      final v1 = await serviceOf(db).create(_pass);
      expect(BackupCrypto.versionOf(v2), backupFormatManagedKey);
      expect(BackupCrypto.versionOf(v1), backupFormatVersion);
      for (final (file, key) in [(v2, secret), (v1, _pass)]) {
        await services.eraseAll();
        await serviceOf(db).restore(file, key);
        expect(await rowsOf(db), before);
      }
      await services.eraseAll();
      expect(
        serviceOf(db).restore(v2, _pass),
        throwsBackup(BackupError.wrongPassphrase),
      );
    });

    test('Persona A: back up → erase → restore keeps every row and '
        "today's ₹943 to the paise", () async {
      // A-15 golden: floor(20,754 ÷ 22) = ₹943, fixed for Dec 14.
      expect(await todaysLimit(services), const Money.rupees(943));
      await seedOtherTables(db);
      final before = await rowsOf(db);
      for (final table in before.keys) {
        expect(before[table], isNotEmpty, reason: '$table has rows');
      }

      final file = await serviceOf(db).create(_pass);
      await services.eraseAll();
      expect((await rowsOf(db)).values.every((r) => r.isEmpty), isTrue);

      await serviceOf(db).restore(file, _pass);

      expect(await rowsOf(db), before, reason: 'row for row');
      expect(await services.settings.load(), isNotNull);
      expect(await todaysLimit(services), const Money.rupees(943));
      // Not just the saved snapshot: the engine gets the same from the
      // restored ledger.
      await services.snapshots.forget(dec14);
      expect(await todaysLimit(services), const Money.rupees(943));
    });

    test('a wrong passphrase changes nothing', () async {
      final file = await serviceOf(db).create(_pass);
      await services.transactions.upsert(
        PersonaALedger().spend(const Money.rupees(50), on: dec14),
      );
      final before = await rowsOf(db);
      await expectLater(
        serviceOf(db).restore(file, 'not-the-passphrase'),
        throwsBackup(BackupError.wrongPassphrase),
      );
      expect(await rowsOf(db), before);
    });

    test(
      'a truncated or changed file is damaged and changes nothing',
      () async {
        final file = await serviceOf(db).create(_pass);
        final before = await rowsOf(db);
        await expectLater(
          serviceOf(db).restore(file.sublist(0, file.length - 10), _pass),
          throwsBackup(BackupError.damaged),
        );
        final flipped = Uint8List.fromList(file)..[file.length ~/ 2] ^= 0x40;
        await expectLater(
          serviceOf(db).restore(flipped, _pass),
          throwsBackup(BackupError.damaged),
        );
        expect(await rowsOf(db), before);
      },
    );

    test('money is integer paise in the plaintext', () async {
      final content = await serviceOf(db).read();
      final accounts = content.tables['accounts']!;
      final i = accounts.columns.indexOf('opening_balance_paise');
      expect(accounts.rows.map((r) => r[i]), everyElement(isA<int>()));
      expect(content.schemaVersion, KashoDatabase.latestSchemaVersion);
      expect(content.createdAt, '2026-12-14T09:30:00.000Z');
      expect(content.tables.containsKey('settings'), isFalse);
      expect(content.settings['salary_day'], '5');
    });

    test('the lock setting is this phone’s: never backed up, kept on '
        'restore', () async {
      await services.settings.setLockEnabled(true);
      final file = await serviceOf(db).create(_pass);
      final clear = await fastCrypto().open(file, _pass);
      expect(utf8.decode(clear), isNot(contains(KashoSettings.lockKey)));

      await services.settings.setLockEnabled(false);
      await serviceOf(db).restore(file, _pass);
      expect(await services.settings.lockEnabled(), isFalse);

      await services.settings.setLockEnabled(true);
      await serviceOf(db).restore(file, _pass);
      expect(await services.settings.lockEnabled(), isTrue);
    });

    test('a passphrase under 8 characters is refused', () {
      expect(serviceOf(db).create('short'), throwsArgumentError);
    });

    test('a backup from a newer Kasho is refused, nothing changed', () async {
      final before = await rowsOf(db);
      final content = (await serviceOf(db).read()).toJson()
        ..['schemaVersion'] = KashoDatabase.latestSchemaVersion + 1;
      final file = await fastCrypto().seal(
        utf8.encode(jsonEncode(content)),
        _pass,
      );
      await expectLater(
        serviceOf(db).restore(file, _pass),
        throwsBackup(BackupError.newerVersion),
      );
      expect(await rowsOf(db), before);
    });

    test('rows the schema refuses are damaged and roll back', () async {
      final before = await rowsOf(db);
      final good = (await serviceOf(db).read()).toJson();
      Future<void> refused(Map<String, Object?> json) async {
        final file = await fastCrypto().seal(
          utf8.encode(jsonEncode(json)),
          _pass,
        );
        await expectLater(
          serviceOf(db).restore(file, _pass),
          throwsBackup(BackupError.damaged),
        );
        expect(await rowsOf(db), before);
      }

      // A payment from an account that isn't there (foreign key).
      await refused(
        jsonDecode(jsonEncode(good)) as Map<String, Object?>
          ..['tables'] = {
            ...(good['tables']! as Map),
            'accounts': {
              'columns': ['id'],
              'rows': <Object?>[],
            },
          },
      );
      // A table this app doesn't have.
      await refused({
        ...good,
        'tables': {
          'nope': {
            'columns': ['id'],
            'rows': [
              [1],
            ],
          },
        },
      });
      // Not JSON of the right shape.
      await refused({...good, 'tables': 'everything'});
      await refused({...good, 'kasho': 'other'});
      final file = await fastCrypto().seal(utf8.encode('not json'), _pass);
      await expectLater(
        serviceOf(db).restore(file, _pass),
        throwsBackup(BackupError.damaged),
      );
    });

    test('file name', () {
      expect(
        BackupService.fileName(DateTime(2026, 12, 4)),
        'kasho-backup-2026-12-04.kasho',
      );
    });
  });

  test('an older backup (schema v2) restores through the normal '
      'migrations', () async {
    // A v2 database as an older Kasho had it, backed up by hand.
    final verifier = SchemaVerifier(GeneratedHelper());
    final v2 = (await verifier.schemaAt(2)).rawDatabase;
    final schema = [
      for (final row in v2.select(
        "SELECT sql FROM sqlite_master WHERE type IN ('table', 'index') "
        "AND sql IS NOT NULL AND name NOT LIKE 'sqlite_%'",
      ))
        row['sql'] as String,
    ];
    v2.close();
    final old = {
      'kasho': 'backup',
      'schemaVersion': 2,
      'createdAt': '2026-12-01T00:00:00.000Z',
      'schema': schema,
      'tables': {
        'accounts': {
          'columns': [
            'id',
            'name',
            'kind',
            'opening_balance_paise',
            'opened_on',
            'is_archived',
          ],
          'rows': [
            ['hdfc', 'HDFC', 'bank', 2000000, '2026-12-14', 0],
          ],
        },
        'fixed_costs': {
          'columns': [
            'id',
            'name',
            'min_paise',
            'max_paise',
            'due_day_of_month',
            'is_active',
          ],
          'rows': [
            ['bill-0', 'EMI', 800000, 1200000, 10, 1],
          ],
        },
      },
      'settings': {'tracking_start': '2026-12-14'},
    };
    final file = await fastCrypto().seal(utf8.encode(jsonEncode(old)), _pass);

    final db = openTestDatabase();
    addTearDown(db.close);
    await serviceOf(db).restore(file, _pass);

    final services = KashoServices(db);
    expect(
      (await services.accounts.all()).single.openingBalance.paise,
      2000000,
    );
    final bill = (await services.fixedCosts.active()).single;
    expect(
      bill.activeFrom,
      CalendarDate(2026, 12, 14),
      reason: 'v2 → v3 step: existing bills start on the tracking start',
    );
    expect(await db.select(db.captureFingerprints).get(), isEmpty);
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      KashoDatabase.latestSchemaVersion,
    );
  });

  test('the database key is never in a backup', () async {
    final dir = await Directory.systemTemp.createTemp('kasho_backup_key');
    addTearDown(() => dir.delete(recursive: true));
    final key = 'c0ffee' * 10 + 'beef';
    final db = KashoDatabase(
      openEncryptedExecutor(File(p.join(dir.path, 'kasho.db')), key),
    );
    final services = KashoServices(db);
    await seedPersonaA(services, profile);
    final file = await serviceOf(db).create(_pass);
    await db.close();
    final text = utf8.decode(await fastCrypto().open(file, _pass));
    expect(text, contains('"salary_day":"5"'), reason: 'it is the backup');
    expect(text, isNot(contains(key)));
    // The capture queue key lives in the Android Keystore under this alias
    // (CaptureCrypto, ADR-0012); nothing about it is in the database.
    expect(text, isNot(contains('kasho_capture_queue')));
    expect(text.toLowerCase(), isNot(contains('keystore')));
  });
}
