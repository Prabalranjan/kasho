/// The home-screen widgets' channel (CEO 2026-12-21): Kasho hands the
/// widgets their display text, and learns when a widget's "+ Add spend"
/// opened the app.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

/// Talks to the native widgets.
abstract interface class HomeWidgetBridge {
  /// Shows [data] on every placed widget.
  Future<void> update(Map<String, Object?> data);

  /// What a widget tap asked for since the last call ("add_spend"), once.
  Future<String?> takeLaunchAction();
}

/// The Android implementation (`WidgetChannel.kt`).
final class MethodChannelHomeWidgetBridge implements HomeWidgetBridge {
  /// Creates the bridge.
  const MethodChannelHomeWidgetBridge();

  static const _channel = MethodChannel('kasho/widgets');

  @override
  Future<void> update(Map<String, Object?> data) async {
    try {
      await _channel.invokeMethod<void>('update', jsonEncode(data));
    } on MissingPluginException {
      // Tests and platforms without widgets.
    } on PlatformException {
      // A widget that can't draw must never break the app.
    }
  }

  @override
  Future<String?> takeLaunchAction() async {
    try {
      return await _channel.invokeMethod<String>('takeLaunchAction');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
