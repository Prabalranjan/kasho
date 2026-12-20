import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/plan/spending_plan.dart';
import 'package:kasho/features/plan/plan_chip.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'the chip shows the plan beside Kasho’s number, masked with amounts',
    () {
      const kasho = Money.rupees(1350);
      expect(planChipLabel(null, kasho), 'Plan your own limit');
      final plan = SpendingPlan(
        daily: const Money.rupees(500),
        scope: PlanScope.untilSalary,
        setOn: CalendarDate(2026, 12, 18),
      );
      expect(
        planChipLabel(plan, kasho),
        'Your plan ₹500 a day · Kasho says ₹1,350',
      );
      expect(planChipLabel(plan, kasho, hidden: true), isNot(contains('500')));
    },
  );

  test('two lines: the plan, then Kasho’s number (no "…", CEO 2026-12-20)', () {
    const kasho = Money.rupees(1350);
    final plan = SpendingPlan(
      daily: const Money.rupees(500),
      scope: PlanScope.untilSalary,
      setOn: CalendarDate(2026, 12, 18),
    );
    expect(planChipLines(plan, kasho), (
      'Your plan ₹500 a day',
      'Kasho says ₹1,350',
    ));
    expect(planChipLines(null, kasho), ('Plan your own limit', null));
  });

  testWidgets('a narrow phone with big text shows the whole plan', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = SpendingPlan(
      daily: const Money.rupees(12500),
      scope: PlanScope.untilSalary,
      setOn: CalendarDate(2026, 12, 18),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(
            body: Center(
              child: PlanChip(
                plan: plan,
                kashoSays: const Money.rupees(1669),
                hidden: false,
                onTap: () async {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Your plan ₹12,500 a day'), findsOneWidget);
    expect(find.text('Kasho says ₹1,669'), findsOneWidget);
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(t.overflow, isNot(TextOverflow.ellipsis));
    }
    expect(tester.takeException(), isNull);
  });
}
