import 'package:drift/drift.dart';

import '../../domain/capture/capture_repository.dart';
import '../../domain/capture/fingerprint.dart';
import '../../domain/ledger/ledger.dart';
import '../database/converters.dart';
import '../database/kasho_database.dart';
import '../mappers.dart';

/// Drift implementation of [CaptureRepository] (ADR-0012). Stores hashes,
/// never notification text.
final class DriftCaptureRepository implements CaptureRepository {
  /// Creates the repository on [db].
  DriftCaptureRepository(this._db);

  final KashoDatabase _db;

  static const _instant = UtcMicrosConverter();

  @override
  Future<List<CaptureFingerprint>> since(DateTime since) async {
    final query = _db.select(_db.captureFingerprints)
      ..where((f) => f.postedAtUs.isBiggerOrEqualValue(_instant.toSql(since)))
      ..orderBy([(f) => OrderingTerm.asc(f.postedAtUs)]);
    return [for (final row in await query.get()) _toDomain(row)];
  }

  @override
  Future<Map<String, CaptureFingerprint>> forTransactions(
    Iterable<String> transactionIds,
  ) async {
    final ids = transactionIds.toSet();
    if (ids.isEmpty) return const {};
    final query = _db.select(_db.captureFingerprints)
      ..where((f) => f.transactionId.isIn(ids))
      ..orderBy([(f) => OrderingTerm.asc(f.id)]);
    final first = <String, CaptureFingerprint>{};
    for (final row in await query.get()) {
      first.putIfAbsent(row.transactionId!, () => _toDomain(row));
    }
    return first;
  }

  @override
  Future<void> record(CaptureFingerprint fingerprint) =>
      _db.into(_db.captureFingerprints).insert(_toCompanion(fingerprint));

  @override
  Future<void> saveCaptured({
    required LedgerTransaction primary,
    required CaptureFingerprint fingerprint,
    LedgerTransaction? partner,
  }) => _db.transaction(() async {
    for (final txn in [primary, ?partner]) {
      validateTransaction(txn);
      await _db
          .into(_db.transactions)
          .insertOnConflictUpdate(
            txn.toCompanion().copyWith(
              rawTextHash: Value(fingerprint.textHash),
            ),
          );
    }
    await record(fingerprint);
  });

  @override
  Future<LedgerTransaction?> transactionById(String id) async {
    final row = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> setReviewReason(String transactionId, ReviewReason? reason) =>
      (_db.update(_db.captureFingerprints)
            ..where((f) => f.transactionId.equals(transactionId)))
          .write(CaptureFingerprintsCompanion(reviewReason: Value(reason)));

  @override
  Future<int> pruneBefore(DateTime cutoff) =>
      (_db.delete(_db.captureFingerprints)..where(
            (f) => f.postedAtUs.isSmallerThanValue(_instant.toSql(cutoff)),
          ))
          .go();

  @override
  Future<void> clear() => _db.delete(_db.captureFingerprints).go();

  static CaptureFingerprint _toDomain(CaptureFingerprintRow row) =>
      CaptureFingerprint(
        textHash: row.textHash,
        refHash: row.refHash,
        keyHash: row.keyHash,
        packageName: row.packageName,
        postedAt: row.postedAtUs,
        amount: row.amountPaise,
        direction: row.direction,
        kind: row.kind,
        hint: decodeHint(row.accountHint),
        counterHint: decodeCounterHint(row.accountHint),
        transactionId: row.transactionId,
        reviewReason: row.reviewReason,
      );

  static CaptureFingerprintsCompanion _toCompanion(CaptureFingerprint f) =>
      CaptureFingerprintsCompanion.insert(
        textHash: f.textHash,
        refHash: Value(f.refHash),
        keyHash: Value(f.keyHash),
        packageName: f.packageName,
        postedAtUs: f.postedAt,
        amountPaise: f.amount,
        direction: f.direction,
        kind: f.kind,
        accountHint: encodeHints(f.hint, f.counterHint),
        transactionId: Value(f.transactionId),
        reviewReason: Value(f.reviewReason),
      );
}
