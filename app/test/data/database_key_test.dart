import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/data/security/database_key.dart';

import 'support/memory_key_store.dart';

/// Deterministic "random" source returning 0, 1, 2, ... mod 256.
final class _CountingRandom implements Random {
  int _next = 0;

  @override
  int nextInt(int max) => _next++ % max;

  @override
  bool nextBool() => throw UnimplementedError();

  @override
  double nextDouble() => throw UnimplementedError();
}

void main() {
  test(
    'first run generates 32 bytes as 64 hex chars and stores them',
    () async {
      final store = MemoryKeyStore();
      final key = await DatabaseKeyProvider(
        store,
        random: _CountingRandom(),
      ).obtainKey();
      expect(key, hasLength(64));
      expect(key, startsWith('000102030405'));
      expect(key, endsWith('1d1e1f'));
      expect(isValidDatabaseKey(key), isTrue);
      expect(store.value, key);
      expect(store.writes, 1);
    },
  );

  test('later runs reuse the stored key without writing', () async {
    final store = MemoryKeyStore();
    final first = await DatabaseKeyProvider(store).obtainKey();
    final second = await DatabaseKeyProvider(store).obtainKey();
    expect(second, first);
    expect(store.writes, 1);
  });

  test('secure random keys differ between installs', () async {
    final a = await DatabaseKeyProvider(MemoryKeyStore()).obtainKey();
    final b = await DatabaseKeyProvider(MemoryKeyStore()).obtainKey();
    expect(a, isNot(b));
  });

  test('a corrupt stored key is reported, never replaced', () async {
    for (final bad in ['', 'abc', 'G' * 64, 'A' * 64, '0' * 63, '0' * 65]) {
      final store = MemoryKeyStore(bad);
      await expectLater(
        DatabaseKeyProvider(store).obtainKey(),
        throwsA(isA<InvalidDatabaseKey>()),
        reason: bad,
      );
      expect(store.value, bad);
      expect(store.writes, 0);
    }
  });
}
