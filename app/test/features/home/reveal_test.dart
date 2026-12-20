// WP 1b-UI-07 item 5: revealing amounts counts the digits up and fills
// the numbers, with a light haptic (ui-direction v3 §8).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/rupee_format.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

String _leftText(WidgetTester tester) {
  final texts = tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(const Key('left-today')),
      matching: find.byType(Text),
    ),
  );
  return texts.last.data!;
}

String _share(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('spent-share'))).data!;

void main() {
  testWidgets('the eye counts the numbers up, shows the share, and buzzes', (
    tester,
  ) async {
    // Animations on for this test.
    await tester.binding.setSurfaceSize(const Size(420, 3200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add('$call');
        return null;
      },
    );
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h, hidden: true);
    // Spend something so the bar has a fill to show.
    final saving = home.addSpend(
      amount: const Money.rupees(300),
      accountId: 'cash',
    );
    await settleHome(tester);
    await saving;
    await settleHome(tester);
    final left = (home.state as HomeReady).snapshot.day.leftToday;
    final finalText = formatRupees(left).substring(1);

    expect(_leftText(tester), isNot(matches(RegExp(r'\d'))));
    expect(
      _share(tester),
      'Today’s payments',
      reason: 'no hint at the amounts while hidden',
    );

    await tester.tap(find.byKey(const Key('toggle-amounts')));
    expect(haptics, isNotEmpty, reason: 'a light haptic on the eye');
    await tester.pump(); // the reveal starts on this frame
    await tester.pump(const Duration(milliseconds: 250));
    final midway = _leftText(tester);
    expect(midway, isNot(finalText), reason: 'still counting up');
    expect(midway, matches(RegExp(r'\d')));

    await tester.pump(const Duration(milliseconds: 1200));
    expect(_leftText(tester), finalText);
    final share = 30000 * 100 ~/ (left.paise + 30000);
    expect(_share(tester), '$share% spent');

    // Hiding is instant.
    await tester.tap(find.byKey(const Key('toggle-amounts')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_leftText(tester), isNot(matches(RegExp(r'\d'))));
    expect(_share(tester), 'Today’s payments');

    home.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.close);
  });

  testWidgets('with Remove animations the reveal is instant', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h, hidden: true);
    final left = (home.state as HomeReady).snapshot.day.leftToday;
    await tester.tap(find.byKey(const Key('toggle-amounts')));
    await tester.pump();
    expect(_leftText(tester), formatRupees(left).substring(1));
    home.dispose();
    await tester.runAsync(h.close);
  });
}
