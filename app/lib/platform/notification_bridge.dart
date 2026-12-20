/// Dart side of the Android notification listener (ADR-0002, ADR-0012).
///
/// The Kotlin `KashoNotificationListener` runs without the Flutter engine
/// and appends allow-listed notifications to an encrypted queue in
/// app-private storage. Dart drains that queue through [NotificationBridge]
/// on app start/resume and, while the app is open, whenever the listener
/// signals a new item.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/capture/raw_notification.dart';
import '../domain/capture/seen_alert.dart';

/// What the phone says about tracking, for the status screen (WP 1c-04).
/// No notification content.
final class TrackingInfo {
  /// Creates the info.
  const TrackingInfo({
    this.connected = true,
    this.maker = '',
    this.androidSdk = 0,
    this.smsApp,
  });

  /// Android is running the listener right now. False while access is on
  /// means the phone stopped Kasho.
  final bool connected;

  /// `Build.MANUFACTURER`, e.g. "OnePlus".
  final String maker;

  /// Android API level (33 = Android 13).
  final int androidSdk;

  /// Name of the phone's default SMS app, if known.
  final String? smsApp;
}

/// Platform operations the capture feature needs.
abstract interface class NotificationBridge {
  /// Items waiting in the encrypted queue, oldest first.
  Future<List<RawNotification>> pending();

  /// Deletes processed items from the queue.
  Future<void> acknowledge(Iterable<String> ids);

  /// Fires when the listener queued something while the app is open.
  Stream<void> get arrivals;

  /// True if the user granted notification access to Kasho.
  Future<bool> isAccessGranted();

  /// In-app Refresh: re-reads payment alerts still in the notification
  /// shade into the queue (rebinding the listener if Android unbound it).
  /// False when notification access is off.
  Future<bool> rescan();

  /// Listener state, phone maker and SMS app.
  Future<TrackingInfo> trackingInfo();

  /// Opens the system notification-access page for Kasho.
  Future<void> openAccessSettings();

  /// True if Android may stop the listener to save battery (Samsung).
  Future<bool> isBatteryOptimised();

  /// Opens Kasho's battery settings (Samsung: Battery → Unrestricted).
  Future<void> openBatterySettings();

  /// Tells the listener whether to keep raw text for the developer Sample
  /// inbox. Turning it off also deletes what was kept.
  Future<void> setSampleInboxEnabled({required bool enabled});

  /// Allow-listed notifications from the last 7 days, raw (developer
  /// builds only).
  Future<List<RawNotification>> sampleInbox();

  /// Packages outside the allow-list that posted money-like notifications
  /// (names only, never text; developer builds only), so the CEO can tell
  /// us an app's package name.
  Future<List<String>> unlistedPackages();

  /// Deletes the Sample inbox.
  Future<void> clearSampleInbox();

  /// Deletes the queue, the Sample inbox and the Keystore key ("erase all
  /// data").
  Future<void> eraseAll();

  /// Posts a spend alert on the "Spending alerts" channel (ADR-0013 §4):
  /// [title] and [text] behind the lock screen, [publicText] (no amounts)
  /// on it. A tap opens the app. False when it could not be posted.
  Future<bool> notify({
    required String title,
    required String text,
    required String publicText,
  });

  /// Whether Kasho may post notifications (Android 13+ asks the user).
  Future<bool> canNotify();

  /// Asks Android for notification permission (13+); true when granted.
  Future<bool> requestNotifyPermission();

  /// Alerts the listener dropped before they reached Dart in the last two
  /// days (WP 1e-04): OTPs, and payment-like alerts from apps Kasho
  /// doesn't read. Time, app and reason only, never text.
  Future<List<SeenAlert>> listenerSeen();

  /// Opens the Android share sheet with [text] (the user picks where it
  /// goes). False when it could not be opened.
  Future<bool> share(String text);
}

/// [NotificationBridge] over a MethodChannel and an EventChannel
/// (`android/…/capture/CaptureChannel.kt`).
final class MethodChannelNotificationBridge implements NotificationBridge {
  /// Creates the bridge.
  MethodChannelNotificationBridge({
    this._channel = const MethodChannel(methodChannelName),
    this._events = const EventChannel(eventChannelName),
  });

  /// Method channel name, shared with Kotlin.
  static const methodChannelName = 'com.kashoapp.kasho/capture';

