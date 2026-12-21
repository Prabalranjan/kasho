// The goal sheet warns but never blocks (B-07; CEO ruling 2026-12-22 "warn
// and allow"). Synthetic numbers.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/goal_capacity.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/goals/goal_sheet.dart';
import 'package:material_ui/material_ui.dart';

Money rs(int r) => Money.rupees(r);

final today = CalendarDate(2026, 12, 10);

/// Today's limit is ₹1,500; each rupee a month of a goal takes ₹0.10 off
/// it (a stand-in for the engine, which `goal_capacity_test` covers).
GoalCapacity capacity({int others = 20000}) => GoalCapacity(
  freeAfterBills: rs(60000),
  goalCap: rs(30000),
  othersNeed: rs(others),
  cycle: Cycle(start: CalendarDate(2026, 12, 5), end: CalendarDate(2027, 1, 4)),
  today: today,
  limitNow: rs(1500),
  preview: (g) {
    final monthly = g.recurringAmount ?? g.targetMax!.floorDiv(4);
    final after = rs(1500) - monthly.floorDiv(10);
    return after.isNegative ? Money.zero : after.floorToRupee();
  },
);

void main() {
  GoalForm? popped;

  Future<void> open(WidgetTester tester, GoalCapacity? cap) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    popped = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                popped = await showKashoSheet<GoalForm>(
                  context: context,
                  builder: (_) => GoalSheet(today: today, capacity: cap),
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
  }

  Future<void> fill(WidgetTester tester, String name, String amount) async {
    await tester.enterText(find.byKey(const Key('goal-name')), name);
    await tester.enterText(find.byKey(const Key('goal-amount')), amount);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('save-goal')));
    await tester.pumpAndSettle();
  }

  String note(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('goal-cap'))).data!;

  testWidgets('shows what fits under the amount', (tester) async {
    await open(tester, capacity());
    expect(
      note(tester),
      'You can save up to ₹10,000 a month and keep about ₹967 a day',
    );
  });

  testWidgets('a goal below the safe level warns as you type and still '
      'saves', (tester) async {
    await open(tester, capacity());
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '9000');
    expect(
      note(tester),
      'This lowers your daily spend from ₹1,500 to ₹600, below the ₹967 a '
      'day Kasho keeps safe. You can still save it.',
    );
    await save(tester);
    expect(popped?.amount, rs(9000));
    expect(popped?.deadline, isNull);
  });

  testWidgets('₹0 is said plainly; still saves', (tester) async {
    await open(tester, capacity());
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '20000');
    expect(note(tester), contains('to ₹0 for the rest of this month'));
    await save(tester);
    expect(popped?.amount, rs(20000));
  });

  testWidgets('goals already over the half: a ₹10 goal is saved', (
    tester,
  ) async {
    await open(tester, capacity(others: 37200));
    expect(note(tester), contains('Your goals already ask ₹37,200 a month'));
    await fill(tester, 'Tiny', '10');
    await save(tester);
    expect(popped?.amount, rs(10));
    expect(popped?.deadline, CalendarDate(2027, 3, 31));
  });

  testWidgets('without a capacity there is no line', (tester) async {
    await open(tester, null);
    expect(find.byKey(const Key('goal-cap')), findsNothing);
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '150000');
    await save(tester);
    expect(popped?.amount, rs(150000));
  });

  String errorText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('goal-error'))).data!;

  group('with the keyboard open (CEO 2026-12-22)', () {
    // A tall phone (S26 Ultra class, 412 × 915 dp) with a 330 dp keyboard.
    const keyboard = 330.0;

    Future<void> openWithKeyboard(WidgetTester tester, GoalCapacity cap) async {
      await open(tester, cap);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
      await tester.pumpAndSettle();
    }

    double visibleBottom(WidgetTester tester) =>
        tester.view.physicalSize.height / tester.view.devicePixelRatio -
        keyboard;

    void expectRightUnder(WidgetTester tester, Key field, Finder message) {
      final top = tester.getTopLeft(message).dy;
      final fieldBottom = tester.getBottomLeft(find.byKey(field)).dy;
      expect(top, greaterThanOrEqualTo(fieldBottom));
      expect(top - fieldBottom, lessThan(24));
    }

    void expectVisible(WidgetTester tester, Finder f) {
      expect(f.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(f).dy,
        lessThanOrEqualTo(visibleBottom(tester)),
      );
    }

    testWidgets('a bad amount shows its error right under the amount, above '
        'the keyboard', (tester) async {
      await openWithKeyboard(tester, capacity());
      await fill(tester, 'Trip', '0');
      await tester.showKeyboard(find.byKey(const Key('goal-amount')));
      await save(tester);
      expect(popped, isNull);
      final error = find.byKey(const Key('goal-error'));
      expect(errorText(tester), 'Enter the target, e.g. 20000');
      expectVisible(tester, error);
      expectRightUnder(tester, const Key('goal-amount'), error);
      // The error takes the caption's place; Save stays reachable.
      expect(find.byKey(const Key('goal-cap')), findsNothing);
      expectVisible(tester, find.byKey(const Key('save-goal')));
    });

    testWidgets('a big goal warns right under the amount, visible, and '
        'Save still works', (tester) async {
      await openWithKeyboard(tester, capacity());
      await fill(tester, 'Trip', '50000');
      final warning = find.byKey(const Key('goal-cap'));
      expect(
        tester.widget<Text>(warning).data,
        startsWith('This lowers your daily spend'),
      );
      expectVisible(tester, warning);
      expectRightUnder(tester, const Key('goal-amount'), warning);
      await save(tester);
      expect(popped, isNotNull);
    });

    testWidgets('a missing name shows under the name, scrolled back into '
        'view', (tester) async {
      await openWithKeyboard(tester, capacity());
      await fill(tester, '', '5000');
      // Scroll the form to its end, so the name field is out of view.
      await tester.drag(
        find.byKey(const Key('goal-amount')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('goal-name')).hitTestable(), findsNothing);
      await save(tester);
      final error = find.byKey(const Key('goal-error'));
      expect(errorText(tester), 'What is it for? e.g. Goa trip');
      expectVisible(tester, error);
      expectRightUnder(tester, const Key('goal-name'), error);
    });
  });
}
