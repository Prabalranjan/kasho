import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'database_key.dart';

/// [DatabaseKeyStore] backed by `flutter_secure_storage`.
///
/// On Android the value is encrypted with AES-GCM under a key held in the
/// Android Keystore (ADR-0003). Only used on device; tests use a fake store.
final class SecureStorageDatabaseKeyStore implements DatabaseKeyStore {
  /// Creates the store. [storage] can be injected for testing.
  SecureStorageDatabaseKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  /// Secure-storage entry name for the database key.
  static const String storageKey = 'kasho.db.key.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: storageKey);

  @override
  Future<void> write(String key) => _storage.write(key: storageKey, value: key);
}
