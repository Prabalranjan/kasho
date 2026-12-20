// Test doubles for the passwordless backup key (WP 1e-05).

import 'package:kasho/platform/backup_key_bridge.dart';
import 'package:kasho/platform/device_auth.dart';

/// Credential Manager and the Keystore cache, in memory.
final class FakeBackupKeyBridge implements BackupKeyBridge {
  /// The "Kasho backup" password credential in Google Password Manager.
  String? credential;

  /// The Keystore-encrypted cache on this phone.
  String? cacheValue;

  /// False: the phone can't save (or the user declined).
  bool canSave = true;

  /// The user closes the picker.
  bool pickerCancelled = false;

  int saves = 0;
  int picks = 0;

  @override
  Future<String?> cached() async => cacheValue;

  @override
  Future<void> cache(String secret) async => cacheValue = secret;

  @override
  Future<void> clearCache() async => cacheValue = null;

  @override
  Future<bool> saveCredential(String secret) async {
    saves++;
    if (!canSave) return false;
    credential = secret;
    return true;
  }

  @override
  Future<CredentialLookup> getCredential() async {
    picks++;
    if (pickerCancelled) {
      return (status: CredentialStatus.cancelled, secret: null);
    }
    final c = credential;
    return (
      status: c == null ? CredentialStatus.none : CredentialStatus.found,
      secret: c,
    );
  }
}

/// The phone's unlock: answers in order, then yes.
final class FakeAuth implements DeviceAuth {
  final answers = <bool>[];
  int asked = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return answers.isEmpty ? true : answers.removeAt(0);
  }
}
