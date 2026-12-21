/// The daily review list of uncertain captures (BLUEPRINT D3 "daily
/// swipe-review of uncertain items"; ADR-0012 §7).
///
/// Every answer teaches Kasho: the account behind "HDFC ··1234" or behind
/// an app, the user's own name as a payee, the employer whose credits are
/// salary.
library;

import '../../core/calendar_date.dart';
import '../../domain/capture/account_resolver.dart';
import '../../domain/capture/capture_packages.dart';
import '../../domain/capture/capture_repository.dart';
import '../../domain/capture/capture_text.dart';
import '../../domain/capture/fingerprint.dart';
import '../../domain/capture/merchant.dart';
import '../../domain/capture/parsed_transaction.dart';
import '../../domain/capture/unread_alert.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/repositories.dart';
import '../kasho_settings.dart';
import 'capture_settings.dart';
import 'ledger_copy.dart';

/// What the user says a captured item is.
enum ReviewChoice {
  /// Everyday spending.
  spend('Spend'),

  /// A bill or EMI (fixed-cost payment, BLUEPRINT §4.2).
  bill('Bill or EMI'),

  /// Money moved to/from one of the user's own accounts.
  transfer('Transfer between my accounts'),

  /// Pay (B-19).
  salary('Salary'),

  /// Extra money on top of salary.
  income('Other money in'),

  /// Someone paid back money the user lent.
  lentRepaid('Repayment of money I lent'),

  /// A refund of an earlier spend.
  refund('Refund'),

  /// Not a real transaction (duplicate, test, irrelevant).
  ignore('Ignore'),

  /// The alert is for a spend already typed by hand (B-26): the alert
  /// never counts; the typed spend takes its payee if it had none.
  samePayment('Same payment'),

  /// The alert is another payment than the typed one (B-26): it counts as
  /// a spend.
  differentPayment('Different payment');

  const ReviewChoice(this.label);

  /// Button text.
  final String label;

  /// The ledger type for this choice; null for [ignore].
  TxnType? get type => switch (this) {
    spend => TxnType.spend,
    bill => TxnType.fixedCostPayment,
    transfer => TxnType.transfer,
    salary => TxnType.salary,
    income => TxnType.income,
    lentRepaid => TxnType.lentRepaid,
    refund => TxnType.refund,
    ignore || samePayment => null,
    differentPayment => TxnType.spend,
  };

  /// Choices that make sense for money going [direction].
  static List<ReviewChoice> forDirection(TxnDirection direction) =>
      direction == TxnDirection.debit
      ? const [spend, bill, transfer, ignore]
      : const [income, salary, lentRepaid, refund, transfer, ignore];

  /// The choice matching [type], if any.
  static ReviewChoice? ofType(TxnType type) {
    for (final c in values) {
      if (c.type == type) return c;
    }
    return null;
  }
}

/// One item waiting for review.
final class ReviewItem {
  /// Creates an item.
  const ReviewItem({
    required this.transaction,
    this.partner,
    this.reason,
    this.hint = const AccountHint(),
    this.packageName,
    this.hintIsOwn = true,
  });

  /// The captured transaction.
  final LedgerTransaction transaction;

  /// The other leg of a transfer, if linked.
  final LedgerTransaction? partner;

  /// Why it is here.
  final ReviewReason? reason;

  /// What the notification said about the account.
  final AccountHint hint;

  /// App that posted it.
  final String? packageName;

  /// True when [hint] and [packageName] come from the alert that created
  /// [transaction] itself. False when they come from the other leg of a
  /// transfer (the card's alert, shown on the bank's debit leg): then they
  /// describe another account and nothing is learned from them.
  final bool hintIsOwn;

