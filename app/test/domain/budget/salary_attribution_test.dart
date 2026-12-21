// Salary attribution (BLUEPRINT §4.2, backlog B-02, WP 1b-00).
//
// Persona A: salary ₹78,000 on the 5th; December cycle Dec 5 – Jan 4;
// base ₹63,754 after fixed costs; Savings ₹12,000 → free pool ₹51,754.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/budget/salary_attribution.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../../fixtures/persona_a.dart';

const BudgetEngine engine = DefaultBudgetEngine();

Money rs(int rupees) => Money.rupees(rupees);

void main() {
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;
  const feb = PersonaA.feb;

  /// Cycle start each salary (by id) funds.
  Map<String, CalendarDate> fundedBy(
    PersonaALedger ledger, {
    CalendarDate? trackingStart,
    bool firstCycleAlreadyPaid = false,
  }) {
    final grouped = attributeSalaries(
      salaries: ledger.transactions,
      calendar: PersonaA.calendar,
      expectedSalary: PersonaA.salaryAmount,
      trackingStart: trackingStart ?? dec(5),
      firstCycleAlreadyPaid: firstCycleAlreadyPaid,
    );
    return {
      for (final e in grouped.entries)
        for (final t in e.value) t.merchant ?? t.id: e.key,
    };
  }

  PersonaALedger salaries(List<(String, CalendarDate, int)> list) {
    final l = PersonaALedger();
    for (final (name, on, rupees) in list) {
      final t = l.salary(on, amount: rs(rupees));
      l.rename(t, name);
    }
    return l;
  }

  group('attributeSalaries', () {
    test('on time, late and very late salaries fund their own cycle', () {
      expect(
        fundedBy(salaries([('dec', dec(29), 78000), ('jan', jan(6), 78000)])),
        {'dec': dec(5), 'jan': jan(5)},
        reason: 'payroll late on Dec 29 is still December pay',
      );
    });

    test('an early salary or a festival advance funds the next cycle', () {
      expect(
        fundedBy(
          salaries([
            ('dec', dec(5), 78000),
            ('jan', jan(2), 78000),
            ('feb', feb(5), 78000),
          ]),
        ),
        {'dec': dec(5), 'jan': jan(5), 'feb': feb(5)},
      );
    });

    test('never cascades: split pay moves one part, later pay stays', () {
      expect(
        fundedBy(
          salaries([
            ('part1', dec(6), 42500),
            ('part2', dec(20), 42500),
            ('jan', jan(5), 78000),
            ('feb', feb(5), 78000),
            ('mar', PersonaA.mar(5), 78000),
          ]),
        ),
        {
          'part1': dec(5),
          'part2': jan(5),
          'jan': jan(5),
          'feb': feb(5),
          'mar': PersonaA.mar(5),
        },
      );
    });

    test('a pay cut or unpaid leave changes nothing about attribution', () {
      expect(
        fundedBy(salaries([('dec', dec(6), 30000), ('jan', jan(2), 78000)])),
        {'dec': dec(5), 'jan': jan(5)},
      );
    });

    test('a reversal goes with its credit; the re-credit takes its place', () {
      final l = PersonaALedger();
      l.rename(l.salary(dec(6)), 'credit');
      l.rename(l.salaryReversal(dec(6)), 'reversal');
      l.rename(l.salary(dec(7)), 'recredit');
      l.rename(l.salary(jan(5)), 'jan');
      expect(fundedBy(l), {
        'credit': dec(5),
        'reversal': dec(5),
        'recredit': dec(5),
        'jan': jan(5),
      });
    });

    test('a reversal follows the latest credit by date, not by history', () {
      final l = PersonaALedger();
      l.rename(l.salary(PersonaA.nov(5)), 'nov');
      l.rename(l.salary(dec(5)), 'dec');
      l.rename(l.salaryReversal(dec(12)), 'reversal');
      l.rename(l.salary(dec(14)), 'recredit');
      l.rename(l.salary(jan(5)), 'jan');
      expect(fundedBy(l, trackingStart: dec(10)), {
        'nov': PersonaA.nov(5),
        'dec': dec(5),
        'reversal': dec(5),
        'recredit': dec(5),
        'jan': jan(5),
      });
    });

    test('ignored duplicates do not count; edits re-derive', () {
      final l = salaries([('dec', dec(5), 78000), ('jan', jan(5), 78000)]);
      l.ignore('dec');
      final dup = l.salary(dec(5));
      l.rename(dup, 'dup');
      expect(fundedBy(l), {'dup': dec(5), 'jan': jan(5)});
    });

    test('two salaries on the same day: the earlier credit funds first', () {
      final l = salaries([('first', dec(6), 78000), ('second', dec(6), 78000)]);
      final reversed = PersonaALedger();
      for (final t in l.transactions.reversed) {
        reversed.add(t);
      }
      expect(fundedBy(reversed), {'first': dec(5), 'second': jan(5)});
    });

    group('first cycle and install day', () {
      test(
        'paid before install (onboarding): an early salary funds January',
        () {
          final l = salaries([('jan', dec(30), 78000)]);
          expect(
            fundedBy(l, trackingStart: dec(14), firstCycleAlreadyPaid: true),
            {'jan': jan(5)},
          );
          expect(fundedBy(l, trackingStart: dec(14)), {
            'jan': dec(5),
          }, reason: 'onboarding said December was not paid yet');
        },
      );

      test('backfilled pay before install keeps its own cycle', () {
        final l = salaries([('dec', dec(5), 78000), ('jan', jan(5), 78000)]);
        expect(
          fundedBy(l, trackingStart: dec(10), firstCycleAlreadyPaid: true),
          {'dec': dec(5), 'jan': jan(5)},
        );
      });

      test('an early salary just before install is not counted twice', () {
        final l = salaries([('dec', dec(5), 78000), ('jan', jan(3), 78000)]);
        expect(fundedBy(l, trackingStart: jan(4)), {
          'dec': dec(5),
          'jan': jan(5),
        });
      });

      test(
        'an early salary dated in the previous cycle is not pushed twice',
        () {
          final l = salaries([
            ('nov', PersonaA.nov(5), 78000),
            ('dec-early', dec(3), 78000),
            ('jan', jan(5), 78000),
          ]);
          expect(
            fundedBy(l, trackingStart: dec(10), firstCycleAlreadyPaid: true),
            {'nov': PersonaA.nov(5), 'dec-early': dec(5), 'jan': jan(5)},
          );
        },
      );

      test('a late first salary after install, answered "not paid"', () {
        final l = salaries([('dec', dec(7), 78000), ('jan', jan(5), 78000)]);
        expect(fundedBy(l, trackingStart: dec(6)), {
          'dec': dec(5),
          'jan': jan(5),
        });
      });
    });

    test('a reversal with no earlier credit stays in its own cycle', () {
      final l = PersonaALedger();
      l.rename(l.salaryReversal(dec(8)), 'reversal');
      expect(fundedBy(l), {'reversal': dec(5)});
    });

    test('identical timestamps fall back to the id, deterministically', () {
      LedgerTransaction pay(String id) => LedgerTransaction(
        id: id,
        accountId: PersonaA.hdfcId,
        amount: rs(78000),
        direction: TxnDirection.credit,
        type: TxnType.salary,
        date: dec(6),
        timestamp: DateTime.utc(2026, 12, 6, 9),
        source: TxnSource.notification,
      );
      final grouped = attributeSalaries(
        salaries: [pay('b'), pay('a')],
        calendar: PersonaA.calendar,
        expectedSalary: PersonaA.salaryAmount,
        trackingStart: dec(5),
        firstCycleAlreadyPaid: false,
      );
      expect(grouped[dec(5)]!.single.id, 'a');
      expect(grouped[jan(5)]!.single.id, 'b');
    });

    test('order of input does not matter; non-salaries are ignored', () {
      final l = salaries([('jan', jan(2), 78000), ('dec', dec(5), 78000)])
        ..extraIncome(rs(500), on: dec(6));
      expect(fundedBy(l), {'dec': dec(5), 'jan': jan(5)});
    });
  });

  group('income never starves a partly paid cycle', () {
    test('a small festival advance keeps January at the expected salary', () {
      final l = PersonaALedger()
        ..salary(dec(5))
        ..salary(dec(20), amount: rs(20000));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, jan(5)).income, rs(78000));
      final withSalary = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: [
          ...l.transactions,
          ...(PersonaALedger()..salary(jan(5))).transactions,
        ],
      );
      expect(
        engine.cycleBudget(withSalary, jan(5)).income,
        rs(98000),
        reason: 'advance + January salary',
      );
    });

    test('a reversed then re-credited salary nets to one', () {
      final l = PersonaALedger()
        ..salary(dec(5))
        ..salaryReversal(dec(5))
        ..salary(dec(6));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, dec(6)).income, rs(78000));
      expect(
        engine.cycleBudget(input, dec(5)).income,
        Money.zero,
        reason: 'reversed pay is gone until the re-credit (honest number)',
      );
    });
  });

  group('fifth review: income is monotonic and totals are right', () {
    test('unpaid leave shows the real, lower pay', () {
      final l = PersonaALedger()..salary(dec(6), amount: rs(25000));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, dec(6)).income, rs(25000));
      expect(
        engine.closeCycle(input).leftover,
        rs(5377),
        reason:
            'B-07 ruling: savings get only half of the 10,754 left after '
            'fixed costs; the other half stays for spending',
      );
    });

    test('split pay under a quarter keeps both parts in one month', () {
      final l = PersonaALedger()
        ..salary(dec(6), amount: rs(20000))
        ..salary(dec(20), amount: rs(65000));
      expect(
        engine
            .cycleBudget(
              PersonaA.budgetInput(
                cycle: PersonaA.decCycle,
                transactions: l.transactions,
              ),
              dec(20),
            )
            .income,
        rs(20000),
      );
    });

    test('split pay over a quarter: totals across months equal pay', () {
      final l = PersonaALedger()
        ..salary(dec(6), amount: rs(30000))
        ..salary(dec(20), amount: rs(55000))
        ..salary(jan(5));
      Money income(Cycle cycle, CalendarDate day) => engine
          .cycleBudget(
            PersonaA.budgetInput(cycle: cycle, transactions: l.transactions),
            day,
          )
          .income;
      final dec31 = income(PersonaA.decCycle, dec(31));
      final jan5 = income(PersonaA.janCycle, jan(5));
      expect(dec31, rs(30000));
      expect(jan5, rs(133000));
      expect(dec31 + jan5, rs(163000), reason: 'exactly what was paid');
    });

    test('a bigger reversal never leaves more money', () {
      Money after(int reversed) {
        final l = PersonaALedger()
          ..salary(dec(5))
          ..salaryReversal(dec(8), amount: rs(reversed));
        return engine
            .cycleBudget(
              PersonaA.budgetInput(
                cycle: PersonaA.decCycle,
                transactions: l.transactions,
              ),
              dec(8),
            )
            .income;
      }

      expect(after(40000), rs(38000));
      expect(after(50000), rs(28000));
    });

    test('a ₹1 test credit does not count as pay', () {
      final l = PersonaALedger()
        ..salary(dec(5), amount: rs(1))
        ..salary(dec(6));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, dec(6)).income, rs(78001));
    });

    test('a reversal of old pay lowers the open month, never a closed one', () {
      final l = PersonaALedger()
        ..salary(dec(5))
        ..salaryReversal(jan(7), amount: rs(10000))
        ..salary(jan(9));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, jan(7)).income, rs(68000));
      expect(engine.cycleBudget(input, jan(9)).income, rs(68000));
      expect(
        engine
            .cycleBudget(
              PersonaA.budgetInput(
                cycle: PersonaA.decCycle,
                transactions: l.transactions,
              ),
              jan(4),
            )
            .income,
        rs(78000),
        reason: 'December is untouched',
      );
    });

    test('an early salary below expected is taken as it is', () {
      final l = PersonaALedger()
        ..salary(dec(5))
        ..salary(jan(2), amount: rs(80000));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, jan(5)).income, rs(80000));
    });
  });

  group('the engine uses the attributed salaries', () {
    // December salary on Dec 5; January salary credited early on Jan 2.
    PersonaALedger ledger() => PersonaALedger()
      ..salary(dec(5))
      ..spend(rs(30000), on: dec(20))
      ..salary(jan(2), amount: rs(86000));

    test('an early salary is not December income', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger().transactions,
      );
      final budget = engine.cycleBudget(input, jan(4));
      expect(budget.income, rs(78000));
      expect(budget.remaining, rs(21754));
      expect(engine.closeCycle(input).leftover, rs(21754));
    });

    test('but the money is real in the December truth check', () {
      final budget = engine.cycleBudget(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          transactions: ledger().transactions,
        ),
        jan(4),
      );
      expect(
        budget.truthCheck.liquidMoney,
        rs(165000),
        reason: 'opening 31,000 + 78,000 − 30,000 + 86,000',
      );
    });

    test('it funds January from day 1, counted once', () {
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        transactions: ledger().transactions,
      );
      expect(engine.cycleBudget(input, jan(5)).income, rs(86000));
      expect(
        engine.dayStatus(input, jan(5)).remainingAtDayStart,
        rs(59754),
        reason: '86,000 − 14,246 − 12,000',
      );
    });

    test('a very late December salary stays December income', () {
      final l = PersonaALedger()
        ..salary(dec(29), amount: rs(84000))
        ..salary(jan(5));
      final decBudget = engine.cycleBudget(
        PersonaA.budgetInput(
          cycle: PersonaA.decCycle,
          transactions: l.transactions,
        ),
        dec(31),
      );
      expect(decBudget.income, rs(84000));
      final janBudget = engine.cycleBudget(
        PersonaA.budgetInput(
          cycle: PersonaA.janCycle,
          transactions: l.transactions,
        ),
        jan(5),
      );
      expect(janBudget.income, rs(78000), reason: 'counted once');
    });

    test('a salary not yet arrived falls back to the expected one', () {
      final l = PersonaALedger()..salary(dec(8), amount: rs(90000));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: l.transactions,
      );
      expect(engine.cycleBudget(input, dec(7)).income, rs(78000));
      expect(engine.cycleBudget(input, dec(8)).income, rs(90000));
    });
  });
}
