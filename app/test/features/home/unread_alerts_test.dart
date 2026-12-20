import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

Future<CaptureHarness> _seed(WidgetTester tester) async {
  await calmHome(tester);
  final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
  h.post(
    CapturePackages.googleMessages,
    'A/c XX1234 txn Rs.450.50 at TEA STALL Ref 600000000901',
    title: 'AX-NEWBNK-S',
    at: DateTime(2026, 12, 14, 14, 9),
  );
  await tester.runAsync(h.service.run);
  await pumpHome(tester, h);
  return h;
}

void main() {
  testWidgets('an unreadable alert can be typed in, on its own day', (
    tester,
  ) async {
    final h = await _seed(tester);
    expect(find.text('Bank alert'), findsOneWidget);
    expect(find.textContaining('14 Dec, 2:09 pm'), findsOneWidget);
    expect(find.textContaining('TEA'), findsNothing);
    await tester.tap(find.text('Bank alert'));
    await settleHome(tester);
    expect(find.byKey(const Key('from-alert')), findsOneWidget);
    expect(find.text('450.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-spend')));
    await settleHome(tester);
    expect(find.text('Bank alert'), findsNothing);
    final saved = (await tester.runAsync(h.all))!.single;
    expect(saved.amount, const Money.paise(45050));
    expect(saved.date.day, 14);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.close);
  });

  testWidgets('swiping it away can be undone', (tester) async {
    final h = await _seed(tester);
    await tester.drag(find.text('Bank alert'), const Offset(-600, 0));
    await settleHome(tester);
    expect(find.text('Bank alert'), findsNothing);
    expect(find.text('Alert ignored'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settleHome(tester);
    expect(find.text('Bank alert'), findsOneWidget);
    expect(await tester.runAsync(h.all), isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.close);
  });
}
