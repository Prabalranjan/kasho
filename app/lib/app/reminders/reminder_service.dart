/// Morning and night reminders (WP 1e-03): "Today you can spend ₹X" and
/// "Today you spent ₹Y of ₹X".
///
/// The numbers come from home itself: a [HomeController] over the same
/// services is refreshed and its snapshot read, so a reminder can be the
/// day's first computation and fixes today's limit exactly as opening the
/// app would (ADR-0005, ADR-0010 catch-up, the money-in rule of
/// `HomeController._load`). There is no second way to work it out.
/// Nothing is logged except error types.
library;

import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/calendar_date.dart';
import '../../data/data.dart';
import '../../domain/persona/reminder_lines.dart';
import '../../platform/reminder_bridge.dart';
import '../home_controller.dart';
import '../kasho_services.dart';
import '../widgets/home_widget_publisher.dart';

/// Works out and posts reminders over one database.
final class ReminderService {
  /// Creates the service.
  ReminderService({required this.services, this.today, this.now});

  /// App services.
  final KashoServices services;

  /// Today (tests); the device clock otherwise.
  final CalendarDate Function()? today;

  /// Now (tests); the device clock otherwise.
  final DateTime Function()? now;

  /// The [kind] reminder for today, with home's numbers; null before setup
  /// or when today's numbers could not be read.
  Future<ReminderMessage?> compute(ReminderKind kind) async {
    final profile = await services.settings.load();
    if (profile == null) return null;
    final home = services.home(profile, today: today, now: now);
    try {
      await home.refresh();
      final snapshot = switch (home.state) {
        HomeReady(:final snapshot) => snapshot,
        _ => null,
      };
      if (snapshot == null) return null;
      final day = snapshot.limitDay;
      return reminderMessage(
        kind,
        limit: day.allowance,
        spent: day.spentToday,
        language: profile.persona.language,
        hideAmounts: await services.settings.hideAmounts(),
      );
    } finally {
      home.dispose();
    }
  }

  /// Posts the [kind] reminder through [bridge] when reminders are on.
  /// When they are off (or Kasho was erased) the alarms are cancelled
  /// instead. Returns whether one was posted.
  Future<bool> run(ReminderKind kind, ReminderBridge bridge) async {
    final choice = await services.settings.reminderSettings();
    if (!choice.enabled || await services.settings.load() == null) {
      await bridge.schedule(
        enabled: false,
        morning: choice.morning,
        night: choice.night,
      );
      return false;
    }
    final m = await compute(kind);
    if (m == null) return false;
    return bridge.post(title: m.title, text: m.text, publicText: m.publicText);
  }
}

/// One headless reminder run (`reminderInBackground`, main.dart): open the
/// encrypted database, post the [kind] reminder, close. Does nothing when
/// [open] returns null (no database yet).
Future<void> runBackgroundReminder({
  required String? kind,
  required Future<KashoDatabase?> Function() open,
  required ReminderBridge bridge,
}) async {
  final k = ReminderKind.parse(kind);
  if (k == null) return;
  final KashoDatabase? db;
  try {
    db = await open();
  } on Object catch (e) {
    debugPrint('Reminder failed: ${e.runtimeType}');
    return;
  }
  if (db == null) return;
  try {
    final services = KashoServices(db);
    await ReminderService(services: services).run(k, bridge);
    // Morning and night: the widgets catch up with the new day.
    await refreshWidgets(services);
  } on Object catch (e) {
    debugPrint('Reminder failed: ${e.runtimeType}');
  } finally {
    await db.close();
  }
}
