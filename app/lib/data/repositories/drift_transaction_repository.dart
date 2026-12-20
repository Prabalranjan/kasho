import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/repositories.dart';
import '../database/converters.dart';
import '../database/kasho_database.dart';
import '../mappers.dart';

/// Drift implementation of [TransactionRepository].
///
/// Results are ordered by budget date, then timestamp, then id, so callers
/// get a stable order.
final class DriftTransactionRepository implements TransactionRepository {
  /// Creates the repository on [db].
  DriftTransactionRepository(this._db);

  final KashoDatabase _db;

  static const _dates = CalendarDateConverter();

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _between(
    CalendarDate start,
    CalendarDate end,
  ) => _db.select(_db.transactions)
    // ISO `YYYY-MM-DD` text sorts chronologically, so the range can be
    // compared on the raw column (and uses no Dart-side filtering).
    ..where(
      (t) => t.date.isBetweenValues(_dates.toSql(start), _dates.toSql(end)),
    )
    ..orderBy(_order);

  static final _order = <OrderClauseGenerator<$TransactionsTable>>[
    (t) => OrderingTerm.asc(t.date),
    (t) => OrderingTerm.asc(t.timestampUs),
    (t) => OrderingTerm.asc(t.id),
  ];

  @override
  Future<List<LedgerTransaction>> between(
    CalendarDate start,
    CalendarDate end,
  ) async => _toDomain(await _between(start, end).get());

  @override
  Stream<List<LedgerTransaction>> watchBetween(
    CalendarDate start,
    CalendarDate end,
  ) => _between(start, end).watch().map(_toDomain);

  @override
  Future<List<LedgerTransaction>> salaries() async {
    final query = _db.select(_db.transactions)
      ..where((t) => t.type.equalsValue(TxnType.salary))
      ..orderBy(_order);
    return _toDomain(await query.get());
  }

  @override
  Future<List<LedgerTransaction>> needingReview() async {
    final query = _db.select(_db.transactions)
      ..where((t) => t.status.equalsValue(TxnStatus.needsReview))
      ..orderBy(_order);
    return _toDomain(await query.get());
  }

  /// Inserts [txn] or updates the existing row with the same id.
  ///
  /// Throws [ArgumentError] if `amount <= 0` (contract invariant in
  /// `ledger.dart`). The referenced account (and goal / fixed cost, when
  /// set) must already exist: foreign keys are enforced.
  @override
  Future<void> upsert(LedgerTransaction txn) {
    validateTransaction(txn);
    return _db.into(_db.transactions).insertOnConflictUpdate(txn.toCompanion());
  }

  /// Inserts both legs of a transfer in one database transaction
  /// (ADR-0006: transfers are recorded as linked pairs).
  ///
  /// Throws [ArgumentError] unless the legs have different ids, each leg's
  /// `transferPairId` names the other, and the directions are opposite
  /// (money leaves one account and enters the other). Nothing is written
  /// when validation or either insert fails.
  @override
  Future<void> upsertTransferPair(LedgerTransaction a, LedgerTransaction b) {
    validateTransaction(a);
    validateTransaction(b);
    if (a.id == b.id) {
      throw ArgumentError('Transfer legs must have different ids');
    }
    if (a.transferPairId != b.id || b.transferPairId != a.id) {
      throw ArgumentError('Transfer legs must reference each other');
    }
    if (a.direction == b.direction) {
      throw ArgumentError('Transfer legs must have opposite directions');
    }
    return _db.transaction(() async {
      final table = _db.into(_db.transactions);
      await table.insertOnConflictUpdate(a.toCompanion());
      await table.insertOnConflictUpdate(b.toCompanion());
    });
  }

  /// Deletes the transaction with [id]; a no-op if it does not exist.
  ///
  /// If the row is one leg of a transfer, the other leg is deleted in the
  /// same database transaction, so a half-transfer (which would look like a
  /// spend or income to the engine) can never remain.
  @override
  Future<void> delete(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final ids = [id, ?row.transferPairId];
    await (_db.delete(_db.transactions)..where((t) => t.id.isIn(ids))).go();
  });

  static List<LedgerTransaction> _toDomain(List<TransactionRow> rows) => [
    for (final row in rows) row.toDomain(),
  ];
}
