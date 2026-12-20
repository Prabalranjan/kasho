import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'support/fixtures.dart';

void main() {
  late KashoDatabase db;
  late DriftGoalRepository goals;
  late DriftTransactionRepository txns;

  final jan5 = CalendarDate(2027, 1, 5);
  final gift = Goal(
    id: 'gift',
    name: 'Gift',
    kind: GoalKind.byDate,
    priority: 3,
    createdOn: jan5,
    targetMin: const Money.rupees(40000),
    targetMax: const Money.rupees(50000),
    deadline: CalendarDate(2027, 5, 20),
    isSurprise: true,
  );

  setUp(() async {
    db = openTestDatabase();
    goals = DriftGoalRepository(db);
    txns = DriftTransactionRepository(db);
    await DriftAccountRepository(db).upsert(hdfc());
    await DriftAccountRepository(db).upsert(hdfc(id: 'tmb'));
    for (final g in [gift, tripGoal(), savingsGoal()]) {
      await goals.upsert(g);
    }
  });
  tearDown(() => db.close());

  test('all() is in planner order: priority, createdOn, id', () async {
    await goals.upsert(
      Goal(
        id: 'a-tie',
        name: 'Tie',
        kind: GoalKind.open,
        priority: 2,
        createdOn: CalendarDate(2026, 12, 14),
      ),
    );
    await goals.upsert(
      Goal(
        id: 'z-older',
        name: 'Older',
        kind: GoalKind.open,
        priority: 2,
        createdOn: dec5,
      ),
    );
    expect((await goals.all()).map((g) => g.id), [
      'savings',
      'z-older',
      'a-tie',
      'trip',
      'gift',
    ]);
  });

  test('watchAll emits after upsert', () async {
    final expectation = expectLater(
      goals.watchAll().map((l) => l.length),
      emitsInOrder([3, 4]),
    );
    await pumpEventQueue();
    await goals.upsert(
      Goal(
        id: 'new',
        name: 'New',
        kind: GoalKind.open,
        priority: 9,
        createdOn: dec5,
      ),
    );
    await expectation;
  });

  test('transactions enforce the goal foreign key', () async {
    await expectLater(
      txns.upsert(goalTxn('x', 'missing', TxnType.goalSaving, dec5, 1)),
      throwsA(isA<SqliteException>()),
    );
  });

  group('balancesBefore (ADR-0010: from closed-cycle summaries)', () {
    late DriftCycleCloseRepository closes;
    final decCycle = Cycle(start: dec5, end: CalendarDate(2027, 1, 4));
    final janCycle = Cycle(start: jan5, end: CalendarDate(2027, 2, 4));

    GoalCycleResult entry(
      String goalId, {
      int before = 0,
      int credited = 0,
      int spent = 0,
      int released = 0,
    }) => GoalCycleResult(
      goalId: goalId,
      savedBefore: Money.rupees(before),
      credited: Money.rupees(credited),
      spent: Money.rupees(spent),
      released: Money.rupees(released),
    );

    setUp(() => closes = DriftCycleCloseRepository(db));

    test('every goal has an entry, zero without history', () async {
      expect(await goals.balancesBefore(jan5), {
        'savings': Money.zero,
        'trip': Money.zero,
        'gift': Money.zero,
      });
    });

    test('credited − spent − released, from cycles before the start', () async {
      await closes.save(
        CycleClose(
          cycle: decCycle,
          leftover: const Money.rupees(-500),
          goals: [
            entry('savings', credited: 15000),
            // A-18: ₹14,000 reserved, ₹11,500 spent, ₹2,500 released.
            entry('trip', credited: 16000, spent: 13500, released: 2500),
          ],
        ),
        closedOn: jan5,
      );
      final balances = await goals.balancesBefore(jan5);
      expect(balances['savings'], const Money.rupees(15000));
      expect(balances['trip'], Money.zero);
      expect(balances['gift'], Money.zero);
      expect(
        (await goals.balancesBefore(dec5)).values,
        everyElement(Money.zero),
        reason: 'a cycle never counts toward its own start',
      );
    });

    test(
      'adds up across cycles (B-01) and includes leftover to a goal',
      () async {
        await closes.save(
          CycleClose(
            cycle: decCycle,
            leftover: const Money.rupees(3200),
            goals: [entry('savings', credited: 15000)],
          ),
          closedOn: jan5,
        );
        await closes.decide(
          dec5,
          const LeftoverOutcome(
            goalId: 'gift',
            toGoal: Money.rupees(3200),
            carriedOver: Money.zero,
          ),
          decidedOn: CalendarDate(2027, 1, 6),
        );
        await closes.save(
          CycleClose(
            cycle: janCycle,
            leftover: Money.zero,
            goals: [
              entry('savings', before: 15000, credited: 15000),
              entry('gift', before: 3200, credited: 9200),
            ],
          ),
          closedOn: CalendarDate(2027, 2, 5),
        );
        final feb = await goals.balancesBefore(CalendarDate(2027, 2, 5));
        expect(feb['savings'], const Money.rupees(30000));
        expect(feb['gift'], const Money.rupees(12400));
      },
    );

    test('ledger goal transactions no longer count on their own', () async {
      // Real deposits are folded into a cycle's credited amount at close
      // (ADR-0010 §4); counting them again here would double them.
      await txns.upsert(
        goalTxn('s1', 'savings', TxnType.goalSaving, dec5, 5000),
      );
      await txns.upsert(
        goalTxn('s2', 'trip', TxnType.goalSpending, dec5, 1000),
      );
      expect(
        (await goals.balancesBefore(jan5)).values,
        everyElement(Money.zero),
      );
    });

    test('keeps paise exact', () async {
      await closes.save(
        CycleClose(
          cycle: decCycle,
          leftover: Money.zero,
          goals: [
            const GoalCycleResult(
              goalId: 'gift',
              savedBefore: Money.zero,
              credited: Money.paise(1),
              spent: Money.zero,
              released: Money.zero,
            ),
          ],
        ),
        closedOn: jan5,
      );
      expect((await goals.balancesBefore(jan5))['gift'], const Money.paise(1));
    });
  });
}
