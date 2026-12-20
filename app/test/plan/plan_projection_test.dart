// ADR-0013 §2: advice for a plan, computed by rerunning the engine.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/plan/plan_projection.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

import '../fixtures/persona_a.dart';

const _engine = DefaultBudgetEngine();
const _projection = PlanProjection(_engine);

Money rs(int r) => Money.rupees(r);

void main() {
  final dec5 = PersonaA.dec(5);
  final ledger = PersonaALedger()..salary(dec5);

  BudgetInput input({List<String> goals = const ['savings']}) =>
      PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
        goals: [
          if (goals.contains('savings')) PersonaA.savingsGoal(),
          if (goals.contains('gift'))
            PersonaA.giftGoal(createdOn: PersonaA.dec(5)),
        ],
      );

  Money allowance(BudgetInput i) => _engine.dayStatus(i, dec5).allowance;

  PlanOutcome project(
    int rupees,
    PlanScope scope, {
    BudgetInput? on,
    String? savingsGoalId = PersonaA.savingsId,
  }) {
    final i = on ?? input();
    return _projection.project(
      input: i,
      today: dec5,
      allowance: allowance(i),
      plan: SpendingPlan(daily: rs(rupees), scope: scope, setOn: dec5),
      savingsGoalId: savingsGoalId,
    );
  }

  test('golden: Dec 5 allowance is still ₹1,669', () {
    expect(allowance(input()), rs(1669));
  });

  group('today', () {
    test('the allowance itself is on track', () {
      expect(project(1669, PlanScope.today), isA<OnTrack>());
    });

    test('planning less keeps the difference', () {
      final o = project(500, PlanScope.today);
      expect(o, isA<SaveMore>());
      expect((o as SaveMore).extra, rs(1169));
    });

    test('planning more leaves less for every later day', () {
      final o = project(5000, PlanScope.today) as LeavesLess;
      expect(o.perDayAfter < o.usualPerDay, isTrue);
      expect(o.usualPerDay, rs(1669));
    });

    test('what was already spent counts toward the plan', () {
      final spentLedger = PersonaALedger()
        ..salary(dec5)
        ..spend(rs(600), on: dec5);
      final i = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: spentLedger.transactions,
      );
      final o = _projection.project(
        input: i,
        today: dec5,
        allowance: rs(1669),
        plan: SpendingPlan(daily: rs(500), scope: PlanScope.today, setOn: dec5),
      );
      // Already ₹600 out, so the plan adds nothing more today.
      expect((o as SaveMore).extra, rs(1069));
    });

    test('already over today: never "right in line"', () {
      final overLedger = PersonaALedger()
        ..salary(dec5)
        ..spend(rs(2500), on: dec5);
      final i = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: overLedger.transactions,
      );
      final o = _projection.project(
        input: i,
        today: dec5,
        allowance: rs(1669),
        plan: SpendingPlan(
          daily: rs(2000),
          scope: PlanScope.today,
          setOn: dec5,
        ),
      );
      // ₹734 over: tomorrow's limit drops below today's ₹1,669.
      final less = o as LeavesLess;
      expect(less.usualPerDay, rs(1669));
      expect(less.perDayAfter < rs(1669), isTrue);
    });

    test('on the last day, going over is a shortfall', () {
      final last = PersonaA.jan(4);
      final i = input();
      final a = _engine.dayStatus(i, last).allowance;
      final o = _projection.project(
        input: i,
        today: last,
        allowance: a,
        plan: SpendingPlan(
          daily: a + rs(2000),
          scope: PlanScope.today,
          setOn: last,
        ),
        savingsGoalId: PersonaA.savingsId,
      );
      expect(o, isA<SavingShort>());
      expect((o as SavingShort).amount, rs(2000));
      final under = _projection.project(
        input: i,
        today: last,
        allowance: a,
        plan: SpendingPlan(
          daily: Money.zero,
          scope: PlanScope.today,
          setOn: last,
        ),
      );
      expect((under as SaveMore).extra, a);
    });

    test('going over the whole month on one day is a shortfall', () {
      expect(project(200000, PlanScope.today), isA<SavingShort>());
    });
  });

  group('until salary', () {
    test('spending less every day saves more by salary day', () {
      final o = project(1000, PlanScope.untilSalary) as SaveMore;
      // 31 days × about ₹669 a day.
      expect(o.extra >= rs(669 * 30), isTrue);
      expect(o.extra <= rs(669 * 32), isTrue);
    });

    test('the allowance every day is on track', () {
      expect(project(1669, PlanScope.untilSalary), isA<OnTrack>());
    });

    test('too much every day eats the main saving', () {
      final o = project(2000, PlanScope.untilSalary);
      expect(o, isA<SavingShort>());
      // About ₹331 a day over for 31 days, within the ₹12,000 reserve.
      final amount = (o as SavingShort).amount;
      expect(amount > rs(10000) && amount < rs(10500), isTrue);
    });

    test('a lower-priority goal loses money first, by its public name', () {
      // The gift is a surprise (D13): only its public name may appear.
      final i = input(goals: ['savings', 'gift']);
      final o = _projection.project(
        input: i,
        today: dec5,
        allowance: allowance(i),
        plan: SpendingPlan(
          daily: allowance(i) + rs(300),
          scope: PlanScope.untilSalary,
          setOn: dec5,
        ),
        savingsGoalId: PersonaA.savingsId,
      );
      expect(o, isA<GoalShort>());
      final g = o as GoalShort;
      expect(g.goalId, PersonaA.giftId);
      expect(g.publicName, isNot(contains('Gift')));
      expect(g.isSurprise, isTrue);
    });

    test('without a named savings goal the shortfall names the goal', () {
      final o = project(2000, PlanScope.untilSalary, savingsGoalId: null);
      expect(o, isA<GoalShort>());
    });

    test('beyond every reserve it is a plain shortfall', () {
      final o = project(20000, PlanScope.untilSalary, savingsGoalId: null);
      expect(o, isA<SavingShort>());
    });

    test('no goals: any overspend is a shortfall', () {
      final o = project(2500, PlanScope.untilSalary, on: input(goals: []));
      expect(o, isA<SavingShort>());
    });
  });

  test('no account to spend from: on track', () {
    final i = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      transactions: ledger.transactions,
      accounts: const [],
    );
    expect(
      _projection.project(
        input: i,
        today: dec5,
        allowance: rs(1669),
        plan: SpendingPlan(daily: rs(10), scope: PlanScope.today, setOn: dec5),
      ),
      isA<OnTrack>(),
    );
  });

  test('deterministic', () {
    expect(
      (project(1000, PlanScope.untilSalary) as SaveMore).extra,
      (project(1000, PlanScope.untilSalary) as SaveMore).extra,
    );
  });
}
