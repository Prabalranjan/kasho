import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'persona_a_fixture.dart';

void main() {
  test('Cycle value semantics', () {
    final a = Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4));
    final b = Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4));
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == Cycle(start: d(2026, 12, 5), end: d(2027, 1, 5)), isFalse);
    expect(a.toString(), 'Cycle(2026-12-05 → 2027-01-04)');
    expect(a.daysLeftFrom(d(2026, 12, 14)), 22);
    expect(a.contains(d(2027, 1, 5)), isFalse);
  });

  test('FixedCost.isVariable', () {
    expect(fixedCosts.first.isVariable, isTrue); // EMI ₹8–12k
    expect(fixedCosts[1].isVariable, isFalse); // Netflix
  });

  test('Goal range and surprise name (D13, A-26)', () {
    expect(tripGoal.isRange, isTrue);
    expect(savingsGoal.isRange, isFalse);
    expect(giftGoal.publicName, '🎁');
    expect(tripGoal.publicName, 'NYE Trip');
  });

  test('ordering is total: equal timestamps fall back to id', () {
    final at = DateTime.utc(2026, 12, 30, 9);
    LedgerTransaction pay(String id, int rupees) => LedgerTransaction(
      id: id,
      accountId: hdfc,
      amount: rs(rupees),
      direction: TxnDirection.debit,
      type: TxnType.goalSpending,
      date: d(2026, 12, 30),
      timestamp: at,
      source: TxnSource.notification,
      goalId: 'trip',
    );
    const engine = DefaultBudgetEngine();
    final forward = decInput(
      goals: [savingsGoal, tripGoal],
      transactions: [pay('a', 10000), pay('b', 7200)],
    );
    final backward = decInput(
      goals: [savingsGoal, tripGoal],
      transactions: [pay('b', 7200), pay('a', 10000)],
    );
    expect(engine.cycleBudget(forward, d(2026, 12, 30)).goalOverflow, rs(3200));
    expect(
      engine.cycleBudget(backward, d(2026, 12, 30)).goalOverflow,
      rs(3200),
    );
    expect(pay('a', 1).isCounted, isTrue);
    expect(Money.zero, isNot(rs(1)));
  });
}
