import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/goals/priority_goal_planner.dart';

CalendarDate d(int y, int m, int day) => CalendarDate(y, m, day);
Money rs(int rupees) => Money.rupees(rupees);

const planner = PriorityGoalPlanner();
const cal = SalaryCycleCalendar(salaryDay: 5);
final dec = Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4));
final jan = Cycle(start: d(2027, 1, 5), end: d(2027, 2, 4));

Goal recurring(
  String id,
  int priority,
  int? amount, {
  CalendarDate? createdOn,
  GoalStatus status = GoalStatus.active,
}) => Goal(
  id: id,
  name: id,
  kind: GoalKind.recurring,
  priority: priority,
  createdOn: createdOn ?? d(2026, 12, 1),
  recurringAmount: amount == null ? null : rs(amount),
  status: status,
);

Goal byDate(
  String id,
  int priority, {
  Money? min,
  Money? max,
  CalendarDate? deadline,
  CalendarDate? createdOn,
}) => Goal(
  id: id,
  name: id,
  kind: GoalKind.byDate,
  priority: priority,
  createdOn: createdOn ?? d(2026, 12, 1),
  targetMin: min,
  targetMax: max,
  deadline: deadline,
);

GoalPlan plan(
  List<Goal> goals, {
  required int available,
  Cycle? cycle,
  CalendarDate? asOf,
  Map<String, Money> saved = const {},
}) {
  final c = cycle ?? dec;
  return planner.plan(
    GoalPlanInput(
      cycle: c,
      asOf: asOf ?? c.start,
      goals: goals,
      savedSoFar: saved,
      availableForGoals: rs(available),
      calendar: cal,
    ),
  );
}

void main() {
  final savings = recurring('savings', 1, 15000);
  final gift = byDate(
    'gift',
    3,
    min: rs(40000),
    max: rs(50000),
    deadline: d(2027, 5, 20),
  );

  test('recurring goal needs its fixed amount', () {
    final p = plan([savings], available: 63754);
    expect(p.allocations.single.required, rs(15000));
    expect(p.allocations.single.allocated, rs(15000));
    expect(p.allocations.single.isUnderfunded, isFalse);
    expect(p.allocations.single.shortfall, Money.zero);
  });

  test('A-22 gift range reserves toward the max over 5 cycles', () {
    final p = plan([savings, gift], available: 63754, cycle: jan);
    expect(p.allocations.map((a) => a.goalId), ['savings', 'gift']);
    expect(p.allocations[1].required, rs(10000));
    expect(p.totalAllocated, rs(25000));
  });

  test('A-23 saved money lowers the per-cycle need', () {
    final p = plan(
      [gift],
      available: 50000,
      cycle: Cycle(start: d(2027, 2, 5), end: d(2027, 3, 4)),
      saved: {'gift': rs(7000)},
    );
    // (50,000 − 7,000) ÷ 4 cycles = 10,750.
    expect(p.allocations.single.required, rs(10750));
  });

  test('reserve is rounded up to the paisa (ceilDiv)', () {
    final g = byDate(
      'g',
      1,
      max: const Money.paise(100001),
      deadline: d(2027, 2, 6),
    );
    final p = plan([g], available: 5000);
    // 3 cycles: Dec, Jan, Feb → ceil(100,001 ÷ 3) = 33,334 paise.
    expect(p.allocations.single.required, const Money.paise(33334));
  });

  test('A-16 single-cycle range goal reserves the max', () {
    final trip = byDate(
      'trip',
      2,
      min: rs(12000),
      max: rs(16000),
      deadline: d(2026, 12, 30),
      createdOn: d(2026, 12, 14),
    );
    final p = plan([trip], available: 34754, asOf: d(2026, 12, 14));
    expect(p.allocations.single.allocated, rs(16000));
  });

  test('a fully saved by-date goal needs nothing', () {
    final p = plan([gift], available: 10000, saved: {'gift': rs(50000)});
    expect(p.allocations.single.required, Money.zero);
  });

  test('deadline before the cycle → nothing more to reserve', () {
    final old = byDate('old', 1, max: rs(5000), deadline: d(2026, 11, 30));
    expect(
      plan([old], available: 9000).allocations.single.required,
      Money.zero,
    );
  });

  test('missing deadline → due this cycle; missing max → uses min', () {
    final noDeadline = byDate('a', 1, max: rs(3000));
    final minOnly = byDate('b', 2, min: rs(2000), deadline: d(2026, 12, 30));
    final empty = byDate('c', 3, deadline: d(2026, 12, 30));
    final p = plan([noDeadline, minOnly, empty], available: 9000);
    expect(p.allocations.map((a) => a.required), [
      rs(3000),
      rs(2000),
      Money.zero,
    ]);
  });

  test('open goals and empty recurring amounts reserve nothing', () {
    final open = Goal(
      id: 'open',
      name: 'Leftovers',
      kind: GoalKind.open,
      priority: 1,
      createdOn: d(2026, 12, 1),
    );
    final p = plan([open, recurring('r', 2, null)], available: 9000);
    expect(p.allocations.map((a) => a.required), [Money.zero, Money.zero]);
  });

  test('A-21 shortfall: priority 1 protected, priority 2 underfunded', () {
    final trip = byDate('trip', 2, max: rs(16000), deadline: d(2026, 12, 30));
    final p = plan([trip, savings], available: 21000);
    expect(p.allocations.map((a) => a.goalId), ['savings', 'trip']);
    expect(p.allocations[0].allocated, rs(15000));
    expect(p.allocations[1].allocated, rs(6000));
    expect(p.allocations[1].isUnderfunded, isTrue);
    expect(p.allocations[1].shortfall, rs(10000));
  });

  test('A-20 nothing available → everything underfunded, nothing negative', () {
    final p = plan([savings], available: -500);
    expect(p.allocations.single.allocated, Money.zero);
    expect(p.totalAllocated, Money.zero);
  });

  test('ties broken by createdOn, then id', () {
    final p = plan([
      recurring('z', 1, 100, createdOn: d(2026, 11, 1)),
      recurring('b', 1, 100, createdOn: d(2026, 12, 2)),
      recurring('a', 1, 100, createdOn: d(2026, 12, 2)),
    ], available: 250);
    expect(p.allocations.map((a) => a.goalId), ['z', 'a', 'b']);
    expect(p.allocations.map((a) => a.allocated), [rs(100), rs(100), rs(50)]);
  });

  test('goals created after asOf, cancelled or completed are excluded', () {
    final p = plan(
      [
        savings,
        recurring('future', 1, 100, createdOn: d(2026, 12, 20)),
        recurring('gone', 1, 100, status: GoalStatus.cancelled),
        recurring('done', 1, 100, status: GoalStatus.completed),
        recurring('reached', 2, 100, status: GoalStatus.reached),
      ],
      available: 90000,
      asOf: d(2026, 12, 14),
    );
    expect(p.allocations.map((a) => a.goalId), ['savings', 'reached']);
  });
}
