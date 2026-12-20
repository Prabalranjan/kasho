// WP 1b-UI-07 item 6: everything on home is tappable, and the working
// cards show real data only (ui-direction v3 §4, §9).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

void main() {
  testWidgets('the hero opens how today’s number works', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await tester.tap(find.byKey(const Key('allowance')));
    await settleHome(tester);
    expect(find.text('How today’s number works'), findsOneWidget);
    expect(find.byKey(const Key('breakdown-allowance')), findsOneWidget);
    expect(find.byKey(const Key('breakdown-free')), findsOneWidget);
    expect(find.text('Days left, today included'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('widgets hide without data; bills, goals and accounts are in '
      'the side menu (v4 §3)', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    expect(find.byKey(const Key('week-card')), findsNothing);
    expect(find.byKey(const Key('planned-card')), findsNothing);
    expect(find.byKey(const Key('bills-card')), findsNothing);
    expect(find.byKey(const Key('goals-card')), findsNothing);
    expect(find.byKey(const Key('accounts-card')), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('this week: a bar selects its day', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    final saving = home.addSpend(
      amount: const Money.rupees(120),
      accountId: 'cash',
      merchant: 'Lunch',
    );
    await settleHome(tester);
    await saving;
    await settleHome(tester);
    expect(find.byKey(const Key('week-card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('week-bar-14')));
    await settleHome(tester);
    expect(find.text('MON, 14 DEC'), findsOneWidget);
    expect(find.byKey(const Key('day-empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('week-bar-15')));
    await settleHome(tester);
    expect(find.text('1 payment'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('the spending bar brings back today', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await tester.tap(find.byKey(const Key('day-2026-12-13')));
    await settleHome(tester);
    expect(find.text('SUN, 13 DEC'), findsOneWidget);
    await tester.tap(find.byKey(const Key('spend-bar-tap')));
    await settleHome(tester);
    expect(find.text('TODAY'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });
}
