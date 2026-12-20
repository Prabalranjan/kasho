// ADR-0013 §3: alerts are off until turned on; turning on asks Android;
// the shares and the big-payment rule are the user's.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/features/settings/spend_alerts_section.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import '../../data/support/fixtures.dart' show openTestDatabase;

void main() {
  testWidgets('turn on, pick shares and the big-payment rule', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final db = openTestDatabase();
    final services = KashoServices(db);
    final bridge = FakeBridge();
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
            child: SpendAlertsSection(
              settings: services.settings,
              bridge: bridge,
            ),
          ),
        ),
      ),
    );
    await settle();
    expect(find.byKey(const Key('alert-at-50')), findsNothing, reason: 'off');

    bridge.notifyAllowed = false;
    await tester.tap(find.byType(Switch));
    await settle();
    expect(find.byKey(const Key('alerts-note')), findsOneWidget);
    expect(
      (await tester.runAsync(services.settings.alertSettings))!.enabled,
      isFalse,
    );

    bridge.notifyAllowed = true;
    await tester.tap(find.byType(Switch));
    await settle();
    await tester.tap(find.byKey(const Key('alert-at-50')));
    await settle();
    await tester.tap(find.text('30%'));
    await settle();
    final s = (await tester.runAsync(services.settings.alertSettings))!;
    expect(s.enabled, isTrue);
    expect(s.thresholds, [70, 90, 100]);
    expect(s.bigShare, 30);
    await tester.runAsync(db.close);
  });
}
