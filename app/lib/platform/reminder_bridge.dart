/// Daily reminders on Android (WP 1e-03): `ReminderScheduler.kt` keeps the
/// alarms (inexact, re-armed after each fire and after a reboot) and
/// `SpendNotifier.kt` posts on the "Daily reminders" channel. Only the
/// times cross this bridge, never an amount, except the notification text
/// Kotlin posts and does not keep.
library;

import 'package:flutter/services.dart';

/// Reminders, as Android does them.
abstract interface class ReminderBridge {
  /// Arms both daily alarms at [morning] and [night] (minutes after
  /// midnight) when [enabled], or cancels them.
  Future<void> schedule({
    required bool enabled,
    required int morning,
    required int night,
  });

  /// Posts a reminder: [title] and [text] behind the lock screen,
  /// [publicText] (no amounts) on it. False when it could not be posted.
  Future<bool> post({
    required String title,
    required String text,
    required String publicText,
  });
}

/// [ReminderBridge] over a MethodChannel (`ReminderChannel.kt`).
final class MethodChannelReminderBridge implements ReminderBridge {
  /// Creates the bridge.
  const MethodChannelReminderBridge([
    this._channel = const MethodChannel(channelName),
  ]);

  /// Channel name, shared with Kotlin.
  static const channelName = 'com.kashoapp.kasho/reminders';

  final MethodChannel _channel;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      // Not on Android (host tests, desktop): no reminders.
      return null;
    }
  }

  @override
  Future<void> schedule({
    required bool enabled,
    required int morning,
    required int night,
  }) => _call<void>('schedule', {
    'enabled': enabled,
    'morning': morning,
    'night': night,
  });

  @override
  Future<bool> post({
    required String title,
    required String text,
    required String publicText,
  }) async =>
      await _call<bool>('post', {
        'title': title,
        'text': text,
        'publicText': publicText,
      }) ??
      false;
}
