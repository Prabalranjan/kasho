/// Saving and opening files the user picks, and hiding the screen from
/// recents (phase-1e WP 1e-02; ADR-0014).
///
/// Android's own document picker (`ACTION_CREATE_DOCUMENT` /
/// `ACTION_OPEN_DOCUMENT`) through `DocumentChannel.kt`: no storage
/// permission, and nothing leaves the phone except the file the user saves
/// where they chose.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The file and window side of the phone.
abstract interface class DocumentBridge {
  /// Asks the user where to save [bytes] as [name]; true once written,
  /// false if they cancelled. Throws [PlatformException] if writing failed.
  Future<bool> createDocument(String name, String mime, Uint8List bytes);

  /// Lets the user pick a file and returns its bytes; null if cancelled.
  /// Throws [PlatformException] if it could not be read.
  Future<Uint8List?> openDocument();

  /// Turns `FLAG_SECURE` on or off (no screenshots, blank in recents) and
  /// remembers it so the next cold start sets it before the first frame.
  Future<void> setSecure(bool on);
}

/// [DocumentBridge] over a MethodChannel (`DocumentChannel.kt`).
final class MethodChannelDocumentBridge implements DocumentBridge {
  /// Creates the bridge.
  const MethodChannelDocumentBridge([
    this._channel = const MethodChannel(channelName),
  ]);

  /// Channel name, shared with Kotlin.
  static const channelName = 'com.kashoapp.kasho/documents';

  final MethodChannel _channel;

  @override
  Future<bool> createDocument(
    String name,
    String mime,
    Uint8List bytes,
  ) async =>
      await _channel.invokeMethod<bool>('createDocument', {
        'name': name,
        'mime': mime,
        'bytes': bytes,
      }) ??
      false;

  @override
  Future<Uint8List?> openDocument() =>
      _channel.invokeMethod<Uint8List>('openDocument');

  @override
  Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod<void>('setSecure', on);
    } on MissingPluginException {
      // Not on Android (host tests, desktop): nothing to hide.
    } on PlatformException catch (e) {
      // Never stop Kasho from opening over the window flag.
      debugPrint('FLAG_SECURE failed: ${e.code}');
    }
  }
}
