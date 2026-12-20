// Truth check across cycles (ADR-0006, backlog B-03, WP 1b-00).
//
// Persona A opening balances on Dec 5: HDFC ₹10,000, TMB ₹20,000,
// Cash ₹1,000, card owed ₹0.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';

import '../../fixtures/persona_a.dart';

const BudgetEngine engine = DefaultBudgetEngine();

Money rs(int rupees) => Money.rupees(rupees);

void main() {
  const jan = PersonaA.jan;

  // What AccountRepository.balancesAt(Jan 5) returns after December:
  // salary +78,000 and ₹30,000 spent from HDFC, ₹4,000 swiped on the card.
  final startOfJan = {
    PersonaA.hdfcId: rs(65000),
    PersonaA.tmbId: rs(20000),
    PersonaA.cashId: rs(1000),
    PersonaA.hdfcCardId: rs(4000),
  };

  test('January starts from the real balances, not the install ones', () {
    final ledger = PersonaALedger()..salary(jan(5));
    final input = PersonaA.budgetInput(
      cycle: PersonaA.janCycle,
      transactions: ledger.transactions,
      accountBalancesAtCycleStart: startOfJan,
    );
    final truth = engine.cycleBudget(input, jan(5)).truthCheck;
    expect(
      truth.liquidMoney,
      rs(160000),
      reason: '65,000 + 78,000 + 20,000 + 1,000 − 4,000 owed',
    );
    final withoutB03 = engine
        .cycleBudget(
          PersonaA.budgetInput(
            cycle: PersonaA.janCycle,
            transactions: ledger.transactions,
          ),
          jan(5),
        )
        .truthCheck
        .liquidMoney;
    expect(withoutB03, rs(109000), reason: 'the old, wrong answer');
  });

  test('card swipes this cycle add to what is owed', () {
    final ledger = PersonaALedger()
      ..salary(jan(5))
      ..cardSwipe(rs(2000), on: jan(6));
    final truth = engine
        .cycleBudget(
          PersonaA.budgetInput(
            cycle: PersonaA.janCycle,
            transactions: ledger.transactions,
            accountBalancesAtCycleStart: startOfJan,
          ),
          jan(6),
        )
        .truthCheck;
    expect(truth.liquidMoney, rs(158000), reason: 'owed 4,000 + 2,000');
  });

  test('an account missing from the map starts from its opening balance', () {
    final input = PersonaA.budgetInput(
      cycle: PersonaA.janCycle,
      transactions: (PersonaALedger()..salary(jan(5))).transactions,
      accountBalancesAtCycleStart: {PersonaA.hdfcId: rs(65000)},
    );
    expect(
      engine.cycleBudget(input, jan(5)).truthCheck.liquidMoney,
      rs(164000),
      reason: 'TMB, cash, card from opening: 20,000 + 1,000 − 0',
    );
  });

  test('a shortfall shows as a gap against carried goal money', () {
    final input = PersonaA.budgetInput(
      cycle: PersonaA.janCycle,
      goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
      goalSavedBeforeCycle: {PersonaA.savingsId: rs(150000)},
      accountBalancesAtCycleStart: {...startOfJan, PersonaA.hdfcId: rs(20000)},
    );
    final truth = engine.cycleBudget(input, jan(5)).truthCheck;
    expect(truth.isHealthy, isFalse);
    expect(truth.liquidMoney, rs(37000));
    expect(
      truth.gap,
      rs(162000 + 9000 + 14246) - rs(37000),
      reason: 'savings 150,000 + 12,000; gift 9,000; unpaid fixed costs',
    );
  });
}
