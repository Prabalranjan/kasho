/// Automatic tracking from notifications, end to end (BLUEPRINT §7.4,
/// ADR-0012): drain the encrypted queue, parse, dedup against what was
/// captured before, map hints to accounts, save, and tell home to refresh.
///
/// Raw notification text exists only in memory inside [CaptureService.run];
/// it is never written to the database and never logged (ADR-0012 §3).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/capture/account_resolver.dart';
import '../../domain/capture/alert_anonymiser.dart';
import '../../domain/capture/capture_mapper.dart';
import '../../domain/capture/capture_repository.dart';
import '../../domain/capture/capture_shape.dart';
import '../../domain/capture/capture_text.dart';
import '../../domain/capture/deduplicator.dart';
import '../../domain/capture/fingerprint.dart';
import '../../domain/capture/notification_parser.dart';
import '../../domain/capture/parsed_transaction.dart';
import '../../domain/capture/raw_notification.dart';
import '../../domain/capture/seen_alert.dart';
import '../../domain/capture/typed_match.dart';
import '../../domain/capture/unread_alert.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/repositories.dart';
import '../../platform/notification_bridge.dart';
import '../kasho_settings.dart';
import 'capture_settings.dart';
import 'ledger_copy.dart';
import 'seen_log.dart';

/// Counts from one run (no financial data, safe to log).
/// Refresh ran while Android had the notification listener unbound; a
/// rebind was requested, so trying again in a moment usually works.
final class ListenerNotConnected implements Exception {
  /// Creates the error.
  const ListenerNotConnected();
}

final class CaptureRunResult {
  /// Creates a result.
  const CaptureRunResult({
    this.saved = 0,
    this.merged = 0,
    this.ignored = 0,
    this.notices = 0,
    this.unrecognised = 0,
    this.skipped = 0,
    this.unread = 0,
    this.savedTransactions = const [],
  });

  /// New transactions saved (confirmed or in review).
  final int saved;

  /// The transactions saved in this run, oldest first: spend alerts look
  /// at them (ADR-0013 §3). In memory only; never logged ([toString]
  /// leaves them out).
  final List<LedgerTransaction> savedTransactions;

  /// Notifications recognised as another alert for a saved payment.
  final int merged;

  /// OTPs, promotions, balance-only, failed payments.
  final int ignored;

  /// "Will be deducted" notices (no ledger entry).
  final int notices;

  /// The [unrecognised] ones that look like a payment: kept for Review.
  final int unread;

  /// Allow-listed notifications nothing could read.
  final int unrecognised;

  /// Parsed but not saved (before tracking start, no accounts).
  final int skipped;

  /// True if the ledger or Review may have changed (home should refresh).
  bool get changedLedger => saved > 0 || merged > 0 || unread > 0;

  @override
  String toString() =>
      'CaptureRunResult(saved: $saved, merged: $merged, ignored: $ignored, '
      'notices: $notices, unrecognised: $unrecognised, unread: $unread, '
      'skipped: $skipped)';
}

/// Drains, parses, dedups and saves captured notifications.
/// Captured types held when paid before setup finished (B-26, B-67).
const _beforeSetupTypes = {
  TxnType.spend,
  TxnType.income,
  TxnType.salary,
  TxnType.refund,
};

final class CaptureService {
  /// Creates the service.
  CaptureService({
    required this.bridge,
    required this.capture,
    required this.transactions,
    required this.accounts,
    required this.fixedCosts,
    required this.closes,
    required this.profile,
    required this.settings,
    ParserRegistry? registry,
    this.mapper = const CaptureMapper(),
    this.deduplicator = const Deduplicator(),
    this.retention = const Duration(days: 35),
    this.seenLog,
    DateTime Function()? now,
  }) : registry = registry ?? ParserRegistry.standard(),
       now = now ?? DateTime.now;

  /// Android listener queue.
  final NotificationBridge bridge;

  /// Fingerprints.
  final CaptureRepository capture;

  /// Ledger.
  final TransactionRepository transactions;

  /// Accounts.
  final AccountRepository accounts;

  /// Bills.
  final FixedCostRepository fixedCosts;

