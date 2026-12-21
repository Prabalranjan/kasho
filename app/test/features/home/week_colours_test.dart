// The "This week" card and the widgets colour each day's bar like the tank
// (CEO 2026-12-21): green when the day was easy, red when it went over.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/features/home/fuel_tank.dart';
import 'package:kasho/features/home/home_cards.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = CalendarDate(2026, 12, 21);

  group('DaySpend.used', () {
    test('spent against the day’s own limit', () {
      final d = DaySpend(
        today,
        const Money.rupees(500),
        limit: const Money.rupees(1000),
      );
      expect(d.used, 0.5);
    });

    test('over the limit is more than 1', () {
      final d = DaySpend(
        today,
        const Money.rupees(1500),
        limit: const Money.rupees(1000),
      );
      expect(d.used, 1.5);
    });

    test('no limit recorded: no colour', () {
      expect(DaySpend(today, const Money.rupees(100)).used, isNull);
    });

    test('a zero limit: spending is a full day, nothing spent no colour', () {
      expect(
        DaySpend(today, const Money.rupees(1), limit: Money.zero).used,
        1.0,
      );
      expect(DaySpend(today, Money.zero, limit: Money.zero).used, isNull);
    });
  });

  Future<Color> barColour(
    WidgetTester tester, {
    required bool hidden,
    required DaySpend day,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final week = [
      for (var i = 6; i >= 1; i--)
        DaySpend(today.addDays(-i), const Money.rupees(10)),
      day,
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Scaffold(
          body: WeekCard(
            week: week,
            selected: today,
            hidden: hidden,
            onSelectDay: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    final bar = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(Key('week-bar-${day.date.day}')),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return (bar.decoration! as BoxDecoration).color!;
  }

  testWidgets('a day over its limit is red', (tester) async {
    final colour = await barColour(
      tester,
      hidden: false,
      day: DaySpend(
        today,
        const Money.rupees(1200),
        limit: const Money.rupees(1000),
      ),
    );
    expect(colour, fuelShade(1.2));
    expect(colour, KashoTokens.tankLow);
  });

  testWidgets('an easy day is green', (tester) async {
    final colour = await barColour(
      tester,
      hidden: false,
      day: DaySpend(
        today,
        const Money.rupees(200),
        limit: const Money.rupees(1000),
      ),
    );
    expect(colour, KashoTokens.tankPlenty);
  });

  testWidgets('hidden amounts: neutral, like the tank', (tester) async {
    final colour = await barColour(
      tester,
      hidden: true,
      day: DaySpend(
        today,
        const Money.rupees(1200),
        limit: const Money.rupees(1000),
      ),
    );
    expect(colour, isNot(KashoTokens.tankLow));
    expect(colour, isNot(KashoTokens.tankPlenty));
  });
}
