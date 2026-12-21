/// Keeps the home-screen widgets in step with home (CEO 2026-12-21).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/persona/persona.dart';
import '../../platform/widget_bridge.dart';
import '../home_controller.dart';
import '../kasho_services.dart';
import '../kasho_settings.dart';
import 'home_widget_data.dart';

/// Sends each new home snapshot to the widgets, skipping repeats.
final class HomeWidgetPublisher {
  /// Creates the publisher. Changes are sent once home has been still for
  /// [settle], so the widgets never update in the middle of an animation
  /// (a saved spend changes home while its sheet is closing).
  HomeWidgetPublisher({
    required this.bridge,
    required this.settings,
    this.settle = const Duration(milliseconds: 900),
  });

  /// How long home stays unchanged before the widgets follow.
  final Duration settle;

  Timer? _pending;

  /// The widgets' channel.
  final HomeWidgetBridge bridge;

  /// "Show amounts on widgets".
  final KashoSettings settings;

  /// The purse's language when no home is followed (background runs).
  PurseLanguage language = PurseLanguage.english;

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
    _pending?.cancel();
    _home?.removeListener(_onChanged);
    _home = null;
  }

  void _onChanged() {
    _pending?.cancel();
    _pending = Timer(settle, _sendNow);
  }

  void _sendNow() {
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
        language: _home?.profile.persona.language ?? language,
        pastUsed: [for (final d in snapshot.week.take(6)) d.used],
        line: await _line(snapshot),
      );
      final text = jsonEncode(data);
      if (text == _last) return;
      _last = text;
      await bridge.update(data);
    } on Object catch (e) {
      debugPrint('Widget update failed: ${e.runtimeType}');
    }
  }

  /// The purse line for the widgets: home's line the first time, then the
  /// same line until the day or today's spend changes. Home picks a fresh
  /// line on every open; on a home screen that would change the text (and
  /// its animation) every time.
  Future<String> _line(HomeSnapshot snapshot) async {
    final key = '${snapshot.today}|${snapshot.day.spentToday.paise}';
    final kept = await settings.widgetLine();
    if (kept != null && kept.key == key) return kept.text;
    await settings.setWidgetLine(key, snapshot.greeting.text);
    return snapshot.greeting.text;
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
      final publisher = HomeWidgetPublisher(
        bridge: bridge,
        settings: services.settings,
      )..language = profile.persona.language;
      await publisher.publish(snapshot);
    }
  } on Object catch (e) {
    debugPrint('Widget refresh failed: ${e.runtimeType}');
  } finally {
    home?.dispose();
  }
}
