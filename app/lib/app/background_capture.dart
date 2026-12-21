/// Capture while the app is closed (ADR-0013 §5): Kotlin starts a headless
/// Flutter engine on `captureInBackground` (main.dart) when the listener
/// queues an alert and no app screen is listening. One run: open the
/// encrypted database, drain the queue through the ADR-0012 pipeline,
/// post at most one spend alert, close. Errors are logged by type only.
library;

import 'package:flutter/foundation.dart' show debugPrint;

import '../data/data.dart';
import '../platform/notification_bridge.dart';
import 'capture/capture_module.dart';
import 'kasho_services.dart';
import 'widgets/home_widget_publisher.dart';

/// Runs one background capture over the database [open] returns; does
/// nothing when it returns null (no database yet).
Future<void> runBackgroundCapture({
  required Future<KashoDatabase?> Function() open,
  NotificationBridge? bridge,
}) async {
  final KashoDatabase? db;
  try {
    db = await open();
  } on Object catch (e) {
    debugPrint('Background capture failed: ${e.runtimeType}');
    return;
  }
  // Not set up yet, or being erased: leave the queue for the app.
  if (db == null) return;
  try {
    final services = KashoServices(db);
    if (await services.settings.load() == null) return;
    // The run posts its alert itself (CaptureService.onSaved).
    final result = await CaptureModule(services, bridge: bridge).service.run();
    // The home-screen widgets show the new numbers without opening Kasho.
    if (result.saved > 0) await refreshWidgets(services);
  } on Object catch (e) {
    debugPrint('Background capture failed: ${e.runtimeType}');
  } finally {
    await db.close();
  }
}
