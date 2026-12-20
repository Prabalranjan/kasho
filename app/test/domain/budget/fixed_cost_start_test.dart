// FixedCost.activeFrom (backlog B-18, WP 1b-06): a bill added after its
// due date in a cycle starts with the next cycle.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';

import '../../fixtures/persona_a.dart';

void main() {
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;

  FixedCost bill(int dueDay, {CalendarDate? from, bool active = true}) =>
      FixedCost(
        id: 'b',
        name: 'Bill',
        minAmount: const Money.rupees(3000),
        maxAmount: const Money.rupees(6000),
        dueDayOfMonth: dueDay,
        activeFrom: from,
        isActive: active,
      );

  test('dueDatesIn finds the dates inside the cycle, clamped', () {
    expect(dueDatesIn(PersonaA.decCycle, 10), [dec(10)]);
    expect(dueDatesIn(PersonaA.decCycle, 3), [jan(3)], reason: 'Dec 5 – Jan 4');
    expect(dueDatesIn(PersonaA.decCycle, 5), [dec(5)]);
    final feb = Cycle(
      start: CalendarDate(2027, 1, 31),
      end: CalendarDate(2027, 2, 27),
    );
    expect(
      dueDatesIn(feb, 30),
      isEmpty,
      reason: 'Jan 30 and Feb 28 fall outside',
    );
    expect(
      bill(30, from: CalendarDate(2027, 2, 1)).appliesIn(feb),
      isTrue,
      reason: 'still reserved every month',
    );
    expect(
      bill(30, from: CalendarDate(2027, 3, 1)).appliesIn(feb),
      isFalse,
      reason: 'added after this cycle ended',
    );
  });

  test('a cycle near month-end can hold two due dates', () {
    // Salary day 30: the "Feb" cycle runs Feb 28 – Mar 29 (2027).
    final cycle = const SalaryCycleCalendar(salaryDay: 30)
        .cycleContaining(CalendarDate(2027, 3, 10));
    expect(cycle.start, CalendarDate(2027, 2, 28));
    expect(dueDatesIn(cycle, 29), [
      CalendarDate(2027, 2, 28),
      CalendarDate(2027, 3, 29),
    ]);
    expect(
      bill(29, from: CalendarDate(2027, 3, 10)).appliesIn(cycle),
      isTrue,
      reason: 'the Mar 29 due date is still ahead',
    );
  });

  test('appliesIn: due before it was added → from next cycle', () {
    expect(bill(10, from: dec(14)).appliesIn(PersonaA.decCycle), isFalse);
    expect(bill(10, from: dec(14)).appliesIn(PersonaA.janCycle), isTrue);
    expect(bill(3, from: dec(14)).appliesIn(PersonaA.decCycle), isTrue);
    expect(bill(14, from: dec(14)).appliesIn(PersonaA.decCycle), isTrue);
    expect(bill(10).appliesIn(PersonaA.decCycle), isTrue);
    expect(bill(10, active: false).appliesIn(PersonaA.decCycle), isFalse);
  });

  test('the engine skips a bill already settled before it was added', () {
    final input = PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      fixedCosts: [
        bill(10, from: dec(14)),
        bill(3, from: dec(14)),
      ],
    );
    expect(
      const DefaultBudgetEngine().cycleBudget(input, dec(14)).fixedCostReserve,
      const Money.rupees(6000),
      reason: 'only the Jan 3 one is still to come',
    );
  });
}
