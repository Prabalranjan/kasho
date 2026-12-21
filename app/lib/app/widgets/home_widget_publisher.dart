/// Keeps the home-screen widgets in step with home (CEO 2026-12-21).
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../platform/widget_bridge.dart';
import '../home_controller.dart';
import '../kasho_services.dart';
import '../kasho_settings.dart';
import 'home_widget_data.dart';

/// Sends each new home snapshot to the widgets, skipping repeats.
final class HomeWidgetPublisher {
  /// Creates the publisher.
  HomeWidgetPublisher({required this.bridge, required this.settings});

  /// The widgets' channel.
  final HomeWidgetBridge bridge;

  /// "Show amounts on widgets".
  final KashoSettings settings;

  String? _last;
  HomeController? _home;

  /// Publishes [home]'s snapshot now and whenever it changes.
  void follow(HomeController home) {
    _home?.removeListener(_onChanged);
    _home = home..addListener(_onChanged);
    _onChanged();
  }

  /// Stops following.
  void stop() {
    _home?.removeListener(_onChanged);
    _home = null;
  }

  void _onChanged() {
    final home = _home;
    if (home == null) return;
    if (home.state case HomeReady(:final snapshot)) {
      publish(snapshot);
    }
  }

  /// Sends [snapshot] unless the widgets already show it.
  Future<void> publish(HomeSnapshot snapshot) async {
    try {
      final data = homeWidgetData(
        snapshot,
        showAmounts: await settings.widgetShowAmounts(),
      );
      final text = jsonEncode(data);
      if (text == _last) return;
      _last = text;
      await bridge.update(data);
    } on Object catch (e) {
      debugPrint('Widget update failed: ${e.runtimeType}');
    }
  }

  /// Forgets what was sent, so the next snapshot is sent again (after the
  /// "Show amounts on widgets" choice changes).
  void invalidate() {
    _last = null;
    _onChanged();
  }
}

/// Brings the widgets up to date from a background run (a captured payment,
/// a reminder at a new day), without the app open: works out home as the
/// app would and publishes it. Never throws.
Future<void> refreshWidgets(
  KashoServices services, {
  HomeWidgetBridge bridge = const MethodChannelHomeWidgetBridge(),
}) async {
  HomeController? home;
  try {
    final profile = await services.settings.load();
    if (profile == null) return;
    home = services.home(profile);
    await home.refresh();
    if (home.state case HomeReady(:final snapshot)) {
      await HomeWidgetPublisher(
        bridge: bridge,
        settings: services.settings,
      ).publish(snapshot);
    }
  } on Object catch (e) {
    debugPrint('Widget refresh failed: ${e.runtimeType}');
  } finally {
    home?.dispose();
  }
}