  /// Closed cycles (captures dated in one go to review, B-16).
  final CycleCloseRepository closes;

  /// Onboarding answers (salary day, expected salary, name).
  final KashoSettings profile;

  /// What capture learned.
  final CaptureSettings settings;

  /// Parsers.
  final ParserRegistry registry;

  /// Parse → transaction.
  final CaptureMapper mapper;

  /// One payment, one transaction.
  final Deduplicator deduplicator;

  /// How long fingerprints are kept.
  final Duration retention;

  /// What happened to each alert, for Automatic tracking's Today section
  /// (WP 1e-04); null records nothing.
  final CaptureSeenLog? seenLog;

  /// Clock.
  final DateTime Function() now;

  final _changes = StreamController<CaptureRunResult>.broadcast();
  final _elsewhere = StreamController<void>.broadcast();

  /// A signal came but this run found the queue empty: a background run
  /// (ADR-0013 §5) has just saved those items itself, so the screen should
  /// reload what is stored.
  Stream<void> get elsewhere => _elsewhere.stream;

  /// Called inside each run that saved payments, before the next run can
  /// start, so spend alerts (ADR-0013 §3) see one run's totals at a time.
  Future<void> Function(CaptureRunResult run)? onSaved;
  Future<CaptureRunResult> _last = Future.value(const CaptureRunResult());

  /// Fires after every run that may have changed the ledger, and after a
  /// review action. **Home hook:** the Architect wires `home.refresh` here.
  Stream<CaptureRunResult> get changes => _changes.stream;

  /// Tells listeners the ledger changed outside a run (review actions).
  void notifyChanged() => _changes.add(const CaptureRunResult(merged: 1));

  /// Drains the queue once. Runs never overlap: a call made while one is
  /// running waits for it, then runs again (a new item may have arrived).
  Future<CaptureRunResult> run() => _halted
      ? Future.value(const CaptureRunResult())
      : _last = _last.then((_) => _drain());

  bool _halted = false;

  /// In-app Refresh: asks the listener to re-read the alerts still in the
  /// shade, gives it a moment to queue them, then drains. Already-recorded
  /// alerts are dropped by dedup. Null when notification access is off.
  /// Throws [ListenerNotConnected] when Android has the listener unbound
  /// and the rebind has not happened yet, so the user is never told
  /// "All caught up" while alerts in the shade go unread.
  Future<CaptureRunResult?> refresh({
    Duration settle = const Duration(milliseconds: 800),
  }) async {
    if (!await bridge.rescan()) return null;
    await Future<void>.delayed(settle);
    final result = await run();
    if (!(await bridge.trackingInfo()).connected) {
      throw const ListenerNotConnected();
    }
    return result;
  }

  /// Refuses new runs and waits for the one in progress, so nothing is
  /// written while the data is being erased. [resume] allows runs again.
  Future<void> halt() async {
    _halted = true;
    await _last;
  }

  /// Allows runs again after [halt].
  void resume() => _halted = false;

  /// Runs on every listener signal until the subscription is cancelled.
  StreamSubscription<void> listen() => bridge.arrivals.listen(
    (_) => unawaited(
      run().then((r) {
        if (!r.changedLedger) _elsewhere.add(null);
      }),
    ),
    onError: (Object e) {
      // Type only (CLAUDE.md privacy rule); the next resume drains anyway.
      debugPrint('Capture signal failed: ${e.runtimeType}');
    },
  );

  Future<CaptureRunResult> _drain() async {
    try {
      final items = await bridge.pending();
      if (items.isEmpty) return const CaptureRunResult();
      final (result, done) = await process(items);
      await bridge.acknowledge(done);
      if (result.changedLedger) _changes.add(result);
      if (result.savedTransactions.isNotEmpty) await onSaved?.call(result);
      return result;
    } on Object catch (e) {
      // Type only: messages could carry data (CLAUDE.md privacy rule).
      debugPrint('Capture run failed: ${e.runtimeType}');
      return const CaptureRunResult();
    }
  }

