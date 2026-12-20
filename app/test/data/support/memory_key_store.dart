import 'package:kasho/data/security/database_key.dart';

/// In-memory [DatabaseKeyStore] for tests.
final class MemoryKeyStore implements DatabaseKeyStore {
  /// Creates a store, optionally pre-filled with [value].
  MemoryKeyStore([this.value]);

  /// Stored key.
  String? value;

  /// Number of writes.
  int writes = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String key) async {
    writes++;
    value = key;
  }
}
