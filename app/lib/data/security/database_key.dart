/// Database encryption key handling (ADR-0003).
///
/// The key is 32 random bytes generated once on first run and kept in the
/// platform secure store (Android Keystore-backed). It is handed to SQLite as
/// a 64-character lowercase hex passphrase. The key is never logged.
library;

import 'dart:math';
import 'dart:typed_data';

/// Persists the database key. Implementations must be backed by secure
/// hardware-protected storage on device; tests use an in-memory fake.
abstract interface class DatabaseKeyStore {
  /// The stored key, or null if none has been stored yet.
  Future<String?> read();

  /// Stores [key], replacing any previous value.
  Future<void> write(String key);
}

/// Thrown when the stored key is not a valid 64-character hex key.
///
/// The app must not silently replace a corrupt key: that would make the
/// existing database unreadable. Callers decide how to recover.
final class InvalidDatabaseKey implements Exception {
  /// Creates the error.
  const InvalidDatabaseKey();

  @override
  String toString() => 'InvalidDatabaseKey';
}

/// Number of random bytes in a database key.
const int databaseKeyBytes = 32;

final RegExp _hexKey = RegExp('^[0-9a-f]{${databaseKeyBytes * 2}}\$');

/// True if [key] has the shape produced by [DatabaseKeyProvider].
bool isValidDatabaseKey(String key) => _hexKey.hasMatch(key);

/// Returns the database key, generating and storing one on first use.
final class DatabaseKeyProvider {
  /// Creates a provider over [store]. [random] defaults to [Random.secure];
  /// override it only in tests.
  DatabaseKeyProvider(this._store, {Random? random})
    : _random = random ?? Random.secure();

  final DatabaseKeyStore _store;
  final Random _random;

  /// The existing key, or a new one if none is stored yet.
  ///
  /// Throws [InvalidDatabaseKey] if a stored key is malformed.
  Future<String> obtainKey() async {
    final existing = await _store.read();
    if (existing != null) {
      if (!isValidDatabaseKey(existing)) throw const InvalidDatabaseKey();
      return existing;
    }
    final key = _encodeHex(_randomBytes());
    await _store.write(key);
    return key;
  }

  Uint8List _randomBytes() {
    final bytes = Uint8List(databaseKeyBytes);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  static String _encodeHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
