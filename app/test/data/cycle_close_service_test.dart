// End-to-end B-01 check (ADR-0010): engine + Drift repositories + service.
// Persona A Gift ₹45,000 by May 20 2027 progresses ₹9,000 per cycle even
// though reserves are virtual, and the leftover default reaches a goal.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/budget/cycle_close_service.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../fixtures/persona_a.dart';
import 'support/fixtures.dart' show openTestDatabase;

void main() {
  late KashoDatabase db;
  late DriftGoalRepository goals;
  late DriftCycleCloseRepository closes;
  late DriftTransactionRepository txns;
  late CycleCloseService service;
  late PersonaALedger ledger;

  Money rs(int rupees) => Money.rupees(rupees);

  Future<BudgetInput> loadInput(Cycle cycle) async => PersonaA.budgetInput(
    cycle: cycle,
    goals: await goals.all(),
    transactions: await txns.between(cycle.start, cycle.end),
    goalSavedBeforeCycle: await goals.balancesBefore(cycle.start),
    carriedOver: await closes.carriedInto(cycle.start),
    salaryHistory: await txns.salaries(),
    accountBalancesAtCycleStart: await DriftAccountRepository(db)
        .balancesAt(cycle.start),
  );

  Future<void> record(Iterable<LedgerTransaction> list) async {
    for (final t in list) {
      await txns.upsert(t);
    }
  }

  setUp(() async {
    db = openTestDatabase();
    goals = DriftGoalRepository(db);
    closes = DriftCycleCloseRepository(db);
    txns = DriftTransactionRepository(db);
    ledger = PersonaALedger();
    for (final a in PersonaA.accounts()) {
      await DriftAccountRepository(db).upsert(a);
    }
    for (final c in PersonaA.fixedCosts()) {
      await DriftFixedCostRepository(db).upsert(c);
    }
    await goals.upsert(PersonaA.savingsGoal());
    service = CycleCloseService(
      engine: const DefaultBudgetEngine(),
      calendar: PersonaA.calendar,
      closes: closes,
      goals: goals,
      loadInput: loadInput,
      trackingStart: PersonaA.dec(5),
    );
  });
  tearDown(() => db.close());

  test('nothing closes while the first cycle is running', () async {
    expect(await service.catchUp(PersonaA.jan(4)), isEmpty);
    expect(await closes.latest(), isNull);
  });

  test('B-01: the gift reserve stays ₹10,000 per cycle, Jan → May', () async {
    await goals.upsert(PersonaA.giftGoal());
    var cycle = PersonaA.decCycle;
    // Dec (before the gift exists) through May.
    for (var i = 0; i < 6; i++) {
      // Spend all free money each cycle so the leftover is zero and the
      // gift's progress comes from its reserves alone.
      await record([ledger.salary(cycle.start)]);
      final free = const DefaultBudgetEngine()
          .cycleBudget(await loadInput(cycle), cycle.start)
          .remaining;
      await record([ledger.spend(free, on: cycle.end)]);
      await service.catchUp(cycle.end.addDays(1));
      cycle = PersonaA.calendar.nextCycle(cycle);
    }

    final june = await goals.balancesBefore(
      PersonaA.calendar.nextCycle(PersonaA.mayCycle).start,
    );
    expect(june[PersonaA.savingsId], rs(72000), reason: '6 × ₹12,000, Dec–May');
    expect(
      june[PersonaA.giftId],
      Money.zero,
      reason:
          '₹40,000 saved Jan–Apr + ₹10,000 in May, all released at '
          'the May 20 deadline (nothing was spent on it)',
    );
    final mayStart = await goals.balancesBefore(PersonaA.mayCycle.start);
    expect(mayStart[PersonaA.giftId], rs(36000));
    final may = (await closes.latest())!;
    expect(may.cycle, PersonaA.mayCycle);
    expect(
      may.leftover,
      rs(45000),
      reason: 'the released gift money is the May leftover; the purse asks',
    );
    expect(may.isPending, isTrue);
  });

  test('leftover: pending for 2 days, then the default goal gets it', () async {
    await record([
      ledger.salary(PersonaA.dec(5)),
      ledger.spend(rs(48554), on: PersonaA.dec(20)),
    ]);
    final closed = await service.catchUp(PersonaA.jan(5));
    expect(closed.single.leftover, rs(3200));
    expect(closed.single.isPending, isTrue);
    expect(await closes.carriedInto(PersonaA.jan(5)), Money.zero);

    await service.catchUp(PersonaA.jan(6));
    expect(await closes.pending(), hasLength(1), reason: 'grace period');

    await service.catchUp(PersonaA.jan(7));
    expect(await closes.pending(), isEmpty);
    final jan = await goals.balancesBefore(PersonaA.jan(5));
    expect(jan[PersonaA.savingsId], rs(15200), reason: '12,000 + 3,200');
  });

  test('the user can carry the leftover over instead', () async {
    await record([
      ledger.salary(PersonaA.dec(5)),
      ledger.spend(rs(48554), on: PersonaA.dec(20)),
    ]);
    final pending = (await service.catchUp(PersonaA.jan(5))).single;
    await service.decide(
      pending,
      const LeftoverCarryOver(),
      today: PersonaA.jan(5),
    );
    await record([ledger.salary(PersonaA.jan(5))]);
    final budget = const DefaultBudgetEngine().cycleBudget(
      await loadInput(PersonaA.janCycle),
      PersonaA.jan(5),
    );
    expect(budget.carriedOver, rs(3200));
    expect(budget.freePool, rs(54954), reason: '51,754 + 3,200');
  });

  test(
    'phone off at month end: the user is still asked (2 days from close)',
    () async {
      await record([
        ledger.salary(PersonaA.dec(5)),
        ledger.spend(rs(48554), on: PersonaA.dec(20)),
      ]);
      final closed = await service.catchUp(PersonaA.jan(8));
      expect(closed.single.isPending, isTrue);
      expect(closed.single.defaultDecisionDay, PersonaA.jan(10));
      await service.catchUp(PersonaA.jan(9));
      expect(await closes.pending(), hasLength(1));
      await service.catchUp(PersonaA.jan(10));
      expect(await closes.pending(), isEmpty);
    },
  );

  test('an older pending leftover is settled before the next close', () async {
    await record([
      ledger.salary(PersonaA.dec(5)),
      ledger.spend(rs(48554), on: PersonaA.dec(20)),
      ledger.salary(PersonaA.jan(5)),
      ledger.spend(rs(51754), on: PersonaA.jan(20)),
    ]);
    final closed = await service.catchUp(PersonaA.feb(6));
    expect(closed, hasLength(2));
    expect(await closes.pending(), isEmpty, reason: 'Jan leftover is zero');
    final feb = await goals.balancesBefore(PersonaA.feb(5));
    expect(feb[PersonaA.savingsId], rs(27200), reason: '2 × 12,000 + 3,200');
  });

  test('two catch-ups at once close each cycle exactly once', () async {
    await record([ledger.salary(PersonaA.dec(5))]);
    final results = await Future.wait([
      service.catchUp(PersonaA.jan(5)),
      service.catchUp(PersonaA.jan(5)),
    ]);
    expect(results.map((r) => r.length), [1, 0]);
  });

  test('a leftover cannot go to a goal that cannot take it', () async {
    await goals.upsert(PersonaA.nyeTripGoal());
    await record([
      ledger.salary(PersonaA.dec(5)),
      ledger.spend(rs(48554), on: PersonaA.dec(20)),
    ]);
    final pending = (await service.catchUp(PersonaA.jan(5))).single;
    for (final id in [PersonaA.tripId, 'missing']) {
      await expectLater(
        service.decide(pending, LeftoverToGoal(id), today: PersonaA.jan(5)),
        throwsArgumentError,
      );
    }
    expect(await closes.pending(), hasLength(1));
  });

  test('reading balances past an unclosed cycle is refused', () async {
    await record([ledger.salary(PersonaA.dec(5))]);
    await service.catchUp(PersonaA.jan(5));
    expect(await goals.balancesBefore(PersonaA.jan(5)), isNotEmpty);
    await expectLater(goals.balancesBefore(PersonaA.feb(5)), throwsStateError);
  });

  test('a phone off for two cycles closes both, in order', () async {
    await record([
      ledger.salary(PersonaA.dec(5)),
      ledger.spend(rs(51754), on: PersonaA.dec(20)),
      ledger.salary(PersonaA.jan(5)),
      ledger.spend(rs(52754), on: PersonaA.jan(20)),
    ]);
    final closed = await service.catchUp(PersonaA.feb(10));
    expect(closed.map((c) => c.cycle), [PersonaA.decCycle, PersonaA.janCycle]);
    expect(closed.first.outcome!.carriedOver, Money.zero);
    expect(
      closed.last.outcome!.carriedOver,
      rs(-1000),
      reason: 'January overspent by ₹1,000: carried, savings untouched',
    );
    final feb = await goals.balancesBefore(PersonaA.feb(5));
    expect(feb[PersonaA.savingsId], rs(24000));
    expect(await closes.carriedInto(PersonaA.feb(5)), rs(-1000));
    expect(await service.catchUp(PersonaA.feb(11)), isEmpty);
    // B-03: February's truth check starts from the real balances.
    await record([ledger.salary(PersonaA.feb(5))]);
    final febTruth = const DefaultBudgetEngine()
        .cycleBudget(await loadInput(PersonaA.febCycle), PersonaA.feb(5))
        .truthCheck;
    expect(
      febTruth.liquidMoney,
      rs(31000 + 78000 * 3 - 51754 - 52754),
      reason: 'opening 31,000 + three salaries − two months of spending',
    );
  });
}
