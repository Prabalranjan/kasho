// WP 1e-03 Month in review: the numbers reconcile with the engine to the
// paise (Persona A, docs/test-data/persona-A), categories add up to spent.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/summary/month_review_controller.dart'
    show closingBudget;
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/summary/month_review.dart';

import '../../fixtures/persona_a.dart';

void main() {
  const engine = DefaultBudgetEngine();
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;
  Money rs(int r) => Money.rupees(r);

  test('A-13 closed December: left is the close leftover, ₹3,200', () {
    final ledger = PersonaALedger()
      ..salary(dec(5))
      ..spendDaily(rs(1600), from: dec(5), through: jan(3))
      ..spend(rs(554), on: jan(4));
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      transactions: ledger.transactions,
    );
    final close = engine.closeCycle(input);
    final r = MonthReview.build(
      input: input,
      budget: closingBudget(engine, input),
      answers: const {},
      days: const [],
      closedLeftover: close.leftover,
    );
    expect(r.isClosed, isTrue);
    expect(r.left, rs(3200));
    expect(r.left, close.leftover);
    expect(r.laterChanges, Money.zero);
    expect(r.moneyIn, rs(78000));
    expect(r.bills, rs(14246), reason: 'unpaid bills reserve their max');
    expect(r.goalsSetAside, rs(12000));
    expect(r.spent, rs(48554), reason: '1,600 × 30 + 554');
    expect(r.balances, isTrue);
    expect(
      r.moneyIn - r.bills - r.goalsSetAside - r.spent,
      r.left,
      reason: '78,000 − 14,246 − 12,000 − 48,554 = 3,200',
    );
    expect(r.spentByCategory, [(name: null, total: rs(48554))]);
  });

  test('a trip released on its deadline reconciles like the close', () {
    // Trip goal created Dec 14 (A-15), ₹9,000 of it spent, deadline Dec 31:
    // the unused envelope comes back to free money at the close.
    final ledger = PersonaALedger()
      ..salary(dec(5))
      ..spendEveryDay(total: rs(17000), from: dec(5), through: dec(13))
      ..goalSpending(PersonaA.tripId, rs(9000), on: dec(30), merchant: 'Goa')
      ..spend(rs(333), on: jan(2), merchant: 'Chai Point');
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      goals: [PersonaA.savingsGoal(), PersonaA.nyeTripGoal()],
      transactions: ledger.transactions,
    );
    final close = engine.closeCycle(input);
    final budget = closingBudget(engine, input);
    expect(budget.remaining, close.leftover);
    expect(budget.releasedGoalSurplus, rs(5000), reason: '14,000 − 9,000');
    final r = MonthReview.build(
      input: input,
      budget: budget,
      answers: const {},
      days: const [],
      closedLeftover: close.leftover,
    );
    expect(r.balances, isTrue);
    expect(r.left, close.leftover);
    expect(
      r.goalsSetAside,
      rs(12000) + rs(14000) - rs(5000),
      reason: 'savings + trip reserve − released',
    );
    expect(r.spent, rs(17333), reason: 'trip spending stayed in the trip');
  });

  test('entries changed after the close show as their own line', () {
    final ledger = PersonaALedger()
      ..salary(dec(5))
      ..spend(rs(1000), on: dec(8));
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      transactions: ledger.transactions,
    );
    final budget = closingBudget(engine, input);
    final frozen = budget.remaining + const Money.paise(12345);
    final r = MonthReview.build(
      input: input,
      budget: budget,
      answers: const {},
      days: const [],
      closedLeftover: frozen,
    );
    expect(r.left, frozen);
    expect(r.laterChanges, const Money.paise(12345));
    expect(r.balances, isTrue);
  });

  test('categories from payee answers; Other takes the rest exactly', () {
    final ledger = PersonaALedger()..salary(dec(5));
    final swiggy = ledger.spend(
      const Money.paise(45050),
      on: dec(6),
      merchant: 'Swiggy',
    );
    ledger
      ..spend(rs(300), on: dec(7), merchant: 'Swiggy')
      ..spend(rs(1200), on: dec(7), merchant: 'Uber')
      ..spend(rs(99), on: dec(8), merchant: 'Corner shop')
      ..spend(rs(50), on: dec(8))
      ..goalSpending(PersonaA.tripId, rs(18000), on: dec(20))
      ..add(
        LedgerTransaction(
          id: 'refund-1',
          accountId: PersonaA.hdfcId,
          amount: rs(100),
          direction: TxnDirection.credit,
          type: TxnType.refund,
          date: dec(9),
          timestamp: DateTime.utc(2026, 12, 9, 12),
          source: TxnSource.manual,
          merchant: 'Swiggy',
          refundOfId: swiggy.id,
        ),
      );
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      goals: [PersonaA.savingsGoal(), PersonaA.nyeTripGoal()],
      transactions: ledger.transactions,
    );
    final today = dec(20);
    final budget = engine.cycleBudget(input, today);
    final r = MonthReview.build(
      input: input,
      budget: budget,
      answers: const {'swiggy': 'Food', 'uber': 'Travel'},
      days: const [],
    );
    expect(r.isClosed, isFalse);
    expect(r.left, budget.remaining);
    expect(r.balances, isTrue);
    expect(r.spentByCategory.first, (name: 'Travel', total: rs(1200)));
    expect(r.spentByCategory[1], (
      name: 'Food',
      total: const Money.paise(45050) + rs(300) - rs(100),
    ));
    final other = r.spentByCategory.last;
    expect(other.name, isNull);
    expect(
      other.total,
      rs(99) + rs(50) + rs(4000),
      reason: 'untagged + trip spending beyond its ₹14,000',
    );
    expect(Money.sum(r.spentByCategory.map((c) => c.total)), r.spent);
  });

  test('days within the limit, best and toughest day', () {
    DayResult d(int day, int limit, int spent) =>
        DayResult(day: dec(day), limit: rs(limit), spent: rs(spent));
    final input = PersonaA.budgetInput(cycle: PersonaA.decCycle);
    final r = MonthReview.build(
      input: input,
      budget: engine.cycleBudget(input, dec(9)),
      answers: const {},
      days: [
        d(5, 1000, 900),
        d(6, 1000, 1000),
        d(7, 1000, 1400),
        d(8, 1000, 0),
      ],
    );
    expect(r.daysWithinLimit, 3, reason: 'exactly at the limit counts');
    expect(r.bestDay!.day, dec(8));
    expect(r.toughestDay!.day, dec(7));
    expect(r.toughestDay!.left, rs(-400));

    final same = MonthReview.build(
      input: input,
      budget: engine.cycleBudget(input, dec(6)),
      answers: const {},
      days: [d(5, 1000, 900)],
    );
    expect(same.bestDay!.day, dec(5));
    expect(same.toughestDay, isNull, reason: 'one day is only the best');
  });

  test('a carry-over and money in hand at setup are lines of their own', () {
    final input = PersonaA.budgetInput(
      cycle: PersonaA.janCycle,
      carriedOver: rs(-500),
    );
    final r = MonthReview.build(
      input: input,
      budget: engine.cycleBudget(input, jan(6)),
      answers: const {},
      days: const [],
    );
    expect(r.carriedOver, rs(-500));
    expect(r.balances, isTrue);
    expect(r.left, engine.cycleBudget(input, jan(6)).remaining);
  });

  test('balances is false when a number is off by one paisa', () {
    final r = MonthReview(
      cycle: PersonaA.decCycle,
      asOf: dec(5),
      isClosed: false,
      moneyIn: rs(100),
      openingFunds: Money.zero,
      carriedOver: Money.zero,
      bills: Money.zero,
      cardOwed: Money.zero,
      goalsSetAside: Money.zero,
      spent: Money.zero,
      spentByCategory: const [],
      laterChanges: Money.zero,
      left: rs(100) + const Money.paise(1),
      days: const [],
    );
    expect(r.balances, isFalse);
    expect(CalendarDate(2026, 12, 5), r.asOf);
  });

  test('an uncategorised refund never makes Other negative', () {
    LedgerTransaction refund(String id, {String? of, Money? amount}) =>
        LedgerTransaction(
          id: id,
          accountId: PersonaA.hdfcId,
          amount: amount ?? rs(100),
          direction: TxnDirection.credit,
          type: TxnType.refund,
          date: dec(9),
          timestamp: DateTime.utc(2026, 12, 9, 12),
          source: TxnSource.manual,
          refundOfId: of,
        );
    List<({String? name, Money total})> run(String? refundOf) {
      final ledger = PersonaALedger()..salary(dec(5));
      final swiggy = ledger.spend(rs(500), on: dec(6), merchant: 'Swiggy');
      ledger.add(refund('r1', of: refundOf == null ? null : swiggy.id));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );
      final r = MonthReview.build(
        input: input,
        budget: engine.cycleBudget(input, dec(20)),
        answers: const {'swiggy': 'Food'},
        days: const [],
      );
      expect(r.spent, rs(400));
      expect(Money.sum(r.spentByCategory.map((c) => c.total)), rs(400));
      return r.spentByCategory;
    }

    // The refund follows the spend it refunds.
    expect(run('yes'), [(name: 'Food', total: rs(400))]);
    // No link: Food is trimmed so Other is not negative.
    expect(run(null), [(name: 'Food', total: rs(400))]);
  });
}
