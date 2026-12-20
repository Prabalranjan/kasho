import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/goals/goal.dart';
import '../../domain/repositories.dart';
import '../database/converters.dart';
import '../database/kasho_database.dart';
import '../mappers.dart';

/// Drift implementation of [GoalRepository].
final class DriftGoalRepository implements GoalRepository {
  /// Creates the repository on [db].
  DriftGoalRepository(this._db);

  final KashoDatabase _db;

  static const _dates = CalendarDateConverter();

  SimpleSelectStatement<$GoalsTable, GoalRow> _query() =>
      _db.select(_db.goals)..orderBy([
        (g) => OrderingTerm.asc(g.priority),
        (g) => OrderingTerm.asc(g.createdOn),
        (g) => OrderingTerm.asc(g.id),
      ]);

  /// All goals in planner order: priority, then creation date, then id
  /// (the tie-break rule in `GoalPlanner`).
  @override
  Future<List<Goal>> all() async => [
    for (final row in await _query().get()) row.toDomain(),
  ];

  @override
  Stream<List<Goal>> watchAll() =>
      _query().watch().map((rows) => [for (final row in rows) row.toDomain()]);

  @override
  Future<void> upsert(Goal goal) =>
      _db.into(_db.goals).insertOnConflictUpdate(goal.toCompanion());

  /// Balance per goal id carried into the cycle starting [cycleStart].
  ///
  /// Read from the closed-cycle summaries of cycles that started before
  /// [cycleStart] (ADR-0010 §2), not from the ledger: virtual reserves are
  /// never ledger transactions, and real deposits are already folded into
  /// each cycle's `credited` amount (§4).
  /// Balance = Σ (credited − spent − released) + leftover sent to the goal.
  ///
  /// Every stored goal has an entry (zero when it has no history), so the
  /// planner can read `savedSoFar[goal.id]` without null checks.
  ///
  /// Throws [StateError] if the cycle before [cycleStart] has not been closed
  /// while an earlier one has (a gap): call `CycleCloseService.catchUp`
  /// before loading engine input. With no closes at all, every balance is
  /// zero (first cycle).
  @override
  Future<Map<String, Money>> balancesBefore(CalendarDate cycleStart) async {
    final balances = <String, Money>{
      for (final id in await (_db.selectOnly(
        _db.goals,
      )..addColumns([_db.goals.id])).map((r) => r.read(_db.goals.id)!).get())
        id: Money.zero,
    };
    // ADR-0010 §2: balances are only complete when every earlier cycle is
    // closed. Reading past a gap would silently drop a cycle's savings.
    final last =
        await (_db.select(_db.cycleCloses)
              ..orderBy([(c) => OrderingTerm.desc(c.cycleStart)])
              ..limit(1))
            .getSingleOrNull();
    if (last != null && last.cycleEnd.addDays(1).isBefore(cycleStart)) {
      throw StateError(
        'cycles after ${last.cycleEnd} are not closed yet; '
        'run CycleCloseService.catchUp first',
      );
    }
    void add(String goalId, Money delta) =>
        balances[goalId] = (balances[goalId] ?? Money.zero) + delta;

    final before = _dates.toSql(cycleStart);
    final entries = await (_db.select(
      _db.goalCycleEntries,
    )..where((e) => e.cycleStart.isSmallerThanValue(before))).get();
    for (final e in entries) {
      add(e.goalId, e.creditedPaise - e.spentPaise - e.releasedPaise);
    }

    final leftovers =
        await (_db.select(_db.cycleCloses)..where(
              (c) =>
                  c.cycleStart.isSmallerThanValue(before) &
                  c.leftoverGoalId.isNotNull(),
            ))
            .get();
    for (final c in leftovers) {
      add(c.leftoverGoalId!, c.leftoverToGoalPaise ?? Money.zero);
    }
    return balances;
  }
}
