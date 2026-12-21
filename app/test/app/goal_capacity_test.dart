// The goal sheet's numbers and words (backlog B-07; CEO ruling 2026-12-22
// "warn and allow"). Synthetic numbers only.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/goal_capacity.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/today_limit.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/goals/goal.dart';

import '../fixtures/persona_a.dart';

final dec = Cycle(
  start: CalendarDate(2026, 12, 5),
  end: CalendarDate(2027, 1, 4),
);

GoalCapacity capacity({
  int others = 20000,
  int free = 60000,
  int? now,
  int? after,
}) => GoalCapacity(
  freeAfterBills: rs(free),
  goalCap: rs(free ~/ 2),
  othersNeed: rs(others),
  cycle: dec,
  today: PersonaA.dec(20),
  limitNow: now == null ? null : rs(now),
  preview: after == null ? null : (_) => rs(after),
);

CycleBudget budget(
  List<GoalAllocation> allocations, {
  Map<String, Money> released = const {},
}) => CycleBudget(
  cycle: dec,
  asOf: dec.start,
  income: rs(70000),
  carriedOver: Money.zero,
  fixedCostReserve: rs(9000),
  openingLiabilities: rs(1000),
  goalPlan: GoalPlan(allocations),
  freePool: Money.zero,
  netSpend: Money.zero,
  goalOverflow: Money.zero,
  extraGoalSaving: Money.zero,
  releasedGoalSurplus: Money.zero,
  releasedByGoal: released,
  remaining: Money.zero,
  truthCheck: const TruthCheck(
    liquidMoney: Money.zero,
    committedMoney: Money.zero,
  ),
);

GoalAllocation alloc(String id, int required, [int? allocated]) =>
    GoalAllocation(
      goalId: id,
      required: rs(required),
      allocated: rs(allocated ?? required),
    );

