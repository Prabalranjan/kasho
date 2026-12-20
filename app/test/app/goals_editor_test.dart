// CEO 2026-12-16 items 4 and 7: yearly bills are edited in Settings, and
// goals are added from the Goals page; both are goals underneath (ADR-0011).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/goals_editor.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/goals/goal.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late GoalsEditor editor;
  final today = CalendarDate(2026, 12, 14);

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    await completeOnboarding(
      services,
      const OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: Money.rupees(78000),
        bankName: 'HDFC',
        bankBalance: Money.rupees(70000),
        salaryAlreadyArrived: true,
        monthlySavings: Money.rupees(15000),
        bills: [
          BillAnswer(
            name: 'Prime',
            maxAmount: Money.rupees(1499),
            dueDay: 10,
            frequency: BillFrequency.yearly,
            renewalMonth: 3,
          ),
        ],
      ),
      today: today,
    );
    editor = GoalsEditor(
      goals: services.goals,
      today: () => today,
      now: () => DateTime.utc(2026, 12, 14, 9),
    );
  });
  tearDown(() => db.close());

  test('setup’s yearly bills are listed, apart from savings goals', () async {
    final yearly = await editor.yearlyBills();
    expect(yearly.map((g) => g.name), ['Prime']);
    expect(yearly.single.deadline, CalendarDate(2027, 3, 10));
    expect((await editor.savingsGoals()).map((g) => g.id), [
      OnboardingIds.savings,
    ]);
  });

  test('a yearly bill can be changed, added and removed', () async {
    final prime = (await editor.yearlyBills()).single;
    await editor.saveYearlyBill(
      id: prime.id,
      name: 'Prime Video',
      amount: const Money.rupees(1799),
      renewsOn: CalendarDate(2027, 4, 1),
    );
    await editor.saveYearlyBill(
      name: 'Insurance',
      amount: const Money.rupees(12000),
      renewsOn: CalendarDate(2027, 2, 1),
    );
    var yearly = await editor.yearlyBills();
    expect(yearly.map((g) => g.name), ['Insurance', 'Prime Video']);
    final changed = yearly.last;
    expect(changed.id, prime.id);
    expect(changed.createdOn, prime.createdOn);
    expect(changed.targetMax, const Money.rupees(1799));
    expect(changed.priority, 0);
    expect(
      yearly.first.id.startsWith(OnboardingIds.billFundPrefix),
      isTrue,
      reason: 'new pots are bill pots, never goals',
    );

    await editor.remove(changed);
    yearly = await editor.yearlyBills();
    expect(yearly.map((g) => g.name), ['Insurance']);
    final all = await services.goals.all();
    expect(
      all.firstWhere((g) => g.id == prime.id).status,
      GoalStatus.cancelled,
      reason: 'kept for history',
    );
  });

  test('bad yearly bills are refused', () async {
    expect(
      () => editor.saveYearlyBill(
        name: ' ',
        amount: const Money.rupees(1),
        renewsOn: today,
      ),
      throwsArgumentError,
    );
    expect(
      () =>
          editor.saveYearlyBill(name: 'X', amount: Money.zero, renewsOn: today),
      throwsArgumentError,
    );
    expect(
      () => editor.saveYearlyBill(
        name: 'X',
        amount: const Money.rupees(1),
        renewsOn: today.addDays(-1),
      ),
      throwsArgumentError,
    );
  });

  test('a new goal goes after the others; by a date or every month', () async {
    final trip = await editor.addGoal(
      name: 'Goa trip',
      amount: const Money.rupees(20000),
      deadline: CalendarDate(2027, 5, 31),
    );
    final gift = await editor.addGoal(
      name: 'Ring',
      amount: const Money.rupees(2000),
      surprise: true,
    );
    expect(trip.kind, GoalKind.byDate);
    expect(trip.targetMax, const Money.rupees(20000));
    expect(gift.kind, GoalKind.recurring);
    expect(gift.recurringAmount, const Money.rupees(2000));
    expect(gift.isSurprise, isTrue);
    expect(trip.priority, 2, reason: 'after Savings (1)');
    expect(gift.priority, 3);
    expect((await editor.savingsGoals()).map((g) => g.name), [
      'Savings',
      'Goa trip',
      'Ring',
    ]);
  });

  test('bad goals are refused', () async {
    expect(
      () => editor.addGoal(name: '', amount: const Money.rupees(1)),
      throwsArgumentError,
    );
    expect(
      () => editor.addGoal(name: 'X', amount: Money.zero),
      throwsArgumentError,
    );
    expect(
      () => editor.addGoal(
        name: 'X',
        amount: const Money.rupees(1),
        deadline: today,
      ),
      throwsArgumentError,
    );
  });
}
