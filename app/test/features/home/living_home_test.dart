// ADR-0013 §3 and CEO 2026-12-16 items 5–6: the hero is a fuel tank that
// drains with the day's limit; a past day shows what was spent and what it
// did to the days after.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/home/fuel_tank.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

LedgerTransaction _spend(String id, CalendarDate on, int rupees) =>
    LedgerTransaction(
      id: id,
      accountId: 'hdfc',
      amount: Money.rupees(rupees),
      direction: TxnDirection.debit,
      type: TxnType.spend,
      date: on,
      timestamp: DateTime(on.year, on.month, on.day, 13),
      source: TxnSource.manual,
      merchant: 'LUNCH',
    );

void main() {
  test('the fuel warms: green, yellow, orange, soft red', () {
    expect(fuelShade(0), KashoTokens.tankPlenty);
    expect(fuelShade(0.4), KashoTokens.tankPlenty);
    expect(fuelShade(0.5), KashoTokens.tankHalf);
    expect(fuelShade(0.69), KashoTokens.tankHalf);
    expect(fuelShade(0.75), KashoTokens.tankWarm);
    expect(fuelShade(0.84), KashoTokens.tankWarm);
    expect(fuelShade(0.9), KashoTokens.tankLow);
    expect(fuelShade(1), KashoTokens.tankLow);
  });

  testWidgets('the surface follows the phone’s tilt, and not with '
      'animations removed', (tester) async {
    final rolls = StreamController<double>.broadcast();
    final before = tankTiltSource;
    tankTiltSource = () => rolls.stream;
    addTearDown(() {
      tankTiltSource = before;
      rolls.close();
    });
    var listened = false;
    rolls.onListen = () => listened = true;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.light,
        home: const Center(
          child: FuelTank(used: 0.3, child: SizedBox(width: 200, height: 160)),
        ),
      ),
    );
    expect(listened, isFalse, reason: 'Remove animations: no sensor');
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.light,
        home: const Center(
          child: FuelTank(
            key: Key('moving'),
            used: 0.3,
            child: SizedBox(width: 200, height: 160),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(listened, isTrue);
    rolls.add(0.3);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('the tank warms only from 90% used', () {
    expect(tankWarmth(0), 0);
    expect(tankWarmth(0.89), 0);
    expect(tankWarmth(0.95), closeTo(0.5, 1e-9));
    expect(tankWarmth(1), 1);
  });

  testWidgets('the tank holds what is left and hides it with amounts', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    Future<void> pump(double used, {bool hidden = false}) => tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Center(
          child: FuelTank(
            used: used,
            hidden: hidden,
            child: const SizedBox(width: 200, height: 160),
          ),
        ),
      ),
    );
    await pump(0.3);
    expect(
      find.bySemanticsLabel('70 percent of today’s limit left'),
      findsOneWidget,
    );
    await pump(0.3, hidden: true);
    expect(find.bySemanticsLabel(RegExp('percent')), findsNothing);
  });

  testWidgets('home: the hero sits in the tank', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    expect(
      find.descendant(
        of: find.byKey(const Key('fuel-tank')),
        matching: find.byKey(const Key('allowance')),
      ),
      findsOneWidget,
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a past day shows its spending and what it did to the days '
      'after; today comes back', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(
      () => h.services.transactions.upsert(
        _spend('lunch', CalendarDate(2026, 12, 14), 120),
      ),
    );
    final home = await pumpHome(tester, h);
    expect(find.byKey(const Key('past-hero')), findsNothing);

    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await settleHome(tester);
    expect(find.byKey(const Key('past-hero')), findsOneWidget);
    expect(find.text('SPENT ON MON, 14 DEC'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('past-spent')),
        matching: find.textContaining('120'),
      ),
      findsWidgets,
    );
    final effect = tester.widget<Text>(find.byKey(const Key('past-effect')));
    expect(effect.data, contains('unspent'));
    expect(effect.data, contains('days after'));
    expect(find.byKey(const Key('allowance')), findsNothing);
    final voice = tester.widget<VoiceLine>(find.byKey(const Key('voice-line')));
    expect(voice.text, contains('That day'), reason: 'looks back, not today');
    final pastTop = tester.getTopLeft(find.byKey(const Key('voice-line'))).dy;
    final stripTop = tester
        .getTopLeft(find.byKey(const Key('day-2026-12-14')))
        .dy;

    await tester.tap(find.byKey(const Key('day-2026-12-15')));
    await settleHome(tester);
    expect(find.byKey(const Key('past-hero')), findsNothing);
    expect(find.byKey(const Key('allowance')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('voice-line'))).dy,
      pastTop,
      reason: 'nothing below the hero moves when the date changes',
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('day-2026-12-14'))).dy,
      stripTop,
      reason: 'the date strip stays put too',
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a past day keeps amounts masked', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(
      () => h.services.transactions.upsert(
        _spend('lunch', CalendarDate(2026, 12, 14), 120),
      ),
    );
    final home = await pumpHome(tester, h, hidden: true);
    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await settleHome(tester);
    for (final key in ['past-limit', 'past-effect']) {
      final text = tester.widget<Text>(find.byKey(Key(key))).data!;
      expect(text, isNot(matches(RegExp(r'₹\s?\d'))), reason: key);
    }
    home.dispose();
    await tester.runAsync(h.close);
  });
}
