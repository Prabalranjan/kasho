/// The Kasho Drift database (ADR-0003).
///
/// Open it with `openKashoDatabase` (encrypted, on device) or pass any
/// [QueryExecutor] (e.g. `NativeDatabase.memory()` in tests).
library;

import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/capture/fingerprint.dart';
import '../../domain/capture/parsed_transaction.dart';
import '../../domain/goals/goal.dart';
import '../../domain/ledger/ledger.dart';
import 'converters.dart';
import 'tables.dart';

part 'kasho_database.g.dart';

/// Thrown when the on-disk schema cannot be migrated to [KashoDatabase.latestSchemaVersion].
final class UnsupportedSchemaVersion implements Exception {
  /// Creates the error.
  const UnsupportedSchemaVersion(this.from, this.to);

  /// Version found on disk.
  final int from;

  /// Version the app expects.
  final int to;

  @override
  String toString() => 'UnsupportedSchemaVersion(from: $from, to: $to)';
}

/// Local, encrypted store for everything Kasho knows (BLUEPRINT §7.3).
@DriftDatabase(
  tables: [
    Accounts,
    Transactions,
    FixedCosts,
    Goals,
    DailySnapshots,
    Settings,
    Categories,
    MerchantRules,
    CycleCloses,
    GoalCycleEntries,
    CaptureFingerprints,
  ],
)
class KashoDatabase extends _$KashoDatabase {
  /// Creates the database on top of [executor].
  KashoDatabase(super.executor);

  /// Current schema version. Bump it together with a new step in
  /// [_upgradeFrom] and a schema dump under `test/data/drift_schemas/`.
  static const int latestSchemaVersion = 4;

  @override
  int get schemaVersion => latestSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from > to) throw UnsupportedSchemaVersion(from, to);
      // Apply one step at a time so a user who skipped app versions still
      // walks through every intermediate schema (ADR-0003 follow-up).
      for (var version = from; version < to; version++) {
        await _upgradeFrom(m, version);
      }
    },
    beforeOpen: (details) async {
      // SQLite leaves foreign keys off by default; the ledger relies on them.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Migrates the schema from [version] to `version + 1`.
  ///
  /// One `case` per version.
  Future<void> _upgradeFrom(Migrator m, int version) async {
    switch (version) {
      case 1:
        // v2: cycle close and goal carry-over (ADR-0010).
        await m.createTable(cycleCloses);
        await m.createTable(goalCycleEntries);
      case 2:
        // v3: the day a fixed cost starts to apply (B-18).
        await m.addColumn(fixedCosts, fixedCosts.activeFrom);
        // Bills that existed before v3 were entered at setup: they start on
        // the tracking start, so a bill already due before setup isn't
        // reserved again in the first cycle.
        await customStatement(
          'UPDATE fixed_costs SET active_from = '
          "(SELECT value FROM settings WHERE key = 'tracking_start') "
          'WHERE active_from IS NULL',
        );
      case 3:
        // v4: captured-notification fingerprints for dedup (ADR-0012).
        await m.createTable(captureFingerprints);
      default:
        throw UnsupportedSchemaVersion(version, version + 1);
    }
  }
}