  /// The question to ask (plain English, no amounts).
  String get question => switch (reason) {
    ReviewReason.salaryCandidate => 'Is this your salary?',
    ReviewReason.ownTransferCandidate =>
      'Paid to your own name. Transfer to your own account?',
    ReviewReason.billUnmatched => 'Which bill was this auto-debit for?',
    ReviewReason.billSuggested => 'Looks like one of your bills. Right?',
    ReviewReason.moneyIn => 'Money in. Extra money, a repayment or a refund?',
    ReviewReason.transferIncomplete =>
      'A card bill or cash withdrawal. Check the accounts.',
    ReviewReason.unknownAccount => 'Which account was this?',
    ReviewReason.unverifiedFormat => 'New kind of alert. Is this right?',
    ReviewReason.closedCycle => 'This is from a month that already closed.',
    ReviewReason.looksLikeTyped => 'Looks like one you added by hand',
    ReviewReason.beforeSetup =>
      'Before you set up Kasho, so it’s already in your numbers',
    null => 'Is this right?',
  };

  /// The answers that fit this item (B-26: a likely duplicate of a typed
  /// spend is asked "Same payment" or "Different payment").
  List<ReviewChoice> get choices => reason == ReviewReason.looksLikeTyped
      ? const [ReviewChoice.samePayment, ReviewChoice.differentPayment]
      : ReviewChoice.forDirection(transaction.direction);

  /// The choice the item is saved as now (pre-selected in the screen).
  /// Held items (B-26) suggest the answer that counts nothing twice.
  ReviewChoice? get suggested => switch (reason) {
    ReviewReason.looksLikeTyped => ReviewChoice.samePayment,
    ReviewReason.beforeSetup => ReviewChoice.ignore,
    _ => ReviewChoice.ofType(transaction.type),
  };

  /// Where it came from, for the screen ("HDFC ··1234 · Google Messages").
  String get sourceLabel {
    final package = packageName;
    final app = package == null ? null : CapturePackages.label(package);
    return [if (!hint.isEmpty) hint.label, ?app].join(' · ');
  }
}

/// Reads and resolves the review list.
final class CaptureReviewController {
  /// Creates the controller. [onChanged] runs after every saved answer
  /// (home refresh hook).
  CaptureReviewController({
    required this.transactions,
    required this.capture,
    required this.accounts,
    required this.settings,
    this.onChanged,
    this.holds,
  });

  /// Captured spends held back from counting (B-26); null: none are held.
  final KashoSettings? holds;

  /// Ledger.
  final TransactionRepository transactions;

  /// Fingerprints.
  final CaptureRepository capture;

  /// Accounts (for the picker).
  final AccountRepository accounts;

  /// What capture learned.
  final CaptureSettings settings;

  /// Called after each answer.
  final void Function()? onChanged;

  /// Accounts the user can pick.
  Future<List<Account>> pickableAccounts() async => [
    for (final a in await accounts.all())
      if (!a.isArchived) a,
  ];

  /// Captured items waiting for review, oldest first. A transfer pair shows
  /// once (its debit leg, or its only leg).
  Future<List<ReviewItem>> load() async {
    final waiting = [
      for (final t in await transactions.needingReview())
        if (t.source == TxnSource.notification) t,
    ];
    final byId = {for (final t in waiting) t.id: t};
    final prints = await capture.forTransactions(byId.keys);
    final items = <ReviewItem>[];
    final shown = <String>{};
    for (final t in waiting) {
      if (shown.contains(t.id)) continue;
      final partner = t.transferPairId == null ? null : byId[t.transferPairId];
      if (partner != null && t.direction == TxnDirection.credit) {
        // Show the pair from its debit leg.
        continue;
      }
      shown
        ..add(t.id)
        ..addAll([?partner?.id]);
      final own = prints[t.id];
      final fp = own ?? (partner == null ? null : prints[partner.id]);
      items.add(
        ReviewItem(
          transaction: t,
          partner: partner,
          reason: fp?.reviewReason,
          hint: fp?.hint ?? const AccountHint(),
          packageName: fp?.packageName,
          hintIsOwn: own != null,
        ),
      );
    }
    // Credit legs whose debit leg is no longer waiting.
    for (final t in waiting) {
      if (shown.contains(t.id)) continue;
      final fp = prints[t.id];
      items.add(
        ReviewItem(
          transaction: t,
          reason: fp?.reviewReason,
          hint: fp?.hint ?? const AccountHint(),
          packageName: fp?.packageName,
        ),
      );
    }
    return [...items, ...await _held()];
  }

