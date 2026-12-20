import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/cycle_close.dart';
import '../../domain/repositories.dart';
import '../database/kasho_database.dart';

/// Drift implementation of [CycleCloseRepository] (ADR-0010).
final class DriftCycleCloseRepository implements CycleCloseRepository {
  /// Creates the repository on [db].
  DriftCycleCloseRepository(this._db);

  final KashoDatabase _db;

  @override
  Future<ClosedCycle?> latest() async {
    final row =
        await (_db.select(_db.cycleCloses)
              ..orderBy([(c) => OrderingTerm.desc(c.cycleStart)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<ClosedCycle?> forCycle(CalendarDate cycleStart) async {
    final row = await (_db.select(
      _db.cycleCloses,
    )..where((c) => c.cycleStart.equalsValue(cycleStart))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<ClosedCycle> save(
    CycleClose close, {
    required CalendarDate closedOn,
  }) => _db.transaction(() async {
    final previous = await latest();
    final start = close.cycle.start;
    if (previous != null && !previous.cycle.start.isBefore(start)) {
      throw StateError('cycle $start is already closed or out of order');
    }
    if (previous != null && previous.cycle.end.addDays(1) != start) {
      throw StateError(
        'cycle $start does not follow the last closed cycle '
        '${previous.cycle}; close the cycles in between first',
      );
    }
    // ADR-0010 §6: a zero or negative leftover carries over without asking.
    final auto = close.needsDecision
        ? null
        : resolveLeftover(close.leftover, const LeftoverCarryOver());
    await _db
        .into(_db.cycleCloses)
        .insert(
          CycleClosesCompanion.insert(
            cycleStart: start,
            cycleEnd: close.cycle.end,
            closedOn: closedOn,
            leftoverPaise: close.leftover,
            leftoverToGoalPaise: Value(auto?.toGoal),
            carriedOverPaise: Value(auto?.carriedOver),
            decidedOn: Value(auto == null ? null : closedOn),
          ),
        );
    await _db.batch((b) {
      b.insertAll(_db.goalCycleEntries, [
        for (final g in close.goals)
          GoalCycleEntriesCompanion.insert(
            cycleStart: start,
            goalId: g.goalId,
            savedBeforePaise: g.savedBefore,
            creditedPaise: g.credited,
            spentPaise: g.spent,
            releasedPaise: g.released,
          ),
      ]);
    });
    return ClosedCycle(
      cycle: close.cycle,
      closedOn: closedOn,
      leftover: close.leftover,
      outcome: auto,
      decidedOn: auto == null ? null : closedOn,
    );
  });

  @override
  Future<List<ClosedCycle>> pending() async {
    final rows =
        await (_db.select(_db.cycleCloses)
              ..where((c) => c.decidedOn.isNull())
              ..orderBy([(c) => OrderingTerm.asc(c.cycleStart)]))
            .get();
    return [for (final row in rows) _toDomain(row)];
  }

  @override
  Future<ClosedCycle> decide(
    CalendarDate cycleStart,
    LeftoverOutcome outcome, {
    required CalendarDate decidedOn,
  }) => _db.transaction(() async {
    final query = _db.update(_db.cycleCloses)
      ..where(
        (c) => c.cycleStart.equalsValue(cycleStart) & c.decidedOn.isNull(),
      );
    final changed = await query.write(
      CycleClosesCompanion(
        leftoverGoalId: Value(outcome.goalId),
        leftoverToGoalPaise: Value(outcome.toGoal),
        carriedOverPaise: Value(outcome.carriedOver),
        decidedOn: Value(decidedOn),
      ),
    );
    if (changed != 1) {
      throw StateError('cycle $cycleStart is not closed or already decided');
    }
    final row = await (_db.select(
      _db.cycleCloses,
    )..where((c) => c.cycleStart.equalsValue(cycleStart))).getSingle();
    return _toDomain(row);
  });

  @override
  Future<Money> carriedInto(CalendarDate cycleStart) async {
    final row =
        await (_db.select(_db.cycleCloses)
              ..where((c) => c.cycleEnd.equalsValue(cycleStart.addDays(-1))))
            .getSingleOrNull();
    return row?.carriedOverPaise ?? Money.zero;
  }

  static ClosedCycle _toDomain(CycleCloseRow row) {
    final carried = row.carriedOverPaise;
    return ClosedCycle(
      cycle: Cycle(start: row.cycleStart, end: row.cycleEnd),
      closedOn: row.closedOn,
      leftover: row.leftoverPaise,
      outcome: carried == null
          ? null
          : LeftoverOutcome(
              goalId: row.leftoverGoalId,
              toGoal: row.leftoverToGoalPaise ?? Money.zero,
              carriedOver: carried,
            ),
      decidedOn: row.decidedOn,
    );
  }
}