  /// Processes [items] and returns the counts plus the ids that are done
  /// (to acknowledge). Items stay queued when setup isn't finished yet.
  ///
  /// One bad item never blocks the queue: an [Error] while reading an item
  /// (a parser or mapper bug on text it didn't expect) counts it as
  /// unrecognised and acknowledges it. An [Exception] (storage failed) stops
  /// the run: the items before it are acknowledged, the rest stay queued
  /// for the next run.
  Future<(CaptureRunResult, List<String>)> process(
    List<RawNotification> items,
  ) async {
    final user = await profile.load();
    if (user == null) return (const CaptureRunResult(), const <String>[]);
    final since = await settings.since();
    final done = <String>[];
    final sorted = <RawNotification>[];
    final counts = _Counts();
    for (final n in items) {
      // Before setup finished: already in the balances entered at setup.
      if (since != null && n.postedAt.isBefore(since)) {
        done.add(n.id);
        counts.saw(n, SeenOutcome.beforeTracking);
      } else {
        sorted.add(n);
      }
    }
    if (sorted.isEmpty) {
      await _recordSeen(counts);
      return (const CaptureRunResult(), done);
    }
    sorted.sort((a, b) => a.postedAt.compareTo(b.postedAt));
    final context = await _context(user);
    final setupAt = await profile.setupFinishedAt();
    final recent = await capture.since(
      sorted.first.postedAt.subtract(deduplicator.lookBack),
    );
    final unread = <UnreadAlert>[];
    for (final n in sorted) {
      try {
        await _processOne(n, context, recent, counts, unread, setupAt);
      } on Exception catch (e) {
        // Type only: messages could carry data (CLAUDE.md privacy rule).
        debugPrint('Capture storage failed: ${e.runtimeType}');
        break;
      } on Error catch (e) {
        // A bug on one item's text must not block the queue.
        debugPrint('Capture item unreadable: ${e.runtimeType}');
        counts.unknown++;
        counts.sawUnread(n, kept: _keepUnread(n, unread));
      }
      done.add(n.id);
    }
    final cutoff = now().subtract(retention);
    await capture.pruneBefore(cutoff);
    // Saved before the queue is acknowledged, so a failure here loses
    // nothing: the items come round again and dedup drops them.
    counts.unread = await _saveUnread(unread, cutoff);
    final newest = sorted.last;
    final last = await settings.lastAlert();
    if (last == null || newest.postedAt.isAfter(last.at)) {
      await settings.setLastAlert(newest.postedAt, newest.packageName);
    }
    await _recordSeen(counts);
    return (counts.result, done);
  }

  Future<void> _processOne(
    RawNotification n,
    CaptureContext context,
    List<CaptureFingerprint> recent,
    _Counts counts,
    List<UnreadAlert> unread,
    DateTime? setupAt,
  ) async {
    switch (registry.parse(n)) {
      case Parsed(transaction: final p):
        final fp = CaptureFingerprint.of(n, p);
        final match = deduplicator.find(fp, recent);
        if (match != null) {
          final linked = await _merge(match.earlier, n, p, context);
          if (linked != null) {
            await _teach(match.earlier.transactionId, n, p, context);
          }
          final stored = fp.linkedTo(match.earlier.transactionId, linked);
          await capture.record(stored);
          recent.add(stored);
          counts.merged++;
          counts.saw(n, SeenOutcome.duplicate);
          return;
        }
        switch (mapper.map(n, p, context)) {
          case SkippedDraft():
            await capture.record(fp);
            recent.add(fp);
            counts.skipped++;
            counts.saw(n, SeenOutcome.beforeTracking);
          case TransactionDraft(:final primary, :final partner, :final reason):
            final held = partner == null
                ? await _hold(primary, reason, context, setupAt)
                : null;
            final saved = held == null
                ? primary
                : primary.copyWith(status: TxnStatus.ignored);
            final stored = fp.linkedTo(primary.id, held?.$2 ?? reason);
            // The hold is written first: a hold without its transaction is
            // skipped by the review list, a held transaction without its
            // hold would be lost from it.
            if (held != null) {
              await profile.setCaptureHold(primary.id, held.$1);
            }
            await capture.saveCaptured(
              primary: saved,
              partner: partner,
              fingerprint: stored,
            );
            // Any question (a new wording, an unknown account): the
            // user's answer also teaches the alert's kind.
            if (reason != null) await _teach(primary.id, n, p, context);
            recent.add(stored);
            counts.saved++;
            counts.transactions.add(saved);
            counts.saw(
              n,
              saved.status == TxnStatus.needsReview
                  ? SeenOutcome.waiting
                  : SeenOutcome.added,
            );
        }
      case Ignored(:final reason):
        counts.ignored++;
        counts.saw(n, SeenOutcome.ofIgnored(reason));
      case Upcoming():
        // Read but not acted on yet (backlog B-25).
        counts.notices++;
        counts.saw(n, SeenOutcome.reminder);
      case NotRecognised():
        counts.unknown++;
        counts.sawUnread(n, kept: _keepUnread(n, unread));
    }
  }