  /// Captured spends held back (B-26), oldest first: saved ignored, so
  /// they count only once the user says so.
  Future<List<ReviewItem>> _held() async {
    final store = holds;
    if (store == null) return const [];
    // Held alerts are ignored captured entries with a waiting hold; each
    // hold has its own key (review of WP 1e-01), so they are found from
    // the ledger.
    final ignored = [
      for (final t in await transactions.between(_first, _last))
        if (t.status == TxnStatus.ignored && t.source == TxnSource.notification)
          t,
    ];
    final found = await store.captureHoldsFor(ignored.map((t) => t.id));
    final waiting = [
      for (final t in ignored)
        if (found[t.id]?.waiting ?? false) t,
    ];
    if (waiting.isEmpty) return const [];
    final prints = await capture.forTransactions(waiting.map((t) => t.id));
    final items = <ReviewItem>[];
    for (final t in waiting) {
      final fp = prints[t.id];
      items.add(
        ReviewItem(
          transaction: t,
          // Fingerprints are pruned after 35 days; the hold says why.
          reason:
              fp?.reviewReason ??
              switch (found[t.id]!.reason) {
                HoldReason.typed => ReviewReason.looksLikeTyped,
                HoldReason.beforeSetup => ReviewReason.beforeSetup,
              },
          hint: fp?.hint ?? const AccountHint(),
          packageName: fp?.packageName,
        ),
      );
    }
    return items..sort(
      (a, b) => a.transaction.timestamp.compareTo(b.transaction.timestamp),
    );
  }

  static final _first = CalendarDate(2000, 1, 1);
  static final _last = CalendarDate(2100, 1, 1);

  /// Alerts Kasho could not read, waiting for the user, oldest first.
  Future<List<UnreadAlert>> loadUnread() async => [
    for (final a in await settings.unreadAlerts())
      if (!a.handled) a,
  ];

  /// Marks [alert] as typed in or dismissed; [handled] false brings it back.
  Future<void> setUnreadHandled(UnreadAlert alert, {bool handled = true}) =>
      settings.setUnreadHandled(alert.key, handled: handled);

  /// Confirms [item] as it is (or in [accountId]).
  Future<void> confirm(ReviewItem item, {String? accountId}) =>
      resolve(item, item.suggested ?? ReviewChoice.spend, accountId: accountId);

