// Cycle close, goal carry-over and the leftover decision
// (ADR-0010, backlog B-01 + B-06, WP 1b-00).
//
// Persona A December cycle (Dec 5 – Jan 4): income ₹78,000, fixed costs at
// max ₹14,246 → base ₹63,754; Savings ₹12,000 → free pool ₹51,754.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/goals/goal.dart';

import '../../fixtures/persona_a.dart';

const BudgetEngine engine = DefaultBudgetEngine();

Money rs(int rupees) => Money.rupees(rupees);

GoalCycleResult resultFor(CycleClose close, String goalId) =>
    close.goals.singleWhere((g) => g.goalId == goalId);

void main() {
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;

  group('closeCycle', () {
    test('records each goal reserve and the leftover', () {
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..spend(rs(30000), on: dec(20));
      final close = engine.closeCycle(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          transactions: ledger.transactions,
        ),
      );

      expect(close.cycle, PersonaA.decCycle);
      expect(close.leftover, rs(21754), reason: '51,754 − 30,000');
      expect(close.needsDecision, isTrue);
      final savings = resultFor(close, PersonaA.savingsId);
      expect(savings.savedBefore, Money.zero);
      expect(savings.credited, rs(12000));
      expect(savings.spent, Money.zero);
      expect(savings.released, Money.zero);
      expect(savings.balanceAfter, rs(12000));
    });

    test('B-01: a multi-cycle goal keeps its progress across 5 cycles', () {
      // Gift ₹45,000 by May 20: ₹9,000 per cycle Jan…May (A-22). Each
      // close's balance feeds the next cycle, so the reserve never restarts.
      var cycle = PersonaA.janCycle;
      var saved = Money.zero;
      for (var i = 0; i < 4; i++) {
        final close = engine.closeCycle(
          PersonaA.budgetInput(
            cycle: cycle,
            goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
            goalSavedBeforeCycle: {PersonaA.giftId: saved},
            transactions: (PersonaALedger()..salary(cycle.start)).transactions,
          ),
        );
        final gift = resultFor(close, PersonaA.giftId);
        expect(gift.savedBefore, saved);
        expect(gift.credited, rs(9000), reason: 'cycle ${i + 1}');
        saved = gift.balanceAfter;
        cycle = PersonaA.calendar.nextCycle(cycle);
      }
      expect(saved, rs(36000));

      // May cycle holds the deadline: the last ₹10,000 is reserved, ₹45,000
      // is spent on the gift, and the unused ₹5,000 is released at close.
      final may = PersonaALedger()
        ..salary(cycle.start)
        ..goalSpending(PersonaA.giftId, rs(45000), on: PersonaA.may(18));
      final close = engine.closeCycle(
        PersonaA.budgetInput(
          cycle: cycle,
          goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
          goalSavedBeforeCycle: {PersonaA.giftId: saved},
          transactions: may.transactions,
        ),
      );
      final gift = resultFor(close, PersonaA.giftId);
      expect(gift.credited, rs(9000));
      expect(gift.spent, rs(45000));
      expect(gift.released, rs(0));
      expect(gift.balanceAfter, Money.zero);
      expect(
        close.leftover,
        rs(42754),
        reason: '63,754 − 12,000 savings − 9,000 gift',
      );
    });

    test('a trip that ended mid-cycle releases its unused envelope', () {
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..goalSpending(PersonaA.tripId, rs(12000), on: dec(30));
      final close = engine.closeCycle(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          goals: [PersonaA.savingsGoal(), PersonaA.nyeTripGoal()],
          transactions: ledger.transactions,
        ),
      );
      final trip = resultFor(close, PersonaA.tripId);
      expect(trip.credited, rs(14000));
      expect(trip.spent, rs(12000));
      expect(trip.released, rs(2000));
      expect(trip.balanceAfter, Money.zero);
      expect(close.leftover, rs(39754), reason: '51,754 − 14,000 + 2,000');
    });

    test('a deadline on the cycle\'s last day still releases at close', () {
      final goal = Goal(
        id: 'lastday',
        name: 'Last day',
        kind: GoalKind.byDate,
        priority: 2,
        createdOn: dec(5),
        targetMin: rs(6000),
        targetMax: rs(6000),
        deadline: jan(4),
      );
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..goalSpending('lastday', rs(5000), on: jan(4));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        goals: [PersonaA.savingsGoal(), goal],
        transactions: ledger.transactions,
      );
      expect(
        engine.cycleBudget(input, jan(4)).remaining,
        rs(45754),
        reason: 'not released yet on the deadline itself',
      );
      final close = engine.closeCycle(input);
      expect(resultFor(close, 'lastday').released, rs(1000));
      expect(close.leftover, rs(46754));
    });

    test('goals created after the cycle are ignored', () {
      final close = engine.closeCycle(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
          transactions: (PersonaALedger()..salary(dec(5))).transactions,
        ),
      );
      expect(close.goals.map((g) => g.goalId), [PersonaA.savingsId]);
      expect(close.leftover, rs(51754));
    });

    test(
      'overspent cycle leaves a negative leftover and needs no decision',
      () {
        final ledger = PersonaALedger()
          ..salary(dec(5))
          ..spend(rs(53000), on: dec(20));
        final close = engine.closeCycle(
          PersonaA.budgetInput(
            cycle: PersonaA.decCycle,
            transactions: ledger.transactions,
          ),
        );
        expect(close.leftover, rs(-1246));
        expect(close.needsDecision, isFalse);
        expect(
          resultFor(close, PersonaA.savingsId).credited,
          rs(12000),
          reason: 'savings are never cut to cover overspending',
        );
      },
    );
  });

  group('review fixes', () {
    test('spending from a completed goal is recorded at close', () {
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..goalSpending(PersonaA.tripId, rs(3000), on: dec(20));
      final close = engine.closeCycle(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          goals: [
            PersonaA.savingsGoal(),
            PersonaA.nyeTripGoal(status: GoalStatus.completed),
          ],
          goalSavedBeforeCycle: {PersonaA.tripId: rs(10000)},
          transactions: ledger.transactions,
        ),
      );
      final trip = resultFor(close, PersonaA.tripId);
      expect(trip.spent, rs(3000));
      expect(trip.balanceAfter, rs(7000));
      expect(close.leftover, rs(51754), reason: 'paid by the goal');
    });

    test('a carried deficit never cuts goal reserves', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
        transactions: (PersonaALedger()..salary(jan(5))).transactions,
        carriedOver: rs(-48000),
      );
      final budget = engine.cycleBudget(input, jan(5));
      expect(budget.goalPlan.totalAllocated, rs(21000));
      expect(
        budget.goalPlan.allocations.every((a) => !a.isUnderfunded),
        isTrue,
      );
      expect(budget.freePool, rs(-5246), reason: '42,754 − 48,000');
      expect(engine.dayStatus(input, jan(5)).allowance, Money.zero);
    });

    test('a mid-cycle goal plans from what is really left, carry included', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        goals: [PersonaA.savingsGoal(), PersonaA.nyeTripGoal()],
        transactions: (PersonaALedger()..salary(dec(5))).transactions,
        carriedOver: rs(-50000),
      );
      final trip = engine
          .cycleBudget(input, dec(14))
          .goalPlan
          .allocations
          .singleWhere((a) => a.goalId == PersonaA.tripId);
      expect(trip.allocated, rs(1754), reason: '51,754 − 50,000 left');
    });

    test('a single-leg credit is a withdrawal, not another deposit', () {
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..goalDeposit(PersonaA.savingsId, rs(17000), on: dec(15))
        ..goalWithdrawal(PersonaA.savingsId, rs(17000), on: dec(16));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );
      final budget = engine.cycleBudget(input, dec(16));
      expect(budget.extraGoalSaving, Money.zero);
      expect(budget.remaining, rs(51754));
      expect(engine.dayStatus(input, dec(16)).spentToday, rs(-5000));
      expect(
        resultFor(engine.closeCycle(input), PersonaA.savingsId).credited,
        rs(12000),
      );
    });
  });

  group('carried over money', () {
    test('a carried leftover raises the next free pool', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: (PersonaALedger()..salary(jan(5))).transactions,
        carriedOver: rs(3100),
      );
      final budget = engine.cycleBudget(input, jan(5));
      expect(budget.carriedOver, rs(3100));
      expect(budget.freePool, rs(54854));
      expect(
        engine.dayStatus(input, jan(5)).allowance,
        rs(1769),
        reason: 'floor(57,854 ÷ 31)',
      );
    });

    test('a carried deficit lowers it', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: (PersonaALedger()..salary(jan(5))).transactions,
        carriedOver: rs(-1246),
      );
      expect(engine.cycleBudget(input, jan(5)).freePool, rs(50508));
    });
  });

  group('B-06 real deposits fill the reserve first', () {
    BudgetInput withDeposit(Money amount, {bool pair = true}) {
      final ledger = PersonaALedger()..salary(dec(5));
      if (pair) {
        ledger.transfer(
          amount,
          from: PersonaA.hdfcId,
          to: PersonaA.tmbId,
          on: dec(15),
          goalId: PersonaA.savingsId,
        );
      } else {
        ledger.goalDeposit(PersonaA.savingsId, amount, on: dec(15));
      }
      return PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );
    }

    test('a deposit within the reserve costs nothing extra', () {
      final input = withDeposit(rs(5000));
      final budget = engine.cycleBudget(input, dec(15));
      expect(budget.extraGoalSaving, Money.zero);
      expect(budget.remaining, rs(51754));
      expect(engine.dayStatus(input, dec(15)).spentToday, Money.zero);
      expect(
        resultFor(engine.closeCycle(input), PersonaA.savingsId).credited,
        rs(12000),
        reason: 'fills, does not add to, the ₹12,000 reserve',
      );
    });

    test('the part beyond the reserve moves free money into the goal', () {
      final input = withDeposit(rs(20000));
      final budget = engine.cycleBudget(input, dec(15));
      expect(budget.extraGoalSaving, rs(8000));
      expect(budget.netSpend, Money.zero);
      expect(budget.remaining, rs(43754));
      expect(engine.dayStatus(input, dec(15)).spentToday, rs(8000));
      expect(engine.dayStatus(input, dec(16)).remainingAtDayStart, rs(43754));
      final close = engine.closeCycle(input);
      expect(resultFor(close, PersonaA.savingsId).credited, rs(20000));
      expect(close.leftover, rs(43754));
    });

    test('a single-leg deposit to an untracked account counts the same', () {
      final budget = engine.cycleBudget(
        withDeposit(rs(20000), pair: false),
        dec(15),
      );
      expect(budget.extraGoalSaving, rs(8000));
    });

    test('the truth check still sees the money in the goal account', () {
      final budget = engine.cycleBudget(withDeposit(rs(20000)), dec(15));
      expect(
        budget.truthCheck.liquidMoney,
        rs(109000),
        reason: 'own-account move: HDFC 75,000 + TMB 40,000 + cash 1,000',
      );
    });
  });

  group('resolveLeftover', () {
    test('to a goal', () {
      final o = resolveLeftover(rs(3200), const LeftoverToGoal('g'));
      expect((o.goalId, o.toGoal, o.carriedOver), ('g', rs(3200), Money.zero));
    });

    test('carry over', () {
      final o = resolveLeftover(rs(3200), const LeftoverCarryOver());
      expect((o.goalId, o.toGoal, o.carriedOver), (null, Money.zero, rs(3200)));
    });

    test('split', () {
      final o = resolveLeftover(
        rs(3200),
        LeftoverSplit(goalId: 'g', toGoal: rs(2000)),
      );
      expect((o.goalId, o.toGoal, o.carriedOver), ('g', rs(2000), rs(1200)));
    });

    test('a zero split sends nothing to the goal', () {
      final o = resolveLeftover(
        rs(3200),
        const LeftoverSplit(goalId: 'g', toGoal: Money.zero),
      );
      expect(o.goalId, isNull);
      expect(o.carriedOver, rs(3200));
    });

    test('a split outside 0 … leftover is refused', () {
      expect(
        () => resolveLeftover(
          rs(3200),
          LeftoverSplit(goalId: 'g', toGoal: rs(3201)),
        ),
        throwsArgumentError,
      );
      expect(
        () => resolveLeftover(
          rs(3200),
          LeftoverSplit(goalId: 'g', toGoal: rs(-1)),
        ),
        throwsArgumentError,
      );
    });

    test('a deficit always carries over, never comes out of a goal', () {
      for (final leftover in [Money.zero, rs(-1246)]) {
        final o = resolveLeftover(leftover, const LeftoverToGoal('g'));
        expect(o.goalId, isNull);
        expect(o.toGoal, Money.zero);
        expect(o.carriedOver, leftover);
      }
    });
  });

  group('defaultLeftoverDecision', () {
    final decCycle = PersonaA.decCycle;

    test('top-priority goal that can still take money', () {
      final d = defaultLeftoverDecision(jan(7), [
        PersonaA.giftGoal(),
        PersonaA.savingsGoal(),
      ]);
      expect(d, isA<LeftoverToGoal>());
      expect((d as LeftoverToGoal).goalId, PersonaA.savingsId);
    });

    test('skips goals past their deadline and cancelled goals', () {
      final cancelledSavings = Goal(
        id: PersonaA.savingsId,
        name: 'Savings',
        kind: GoalKind.recurring,
        priority: 1,
        createdOn: dec(5),
        recurringAmount: rs(15000),
        status: GoalStatus.cancelled,
      );
      final d = defaultLeftoverDecision(jan(7), [
        cancelledSavings,
        PersonaA.nyeTripGoal(),
        PersonaA.giftGoal(),
      ]);
      expect((d as LeftoverToGoal).goalId, PersonaA.giftId);
    });

    test('judges deadlines on the decision day, not the cycle end', () {
      final soon = Goal(
        id: 'soon',
        name: 'Soon',
        kind: GoalKind.byDate,
        priority: 1,
        createdOn: dec(5),
        targetMax: rs(1000),
        deadline: jan(6),
      );
      expect(canTakeLeftover(soon, jan(5)), isTrue);
      expect(canTakeLeftover(soon, jan(7)), isFalse);
      final d = defaultLeftoverDecision(jan(7), [soon, PersonaA.giftGoal()]);
      expect((d as LeftoverToGoal).goalId, PersonaA.giftId);
    });

    test('carries over when no goal can take it', () {
      expect(
        defaultLeftoverDecision(jan(7), [PersonaA.nyeTripGoal()]),
        isA<LeftoverCarryOver>(),
      );
      expect(defaultLeftoverDecision(jan(7), []), isA<LeftoverCarryOver>());
    });

    test('the default applies 2 days after the cycle ends', () {
      final record = ClosedCycle(
        cycle: decCycle,
        closedOn: jan(5),
        leftover: rs(3200),
      );
      expect(record.isPending, isTrue);
      expect(record.defaultDecisionDay, jan(7));
    });
  });

  // ADR-0016 §4, CEO 2026-12-21: the goal keeps its money.
  group('replayLeftover', () {
    final december = Cycle(start: dec(5), end: jan(4));
    ClosedCycle was(LeftoverOutcome? outcome) => ClosedCycle(
      cycle: december,
      closedOn: jan(5),
      leftover: rs(3200),
      outcome: outcome,
    );

    test('to goal: the goal keeps ₹3,200, the difference carries', () {
      final o = replayLeftover(
        rs(1200),
        was(
          LeftoverOutcome(
            goalId: 'g',
            toGoal: rs(3200),
            carriedOver: Money.zero,
          ),
        ),
      )!;
      expect(o.goalId, 'g');
      expect(o.toGoal, rs(3200));
      expect(o.carriedOver, rs(-2000));
    });

    test('split ₹1,200 to the goal: a bigger leftover carries the rest', () {
      final o = replayLeftover(
        rs(4200),
        was(
          LeftoverOutcome(goalId: 'g', toGoal: rs(1200), carriedOver: rs(2000)),
        ),
      )!;
      expect(o.toGoal, rs(1200));
      expect(o.carriedOver, rs(3000));
    });

    test('carry over carries the whole new leftover, even negative', () {
      final o = replayLeftover(
        rs(-500),
        was(
          LeftoverOutcome(
            goalId: null,
            toGoal: Money.zero,
            carriedOver: rs(3200),
          ),
        ),
      )!;
      expect(o.goalId, isNull);
      expect(o.carriedOver, rs(-500));
    });

    test('still pending stays pending', () {
      expect(replayLeftover(rs(1200), was(null)), isNull);
    });
  });
}
