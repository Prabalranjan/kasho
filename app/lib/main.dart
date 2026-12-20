import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/background_capture.dart';
import 'app/demo/demo_seed.dart';
import 'app/kasho_app.dart';
import 'app/reminders/reminder_service.dart';
import 'data/data.dart';
import 'platform/reminder_bridge.dart';

void main() {
  // Inter is bundled (not downloaded); show its licence in About.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(const KashoApp(seedWhenEmpty: kashoDemo ? seedDemo : null));
}

/// Headless entry point (ADR-0013 §5): Kotlin runs it when a payment alert
/// arrives while no Kasho screen is open, then destroys the engine once it
/// says it is done.
@pragma('vm:entry-point')
Future<void> captureInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runBackgroundCapture(open: openExistingKashoDatabase);
  try {
    await const MethodChannel('com.kashoapp.kasho/background')
        .invokeMethod('done');
  } on MissingPluginException {
    // Not started by Kotlin (tests).
  }
}

/// Headless entry point for a daily reminder (WP 1e-03): Kotlin's
/// `ReminderReceiver` runs it with the reminder kind ("morning" or
/// "night") when the alarm fires, one headless engine at a time with
/// background capture, and destroys the engine once it says it is done.
@pragma('vm:entry-point')
Future<void> reminderInBackground(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await runBackgroundReminder(
    kind: args.isEmpty ? null : args.first,
    open: openExistingKashoDatabase,
    bridge: const MethodChannelReminderBridge(),
  );
  try {
    await const MethodChannel(MethodChannelReminderBridge.channelName)
        .invokeMethod('done');
  } on MissingPluginException {
    // Not started by Kotlin (tests).
  }
}
