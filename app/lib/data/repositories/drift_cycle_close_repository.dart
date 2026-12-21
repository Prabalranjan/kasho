import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/cycle_close.dart';
import '../../domain/repositories.dart';
import '../database/converters.dart';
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
    LeftoverOutcome? outcome,
    CalendarDate? decidedOn,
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
    // A re-close stores the replayed decision as is (ADR-0016 §4).
    final auto =
        outcome ??
        (close.needsDecision
            ? null
            : resolveLeftover(close.leftover, const LeftoverCarryOver()));
    final decided = auto == null ? null : (decidedOn ?? closedOn);
    await _db
        .into(_db.cycleCloses)
        .insert(
          CycleClosesCompanion.insert(
            cycleStart: start,
            cycleEnd: close.cycle.end,
            closedOn: closedOn,
            leftoverPaise: close.leftover,
            leftoverGoalId: Value(auto?.goalId),
            leftoverToGoalPaise: Value(auto?.toGoal),
            carriedOverPaise: Value(auto?.carriedOver),
            decidedOn: Value(decided),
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
      decidedOn: decided,
    );
  });

  @override
  Future<CalendarDate?> staleFrom() async {
    final value = await _setting(staleFromKey);
    return value == null ? null : parseIsoCalendarDate(value);
  }

  @override
  Future<List<ClosedCycle>> reopenFrom(CalendarDate cycleStart) =>
      _db.transaction(() async {
        final rows =
            await (_db.select(_db.cycleCloses)
                  ..where(
                    (c) => c.cycleStart.isBiggerOrEqualValue(
                      cycleStart.toString(),
                    ),
                  )
                  ..orderBy([(c) => OrderingTerm.asc(c.cycleStart)]))
                .get();
        final removed = [for (final row in rows) _toDomain(row)];
        final starts = [for (final row in rows) row.cycleStart.toString()];
        await (_db.delete(
          _db.goalCycleEntries,
        )..where((g) => g.cycleStart.isIn(starts))).go();
        await (_db.delete(
          _db.cycleCloses,
        )..where((c) => c.cycleStart.isIn(starts))).go();
        await (_db.delete(
          _db.settings,
        )..where((s) => s.key.equals(staleFromKey))).go();
        // Keep the first "before" of each cycle until the purse has said so.
        final kept = {
          for (final c in await _reopened()) c.cycle.start.toString(): c,
        };
        for (final c in removed) {
          kept.putIfAbsent(c.cycle.start.toString(), () => c);
        }
        await _write(
          reopenedKey,
          jsonEncode([for (final c in kept.values) _toJson(c)]),
        );
        return removed;
      });

  @override
  Future<List<ClosedCycle>> takeReopened() => _db.transaction(() async {
    final result = await _reopened();
    await (_db.delete(
      _db.settings,
    )..where((s) => s.key.equals(reopenedKey))).go();
    return result..sort((a, b) => a.cycle.start.compareTo(b.cycle.start));
  });

  /// Setting holding [staleFrom] (written by the transaction repository).
  static const staleFromKey = 'close.stale_from';

  /// Setting holding the closes [reopenFrom] removed, for [takeReopened].
  static const reopenedKey = 'close.reopened';

  Future<String?> _setting(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Future<List<ClosedCycle>> _reopened() async {
    final value = await _setting(reopenedKey);
    if (value == null) return [];
    return [
      for (final e in jsonDecode(value) as List<Object?>)
        _fromJson(e! as Map<String, Object?>),
    ];
  }

  static Map<String, Object?> _toJson(ClosedCycle c) => {
    'start': c.cycle.start.toString(),
    'end': c.cycle.end.toString(),
    'closedOn': c.closedOn.toString(),
    'leftover': c.leftover.paise,
    'goalId': c.outcome?.goalId,
    'toGoal': c.outcome?.toGoal.paise,
    'carried': c.outcome?.carriedOver.paise,
    'decidedOn': c.decidedOn?.toString(),
  };

  static ClosedCycle _fromJson(Map<String, Object?> j) {
    final carried = j['carried'] as int?;
    final decided = j['decidedOn'] as String?;
    return ClosedCycle(
      cycle: Cycle(
        start: parseIsoCalendarDate(j['start']! as String),
        end: parseIsoCalendarDate(j['end']! as String),
      ),
      closedOn: parseIsoCalendarDate(j['closedOn']! as String),
      leftover: Money.paise(j['leftover']! as int),
      outcome: carried == null
          ? null
          : LeftoverOutcome(
              goalId: j['goalId'] as String?,
              toGoal: Money.paise(j['toGoal'] as int? ?? 0),
              carriedOver: Money.paise(carried),
            ),
      decidedOn: decided == null ? null : parseIsoCalendarDate(decided),
    );
  }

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
