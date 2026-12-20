// WP 1b-UI-08 item 3: home holds only the hero, review, the day selector
// with a collapsed day summary (stats first, then the entries), Planned to
// save and the week chart (ui-direction v4 §3).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:material_ui/material_ui.dart';

import 'home_support.dart';

Goal _goal(String id, String name, int monthly) => Goal(
  id: id,
  name: name,
  kind: GoalKind.recurring,
  priority: 1,
  createdOn: CalendarDate(2026, 12, 1),
  recurringAmount: Money.rupees(monthly),
);

void main() {
  testWidgets('the day is one collapsed card: count, spent, received', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h);

    expect(find.byKey(const Key('day-summary')), findsOneWidget);
    expect(find.text('2 payments'), findsOneWidget);
    expect(find.text('₹480 spent · ₹300 received'), findsOneWidget);
    expect(find.byKey(const Key('day-stats')), findsNothing);
    expect(find.byKey(const Key('day-entries')), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('View shows the stats first; Show payments then the list', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h);

    await tester.tap(find.byKey(const Key('day-view')));
    await settleHome(tester);
    expect(find.byKey(const Key('day-stats')), findsOneWidget);
    expect(find.text('BY ACCOUNT'), findsOneWidget);
    expect(find.text('BIGGEST PAYMENTS'), findsOneWidget);
    expect(find.text('SMS 1 · Apps 1'), findsOneWidget);
    expect(find.byKey(const Key('day-entries')), findsNothing);

    await openDayList(tester, alreadyViewing: true);
    expect(find.byKey(const Key('day-entries')), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsWidgets);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('hidden amounts mask the summary and the stats', (tester) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    final home = await pumpHome(tester, h, hidden: true);

    expect(find.textContaining('₹480'), findsNothing);
    expect(find.textContaining('₹300'), findsNothing);
    expect(find.text('2 payments'), findsOneWidget, reason: 'counts stay');
    await tester.tap(find.byKey(const Key('day-view')));
    await settleHome(tester);
    expect(find.textContaining('₹480'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('Planned to save shows savings goals, never bill pots; '
      'bills, goals and accounts are off home', (tester) async {
    await calmHome(tester);
    final h = await seedCaptures(tester);
    await tester.runAsync(() async {
      await h.services.goals.upsert(_goal('goal-trip', 'Trip', 2000));
      await h.services.goals.upsert(
        _goal('${OnboardingIds.billFundPrefix}prime', 'Prime', 125),
      );
    });
    final home = await pumpHome(tester, h);

    expect(find.byKey(const Key('planned-card')), findsOneWidget);
    expect(find.text('Trip'), findsOneWidget);
    expect(find.text('Prime'), findsNothing);
    expect(find.byKey(const Key('bills-card')), findsNothing);
    expect(find.byKey(const Key('goals-card')), findsNothing);
    expect(find.byKey(const Key('accounts-card')), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });
}