  /// Whether the captured payment or money in [t] must wait in To review instead of
  /// counting (B-26): paid on the first day before setup finished at
  /// [setupAt] (setup's numbers have it), or the same payment as a spend
  /// typed by hand ([findSamePayment]). It is never dropped: it is saved
  /// ignored with the hold, and the user decides. The hold keeps [reason],
  /// the question the alert had of its own (an unknown account…).
  Future<(CaptureHold, ReviewReason)?> _hold(
    LedgerTransaction t,
    ReviewReason? reason,
    CaptureContext context,
    DateTime? setupAt,
  ) async {
    // Money in too (B-67, CEO 2026-12-21): a delayed alert for income that
    // arrived before setup finished is already in the balance entered.
    if (_beforeSetupTypes.contains(t.type) &&
        setupAt != null &&
        t.date == context.trackingStart &&
        t.timestamp.isBefore(setupAt)) {
      return (
        CaptureHold(reason: HoldReason.beforeSetup, origin: reason),
        ReviewReason.beforeSetup,
      );
    }
    if (t.direction != TxnDirection.debit || t.type != TxnType.spend) {
      return null;
    }
    final day = await transactions.between(t.date, t.date);
    // A typed spend with its alert (matched, or held against one waiting
    // in To review) is never held against a second alert.
    final typed = findSamePayment(
      t,
      day,
      linked: await profile.typedWithAlert(day),
    );
    if (typed == null) return null;
    return (
      CaptureHold(reason: HoldReason.typed, typedId: typed.id, origin: reason),
      ReviewReason.looksLikeTyped,
    );
  }

  /// Keeps [n] for Review if it looks like a payment (backlog B-60).
  /// True if it was kept.
  static bool _keepUnread(RawNotification n, List<UnreadAlert> unread) {
    try {
      if (UnreadAlert.of(n) case final alert?) {
        unread.add(alert);
        return true;
      }
    } on Error catch (e) {
      debugPrint('Unread alert not kept: ${e.runtimeType}');
    }
    return false;
  }

  /// Records what happened to each alert of a run (WP 1e-04). A failure
  /// here never stops capture.
  Future<void> _recordSeen(_Counts counts) async {
    try {
      await seenLog?.record(counts.seen, samples: counts.samples);
    } on Object catch (e) {
      debugPrint('Seen log not saved: ${e.runtimeType}');
    }
  }

  /// Adds [found] to the stored unread alerts, read only now so an alert
  /// the user dismissed meanwhile stays dismissed. Returns how many are new
  /// (one seen before, handled or not, is not).
  Future<int> _saveUnread(List<UnreadAlert> found, DateTime cutoff) async {
    if (found.isEmpty) return 0;
    final stored = await settings.unreadAlerts();
    final known = {
      for (final a in stored) a.key,
      ...await settings.seenUnreadKeys(),
    };
    final fresh = [
      for (final a in found)
        if (known.add(a.key)) a,
    ];
    if (fresh.isEmpty) return 0;
    await settings.saveUnreadAlerts([
      for (final a in [...stored, ...fresh])
        if (!a.postedAt.isBefore(cutoff)) a,
    ]);
    return fresh.length;
  }

