/// The phone's own fingerprint, face or screen-lock PIN (phase-1e WP 1e-02).
library;

import 'package:local_auth/local_auth.dart';

/// Proves the person holding the phone is its owner.
abstract interface class DeviceAuth {
  /// Whether the phone has a screen lock or biometrics to ask. False means
  /// no prompt can ever succeed (nothing set, or not supported).
  Future<bool> isAvailable();

  /// Shows the system prompt with [reason]; true only on success. A
  /// cancelled or failed prompt, or a phone with no screen lock, is false.
  Future<bool> authenticate(String reason);
}

/// [DeviceAuth] over `local_auth`: biometrics with the device PIN, pattern
/// or password as fallback (`biometricOnly: false`).
final class LocalDeviceAuth implements DeviceAuth {
  /// Creates the adapter.
  LocalDeviceAuth([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      // Unknown: assume it is there and let the prompt decide (stay locked).
      return true;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
    } on Object {
      // No screen lock, locked out, not available: stay locked.
      return false;
    }
  }
}
