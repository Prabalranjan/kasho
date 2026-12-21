// CEO ruling 2026-12-21 (backlog B-07): at least half of what is left after
// bills stays for daily spending; goals share at most the other half.
// Synthetic numbers only.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/budget/spending_floor.dart';
import 'package:kasho/domain/goals/goal.dart';

import '../../fixtures/persona_a.dart';

void main() {
  group('goalCapFor', () {
    test('goals may take half of what is left after bills', () {
      expect(spendingFloorShare, 50);
      expect(goalCapFor(rs(60000)), rs(30000));
    });

    test('rounds down to the paisa', () {
      expect(goalCapFor(const Money.paise(10001)), const Money.paise(5000));
    });

    test('never negative', () {
      expect(goalCapFor(Money.zero), Money.zero);
      expect(goalCapFor(rs(-5000)), Money.zero);
    });

    test('the share can change, clamped to 0…100', () {
      expect(goalCapFor(rs(1000), floorShare: 70), rs(300));
      expect(goalCapFor(rs(1000), floorShare: 0), rs(1000));
      expect(goalCapFor(rs(1000), floorShare: 150), Money.zero);
      expect(goalCapFor(rs(1000), floorShare: -10), rs(1000));
    });

    test('freeAfterBills is income − bills − opening liabilities', () {
      expect(
        freeAfterBills(
          income: rs(78000),
          fixedCostReserve: rs(14246),
          openingLiabilities: rs(1000),
        ),
        rs(62754),
      );
    });
  });

  group('engine guard', () {
    const engine = DefaultBudgetEngine();
    final dec5 = PersonaA.dec(5);

    Goal recurring(String id, int rupees, int priority) => Goal(
      id: id,
      name: id,
      kind: GoalKind.recurring,
      priority: priority,
      createdOn: dec5,
      recurringAmount: rs(rupees),
    );

    test('goals that ask for everything still leave a positive limit', () {
      // ₹78,000 − ₹14,246 bills = ₹63,754; goals ask ₹60,000.
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        goals: [recurring('home', 40000, 1), recurring('car', 20000, 2)],
        transactions: (PersonaALedger()..salary(dec5)).transactions,
      );
      final budget = engine.cycleBudget(input, dec5);
      final plan = budget.goalPlan;
      expect(plan.totalAllocated, rs(31877), reason: 'half of ₹63,754');
      expect(plan.allocations[0].allocated, rs(31877));
      expect(plan.allocations[0].isUnderfunded, isTrue);
      expect(plan.allocations[1].allocated, Money.zero);
      expect(plan.allocations[1].shortfall, rs(20000));
      expect(budget.freePool, rs(31877));
      final day = engine.dayStatus(input, dec5);
      expect(day.allowance, rs(1028), reason: 'floor(31,877 ÷ 31)');
    });

    test('goals within the cap are funded in full (goldens unchanged)', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: (PersonaALedger()..salary(dec5)).transactions,
      );
      expect(engine.dayStatus(input, dec5).allowance, rs(1669));
    });

    test('a goal created mid-cycle gets only the cap still unused', () {
      final late = recurring('late', 30000, 2);
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        goals: [
          recurring('first', 25000, 1),
          Goal(
            id: late.id,
            name: late.name,
            kind: late.kind,
            priority: late.priority,
            createdOn: PersonaA.dec(14),
            recurringAmount: late.recurringAmount,
          ),
        ],
        transactions: (PersonaALedger()..salary(dec5)).transactions,
      );
      final plan = engine.cycleBudget(input, PersonaA.dec(14)).goalPlan;
      expect(plan.totalAllocated, rs(31877));
      expect(plan.allocations[1].allocated, rs(6877));
    });

    test('a different share is honoured', () {
      const strict = DefaultBudgetEngine(spendingFloorPercent: 80);
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        goals: [recurring('home', 40000, 1)],
        transactions: (PersonaALedger()..salary(dec5)).transactions,
      );
      final plan = strict.cycleBudget(input, dec5).goalPlan;
      expect(
        plan.totalAllocated,
        const Money.paise(1275080),
        reason: '20% of ₹63,754',
      );
    });
  });
}
