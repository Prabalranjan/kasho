// The goal sheet keeps goals inside the spending floor (CEO ruling
// 2026-12-21, B-07). Synthetic numbers.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/goal_capacity.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/goals/goal_sheet.dart';
import 'package:material_ui/material_ui.dart';

Money rs(int r) => Money.rupees(r);

final today = CalendarDate(2026, 12, 10);

GoalCapacity capacity({int others = 20000}) => GoalCapacity(
  freeAfterBills: rs(60000),
  goalCap: rs(30000),
  othersNeed: rs(others),
  cycle: Cycle(start: CalendarDate(2026, 12, 5), end: CalendarDate(2027, 1, 4)),
  calendar: const SalaryCycleCalendar(salaryDay: 5),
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

  String errorText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('goal-error'))).data!;

  testWidgets('shows the cap under the amount', (tester) async {
    await open(tester, capacity());
    expect(
      find.text(
        'You can save up to ₹10,000 a month — keeps about ₹967 a day for '
        'spending',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a monthly goal above the cap is not saved; "Use ₹X" fixes it', (
    tester,
  ) async {
    await open(tester, capacity());
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '15000');
    await save(tester);
    expect(popped, isNull);
    expect(errorText(tester), 'Up to ₹10,000 a month keeps your days funded');
    expect(find.text('Use ₹10,000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('goal-fix-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goal-error')), findsNothing);
    await save(tester);
    expect(popped?.amount, rs(10000));
    expect(popped?.deadline, isNull);
  });

  testWidgets('a target by a date above the cap offers a later date or a '
      'smaller target', (tester) async {
    await open(tester, capacity());
    // The date wheel starts at 31 Mar 2027: 4 salaries (Dec … Mar).
    await fill(tester, 'Trip', '50000');
    await save(tester);
    expect(popped, isNull);
    expect(
      errorText(tester),
      'That needs ₹12,500 a month. Up to ₹10,000 a month keeps your days '
      'funded',
    );
    expect(find.text('Move to 5 Apr 2027'), findsOneWidget);
    expect(find.text('Use ₹40,000'), findsOneWidget);

    await tester.tap(find.text('Use ₹40,000'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(popped?.amount, rs(40000));
    expect(popped?.deadline, CalendarDate(2027, 3, 31));
  });

  testWidgets('"Move to" sets the earliest date that fits', (tester) async {
    await open(tester, capacity());
    await fill(tester, 'Trip', '50000');
    await save(tester);
    await tester.tap(find.text('Move to 5 Apr 2027'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(popped?.amount, rs(50000));
    expect(popped?.deadline, CalendarDate(2027, 4, 5));
  });

  testWidgets('no room left: says why and offers no fix', (tester) async {
    await open(tester, capacity(others: 30000));
    expect(
      find.text(
        'Bills and your current goals already use the savings share of '
        'this month',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '500');
    await save(tester);
    expect(popped, isNull);
    expect(errorText(tester), contains('Lower another goal first'));
    expect(find.byKey(const Key('goal-fix-0')), findsNothing);
  });

  testWidgets('without a capacity nothing is capped', (tester) async {
    await open(tester, null);
    expect(find.byKey(const Key('goal-cap')), findsNothing);
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await fill(tester, 'Car', '150000');
    await save(tester);
    expect(popped?.amount, rs(150000));
  });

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

    testWidgets('an over-the-cap error and its fixes sit under the amount, '
        'visible', (tester) async {
      await openWithKeyboard(tester, capacity());
      await fill(tester, 'Trip', '50000');
      await save(tester);
      final error = find.byKey(const Key('goal-error'));
      expect(errorText(tester), startsWith('That needs ₹12,500 a month'));
      expectVisible(tester, error);
      expectRightUnder(tester, const Key('goal-amount'), error);
      expectVisible(tester, find.byKey(const Key('goal-fix-0')));
      expectVisible(tester, find.byKey(const Key('goal-fix-1')));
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
