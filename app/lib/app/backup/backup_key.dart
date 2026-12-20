/// The passwordless backup key (ADR-0015; WP 1e-05): a random secret that
/// Google Password Manager keeps for the user, behind the phone's unlock.
library;

import 'dart:convert';
import 'dart:math';

import '../../platform/backup_key_bridge.dart';
import '../../platform/device_auth.dart';

/// The user closed the Password Manager picker while Kasho looked for an
/// existing "Kasho backup" key. No new key may be made (ADR-0015 §3).
final class BackupKeyCancelled implements Exception {
  /// Creates the exception.
  const BackupKeyCancelled();

  /// What to tell the user.
  static const message = 'Choose your saved Kasho backup key to continue.';
}

/// Makes, stores and finds the backup secret. Never logs it.
final class BackupKeyManager {
  /// Creates the manager. [random] is injectable for tests.
  BackupKeyManager({required this.auth, required this.bridge, Random? random})
    : _random = random ?? Random.secure();

  /// The phone's fingerprint, face or PIN.
  final DeviceAuth auth;

  /// Credential Manager and the local cache.
  final BackupKeyBridge bridge;

  final Random _random;

  /// Asks the phone's unlock; every backup and restore needs it first.
  Future<bool> confirmOwner(String reason) => auth.authenticate(reason);

  /// 32 random bytes, base64url without padding (43 characters).
  String generate() => base64Url
      .encode([for (var i = 0; i < 32; i++) _random.nextInt(256)])
      .replaceAll('=', '');

  /// The secret to back up with: the one cached on this phone, else the
  /// "Kasho backup" key already in Password Manager, else a new one saved
  /// there. Throws [BackupKeyCancelled] if the user closes the picker. Null when the phone can't save
  /// it (or the user declined): use a typed password instead.
  Future<String?> secretForBackup() async {
    final cached = await bridge.cached();
    if (cached != null && cached.isNotEmpty) return cached;
    // Never overwrite a key that old backups may need (ADR-0015 §3): reuse
    // the one already in Password Manager.
    final existing = await bridge.getCredential();
    switch (existing.status) {
      case CredentialStatus.found:
        final secret = existing.secret!;
        await bridge.cache(secret);
        return secret;
      case CredentialStatus.cancelled:
        throw const BackupKeyCancelled();
      case CredentialStatus.none:
        break;
    }
    final secret = generate();
    // Cache first: a secret that reached the Password Manager but not the
    // cache would be replaced by the next backup, orphaning this file.
    await bridge.cache(secret);
    if (await bridge.saveCredential(secret)) return secret;
    await bridge.clearCache();
    return null;
  }

  /// The secret that opens a version 2 file: the cached one is tried by the
  /// caller first; this asks the user to pick "Kasho backup". Null when none;
  /// throws [BackupKeyCancelled] if the user closes the picker.
  Future<String?> secretFromPasswordManager() async {
    final lookup = await bridge.getCredential();
    if (lookup.status == CredentialStatus.cancelled) {
      throw const BackupKeyCancelled();
    }
    return lookup.secret;
  }

  /// The cached secret, if any.
  Future<String?> cachedSecret() => bridge.cached();

  /// After a restore: later backups on this phone reuse [secret], so they
  /// stay readable with the same Password Manager entry.
  Future<void> remember(String secret) async {
    try {
      await bridge.cache(secret);
    } on Object {
      // Not fatal: the next backup makes a new secret.
    }
  }
}
