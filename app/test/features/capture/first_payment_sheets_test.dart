// CEO 2026-12-21: the step-by-step guide for turning on notification access.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/features/capture/first_payment_sheets.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  bool? popped;
  var closed = false;

  Future<void> open(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    popped = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                popped = await showKashoSheet<bool>(
                  context: context,
                  builder: (_) => const TurnOnTrackingSheet(),
                );
                closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the four steps and the restricted-setting note', (
    tester,
  ) async {
    await open(tester);
    expect(TurnOnTrackingSheet.steps, hasLength(4));
    for (final step in TurnOnTrackingSheet.steps) {
      expect(find.text(step), findsOneWidget);
    }
    expect(find.byKey(const Key('guide-restricted')), findsOneWidget);
  });

  testWidgets('Turn on pops true', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('guide-turn-on')));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(popped, isTrue);
  });

  testWidgets('Later pops false', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.byKey(const Key('guide-later')));
    await tester.tap(find.byKey(const Key('guide-later')));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(popped, isFalse);
  });
}
