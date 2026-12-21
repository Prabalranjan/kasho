// The goal sheet's cap (CEO ruling 2026-12-21, B-07). Synthetic numbers.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/goal_capacity.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/domain/goals/goal.dart';

Money rs(int r) => Money.rupees(r);

const calendar = SalaryCycleCalendar(salaryDay: 5);
final dec = Cycle(
  start: CalendarDate(2026, 12, 5),
  end: CalendarDate(2027, 1, 4),
);

GoalCapacity capacity({int others = 20000, int saved = 0}) => GoalCapacity(
  freeAfterBills: rs(60000),
  goalCap: rs(30000),
  othersNeed: rs(others),
  cycle: dec,
  calendar: calendar,
  savedBefore: rs(saved),
);

CycleBudget budget(List<GoalAllocation> allocations) => CycleBudget(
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
  releasedByGoal: const {},
  remaining: Money.zero,
  truthCheck: const TruthCheck(
    liquidMoney: Money.zero,
    committedMoney: Money.zero,
  ),
);

Goal goal(String id, {bool surprise = false}) => Goal(
  id: id,
  name: 'Name of $id',
  kind: GoalKind.recurring,
  priority: 1,
  createdOn: dec.start,
  recurringAmount: rs(1),
  isSurprise: surprise,
);

void main() {
  test('X is the cap minus what the other goals need', () {
    final c = capacity();
    expect(c.monthlyMax, rs(10000));
    expect(c.isFull, isFalse);
    expect(c.fitsMonthly(rs(10000)), isTrue);
    expect(c.fitsMonthly(rs(10001)), isFalse);
  });

  test('Y is the floor spread over the cycle, to the rupee', () {
    expect(capacity().dailyKept, rs(967), reason: 'floor(30,000 ÷ 31)');
  });

  test('no room when the other goals use the whole share', () {
    final c = capacity(others: 35000);
    expect(c.monthlyMax, Money.zero);
    expect(c.isFull, isTrue);
    expect(c.earliestDateFor(rs(5000)), isNull);
  });

  test('by a date: the planner formula, the earliest date, the max target', () {
    final c = capacity();
    final mar20 = CalendarDate(2027, 3, 20);
    expect(c.cyclesUntil(mar20), 4);
    expect(c.monthlyNeed(rs(50000), mar20), rs(12500));
    expect(c.fitsByDate(rs(50000), mar20), isFalse);
    expect(c.fitsByDate(rs(40000), mar20), isTrue);
    expect(c.earliestDateFor(rs(50000)), CalendarDate(2027, 4, 5));
    expect(c.maxTargetBy(mar20), rs(40000));
  });

  test('an edited goal counts what it saved before', () {
    final c = capacity(saved: 10000);
    final mar20 = CalendarDate(2027, 3, 20);
    expect(c.monthlyNeed(rs(50000), mar20), rs(10000));
    expect(c.maxTargetBy(mar20), rs(50000));
    expect(c.earliestDateFor(rs(50000)), CalendarDate(2027, 3, 5));
    expect(c.earliestDateFor(rs(5000)), dec.start, reason: 'already saved');
    expect(c.monthlyNeed(rs(5000), mar20), Money.zero);
  });

  test('too far away: no date offered', () {
    expect(capacity().earliestDateFor(rs(500000)), isNull);
  });

  test('of(): the engine figures, the edited goal left out', () {
    final b = budget(const [
      GoalAllocation(
        goalId: 'a',
        required: Money.rupees(20000),
        allocated: Money.rupees(20000),
      ),
      GoalAllocation(
        goalId: 'b',
        required: Money.rupees(5000),
        allocated: Money.rupees(5000),
      ),
    ]);
    final added = GoalCapacity.of(b, calendar: calendar);
    expect(added.freeAfterBills, rs(60000));
    expect(added.goalCap, rs(30000));
    expect(added.monthlyMax, rs(5000));
    final edited = GoalCapacity.of(b, calendar: calendar, editingId: 'b');
    expect(edited.monthlyMax, rs(10000));
  });

  group('GoalCapCut', () {
    test('names the first goal the cap cut, by its public name', () {
      final b = budget(const [
        GoalAllocation(
          goalId: 'a',
          required: Money.rupees(25000),
          allocated: Money.rupees(25000),
        ),
        GoalAllocation(
          goalId: 'b',
          required: Money.rupees(9000),
          allocated: Money.rupees(5000),
        ),
      ]);
      final cut = GoalCapCut.of(b, [goal('a'), goal('b', surprise: true)]);
      expect(cut, isNotNull);
      expect(cut!.goal.id, 'b');
      expect(cut.less, rs(4000));
      expect(cut.label, 'Surprise', reason: 'D13: never the name');
    });

    test('nothing when the goals ask for no more than the cap', () {
      final b = budget(const [
        GoalAllocation(
          goalId: 'a',
          required: Money.rupees(30000),
          allocated: Money.rupees(20000),
        ),
      ]);
      expect(GoalCapCut.of(b, [goal('a')]), isNull);
    });

    test('nothing when no goal is underfunded', () {
      final b = budget(const [
        GoalAllocation(
          goalId: 'a',
          required: Money.rupees(31000),
          allocated: Money.rupees(31000),
        ),
      ]);
      expect(GoalCapCut.of(b, [goal('a')]), isNull);
      expect(GoalCapCut(goal: goal('a'), less: rs(1)).label, 'Name of a');
    });
  });
}
