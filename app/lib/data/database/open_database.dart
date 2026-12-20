/// Opening the encrypted on-device database (ADR-0003).
///
/// Encryption follows the drift documentation for drift >= 2.32 with
/// `package:sqlite3` 3.x: the sqlite3 build hook bundles
/// SQLite3MultipleCiphers (`hooks: user_defines: sqlite3: source: sqlite3mc`
/// in `pubspec.yaml`) and the key is applied with `PRAGMA key` in the
/// [NativeDatabase] setup callback, before drift touches the file.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../security/database_key.dart';
import '../security/secure_storage_key_store.dart';
import 'kasho_database.dart';

/// File name of the encrypted database inside the app support directory.
const String kashoDatabaseFileName = 'kasho.db';

/// Thrown when the bundled SQLite has no encryption support, i.e. the
/// sqlite3mc build hook option is missing. Kasho refuses to store data in a
/// plain-text database.
final class EncryptionUnavailable implements Exception {
  /// Creates the error.
  const EncryptionUnavailable();

  @override
  String toString() => 'EncryptionUnavailable';
}

/// Opens the production database: encrypted, in the app support directory,
/// on a background isolate, with the key from the Android Keystore-backed
/// secure store (generated on first run).
///
/// [keyStore] and [directory] can be overridden (e.g. for integration tests).
KashoDatabase openKashoDatabase({
  DatabaseKeyStore? keyStore,
  Future<Directory> Function()? directory,
}) {
  final keys = DatabaseKeyProvider(keyStore ?? SecureStorageDatabaseKeyStore());
  return KashoDatabase(
    LazyDatabase(() async {
      final dir = await (directory ?? getApplicationSupportDirectory)();
      final file = File(p.join(dir.path, kashoDatabaseFileName));
      return openEncryptedExecutor(file, await keys.obtainKey());
    }),
  );
}

/// Opens the production database only if both its file and its key are
/// already there, else null: a background capture run (ADR-0013 §5) must
/// never create either, e.g. while "Erase all data" is deleting them.
Future<KashoDatabase?> openExistingKashoDatabase({
  DatabaseKeyStore? keyStore,
  Future<Directory> Function()? directory,
}) async {
  final dir = await (directory ?? getApplicationSupportDirectory)();
  final file = File(p.join(dir.path, kashoDatabaseFileName));
  if (!file.existsSync()) return null;
  final key = await (keyStore ?? SecureStorageDatabaseKeyStore()).read();
  if (key == null || !isValidDatabaseKey(key)) return null;
  return KashoDatabase(openEncryptedExecutor(file, key));
}

/// An executor for the encrypted database [file] using [key], which must be
/// a key produced by [DatabaseKeyProvider] (64 lowercase hex characters).
///
/// Runs in a background isolate. Opening fails with [EncryptionUnavailable]
/// if SQLite lacks encryption, or with a [SqliteException] on the first query
/// if [key] does not match the file.
QueryExecutor openEncryptedExecutor(File file, String key) {
  if (!isValidDatabaseKey(key)) throw const InvalidDatabaseKey();
  return NativeDatabase.createInBackground(
    file,
    setup: (db) => applyEncryptionKey(db, key),
  );
}

/// Applies [key] to a freshly opened raw [db] and verifies it.
///
/// Public so tests can open the same file synchronously. [key] is validated
/// as hex, so it can be embedded in the PRAGMA without escaping.
void applyEncryptionKey(Database db, String key) {
  if (!isValidDatabaseKey(key)) throw const InvalidDatabaseKey();
  // Recommended check from the drift encryption docs: plain SQLite returns
  // no rows for `PRAGMA cipher`.
  if (db.select('PRAGMA cipher').isEmpty) throw const EncryptionUnavailable();
  db.execute("PRAGMA key = '$key'");
  // The app and a background capture run (ADR-0013 §5) may open the file
  // at the same time: wait for a lock instead of failing.
  db.execute('PRAGMA busy_timeout = 5000');
  // Fail fast on a wrong key: reading the schema decrypts page 1.
  db.select('SELECT count(*) FROM sqlite_master');
}

/// Deletes the production database file and its SQLite side files
/// (`-wal`, `-shm`, `-journal`), for "Erase all data and start again"
/// (WP 1b-UI-06). Close the database first. The key in the secure store is
/// kept: it protects nothing once the file is gone, and the next
/// [openKashoDatabase] creates a fresh, empty file with it.
///
/// [directory] can be overridden like in [openKashoDatabase].
Future<void> deleteKashoDatabase({
  Future<Directory> Function()? directory,
}) async {
  final dir = await (directory ?? getApplicationSupportDirectory)();
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    final file = File(p.join(dir.path, '$kashoDatabaseFileName$suffix'));
    if (file.existsSync()) await file.delete();
  }
}
