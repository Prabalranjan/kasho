// ADR-0013 §1: the plan sheet shows Kasho's number, advises live from the
// engine, saves the user's plan and gives the limit back to Kasho.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/plan/plan_controller.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/plan/spending_plan.dart';
import 'package:kasho/features/plan/plan_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../screen.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  final today = CalendarDate(2026, 12, 1);
  PlanChange? result;

  setUpAll(loadKashoFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, {bool mask = false}) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(412, 915) * 3;
    addTearDown(tester.view.reset);
    db = openTestDatabase();
    services = KashoServices(db);
    await tester.runAsync(
      () => completeOnboarding(
        services,
        const OnboardingAnswers(
          salaryDay: 1,
          expectedSalary: Money.rupees(78000),
          bankName: 'HDFC',
          bankBalance: Money.rupees(95000),
          salaryAlreadyArrived: true,
        ),
        today: today,
      ),
    );
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => result = await openPlanSheet(
                  context,
                  services,
                  today: () => today,
                  maskAmounts: mask,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> typeRupees(WidgetTester tester, int rupees) async {
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byKey(const ValueKey('kasho-key-delete')));
    }
    for (final d in '$rupees'.split('')) {
      await tester.tap(find.byKey(ValueKey('kasho-key-$d')));
    }
    await tester.pump();
  }

  testWidgets('shows Kasho’s number and saves a plan until salary', (
    tester,
  ) async {
    await open(tester);
    expect(find.byKey(const Key('plan-kasho-number')), findsOneWidget);
    expect(find.byKey(const Key('plan-clear')), findsNothing);

    await tester.tap(find.text('Every day until salary'));
    await typeRupees(tester, 300);
    final advice = tester.widget<Text>(find.byKey(const Key('plan-advice')));
    expect(advice.data, contains('₹'));

    await tester.tap(find.byKey(const Key('plan-save')));
    await settle(tester);
    expect(result, isA<PlanSaved>());
    final plan = (result! as PlanSaved).plan;
    expect(plan.daily, const Money.rupees(300));
    expect(plan.scope, PlanScope.untilSalary);
    await tester.runAsync(() => db.close());
  });

  testWidgets('with a plan, Use Kasho’s number clears it', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('plan-save')));
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);

    await tester.tap(find.byKey(const Key('plan-clear')));
    await settle(tester);
    expect(result, isA<PlanCleared>());
    final day = await tester.runAsync(
      () => PlanController(services, today: () => today).load(),
    );
    expect(day!.plan, isNull);
    await tester.runAsync(() => db.close());
  });

  testWidgets('the privacy mask hides every amount', (tester) async {
    await open(tester, mask: true);
    for (final key in ['plan-kasho-number', 'plan-advice']) {
      final text = tester.widget<Text>(find.byKey(Key(key))).data!;
      expect(text, isNot(matches(RegExp(r'₹\s?\d'))), reason: key);
    }
    await tester.runAsync(() => db.close());
  });
}