void main() {
  group('numbers', () {
    test('X is the goal half minus what the other goals need', () {
      final c = capacity();
      expect(c.monthlyMax, rs(10000));
      expect(c.isFull, isFalse);
    });

    test('Y, the safe level, is the floor spread over the cycle', () {
      expect(capacity().dailyKept, rs(967), reason: 'floor(30,000 ÷ 31)');
      expect(capacity(free: -10).dailyKept, Money.zero);
    });

    test('full when the other goals use the whole goal half', () {
      expect(capacity(others: 30000).isFull, isTrue);
      expect(capacity(others: 37200).monthlyMax, Money.zero);
    });
  });

  group('of()', () {
    test('engine figures; the edited goal is left out', () {
      final b = budget([alloc('a', 20000), alloc('b', 5000)]);
      final added = GoalCapacity.of(b, today: dec.start);
      expect(added.freeAfterBills, rs(60000));
      expect(added.goalCap, rs(30000));
      expect(added.monthlyMax, rs(5000));
      final edited = GoalCapacity.of(
        b,
        today: dec.start,
        editing: Goal(
          id: 'b',
          name: 'b',
          kind: GoalKind.recurring,
          priority: 2,
          createdOn: dec.start,
          recurringAmount: rs(5000),
        ),
      );
      expect(edited.monthlyMax, rs(10000));
    });

    test('B-167: yearly-bill pots are bills for the safe level', () {
      const pot = '${OnboardingIds.billFundPrefix}insurance';
      final b = budget([alloc(pot, 4000), alloc('a', 20000)]);
      final c = GoalCapacity.of(b, today: dec.start);
      expect(c.freeAfterBills, rs(56000), reason: '60,000 − the pot');
      expect(c.goalCap, rs(28000));
      expect(c.othersNeed, rs(20000), reason: 'the pot is not a goal here');
      expect(c.monthlyMax, rs(8000));
      expect(c.dailyKept, rs(903), reason: 'floor(28,000 ÷ 31)');
    });

    test('a released pot gives its money back to what is left', () {
      const pot = '${OnboardingIds.billFundPrefix}insurance';
      final b = budget([alloc(pot, 4000)], released: {pot: rs(1000)});
      expect(GoalCapacity.of(b, today: dec.start).freeAfterBills, rs(57000));
    });

    test('a goal past its date needs only what it kept', () {
      final b = budget([alloc('trip', 9000)], released: {'trip': rs(2000)});
      expect(GoalCapacity.of(b, today: dec.start).othersNeed, rs(7000));
    });

    test('an underfunded goal still asks its whole need', () {
      final b = budget([alloc('a', 35000, 30000)]);
      expect(GoalCapacity.of(b, today: dec.start).othersNeed, rs(35000));
    });
  });

  group('the draft', () {
    test('a new goal is made today, after every other goal', () {
      final c = capacity();
      final g = c.draft(rs(10), PersonaA.mar(31));
      expect(g.kind, GoalKind.byDate);
      expect(g.targetMax, rs(10));
      expect(g.createdOn, PersonaA.dec(20));
      expect(g.priority, greaterThan(1000));
      final m = c.draft(rs(500), null);
      expect(m.kind, GoalKind.recurring);
      expect(m.recurringAmount, rs(500));
    });

    test('an edited goal keeps its id, priority and start', () {
      final goal = PersonaA.savingsGoal();
      final c = GoalCapacity(
        freeAfterBills: rs(60000),
        goalCap: rs(30000),
        othersNeed: Money.zero,
        cycle: dec,
        today: PersonaA.dec(20),
        editing: goal,
      );
      final g = c.draft(rs(9000), null);
      expect(g.id, goal.id);
      expect(g.priority, goal.priority);
      expect(g.createdOn, goal.createdOn);
      expect(g.name, goal.name);
    });

    test('withDraftGoal replaces the goal with the same id, or adds it', () {
      final input = PersonaA.budgetInput(cycle: PersonaA.decCycle);
      final changed = withDraftGoal(input, capacity().draft(rs(1), null));
      expect(changed.goals.length, input.goals.length + 1);
      final edited = withDraftGoal(input, PersonaA.savingsGoal());
      expect(edited.goals.length, input.goals.length);
    });
  });

  group('the line under the amount', () {
    test('within the goal half: the friendly numbers', () {
      expect(capacity().noteFor(null, null), (
        text: 'You can save up to ₹10,000 a month and keep about ₹967 a day',
        warn: false,
      ));
      expect(
        capacity(now: 1500, after: 1400).noteFor(rs(2000), null).warn,
        isFalse,
        reason: '₹1,400 is still above the ₹967 kept safe',
      );
    });

    test('below the safe level: a warning with the exact numbers', () {
      final n = capacity(now: 1500, after: 900).noteFor(rs(9000), null);
      expect(n.warn, isTrue);
      expect(
        n.text,
        'This lowers your daily spend from ₹1,500 to ₹900, below the ₹967 a '
        'day Kasho keeps safe. You can still save it.',
      );
    });

    test('₹0 is said plainly', () {
      final n = capacity(now: 1500, after: 0).noteFor(rs(90000), null);
      expect(n.warn, isTrue);
      expect(
        n.text,
        'This lowers your daily spend from ₹1,500 to ₹0 for the rest of this '
        'month. You can still save it.',
      );
    });

    test('goals already over the half: says so, and still allows', () {
      final c = capacity(others: 37200);
      expect(
        c.noteFor(null, null).text,
        'Your goals already ask ₹37,200 a month, more than the ₹30,000 that '
        'keeps about ₹967 a day safe. You can still add one; your days get '
        'tighter.',
      );
      expect(capacity(others: 30000).caption, contains('all of the ₹30,000'));
      expect(
        capacity(others: 37200, now: 1800, after: 1799).noteFor(rs(10), null),
        (
          text: 'This lowers your daily spend from ₹1,800 to ₹1,799.',
          warn: false,
        ),
      );
    });

    test('bills use everything: still allowed', () {
      expect(
        capacity(free: -100).caption,
        'Bills use all of this month’s money, so a goal now makes your days '
        'tighter. You can still add one.',
      );
    });

    test('no preview or no amount: the plain line', () {
      expect(capacity(now: 1500).noteFor(rs(9000), null).warn, isFalse);
      expect(
        capacity(now: 1500, after: 0).noteFor(Money.zero, null).warn,
        isFalse,
      );
    });
  });

  // The CEO's report (2026-12-22), in synthetic numbers: mid-cycle, salary
  // in at the cycle start, a yearly-bill pot, and savings goals that already
  // ask more than half of what is left after bills. A ₹10 goal was refused.
  group('CEO-shaped month, with the real engine', () {
    const engine = DefaultBudgetEngine();
    final day = PersonaA.dec(20);
    final pot = Goal(
      id: '${OnboardingIds.billFundPrefix}0',
      name: 'Insurance',
      kind: GoalKind.byDate,
      priority: 0,
      createdOn: PersonaA.dec(5),
      targetMin: rs(24000),
      targetMax: rs(24000),
      deadline: CalendarDate(2027, 11, 30),
    );
    Goal recurring(String id, int rupees, int priority) => Goal(
      id: id,
      name: id,
      kind: GoalKind.recurring,
      priority: priority,
      createdOn: PersonaA.dec(5),
      recurringAmount: rs(rupees),
    );
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      goals: [pot, recurring('home', 25000, 1), recurring('car', 10000, 2)],
      transactions: (PersonaALedger()..salary(PersonaA.dec(5))).transactions,
    );
    final b = engine.cycleBudget(input, day);
    final c = GoalCapacity.of(
      b,
      today: day,
      limitNow: todayLimit(engine, input, day).limit,
      preview: (g) => todayLimit(engine, withDraftGoal(input, g), day).limit,
    );

    test('the math: the full salary is the base, the pot is a bill', () {
      expect(b.income, PersonaA.salaryAmount, reason: 'not a partial base');
      expect(b.income - b.fixedCostReserve - b.openingLiabilities, rs(63754));
      expect(b.goalPlan.allocations.first.required, rs(2000), reason: '÷ 12');
      expect(c.freeAfterBills, rs(61754));
      expect(c.goalCap, rs(30877));
      expect(c.othersNeed, rs(35000));
      expect(c.isFull, isTrue, reason: 'the goals really ask over the half');
      expect(c.dailyKept, rs(996), reason: 'floor(30,877 ÷ 31)');
      // Before the warn-and-allow ruling the engine cut the goals to the
      // half; now they get what they need.
      expect(b.goalPlan.totalAllocated, rs(37000));
      expect(c.limitNow, rs(1672), reason: 'money left ÷ 16 days left');
    });

    test('a ₹10 goal is allowed and barely moves the day', () {
      final n = c.noteFor(rs(10), PersonaA.mar(31));
      expect(n.warn, isFalse);
      expect(c.limitWith(rs(10), PersonaA.mar(31)), rs(1671));
    });

    test('a bigger goal warns with the exact new limit', () {
      final n = c.noteFor(rs(12000), null);
      expect(n.warn, isTrue);
      expect(
        n.text,
        'This lowers your daily spend from ₹1,672 to ₹922, below the ₹996 a '
        'day Kasho keeps safe. You can still save it.',
      );
    });

    test('a goal that takes everything says ₹0', () {
      expect(c.noteFor(rs(40000), null).text, contains('to ₹0 for the rest'));
    });
  });

  test('mid-month setup: the balance entered is the base (BLUEPRINT §6)', () {
    const engine = DefaultBudgetEngine();
    final input = BudgetInput(
      cycle: PersonaA.decCycle,
      calendar: PersonaA.calendar,
      expectedIncome: Money.zero,
      accounts: PersonaA.accounts(),
      fixedCosts: const [],
      goals: [PersonaA.savingsGoal(createdOn: PersonaA.dec(18))],
      goalSavedBeforeCycle: const {},
      transactions: const [],
      salaries: const [],
      openingFunds: rs(30000),
    );
    final b = engine.cycleBudget(input, PersonaA.dec(18));
    final c = GoalCapacity.of(b, today: PersonaA.dec(18));
    expect(b.income, rs(30000));
    expect(c.freeAfterBills, rs(30000) - b.openingLiabilities);
  });
}
