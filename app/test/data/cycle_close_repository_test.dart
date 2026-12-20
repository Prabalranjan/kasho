import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';

import 'support/fixtures.dart';

void main() {
  late KashoDatabase db;
  late DriftCycleCloseRepository closes;

  final dec = Cycle(start: dec5, end: CalendarDate(2027, 1, 4));
  final jan = Cycle(
    start: CalendarDate(2027, 1, 5),
    end: CalendarDate(2027, 2, 4),
  );
  final feb = Cycle(
    start: CalendarDate(2027, 2, 5),
    end: CalendarDate(2027, 3, 4),
  );

  CycleClose close(
    Cycle cycle,
    int leftoverRupees, {
    List<GoalCycleResult>? goals,
  }) => CycleClose(
    cycle: cycle,
    leftover: Money.rupees(leftoverRupees),
    goals: goals ?? const [],
  );

  setUp(() async {
    db = openTestDatabase();
    closes = DriftCycleCloseRepository(db);
    await DriftGoalRepository(db).upsert(savingsGoal());
  });
  tearDown(() => db.close());

  test('empty store has no latest cycle and carries nothing', () async {
    expect(await closes.latest(), isNull);
    expect(await closes.pending(), isEmpty);
    expect(await closes.carriedInto(jan.start), Money.zero);
  });

  test('a positive leftover stays pending until decided', () async {
    final saved = await closes.save(close(dec, 3200), closedOn: jan.start);
    expect(saved.isPending, isTrue);
    expect((await closes.latest())!.cycle, dec);
    expect((await closes.pending()).single.leftover, const Money.rupees(3200));
    expect(
      await closes.carriedInto(jan.start),
      Money.zero,
      reason: 'pending money counts for neither side (ADR-0010 §6)',
    );

    final decided = await closes.decide(
      dec.start,
      const LeftoverOutcome(
        goalId: 'savings',
        toGoal: Money.rupees(2000),
        carriedOver: Money.rupees(1200),
      ),
      decidedOn: CalendarDate(2027, 1, 6),
    );
    expect(decided.isPending, isFalse);
    expect(decided.outcome!.goalId, 'savings');
    expect(decided.outcome!.toGoal, const Money.rupees(2000));
    expect(decided.decidedOn, CalendarDate(2027, 1, 6));
    expect(await closes.pending(), isEmpty);
    expect(await closes.carriedInto(jan.start), const Money.rupees(1200));
  });

  test('a deficit is carried over at once', () async {
    final saved = await closes.save(close(dec, -1246), closedOn: jan.start);
    expect(saved.isPending, isFalse);
    expect(saved.outcome!.carriedOver, const Money.rupees(-1246));
    expect(await closes.pending(), isEmpty);
    expect(await closes.carriedInto(jan.start), const Money.rupees(-1246));
    expect(
      (await closes.latest())!.outcome!.carriedOver,
      const Money.rupees(-1246),
    );
  });

  test('deciding twice, or an unknown cycle, is refused', () async {
    await closes.save(close(dec, 100), closedOn: jan.start);
    const outcome = LeftoverOutcome(
      goalId: null,
      toGoal: Money.zero,
      carriedOver: Money.rupees(100),
    );
    await closes.decide(dec.start, outcome, decidedOn: jan.start);
    await expectLater(
      closes.decide(dec.start, outcome, decidedOn: jan.start),
      throwsStateError,
    );
    await expectLater(
      closes.decide(feb.start, outcome, decidedOn: jan.start),
      throwsStateError,
    );
  });

  test('cycles close in order with no gaps', () async {
    await closes.save(close(dec, 0), closedOn: jan.start);
    await expectLater(
      closes.save(close(dec, 0), closedOn: jan.start),
      throwsStateError,
      reason: 'already closed',
    );
    await expectLater(
      closes.save(close(feb, 0), closedOn: feb.start),
      throwsStateError,
      reason: 'January is missing',
    );
    await closes.save(close(jan, 0), closedOn: feb.start);
    expect((await closes.latest())!.cycle, jan);
  });

  test('goal entries are written with the close, atomically', () async {
    const entry = GoalCycleResult(
      goalId: 'savings',
      savedBefore: Money.zero,
      credited: Money.rupees(15000),
      spent: Money.zero,
      released: Money.zero,
    );
    await closes.save(close(dec, 0, goals: [entry]), closedOn: jan.start);
    expect(await db.select(db.goalCycleEntries).get(), hasLength(1));

    // An entry for an unknown goal violates the foreign key: nothing from
    // that close may remain.
    await expectLater(
      closes.save(
        close(
          jan,
          0,
          goals: [
            const GoalCycleResult(
              goalId: 'missing',
              savedBefore: Money.zero,
              credited: Money.zero,
              spent: Money.zero,
              released: Money.zero,
            ),
          ],
        ),
        closedOn: feb.start,
      ),
      throwsA(anything),
    );
    expect((await closes.latest())!.cycle, dec);
    expect(await db.select(db.goalCycleEntries).get(), hasLength(1));
  });
}