  Future<CaptureContext> _context(KashoProfile user) async {
    final learned = await settings.learnedAccounts();
    final own = await settings.ownNames();
    final name = user.displayName;
    final latest = await closes.latest();
    return CaptureContext(
      resolver: AccountResolver(await accounts.all(), learned),
      salaryDay: user.salaryDay,
      expectedSalary: user.expectedSalary,
      trackingStart: user.trackingStart,
      fixedCosts: await fixedCosts.active(),
      ownNames: {...own, if (name != null) comparableName(name)},
      salaryRemitters: await settings.salaryRemitters(),
      closedThrough: latest?.cycle.end,
      learnedShapes: await settings.learnedShapes(),
      reviewEverything:
          await settings.firstPaymentStep() == FirstPaymentStep.firstPayment,
    );
  }

  /// Remembers that confirming [txnId] teaches [n]'s kind, when Kasho does
  /// not know it yet (CEO 2026-12-21: each new kind of alert is reviewed
  /// once).
  Future<void> _teach(
    String? txnId,
    RawNotification n,
    ParsedTransaction p,
    CaptureContext context,
  ) async {
    final shape = captureShape(n, p);
    if (txnId == null || shape == null) return;
    if (context.learnedShapes.contains(shape) && !context.reviewEverything) {
      return;
    }
    await settings.addPendingShape(txnId, shape);
  }

  /// A second alert for a saved payment. While the transaction still waits
  /// for review, the new alert may complete it: a known account (the UPI
  /// app's alert had none, the bank SMS does), a payee, the other leg of a
  /// card-bill transfer, or a verified wording that confirms it. Returns
  /// the transaction's review reason afterwards. Reviewed transactions are
  /// never touched.
  Future<ReviewReason?> _merge(
    CaptureFingerprint earlier,
    RawNotification n,
    ParsedTransaction p,
    CaptureContext context,
  ) async {
    final id = earlier.transactionId;
    final txn = id == null ? null : await capture.transactionById(id);
    // A held alert (B-26) is completed like one in review: its own
    // question lives in the hold, and it stays held.
    final hold = txn == null || txn.status != TxnStatus.ignored
        ? null
        : await profile.captureHold(txn.id);
    if (hold != null && hold.waiting) {
      return _mergeHeld(txn!, hold, earlier, n, p, context);
    }
    if (txn == null || txn.status != TxnStatus.needsReview) return null;
    final draft = mapper.map(n, p, context);
    if (draft is! TransactionDraft) return earlier.reviewReason;
    final fresh = draft.primary;

    // Card-bill payment: the bank's debit and the card's credit are the two
    // legs of one transfer (BLUEPRINT D2).
    if (txn.type == TxnType.transfer &&
        fresh.type == TxnType.transfer &&
        txn.transferPairId == null &&
        fresh.direction != txn.direction &&
        fresh.accountId != txn.accountId) {
      final partnerId = '${txn.id}-b';
      // Both legs are known now, so "other leg missing" no longer applies;
      // any other question either leg had still does (the mapper gives a
      // leg transferIncomplete only when nothing else is wrong with it).
      ReviewReason? open(ReviewReason? r) =>
          r == ReviewReason.transferIncomplete ? null : r;
      final reason = open(earlier.reviewReason) ?? open(draft.reason);
      final status = reason == null
          ? TxnStatus.confirmed
          : TxnStatus.needsReview;
      await transactions.upsertTransferPair(
        txn.copyWith(transferPairId: partnerId, status: status),
        fresh.copyWith(id: partnerId, transferPairId: txn.id, status: status),
      );
      await capture.setReviewReason(txn.id, reason);
      return reason;
    }

    if (fresh.type != txn.type || txn.transferPairId != null) {
      return earlier.reviewReason;
    }
    // The new alert's account wins when the first one didn't know it, or
    // when the new alert is verified and would be confirmed on its own (a
    // bank SMS naming the account beats a UPI app's learned link). Its
    // reason then applies, so a confirmed result always has the verified
    // alert's account.
    final betterAccount =
        draft.reason != ReviewReason.unknownAccount &&
        (earlier.reviewReason == ReviewReason.unknownAccount ||
            (earlier.reviewReason == ReviewReason.unverifiedFormat &&
                draft.reason == null));
    final reason = switch (earlier.reviewReason) {
      ReviewReason.unknownAccount ||
      ReviewReason.unverifiedFormat => draft.reason,
      final other => other,
    };
    final updated = txn.copyWith(
      accountId: betterAccount ? fresh.accountId : txn.accountId,
      merchant: txn.merchant ?? fresh.merchant,
      status: reason == null ? TxnStatus.confirmed : TxnStatus.needsReview,
    );
    await transactions.upsert(updated);
    await capture.setReviewReason(txn.id, reason);
    return reason;
  }

