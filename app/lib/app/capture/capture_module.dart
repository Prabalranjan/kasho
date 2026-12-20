/// Composition root for automatic tracking (ADR-0012), over the app's
/// [KashoServices]. One module per open database.
///
/// **Wiring for the Architect** (after the UI merge), in the app root once
/// home is ready:
///
/// ```dart
/// final capture = CaptureModule.of(services);
/// capture.service.changes.listen((_) => home.refresh());
/// await capture.start();                    // on app start
/// // and on AppLifecycleState.resumed:
/// await capture.service.run();
/// // "Erase all data": await capture.service.clearAll();
/// ```
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../data/data.dart';
import '../../platform/notification_bridge.dart';
import '../alerts/alert_service.dart';
import '../kasho_services.dart';
import 'capture_review_controller.dart';
import 'capture_service.dart';
import 'capture_settings.dart';
import 'seen_log.dart';

/// Capture service, review controller and settings over one database.
final class CaptureModule {
  /// Creates the module. [bridge] defaults to the Android channels.
  CaptureModule(this.services, {NotificationBridge? bridge})
    : bridge = bridge ?? MethodChannelNotificationBridge(),
      repository = DriftCaptureRepository(services.db),
      settings = CaptureSettings(DriftSettingsRepository(services.db)),
      seen = CaptureSeenLog(DriftSettingsRepository(services.db)) {
    service = CaptureService(
      bridge: this.bridge,
      capture: repository,
      transactions: services.transactions,
      accounts: services.accounts,
      fixedCosts: services.fixedCosts,
      closes: services.closes,
      profile: services.settings,
      settings: settings,
      seenLog: seen,
    );
    alerts = AlertService(services: services, bridge: this.bridge);
    service.onSaved = alerts.afterRun;
  }

  /// Spend alerts after each run that saved payments (ADR-0013 §3).
  late final AlertService alerts;

  static final _modules = Expando<CaptureModule>('capture');

  /// The module for [services], created on first use.
  static CaptureModule of(KashoServices services) =>
      _modules[services] ??= CaptureModule(services);

  /// App services.
  final KashoServices services;

  /// Android listener.
  final NotificationBridge bridge;

  /// Fingerprints.
  final DriftCaptureRepository repository;

  /// What capture learned.
  final CaptureSettings settings;

  /// What happened to each alert seen (Automatic tracking → Today).
  final CaptureSeenLog seen;

  /// Drain → parse → dedup → save.
  late final CaptureService service;

  StreamSubscription<void>? _live;

  /// A review-list controller.
  CaptureReviewController review() => CaptureReviewController(
    transactions: services.transactions,
    capture: repository,
    accounts: services.accounts,
    settings: settings,
    onChanged: service.notifyChanged,
    holds: services.settings,
  );

  /// Tells the listener whether the Sample inbox may keep raw text (only
  /// in `KASHO_DEV` builds), drains the queue once, and listens for new
  /// items while the app is open. Safe to call more than once.
  Future<void> start() async {
    service.resume();
    _live ??= service.listen();
    try {
      await bridge.setSampleInboxEnabled(enabled: kashoDev);
    } on Object catch (e) {
      // Only the developer Sample inbox depends on it; keep tracking.
      debugPrint('Sample inbox switch failed: ${e.runtimeType}');
    }
    await service.run();
  }

  /// Stops listening and waits for a run in progress; no run starts until
  /// [start] is called again.
  Future<void> stop() async {
    await _live?.cancel();
    _live = null;
    await service.halt();
  }
}
