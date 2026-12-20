/// One payment, one transaction (BLUEPRINT §7.4 "dedup (UPI ref no.; else
/// amount + ±3 min window + account)", ADR-0012 §4).
///
/// A single UPI payment can raise two or three notifications: the UPI app,
/// the bank SMS (shown by the messaging app, sometimes by two messaging
/// apps) and the bank app. The first one creates the transaction; the others
/// are recognised here and only enrich it.
library;

import '../ledger/ledger.dart';
import 'capture_packages.dart';
import 'fingerprint.dart';
import 'parsed_transaction.dart';

/// Why a fingerprint matched.
enum DuplicateRule {
  /// Same normalised text within the window: the same alert shown twice
  /// (two SMS apps, a re-delivered queue item, an updated notification).
  sameText,

  /// Same reference number and direction.
  sameReference,

  /// Same amount and direction within the window on a compatible account,
  /// from a different source.
  amountAndTime,

  /// Both sides of one credit-card bill payment (the bank's debit and the
  /// card's "payment received"), up to a day apart.
  cardBillPair,
}

/// A match against an earlier notification.
final class DuplicateMatch {
  /// Creates a match.
  const DuplicateMatch(this.earlier, this.rule);

  /// The fingerprint already stored.
  final CaptureFingerprint earlier;

  /// Rule that matched.
  final DuplicateRule rule;
}

/// Finds the earlier notification a new one duplicates (pure; the caller
/// supplies recent fingerprints).
final class Deduplicator {
  /// Creates the deduplicator.
  const Deduplicator({
    this.window = const Duration(minutes: 3),
    this.cardBillWindow = const Duration(hours: 24),
    this.referenceWindow = const Duration(days: 3),
  });

  /// Window for text and amount matches (BLUEPRINT §7.4: ±3 min).
  final Duration window;

  /// Window for the two sides of a card-bill payment, which banks post
  /// hours apart.
  final Duration cardBillWindow;

  /// How far apart two alerts with the same reference may be.
  final Duration referenceWindow;

  /// How far back the caller must load fingerprints.
  Duration get lookBack => referenceWindow;

  /// The earlier fingerprint [candidate] duplicates, or null if it is new.
  /// Rules are tried strongest first, and within a rule the nearest in time
  /// wins.
  DuplicateMatch? find(
    CaptureFingerprint candidate,
    Iterable<CaptureFingerprint> recent,
  ) {
    DuplicateMatch? best(
      DuplicateRule rule,
      bool Function(CaptureFingerprint) test,
    ) {
      CaptureFingerprint? found;
      Duration? gap;
      for (final f in recent) {
        if (!test(f)) continue;
        final d = _gap(f, candidate);
        if (gap == null || d < gap) {
          found = f;
          gap = d;
        }
      }
      return found == null ? null : DuplicateMatch(found, rule);
    }

    return best(
          DuplicateRule.sameText,
          (f) =>
              f.textHash == candidate.textHash && _gap(f, candidate) <= window,
        ) ??
        best(
          DuplicateRule.sameReference,
          (f) =>
              candidate.refHash != null &&
              f.refHash == candidate.refHash &&
              f.direction == candidate.direction &&
              _gap(f, candidate) <= referenceWindow,
        ) ??
        best(
          DuplicateRule.cardBillPair,
          (f) => _cardBillPair(f, candidate) && !_paired(f, recent),
        ) ??
        best(DuplicateRule.amountAndTime, (f) => _amountAndTime(f, candidate));
  }

  /// The bank's debit and the card's credit of one bill payment: opposite
  /// directions, same amount, references that don't conflict, and the card
  /// the debit names (if it names one) agrees with the card that was paid.
  /// Two payments of the same amount to two cards stay two.
  bool _cardBillPair(CaptureFingerprint a, CaptureFingerprint b) {
    if (a.kind != CaptureKind.cardBillPayment ||
        b.kind != CaptureKind.cardBillPayment) {
      return false;
    }
    if (a.amount != b.amount || a.direction == b.direction) return false;
    if (_gap(a, b) > cardBillWindow) return false;
    if (a.refHash != null && b.refHash != null && a.refHash != b.refHash) {
      return false;
    }
    final debit = a.direction == TxnDirection.debit ? a : b;
    final credit = identical(debit, a) ? b : a;
    return debit.counterHint.isCompatibleWith(credit.hint);
  }

  /// True if [f]'s transaction already has both legs of a card-bill
  /// payment, so a third alert can't pair with it.
  static bool _paired(
    CaptureFingerprint f,
    Iterable<CaptureFingerprint> recent,
  ) {
    final id = f.transactionId;
    if (id == null) return false;
    final directions = {
      for (final r in recent)
        if (r.transactionId == id && r.kind == CaptureKind.cardBillPayment)
          r.direction,
    };
    return directions.length > 1;
  }

  bool _amountAndTime(CaptureFingerprint a, CaptureFingerprint b) {
    if (a.amount != b.amount || a.direction != b.direction) return false;
    if (_gap(a, b) > window) return false;
    // Two different references are two different payments.
    if (a.refHash != null && b.refHash != null && a.refHash != b.refHash) {
      return false;
    }
    // Two distinct notifications from one app are two payments (two ₹20
    // teas), unless the app updated the same notification in place. SMS
    // apps show a whole conversation under one key, so two SMS are always
    // two messages (a re-shown SMS has the same text: rule 1).
    if (a.packageName == b.packageName &&
        (CapturePackages.isSms(a.packageName) ||
            a.keyHash == null ||
            a.keyHash != b.keyHash)) {
      return false;
    }
    return a.hint.isCompatibleWith(b.hint);
  }

  static Duration _gap(CaptureFingerprint a, CaptureFingerprint b) =>
      a.postedAt.difference(b.postedAt).abs();
}
