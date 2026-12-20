// Verifies on the host that the bundled SQLite (SQLite3MultipleCiphers via
// the sqlite3 build hook) really encrypts the database file (ADR-0003).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/data/data.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'support/fixtures.dart';
import 'support/memory_key_store.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('kasho_enc_test');
  });
  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('bundled SQLite supports encryption', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(db.select('PRAGMA cipher'), isNotEmpty);
  });

  test('data is encrypted at rest and readable only with the key', () async {
    final keys = MemoryKeyStore();
    final db = openKashoDatabase(keyStore: keys, directory: () async => dir);
    await DriftSettingsRepository(db).write('secret', 'merchant-name-xyz');
    await DriftAccountRepository(db).upsert(hdfc());
    await db.close();

    final file = File(p.join(dir.path, kashoDatabaseFileName));
    final bytes = await file.readAsBytes();
    // Plain SQLite files start with "SQLite format 3\0".
    expect(
      latin1.decode(bytes.sublist(0, 15), allowInvalid: true),
      isNot('SQLite format 3'),
    );
    expect(
      latin1.decode(bytes, allowInvalid: true),
      isNot(contains('merchant-name-xyz')),
    );
    expect(keys.writes, 1);

    // Without a key the file is not a database.
    final noKey = sqlite3.open(file.path);
    expect(
      () => noKey.select('SELECT count(*) FROM sqlite_master'),
      throwsA(isA<SqliteException>()),
    );
    noKey.close();

    // With a wrong key, applying it fails fast.
    final wrong = sqlite3.open(file.path);
    expect(
      () => applyEncryptionKey(wrong, 'f' * 64),
      throwsA(isA<SqliteException>()),
    );
    wrong.close();

    // Reopening through the app path reuses the stored key.
    final reopened = openKashoDatabase(
      keyStore: keys,
      directory: () async => dir,
    );
    expect(
      await DriftSettingsRepository(reopened).read('secret'),
      'merchant-name-xyz',
    );
    expect(await DriftAccountRepository(reopened).all(), hasLength(1));
    await reopened.close();
    expect(keys.writes, 1);
  });

  test('rejects keys that are not 64 hex chars before touching SQLite', () {
    final file = File(p.join(dir.path, 'x.db'));
    expect(
      () => openEncryptedExecutor(file, "abc'; DROP TABLE x; --"),
      throwsA(isA<InvalidDatabaseKey>()),
    );
    expect(file.existsSync(), isFalse);
  });
}
