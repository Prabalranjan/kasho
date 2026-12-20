/// The backup secret's two homes on the phone (ADR-0015; WP 1e-05): Android
/// Credential Manager (Google Password Manager) and a Keystore-encrypted
/// cache. The secret is never logged.
library;

import 'package:flutter/services.dart';

/// What asking Password Manager for "Kasho backup" found.
enum CredentialStatus {
  /// The user picked it.
  found,

  /// There is none (or Credential Manager is unavailable).
  none,

  /// The user closed the picker.
  cancelled,
}

/// The answer of [BackupKeyBridge.getCredential]; [secret] only when found.
typedef CredentialLookup = ({CredentialStatus status, String? secret});

/// Where the random backup secret is kept.
abstract interface class BackupKeyBridge {
  /// The secret cached on this phone (Keystore-encrypted), or null.
  Future<String?> cached();

  /// Caches [secret] on this phone.
  Future<void> cache(String secret);

  /// Forgets the cached secret.
  Future<void> clearCache();

  /// Saves [secret] as the password credential "Kasho backup" in Google
  /// Password Manager. False when the phone can't or the user declined.
  Future<bool> saveCredential(String secret);

  /// Asks the user to pick the "Kasho backup" credential.
  Future<CredentialLookup> getCredential();
}

/// [BackupKeyBridge] over `BackupKeyChannel.kt`.
final class MethodChannelBackupKeyBridge implements BackupKeyBridge {
  /// Creates the bridge.
  const MethodChannelBackupKeyBridge([
    this._channel = const MethodChannel(channelName),
  ]);

  /// The channel name shared with Kotlin.
  static const channelName = 'com.kashoapp.kasho/backup_key';

  final MethodChannel _channel;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // Not on Android (host tests).
    } on PlatformException {
      return null; // Never include the details: they could echo input.
    }
  }

  @override
  Future<String?> cached() => _call<String>('cached');

  @override
  Future<void> cache(String secret) async {
    // A failed cache must stop the backup (the secret would be lost).
    await _channel.invokeMethod<void>('cache', secret);
  }

  @override
  Future<void> clearCache() => _call<void>('clearCache');

  @override
  Future<bool> saveCredential(String secret) async =>
      await _call<bool>('saveCredential', secret) ?? false;

  @override
  Future<CredentialLookup> getCredential() async {
    final answer = await _call<List<Object?>>('getCredential');
    final status = switch (answer?.first) {
      'found' => CredentialStatus.found,
      'cancelled' => CredentialStatus.cancelled,
      _ => CredentialStatus.none,
    };
    final secret = answer != null && answer.length > 1
        ? answer[1] as String?
        : null;
    return (
      status: secret == null && status == CredentialStatus.found
          ? CredentialStatus.none
          : status,
      secret: secret,
    );
  }
}
