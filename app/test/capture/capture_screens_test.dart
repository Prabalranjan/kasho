import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/capture/capture_module.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/capture/raw_notification.dart';
import 'package:kasho/features/capture/capture_consent_screen.dart';
import 'package:kasho/features/capture/capture_status_screen.dart';
import 'package:kasho/features/capture/sample_inbox_screen.dart';
import 'package:kasho/platform/notification_bridge.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Widget _app(Widget home) => MaterialApp(theme: KashoTheme.light, home: home);

void _calm(WidgetTester tester) =>
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);

/// Lets real database futures finish and frames run, without
/// `pumpAndSettle` (a loading spinner never settles).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('consent: explains, agrees, and can be declined', (tester) async {
    _calm(tester);
    var agreed = 0;
    bool? popped;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                popped = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        CaptureConsentScreen(onAgree: () async => agreed++),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('It stays on this phone'), findsOneWidget);
    expect(find.textContaining('never saved'), findsOneWidget);
    await tester.tap(find.byKey(const Key('capture-agree')));
    await tester.pumpAndSettle();
    expect((agreed, popped), (1, true));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('capture-not-now')));
    await tester.pumpAndSettle();
    expect((agreed, popped), (1, false));
  });

  testWidgets('status: off → consent → system settings; no dev tools', (
    tester,
  ) async {
    _calm(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final module = CaptureModule(h.services, bridge: h.bridge);
    await tester.pumpWidget(_app(CaptureStatusScreen(module: module)));
    await _settle(tester);
    expect(find.text('Off'), findsOneWidget);
    expect(find.byKey(const Key('capture-restricted')), findsOneWidget);
    expect(find.byKey(const Key('capture-sample-inbox')), findsNothing);
    expect(find.byKey(const Key('capture-battery')), findsNothing);
    await tester.tap(find.byKey(const Key('capture-turn-on')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('capture-agree')));
    await _settle(tester);
    expect(h.bridge.accessOpened, 1);
    expect(await tester.runAsync(h.settings.consentOn), isNotNull);

    h.bridge.granted = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(find.text('On'), findsOneWidget);
    expect(find.byKey(const Key('capture-battery')), findsOneWidget);
    expect(find.byKey(const Key('capture-restricted')), findsNothing);
    expect(find.textContaining('None yet'), findsOneWidget);

    // Android stopped the listener on a OnePlus: say so, with its steps.
    await tester.runAsync(
      () => h.settings.setLastAlert(
        DateTime(2026, 12, 15, 14, 9),
        CapturePackages.googleMessages,
      ),
    );
    h.bridge.info = const TrackingInfo(
      connected: false,
      maker: 'OnePlus',
      androidSdk: 34,
      smsApp: 'Truecaller',
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);
    expect(find.text('Paused by your phone'), findsOneWidget);
    expect(find.textContaining('auto launch'), findsOneWidget);
    expect(find.textContaining('15 Dec, 2:09 pm'), findsOneWidget);
    expect(find.textContaining('Truecaller'), findsOneWidget);
    await tester.tap(find.byKey(const Key('capture-battery-open')));
    expect(h.bridge.batteryOpened, 1);
    await tester.pumpWidget(const SizedBox());
    // stop() waits for the last run, which lives in the test's fake zone:
    // start it here and pump until it is done.
    var stopped = false;
    unawaited(module.stop().then((_) => stopped = true));
    await _settle(tester);
    expect(stopped, isTrue);
    await tester.runAsync(() async {
      await module.service.dispose();
      await h.close();
    });
  });

  testWidgets('sample inbox lists, copies and clears', (tester) async {
    _calm(tester);
    final bridge = FakeBridge()
      ..inbox.add(
        RawNotification(
          id: 'a',
          packageName: CapturePackages.phonePe,
          title: 'PhonePe',
          text: 'SYNTHETIC Paid ₹5 to X',
          postedAt: DateTime(2026, 12, 15, 10),
        ),
      );
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(_app(SampleInboxScreen(bridge: bridge)));
    await tester.pumpAndSettle();
    expect(find.textContaining('SYNTHETIC Paid'), findsOneWidget);
    expect(find.text('com.example.bank'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy'));
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsOneWidget);
    expect(copied, contains('SYNTHETIC Paid'));
    await tester.tap(find.byKey(const Key('inbox-copy-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inbox-clear')));
    await tester.pumpAndSettle();
    expect(find.text('No alerts yet.'), findsOneWidget);
  });
}
