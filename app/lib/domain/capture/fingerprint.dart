/// What Kasho remembers about each captured notification, without its text
/// (ADR-0012 §3–4): hashes, amount, direction, time and account hint, so a
/// second or third alert for the same payment is recognised.
library;

import '../../core/money.dart';
import '../ledger/ledger.dart';
import 'capture_text.dart';
import 'parsed_transaction.dart';
import 'raw_notification.dart';

/// Why a captured transaction waits in the review list (BLUEPRINT D3). The
/// review screen words its question from this.
enum ReviewReason {
  /// "Is this your salary?" (B-19).
  salaryCandidate,

  /// Paid to someone with the user's own name: "Transfer to my account?".
  ownTransferCandidate,

  /// An auto-debit that matched no bill confidently.
  billUnmatched,

  /// A spend that looks like one of the user's bills.
  billSuggested,

  /// Money in from a person or unknown source: extra money, a repayment of
  /// money lent, or a refund? (REAL sample R6).
  moneyIn,

  /// A card-bill payment or ATM withdrawal whose other account is unknown.
  transferIncomplete,

  /// Kasho could not tell which account this was.
  unknownAccount,

  /// The wording isn't verified yet (synthetic or fallback template).
  unverifiedFormat,

  /// Dated in a cycle that is already closed (B-16): counts only after a
  /// re-close.
  closedCycle,

  /// Same amount, same day and within ±3 h of a spend typed by hand (B-26,
  /// `findSamePayment`): held back, not counted, until the user says
  /// "Same payment" or "Different payment".
  looksLikeTyped,

  /// Paid on the first day before setup finished: setup's balances and
  /// "spent today" already have it (B-26 setup lump). Held back, not
  /// counted, until the user answers.
  beforeSetup,
}

/// One processed notification.
final class CaptureFingerprint {
  /// Creates a fingerprint.
  const CaptureFingerprint({
    required this.textHash,
    required this.packageName,
    required this.postedAt,
    required this.amount,
    required this.direction,
    required this.kind,
    this.refHash,
    this.keyHash,
    this.hint = const AccountHint(),
    this.counterHint = const AccountHint(),
    this.transactionId,
    this.reviewReason,
  });

  /// Builds the fingerprint of [n] parsed as [p] (no transaction yet).
  factory CaptureFingerprint.of(RawNotification n, ParsedTransaction p) =>
      CaptureFingerprint(
        textHash: textHashOf(n),
        refHash: p.reference == null ? null : sha256Hex('ref:${p.reference}'),
        keyHash: n.key == null ? null : sha256Hex('key:${n.key}'),
        packageName: n.packageName,
        postedAt: n.postedAt,
        amount: p.amount,
        direction: p.direction,
        kind: p.kind,
        hint: p.account,
        counterHint: p.counterAccount ?? const AccountHint(),
      );

  /// SHA-256 of the notification's normalised text; also stored on the
  /// transaction as `raw_text_hash` (BLUEPRINT §7.3).
  static String textHashOf(RawNotification n) => sha256Hex(n.normalisedText);

  /// Hash of the normalised text.
  final String textHash;

  /// Hash of the UPI/bank reference number, if the text had one.
  final String? refHash;

  /// Hash of the Android notification key.
  final String? keyHash;

  /// Package that posted it.
  final String packageName;

  /// When it was posted.
  final DateTime postedAt;

  /// Amount read.
  final Money amount;

  /// Direction read.
  final TxnDirection direction;

  /// Kind read.
  final CaptureKind kind;

  /// Account hint read.
  final AccountHint hint;

  /// The other account the text named (the card a bank debit paid), so the
  /// two legs of a card-bill payment are only paired when they agree.
  final AccountHint counterHint;

  /// Transaction it created or was merged into; null if none.
  final String? transactionId;

  /// Why that transaction is in review, if it is.
  final ReviewReason? reviewReason;

  /// A copy pointing at [transactionId] with [reviewReason].
  CaptureFingerprint linkedTo(String? transactionId, ReviewReason? reason) =>
      CaptureFingerprint(
        textHash: textHash,
        refHash: refHash,
        keyHash: keyHash,
        packageName: packageName,
        postedAt: postedAt,
        amount: amount,
        direction: direction,
        kind: kind,
        hint: hint,
        counterHint: counterHint,
        transactionId: transactionId,
        reviewReason: reason,
      );
}

/// Storage form of an [AccountHint]: `institution|card|digits`, empty parts
/// for unknowns. Round-trips through [decodeHint].
String encodeHint(AccountHint h) =>
    '${h.institution?.name ?? ''}|${h.isCard ? 'card' : ''}|${h.last4 ?? ''}';

/// Storage form of a fingerprint's hint and counter hint in one column:
/// `encodeHint(hint)`, then `;encodeHint(counter)` when the counter hint is
/// known. Rows written before the counter hint existed have no `;`.
String encodeHints(AccountHint hint, AccountHint counter) => counter.isEmpty
    ? encodeHint(hint)
    : '${encodeHint(hint)};${encodeHint(counter)}';

/// The counter hint stored by [encodeHints]; empty when there is none.
AccountHint decodeCounterHint(String? s) {
  final parts = (s ?? '').split(';');
  return parts.length == 2 ? decodeHint(parts[1]) : const AccountHint();
}

/// Reverses [encodeHint] (the first hint of [encodeHints]); unreadable
/// input gives an empty hint.
AccountHint decodeHint(String? s) {
  final parts = (s ?? '').split(';').first.split('|');
  if (parts.length != 3) return const AccountHint();
  Institution? institution;
  for (final i in Institution.values) {
    if (i.name == parts[0]) institution = i;
  }
  return AccountHint(
    institution: institution,
    isCard: parts[1] == 'card',
    last4: parts[2].isEmpty ? null : parts[2],
  );
}