  /// Event channel name, shared with Kotlin.
  static const eventChannelName = 'com.kashoapp.kasho/capture/events';

  final MethodChannel _channel;
  final EventChannel _events;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      // Not on Android (host tests, desktop): capture is simply off.
      return null;
    }
  }

  @override
  Future<List<RawNotification>> pending() async =>
      _decode(await _call<List<Object?>>('pending'));

  @override
  Future<void> acknowledge(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await _call<void>('acknowledge', list);
  }

  /// Empty when there is no Android listener (host tests, desktop): the
  /// method channel is probed first, because a missing EventChannel is
  /// reported as a framework error rather than delivered to the stream.
  @override
  Stream<void> get arrivals async* {
    try {
      await _channel.invokeMethod<bool>('isAccessGranted');
    } on MissingPluginException {
      return;
    } on PlatformException {
      // The listener is there but busy (e.g. rebinding): listen anyway.
    }
    yield* _events
        .receiveBroadcastStream()
        .map<void>((_) {})
        .handleError((Object _) {}, test: (e) => e is MissingPluginException);
  }

  @override
  Future<bool> isAccessGranted() async =>
      await _call<bool>('isAccessGranted') ?? false;

  @override
  Future<bool> rescan() async => await _call<bool>('rescan') ?? false;

  @override
  Future<bool> notify({
    required String title,
    required String text,
    required String publicText,
  }) async =>
      await _call<bool>('notify', {
        'title': title,
        'text': text,
        'publicText': publicText,
      }) ??
      false;

  @override
  Future<bool> canNotify() async => await _call<bool>('canNotify') ?? false;

  @override
  Future<bool> requestNotifyPermission() async =>
      await _call<bool>('requestNotifyPermission') ?? false;

  @override
  Future<TrackingInfo> trackingInfo() async {
    final m = await _call<Map<Object?, Object?>>('trackingInfo');
    if (m == null) return const TrackingInfo();
    final maker = m['maker'], sdk = m['sdk'], sms = m['smsApp'];
    return TrackingInfo(
      connected: m['connected'] != false,
      maker: maker is String ? maker : '',
      androidSdk: sdk is int ? sdk : 0,
      smsApp: sms is String && sms.isNotEmpty ? sms : null,
    );
  }

  @override
  Future<void> openAccessSettings() => _call<void>('openAccessSettings');

  @override
  Future<bool> isBatteryOptimised() async =>
      await _call<bool>('isBatteryOptimised') ?? false;

  @override
  Future<void> openBatterySettings() => _call<void>('openBatterySettings');

  @override
  Future<void> setSampleInboxEnabled({required bool enabled}) =>
      _call<void>('setSampleInboxEnabled', enabled);

  @override
  Future<List<RawNotification>> sampleInbox() async =>
      _decode(await _call<List<Object?>>('sampleInbox'));

  @override
  Future<List<String>> unlistedPackages() async => [
    for (final p in await _call<List<Object?>>('unlistedPackages') ?? const [])
      if (p is String) p,
  ];

  @override
  Future<void> clearSampleInbox() => _call<void>('clearSampleInbox');

  @override
  Future<List<SeenAlert>> listenerSeen() async => [
    for (final item in await _call<List<Object?>>('listenerSeen') ?? const [])
      ?SeenAlert.fromJson(item),
  ];

  @override
  Future<bool> share(String text) async =>
      await _call<bool>('share', text) ?? false;

  @override
  Future<void> eraseAll() => _call<void>('eraseAll');

  /// Reads the Kotlin maps; malformed items are skipped, never thrown on.
  static List<RawNotification> _decode(List<Object?>? items) => [
    for (final item in items ?? const <Object?>[])
      if (item is Map) ?_item(item),
  ];

  static RawNotification? _item(Map<Object?, Object?> m) {
    final id = m['id'], package = m['package'], posted = m['postedAt'];
    if (id is! String || package is! String || posted is! int) return null;
    final title = m['title'], text = m['text'], key = m['key'];
    return RawNotification(
      id: id,
      packageName: package,
      title: title is String ? title : '',
      text: text is String ? text : '',
      postedAt: DateTime.fromMillisecondsSinceEpoch(posted),
      key: key is String ? key : null,
    );
  }
}
