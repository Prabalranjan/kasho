// WP 1e-03: reminders are off until turned on; turning on asks Android;
// the times change on wheels and re-arm the alarms.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/reminders/reminder_settings.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/features/settings/reminders_section.dart';
import 'package:kasho/platform/reminder_bridge.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import '../../data/support/fixtures.dart' show openTestDatabase;

final class _FakeReminders implements ReminderBridge {
  final scheduled = <(bool, int, int)>[];

  @override
  Future<bool> post({
    required String title,
    required String text,
    required String publicText,
  }) async => true;

  @override
  Future<void> schedule({
    required bool enabled,
    required int morning,
    required int night,
  }) async => scheduled.add((enabled, morning, night));
}

void main() {
  testWidgets('off by default; on asks permission; times re-arm', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final db = openTestDatabase();
    final services = KashoServices(db);
    final permission = FakeBridge();
    final reminders = _FakeReminders();
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RemindersSection(
              settings: services.settings,
              permission: permission,
              reminders: reminders,
            ),
          ),
        ),
      ),
    );
    await settle();
    expect(find.byKey(const Key('reminder-morning')), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(reminders.scheduled, isEmpty, reason: 'no alarm until turned on');

    permission.notifyAllowed = false;
    await tester.tap(find.byType(Switch));
    await settle();
    expect(find.byKey(const Key('reminders-note')), findsOneWidget);
    expect(reminders.scheduled, isEmpty);
    expect(
      (await tester.runAsync(services.settings.reminderSettings))!.enabled,
      isFalse,
    );

    permission.notifyAllowed = true;
    await tester.tap(find.byType(Switch));
    await settle();
    expect(reminders.scheduled, [(true, 8 * 60 + 30, 21 * 60 + 30)]);
    expect(find.text('8:30 AM'), findsOneWidget);
    expect(find.text('9:30 PM'), findsOneWidget);
    expect(
      find.textContaining('Amounts are hidden'),
      findsOneWidget,
      reason: 'amounts start hidden, so reminders carry none',
    );

    await tester.tap(find.byKey(const Key('reminder-morning')));
    await settle();
    // One row down the minute wheel: 8:35.
    await tester.drag(
      find.byKey(const Key('wheel-minute')),
      const Offset(0, -48),
    );
    await settle();
    await tester.tap(find.byKey(const Key('reminder-time-save')));
    await settle();
    final saved = (await tester.runAsync(services.settings.reminderSettings))!;
    expect(saved, const ReminderSettings(enabled: true, morning: 8 * 60 + 35));
    expect(reminders.scheduled.last, (true, 8 * 60 + 35, 21 * 60 + 30));
    expect(find.text('8:35 AM'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await settle();
    expect(reminders.scheduled.last.$1, isFalse, reason: 'alarms cancelled');
    await tester.runAsync(db.close);
  });
}
