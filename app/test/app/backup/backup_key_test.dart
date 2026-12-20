// WP 1e-05: the passwordless backup secret (ADR-0015).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/backup/backup_key.dart';

import 'fake_backup_key_bridge.dart';

void main() {
  late FakeBackupKeyBridge bridge;
  late BackupKeyManager keys;

  setUp(() {
    bridge = FakeBackupKeyBridge();
    keys = BackupKeyManager(auth: FakeAuth(), bridge: bridge);
  });

  test('a secret is 32 random bytes as 43 base64url characters', () {
    final a = keys.generate();
    expect(a, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    expect(keys.generate(), isNot(a));
  });

  test(
    'the secret is made and saved once, then reused from the cache',
    () async {
      final first = await keys.secretForBackup();
      final second = await keys.secretForBackup();
      expect(first, isNotNull);
      expect(second, first);
      expect(bridge.saves, 1, reason: 'one Credential Manager prompt only');
      expect(bridge.credential, first);
      expect(bridge.cacheValue, first);
    },
  );

  test('a phone that can’t save the key gets no secret and no cache', () async {
    bridge.canSave = false;
    expect(await keys.secretForBackup(), isNull);
    expect(bridge.cacheValue, isNull, reason: 'a lost secret must not stick');
    expect(bridge.credential, isNull);
  });

  test(
    'an existing Password Manager key is reused, never overwritten',
    () async {
      bridge.credential = 'old-phone-secret';
      expect(await keys.secretForBackup(), 'old-phone-secret');
      expect(bridge.saves, 0, reason: 'no save call');
      expect(bridge.credential, 'old-phone-secret');
      expect(bridge.cacheValue, 'old-phone-secret');
    },
  );

  test('closing the picker makes no new key', () async {
    bridge
      ..credential = 'old-phone-secret'
      ..pickerCancelled = true;
    await expectLater(
      keys.secretForBackup(),
      throwsA(isA<BackupKeyCancelled>()),
    );
    expect(bridge.saves, 0);
    expect(bridge.cacheValue, isNull);
    expect(bridge.credential, 'old-phone-secret');
  });

  test('remember keeps the restored secret for later backups', () async {
    await keys.remember('restored-secret');
    expect(await keys.secretForBackup(), 'restored-secret');
    expect(bridge.saves, 0);
  });

  test('device auth is asked through the manager', () async {
    final auth = FakeAuth()..answers.add(false);
    final m = BackupKeyManager(auth: auth, bridge: bridge);
    expect(await m.confirmOwner('why'), isFalse);
    expect(await m.confirmOwner('why'), isTrue);
    expect(auth.asked, 2);
  });
}
