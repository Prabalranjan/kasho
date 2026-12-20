// ADR-0013 §1: the plan controller loads today's numbers, saves and clears
// the user's plan, and never moves Kasho's own number.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/plan/plan_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/plan/plan_projection.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

void main() {
  late KashoDatabase db;
  late KashoServices services;
  var today = CalendarDate(2026, 12, 1);
  PlanController controller() => PlanController(services, today: () => today);

  setUp(() async {
    today = CalendarDate(2026, 12, 1);
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  Future<void> onboard() => completeOnboarding(
    services,
    const OnboardingAnswers(
      salaryDay: 1,
      expectedSalary: Money.rupees(78000),
      bankName: 'HDFC',
      bankBalance: Money.rupees(95000),
      salaryAlreadyArrived: true,
    ),
    today: today,
  );

  test('nothing to load before setup', () async {
    expect(await controller().load(), isNull);
    expect(await controller().currentPlan(), isNull);
  });

  test('without a plan the limit is Kasho’s number', () async {
    await onboard();
    final day = (await controller().load())!;
    expect(day.plan, isNull);
    expect(day.allowance, greaterThan(Money.zero));
    expect(day.dailyLimit, day.allowance);
  });

  test('a saved plan becomes the limit; Kasho’s number stays', () async {
    await onboard();
    final before = (await controller().load())!.allowance;
    final half = Money.paise(before.paise ~/ 2);
    await controller().save(half, PlanScope.untilSalary);

    final day = (await controller().load())!;
    expect(day.plan?.daily, half);
    expect(day.allowance, before);
    expect(day.dailyLimit, half);
    expect((await controller().currentPlan())?.scope, PlanScope.untilSalary);
  });

  test('spending less than Kasho’s number advises saving more', () async {
    await onboard();
    final day = (await controller().load())!;
    final (outcome, line) = controller().advise(
      day,
      Money.paise(day.allowance.paise ~/ 2),
      PlanScope.untilSalary,
    );
    expect(outcome, isA<SaveMore>());
    expect(line, contains('₹'));
  });

  test('a today plan ends with the day', () async {
    await onboard();
    await controller().save(const Money.rupees(500), PlanScope.today);
    today = CalendarDate(2026, 12, 2);
    final day = (await controller().load())!;
    expect(day.plan, isNull);
    expect(day.dailyLimit, day.allowance);
  });

  test('clearing gives the limit back to Kasho', () async {
    await onboard();
    await controller().save(const Money.rupees(500), PlanScope.untilSalary);
    await controller().clear();
    final day = (await controller().load())!;
    expect(day.plan, isNull);
    expect(day.dailyLimit, day.allowance);
  });
}
