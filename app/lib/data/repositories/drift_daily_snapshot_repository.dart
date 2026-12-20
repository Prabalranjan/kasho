import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/repositories.dart';
import '../database/kasho_database.dart';

/// Drift implementation of [DailySnapshotRepository] (ADR-0005).
final class DriftDailySnapshotRepository implements DailySnapshotRepository {
  /// Creates the repository on [db].
  DriftDailySnapshotRepository(this._db);

  final KashoDatabase _db;

  @override
  Future<Money?> allowanceFor(CalendarDate day) async {
    final row = await (_db.select(
      _db.dailySnapshots,
    )..where((s) => s.date.equalsValue(day))).getSingleOrNull();
    return row?.allowancePaise;
  }

  /// Persists [allowance] for [day] unless a value already exists.
  ///
  /// Uses `INSERT OR IGNORE` on the date primary key, so the check and the
  /// write are one atomic statement: the start-of-day allowance can never be
  /// overwritten, even by two concurrent callers (ADR-0005).
  @override
  Future<void> saveIfAbsent(CalendarDate day, Money allowance) => _db
      .into(_db.dailySnapshots)
      .insert(
        DailySnapshotsCompanion.insert(date: day, allowancePaise: allowance),
        mode: InsertMode.insertOrIgnore,
      );

  /// One `INSERT OR REPLACE` on the date key (ADR-0005 amendment).
  @override
  Future<void> replace(CalendarDate day, Money allowance) => _db
      .into(_db.dailySnapshots)
      .insert(
        DailySnapshotsCompanion.insert(date: day, allowancePaise: allowance),
        mode: InsertMode.insertOrReplace,
      );

  @override
  Future<void> forget(CalendarDate day) => (_db.delete(
    _db.dailySnapshots,
  )..where((s) => s.date.equalsValue(day))).go();
}