  /// A follow-up alert for the held alert [txn]: a known account, a payee
  /// or a verified wording answers the hold's own question
  /// ([CaptureHold.origin]), as [_merge] does for one in review. The alert
  /// stays held, not counted, until the user answers (review of WP 1e-01).
  Future<ReviewReason?> _mergeHeld(
    LedgerTransaction txn,
    CaptureHold hold,
    CaptureFingerprint earlier,
    RawNotification n,
    ParsedTransaction p,
    CaptureContext context,
  ) async {
    final draft = mapper.map(n, p, context);
    if (draft is! TransactionDraft) return earlier.reviewReason;
    final fresh = draft.primary;
    if (fresh.type != txn.type) return earlier.reviewReason;
    final before = hold.origin;
    final betterAccount =
        draft.reason != ReviewReason.unknownAccount &&
        (before == ReviewReason.unknownAccount ||
            (before == ReviewReason.unverifiedFormat && draft.reason == null));
    // Only a better answer replaces the question: a later alert that names
    // no account never turns "new wording" into "which account?" (second
    // review of WP 1e-01).
    final origin = switch (before) {
      ReviewReason.unverifiedFormat
          when draft.reason == ReviewReason.unknownAccount =>
        before,
      ReviewReason.unknownAccount ||
      ReviewReason.unverifiedFormat => draft.reason,
      final other => other,
    };
    await transactions.upsert(
      txn.copyWith(
        accountId: betterAccount ? fresh.accountId : txn.accountId,
        merchant: txn.merchant ?? fresh.merchant,
      ),
    );
    await profile.setCaptureHold(txn.id, hold.withOrigin(origin));
    return earlier.reviewReason;
  }

  /// Erases everything capture keeps: the encrypted queue, the Sample
  /// inbox, the Keystore key, all fingerprints and everything learned
  /// (accounts, own names, employers, consent). For "Erase all data and
  /// start again"; the ledger itself is the caller's to wipe.
  Future<void> clearAll() async {
    await bridge.eraseAll();
    await capture.clear();
    await settings.clear();
    await seenLog?.clear();
  }

  /// Stops [changes].
  Future<void> dispose() => _changes.close();
}

final class _Counts {
  int saved = 0, merged = 0, ignored = 0, notices = 0, unknown = 0;
  int skipped = 0, unread = 0;
  final transactions = <LedgerTransaction>[];

  /// What happened to each alert (no text).
  final seen = <SeenAlert>[];

  /// Anonymised wording of the alerts no parser could read.
  final samples = <String, String>{};

  void saw(RawNotification n, SeenOutcome outcome) => seen.add(
    SeenAlert(
      key: UnreadAlert.keyOf(n),
      at: n.postedAt,
      packageName: n.packageName,
      outcome: outcome,
    ),
  );

  void sawUnread(RawNotification n, {required bool kept}) {
    saw(n, kept ? SeenOutcome.unread : SeenOutcome.notPayment);
    if (!kept) return;
    try {
      samples[UnreadAlert.keyOf(n)] = anonymiseAlert(n);
    } on Error catch (e) {
      debugPrint('Alert not anonymised: ${e.runtimeType}');
    }
  }

  CaptureRunResult get result => CaptureRunResult(
    savedTransactions: List.unmodifiable(transactions),
    saved: saved,
    merged: merged,
    ignored: ignored,
    notices: notices,
    unrecognised: unknown,
    skipped: skipped,
    unread: unread,
  );
}
