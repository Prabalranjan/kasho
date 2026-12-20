/// Persistence for captured-notification fingerprints (ADR-0012 §3–4).
///
/// Implemented by `lib/data/repositories/drift_capture_repository.dart`.
/// Stores hashes, amounts, times and account hints; never notification
/// text.
library;

import '../ledger/ledger.dart';
import 'fingerprint.dart';

/// Fingerprints and the captured transactions they point at.
abstract interface class CaptureRepository {
  /// Fingerprints posted at or after [since], oldest first.
  Future<List<CaptureFingerprint>> since(DateTime since);

  /// The first fingerprint per transaction id in [transactionIds]: the
  /// alert that created the transaction. The review list reads its reason
  /// and account hint from it; a later alert merged in may describe another
  /// account (the other leg of a card-bill payment), so it is never the
  /// one learned from.
  Future<Map<String, CaptureFingerprint>> forTransactions(
    Iterable<String> transactionIds,
  );

  /// Stores [fingerprint] alone (a duplicate merged into an earlier
  /// transaction, or a notification that produced nothing).
  Future<void> record(CaptureFingerprint fingerprint);

  /// Saves [primary] (and [partner], the other leg of a transfer) with
  /// `raw_text_hash` = [fingerprint]'s text hash, and the fingerprint, in
  /// one database transaction.
  Future<void> saveCaptured({
    required LedgerTransaction primary,
    required CaptureFingerprint fingerprint,
    LedgerTransaction? partner,
  });

  /// The transaction with [id], if any.
  Future<LedgerTransaction?> transactionById(String id);

  /// Sets the review reason on every fingerprint of [transactionId] (null
  /// once the user has reviewed it).
  Future<void> setReviewReason(String transactionId, ReviewReason? reason);

  /// Deletes fingerprints posted before [cutoff]; returns how many.
  Future<int> pruneBefore(DateTime cutoff);

  /// Deletes every fingerprint ("erase all data").
  Future<void> clear();
}