  /// Saves the user's answer for [item]: [choice] in [accountId] (default:
  /// the account it is in), confirmed; [ReviewChoice.ignore] keeps it but
  /// stops it counting. [fixedCostId] names the bill for
  /// [ReviewChoice.bill]. Learns from the answer (ADR-0012 §7).
  Future<void> resolve(
    ReviewItem item,
    ReviewChoice choice, {
    String? accountId,
    String? fixedCostId,
  }) async {
    final t = item.transaction;
    final partner = item.partner;
    final account = accountId ?? t.accountId;
    final hold = await holds?.captureHold(t.id);
    var answer = choice;
    LedgerTransaction? typed;
    if (choice == ReviewChoice.samePayment) {
      final typedId = hold?.typedId;
      typed = typedId == null ? null : await capture.transactionById(typedId);
      // The typed spend was deleted or changed since: losing the alert
      // would lose a real payment, so it counts (review of WP 1e-01).
      if (typed == null ||
          typed.status != TxnStatus.confirmed ||
          typed.type != TxnType.spend ||
          typed.direction != TxnDirection.debit) {
        answer = ReviewChoice.differentPayment;
      }
    }
    final origin = hold?.origin;
    if (answer == ReviewChoice.samePayment) {
      // The typed spend keeps counting and takes the alert's payee.
      await transactions.upsert(t.copyWith(status: TxnStatus.ignored));
      final payee = t.merchant;
      if (typed != null && typed.merchant == null && payee != null) {
        await transactions.upsert(typed.copyWith(merchant: payee));
      }
    } else if (answer == ReviewChoice.differentPayment &&
        hold != null &&
        origin != null) {
      // Not the typed one, but the alert still had its own question (an
      // unknown account, a new wording): back to normal review.
      await transactions.upsert(
        t.copyWith(accountId: account, status: TxnStatus.needsReview),
      );
      if (hold.waiting) {
        await holds!.setCaptureHold(
          t.id,
          hold.answered(
            answer == choice ? HoldAnswer.different : HoldAnswer.other,
          ),
        );
      }
      await capture.setReviewReason(t.id, origin);
      onChanged?.call();
      return;
    } else if (answer == ReviewChoice.ignore) {
      await transactions.upsert(t.copyWith(status: TxnStatus.ignored));
      if (partner != null) {
        await transactions.upsert(partner.copyWith(status: TxnStatus.ignored));
      }
    } else {
      final type = answer.type!;
      if (partner != null && type == TxnType.transfer) {
        await transactions.upsertTransferPair(
          t.copyWith(accountId: account, status: TxnStatus.confirmed),
          partner.copyWith(status: TxnStatus.confirmed),
        );
      } else {
        if (partner != null) {
          // No longer a transfer: the other leg would double count.
          await transactions.upsert(
            partner.copyWith(
              status: TxnStatus.ignored,
              clearTransferPair: true,
            ),
          );
        }
        await transactions.upsert(
          t.copyWith(
            accountId: account,
            type: type,
            status: TxnStatus.confirmed,
            fixedCostId: fixedCostId,
            clearTransferPair: true,
            clearFixedCost: type != TxnType.fixedCostPayment,
          ),
        );
      }
      await _learn(item, answer, account);
      await _learnKinds(t, answer);
    }
    if (answer == ReviewChoice.ignore) {
      await settings.clearPendingShapes(t.id);
    }
    if (hold != null && hold.waiting) {
      await holds!.setCaptureHold(
        t.id,
        hold.answered(switch (choice) {
          _ when answer != choice => HoldAnswer.other,
          ReviewChoice.samePayment => HoldAnswer.same,
          ReviewChoice.differentPayment => HoldAnswer.different,
          _ => HoldAnswer.other,
        }),
      );
    }
    await capture.setReviewReason(t.id, null);
    if (partner != null) await capture.setReviewReason(partner.id, null);
    onChanged?.call();
  }

  /// CEO 2026-12-21: an alert confirmed as Kasho read it teaches its kind,
  /// so later ones are added by themselves; the first one confirmed ends
  /// the first-payment wait.
  Future<void> _learnKinds(LedgerTransaction t, ReviewChoice answer) async {
    if (answer.type == t.type) {
      for (final shape in await settings.pendingShapes(t.id)) {
        await settings.learnShape(shape);
      }
    }
    await settings.clearPendingShapes(t.id);
    if (await settings.firstPaymentStep() == FirstPaymentStep.firstPayment) {
      await settings.setFirstPaymentStep(FirstPaymentStep.learned);
    }
  }

  Future<void> _learn(
    ReviewItem item,
    ReviewChoice choice,
    String account,
  ) async {
    final key = item.hintIsOwn ? item.hint.key : null;
    final package = item.hintIsOwn ? item.packageName : null;
    if (key != null) {
      await settings.learnAccount(key, account);
    } else if (package != null && !CapturePackages.isSms(package)) {
      // A UPI app that names no account: remember its linked account.
      await settings.learnAccount(appKey(package), account);
    }
    final payee = item.transaction.merchant;
    if (payee == null) return;
    if (choice == ReviewChoice.salary) {
      final employer = merchantKey(payee);
      if (employer.isNotEmpty) await settings.addSalaryRemitter(employer);
    }
    if (choice == ReviewChoice.transfer && !payee.contains('@')) {
      await settings.addOwnName(comparableName(payee));
    }
  }
}
