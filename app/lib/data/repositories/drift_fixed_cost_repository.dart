import 'package:drift/drift.dart';

import '../../domain/budget/cycle.dart';
import '../../domain/repositories.dart';
import '../database/kasho_database.dart';
import '../mappers.dart';

/// Drift implementation of [FixedCostRepository].
final class DriftFixedCostRepository implements FixedCostRepository {
  /// Creates the repository on [db].
  DriftFixedCostRepository(this._db);

  final KashoDatabase _db;

  /// Active fixed costs, ordered by due day then id.
  @override
  Future<List<FixedCost>> active() async {
    final query = _db.select(_db.fixedCosts)
      ..where((c) => c.isActive.equals(true))
      ..orderBy([
        (c) => OrderingTerm.asc(c.dueDayOfMonth),
        (c) => OrderingTerm.asc(c.id),
      ]);
    return [for (final row in await query.get()) row.toDomain()];
  }

  /// Inserts [cost] or updates the existing row with the same id.
  ///
  /// Throws [ArgumentError] unless `0 <= minAmount <= maxAmount` (contract
  /// invariant in `cycle.dart`) and the due day is 1..31.
  @override
  Future<void> upsert(FixedCost cost) {
    validateFixedCost(cost);
    return _db.into(_db.fixedCosts).insertOnConflictUpdate(cost.toCompanion());
  }
}
