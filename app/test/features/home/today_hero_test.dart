// CEO 2026-12-18: spent is the big number, with the share used and what is
// left below, and
// messages that pop out of the app and back into it.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/amount_privacy.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/features/common/components/pop_message.dart';
import 'package:kasho/features/home/today_hero.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _hero(
  WidgetTester tester,
  Money spent, {
  int limit = 800,
  bool hidden = false,
}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  return tester.pumpWidget(
    MaterialApp(
      theme: KashoTheme.light,
      home: Scaffold(
        body: Center(
          child: TodayHero(
            day: DayStatus(
              date: CalendarDate(2026, 12, 15),
              allowance: Money.rupees(limit),
              spentToday: spent,
              daysLeft: 10,
              remainingAtDayStart: Money.rupees(limit * 10),
            ),
            hidden: hidden,
            privacy: AmountPrivacy(hidden: hidden),
            onOpenBreakdown: () {},
            onShowToday: () {},
          ),
        ),
      ),
    ),
  );
}

Finder _in(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  test('share of the limit', () {
    const limit = Money.rupees(800);
    expect(spentShareLabel(const Money.rupees(360), limit), '45% spent');
    expect(spentShareLabel(const Money.rupees(1), limit), 'Under 1% spent');
    expect(spentShareLabel(const Money.rupees(920), limit), '115% spent');
    expect(spentShareLabel(Money.zero, limit), 'Nothing spent');
    expect(
      spentShareLabel(const Money.rupees(5), Money.zero),
      'Over the limit',
    );
  });

  testWidgets('before spending: the limit alone', (tester) async {
    await _hero(tester, Money.zero);
    expect(find.text('SAFE TO SPEND TODAY'), findsOneWidget);
    expect(_in('left-today', '800'), findsOneWidget);
    expect(find.byKey(const Key('spent-today')), findsNothing);
    expect(find.text('Nothing spent yet'), findsOneWidget);
  });

  testWidgets('after spending: what was spent is the big number, with '
      'what is left of the limit below, in the same height', (tester) async {
    await _hero(tester, Money.zero);
    final before = tester.getSize(find.byType(TodayHero)).height;
    final limitHeight = tester
        .getSize(find.byKey(const Key('left-today')))
        .height;
    await _hero(tester, const Money.paise(35950));
    expect(find.text('SPENT TODAY'), findsOneWidget);
    expect(_in('spent-today', '360'), findsOneWidget);
    expect(_in('left-today', '440'), findsOneWidget);
    expect(find.text(' left of ₹800'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('spent-today'))).height,
      limitHeight,
      reason: 'spent takes the full hero size the limit had',
    );
    expect(
      tester.getSize(find.byKey(const Key('left-today'))).height,
      lessThan(limitHeight / 2),
    );
    expect(find.text('44% spent'), findsOneWidget);
    expect(tester.getSize(find.byType(TodayHero)).height, before);
  });

  testWidgets('over the limit, and hidden gives nothing away', (tester) async {
    await _hero(tester, const Money.rupees(920));
    expect(_in('spent-today', '920'), findsOneWidget);
    expect(_in('left-today', '120'), findsOneWidget);
    expect(find.text(' over ₹800'), findsOneWidget);
    expect(find.text('115% spent'), findsOneWidget);
    await _hero(tester, const Money.rupees(920), hidden: true);
    expect(find.textContaining('over'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining(RegExp(r'\d')), findsNothing);
  });

  testWidgets('long amounts fit a narrow phone with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _hero(tester, const Money.rupees(1234567), limit: 9876543);
    expect(tester.takeException(), isNull);
  });

  group('pop message', () {
    Future<BuildContext> host(WidgetTester tester, {bool still = false}) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: const Scaffold(body: SizedBox(key: Key('host'))),
        ),
      );
      return tester.element(find.byKey(const Key('host')));
    }

    double scale(WidgetTester tester, String text) => tester
        .widget<ScaleTransition>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;

    testWidgets('grows in, waits, shrinks back, and is gone', (tester) async {
      final context = await host(tester);
      showPopMessage(context, 'Saved');
      await tester.pump();
      expect(scale(tester, 'Saved'), closeTo(0.6, 0.01));
      await tester.pump(const Duration(milliseconds: 400));
      expect(scale(tester, 'Saved'), 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(tester, 'Saved'), lessThan(1));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('a new message replaces the old; Undo acts once', (
      tester,
    ) async {
      final context = await host(tester);
      var undone = 0;
      showPopMessage(context, 'One');
      await tester.pump(const Duration(milliseconds: 400));
      showPopMessage(
        context,
        'Two',
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('One'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Undo'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Two'), findsNothing);
    });

    testWidgets('Remove animations: appears and goes without moving', (
      tester,
    ) async {
      final context = await host(tester, still: true);
      showPopMessage(context, 'Saved');
      await tester.pump();
      await tester.pump();
      expect(scale(tester, 'Saved'), 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      await tester.pump();
      expect(find.text('Saved'), findsNothing);
    });
  });
}
