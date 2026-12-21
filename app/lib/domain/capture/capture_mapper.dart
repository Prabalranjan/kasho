/// Turns a parsed notification into ledger transaction(s) with a review
/// decision (BLUEPRINT §7.4 "classify type … save (confirmed or
/// needs_review)", §4.1 effect table, D2, D3, D5; B-19; ADR-0012 §5–6).
///
/// Pure: everything it needs arrives in [CaptureContext].
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../budget/cycle.dart';
import '../ledger/ledger.dart';
import 'account_resolver.dart';
import 'capture_shape.dart';
import 'capture_text.dart';
import 'fingerprint.dart';
import 'merchant.dart';
import 'parsed_transaction.dart';
import 'raw_notification.dart';

/// What the mapper knows about the user.
final class CaptureContext {
  /// Creates a context.
  const CaptureContext({
    required this.resolver,
    required this.salaryDay,
    required this.expectedSalary,
    required this.trackingStart,
    this.fixedCosts = const [],
    this.ownNames = const {},
    this.salaryRemitters = const {},
    this.closedThrough,
    this.categories = const NoCategorySuggester(),
    this.learnedShapes = const {},
    this.reviewEverything = false,
  });

  /// Account matching (with learned mappings).
  final AccountResolver resolver;

  /// Alert kinds the user confirmed once ([captureShape]): read like a
  /// verified wording from then on (CEO 2026-12-21).
  final Set<String> learnedShapes;

  /// True while the first-payment guide waits for the first alert: every
  /// alert goes to To review until the user confirms one.
  final bool reviewEverything;

  /// Day of month the salary arrives.
  final int salaryDay;

  /// Salary expected each cycle.
  final Money expectedSalary;

  /// First tracked day; anything earlier is skipped (balances already
  /// include it).
  final CalendarDate trackingStart;

  /// Bills, for auto-debit matching (BLUEPRINT §4.2).
  final List<FixedCost> fixedCosts;

  /// The user's own names as [comparableName]s: a payment to one of these
  /// is an own-account transfer candidate (REAL sample R1).
  final Set<String> ownNames;

  /// Employers the user confirmed, as [merchantKey]s: their credits are
  /// salary without asking again (REAL sample R5).
  final Set<String> salaryRemitters;

  /// Last day of the latest closed cycle (ADR-0010), if any.
  final CalendarDate? closedThrough;

  /// Merchant → category (stub until B-24).
  final CategorySuggester categories;
}

/// The mapper's decision for one notification.
sealed class CaptureDraft {
  /// Base constructor.
  const CaptureDraft();
}

/// Nothing is saved (e.g. dated before tracking started, or no accounts).
final class SkippedDraft extends CaptureDraft {
  /// Creates the draft.
  const SkippedDraft(this.why);

  /// Developer-facing reason (never contains notification text).
  final String why;
}

/// One transaction, or both legs of a transfer, to save.
final class TransactionDraft extends CaptureDraft {
  /// Creates the draft.
  const TransactionDraft(this.primary, {this.partner, this.reason});

  /// The transaction on the notification's own account.
  final LedgerTransaction primary;

  /// The other leg of a transfer, when both accounts are known.
  final LedgerTransaction? partner;

  /// Why it needs review; null when it was confirmed.
  final ReviewReason? reason;
}

/// Maps parses to drafts.
final class CaptureMapper {
  /// Creates the mapper.
  const CaptureMapper();

  /// Days around the salary day (and a bill's due day) that count as "on
  /// time".
  static const dayWindow = 5;

  /// Draft for [p] read from [n].
  CaptureDraft map(RawNotification n, ParsedTransaction p, CaptureContext c) {
    final posted = CalendarDate.fromDateTime(n.postedAt);
    var date = p.date ?? posted;
    // Trust the text's date (REAL samples carry dd/mm/yy), but never a
    // future one: that is a misread.
    if (date.isAfter(posted.addDays(1))) date = posted;
    if (date.isBefore(c.trackingStart)) {
      return const SkippedDraft('before tracking start');
    }
    final hash = CaptureFingerprint.textHashOf(n);
    final id = 'n-${n.postedAt.microsecondsSinceEpoch}-${hash.substring(0, 8)}';
    final b = _Builder(n, p, c, id, date);
    return switch (p.kind) {
      CaptureKind.spend || CaptureKind.cardSpend => b.spend(),
      CaptureKind.refund || CaptureKind.reversal => b.refund(),
      CaptureKind.income || CaptureKind.salaryCandidate => b.moneyIn(),
      CaptureKind.cardBillPayment => b.cardBill(),
      CaptureKind.atmWithdrawal => b.atm(),
      CaptureKind.ownTransfer => b.ownTransfer(),
      CaptureKind.autoDebit => b.autoDebit(),
    };
  }

  /// The bill [amount] most likely settles, and whether the match is
  /// confident (BLUEPRINT §4.2: amount within min–max, near the due day,
  /// biller keyword or the bill's account). [requireKeyword] is set for
  /// ordinary spends, which match a bill only by name (e.g. NETFLIX).
  static (FixedCost?, bool) matchBill(
    Money amount,
    CalendarDate date,
    String? payee,
    String? accountId,
    List<FixedCost> costs, {
    bool requireKeyword = false,
  }) {
    final payeeWords = _words(payee);
    final scored = <(FixedCost, int)>[];
    for (final cost in costs) {
      if (!cost.isActive) continue;
      if (amount < cost.minAmount || amount > cost.maxAmount) continue;
      final keyword = _words(cost.name).intersection(payeeWords).isNotEmpty;
      if (requireKeyword && !keyword) continue;
      final nearDue = daysFromMonthlyDay(date, cost.dueDayOfMonth) <= dayWindow;
      final sameAccount = accountId != null && cost.accountId == accountId;
      scored.add((
        cost,
        (nearDue ? 2 : 0) + (keyword ? 2 : 0) + (sameAccount ? 1 : 0),
      ));
    }
    if (scored.isEmpty) return (null, false);
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final top = scored.first;
    final unique = scored.length == 1 || scored[1].$2 < top.$2;
    return (top.$1, unique && top.$2 >= 2);
  }

  /// Distance in days from [date] to the nearest occurrence of [day] of
  /// month (clamped to short months), looking at this, the previous and the
  /// next month.
  static int daysFromMonthlyDay(CalendarDate date, int day) {
    var best = 1 << 30;
    for (final offset in const [-1, 0, 1]) {
      final month = CalendarDate(date.year, date.month, 1).addMonths(offset);
      final d = CalendarDate(
        month.year,
        month.month,
        day.clamp(1, CalendarDate.daysInMonth(month.year, month.month)),
      );
      final gap = date.daysUntil(d).abs();
      if (gap < best) best = gap;
    }
    return best;
  }

  static Set<String> _words(String? s) => {
    for (final w in merchantKey(s ?? '').split(' '))
      if (w.length >= 3) w,
  };
}

/// Builds the draft for one parse.
final class _Builder {
  _Builder(this.n, this.p, this.c, this.id, this.date);

  final RawNotification n;
  final ParsedTransaction p;
  final CaptureContext c;
  final String id;
  final CalendarDate date;

  DateTime get _at => p.occurredAt ?? n.postedAt;

  ResolvedAccount? _resolve(AccountHint hint, [AccountKind? prefer]) =>
      c.resolver.resolve(hint, package: n.packageName, prefer: prefer);

  /// Base reasons every draft shares, weakest last.
  ReviewReason? _base(Iterable<ResolvedAccount> accounts) {
    if (accounts.any((a) => !a.strong)) return ReviewReason.unknownAccount;
    if (c.reviewEverything) return ReviewReason.unverifiedFormat;
    if (p.confidence != Confidence.high &&
        !c.learnedShapes.contains(captureShape(n, p))) {
      return ReviewReason.unverifiedFormat;
    }
    final closed = c.closedThrough;
    if (closed != null && !date.isAfter(closed)) {
      return ReviewReason.closedCycle;
    }
    return null;
  }

  LedgerTransaction _txn(
    ResolvedAccount account,
    TxnType type,
    TxnDirection direction,
    ReviewReason? reason, {
    String? txnId,
    String? pairId,
    String? fixedCostId,
  }) {
    final payee = p.payee;
    return LedgerTransaction(
      id: txnId ?? id,
      accountId: account.account.id,
      amount: p.amount,
      direction: direction,
      type: type,
      date: date,
      timestamp: _at,
      source: TxnSource.notification,
      status: reason == null ? TxnStatus.confirmed : TxnStatus.needsReview,
      merchant: payee,
      categoryId: payee == null || type != TxnType.spend
          ? null
          : c.categories.categoryFor(merchantKey(payee)),
      transferPairId: pairId,
      fixedCostId: fixedCostId,
    );
  }

  CaptureDraft _single(
    TxnType type,
    ReviewReason? reason, {
    AccountKind? prefer,
    String? fixedCostId,
  }) {
    final account = _resolve(p.account, prefer);
    if (account == null) return const SkippedDraft('no accounts');
    final why = reason ?? _base([account]);
    return TransactionDraft(
      _txn(account, type, p.direction, why, fixedCostId: fixedCostId),
      reason: why,
    );
  }

  bool get _isOwnName {
    final payee = p.payee;
    return payee != null && c.ownNames.contains(comparableName(payee));
  }

  AccountKind get _spendKind => p.kind == CaptureKind.cardSpend
      ? AccountKind.creditCard
      : AccountKind.bank;

  CaptureDraft spend() {
    if (_isOwnName) return ownTransfer();
    final account = _resolve(p.account, _spendKind);
    if (account == null) return const SkippedDraft('no accounts');
    final (bill, _) = CaptureMapper.matchBill(
      p.amount,
      date,
      p.payee,
      account.account.id,
      c.fixedCosts,
      requireKeyword: true,
    );
    if (bill != null) {
      return TransactionDraft(
        _txn(
          account,
          TxnType.fixedCostPayment,
          p.direction,
          ReviewReason.billSuggested,
          fixedCostId: bill.id,
        ),
        reason: ReviewReason.billSuggested,
      );
    }
    final why = _base([account]);
    return TransactionDraft(
      _txn(account, TxnType.spend, p.direction, why),
      reason: why,
    );
  }

  CaptureDraft refund() => _single(
    TxnType.refund,
    null,
    prefer: p.account.isCard ? AccountKind.creditCard : null,
  );

  CaptureDraft ownTransfer() =>
      _single(TxnType.transfer, ReviewReason.ownTransferCandidate);

  /// Credits: salary (B-19), own transfer, or other money in, which is
  /// always reviewed (R6: it may repay money lent or refund a split bill).
  CaptureDraft moneyIn() {
    if (_isOwnName) return ownTransfer();
    final account = _resolve(p.account, AccountKind.bank);
    if (account == null) return const SkippedDraft('no accounts');
    final payee = p.payee;
    final known =
        payee != null && c.salaryRemitters.contains(merchantKey(payee));
    if (known && account.account.kind == AccountKind.bank) {
      final why = _base([account]);
      return TransactionDraft(
        _txn(account, TxnType.salary, p.direction, why),
        reason: why,
      );
    }
    if (_looksLikeSalary(account.account)) {
      return TransactionDraft(
        _txn(
          account,
          TxnType.salary,
          p.direction,
          ReviewReason.salaryCandidate,
        ),
        reason: ReviewReason.salaryCandidate,
      );
    }
    return TransactionDraft(
      _txn(account, TxnType.income, p.direction, ReviewReason.moneyIn),
      reason: ReviewReason.moneyIn,
    );
  }

  /// A credit to a bank account that says "salary", or is at least half the
  /// expected salary within [CaptureMapper.dayWindow] days of the salary
  /// day and not from a UPI handle (B-19 "large credit around the salary
  /// day").
  bool _looksLikeSalary(Account account) {
    if (account.kind != AccountKind.bank) return false;
    if (p.kind == CaptureKind.salaryCandidate || p.mentionsSalary) return true;
    if (p.amount.times(2) < c.expectedSalary) return false;
    if ((p.payee ?? '').contains('@')) return false;
    return CaptureMapper.daysFromMonthlyDay(date, c.salaryDay) <=
        CaptureMapper.dayWindow;
  }

  /// Card-bill payment: a transfer bank → card (BLUEPRINT D2), recorded as
  /// a linked pair when both accounts are known.
  CaptureDraft cardBill() {
    if (p.direction == TxnDirection.credit) {
      // The card's "payment received": the bank side is unknown here; the
      // bank's own alert completes the pair (ADR-0012 §4).
      return _incomplete(_resolve(p.account, AccountKind.creditCard));
    }
    final bank = _resolve(p.account, AccountKind.bank);
    if (bank == null) return const SkippedDraft('no accounts');
    final hint = p.counterAccount ?? const AccountHint(isCard: true);
    final card = hint.isEmpty
        ? _onlyCard()
        : (_resolve(hint, AccountKind.creditCard) ?? _onlyCard());
    if (card == null || card.account.kind != AccountKind.creditCard) {
      return _incomplete(bank);
    }
    return _pair(bank, card);
  }

  /// One leg of a transfer whose other account is unknown. Its reason is
  /// [ReviewReason.transferIncomplete] only when nothing else is wrong with
  /// this leg, so when the other leg's alert completes the pair the
  /// remaining question (if any) is still known (ADR-0012 §4).
  CaptureDraft _incomplete(ResolvedAccount? account) {
    if (account == null) return const SkippedDraft('no accounts');
    final why = _base([account]) ?? ReviewReason.transferIncomplete;
    return TransactionDraft(
      _txn(account, TxnType.transfer, p.direction, why),
      reason: why,
    );
  }

  ResolvedAccount? _onlyCard() {
    final card = c.resolver.onlyOf(AccountKind.creditCard);
    return card == null ? null : ResolvedAccount(card, strong: false);
  }

  /// ATM withdrawal: a transfer bank → cash (BLUEPRINT D5).
  CaptureDraft atm() {
    final bank = _resolve(p.account, AccountKind.bank);
    if (bank == null) return const SkippedDraft('no accounts');
    final cash = c.resolver.onlyOf(AccountKind.cash);
    if (cash == null) return _incomplete(bank);
    // The cash account is the user's only one: certain.
    return _pair(bank, ResolvedAccount(cash, strong: true));
  }

  CaptureDraft _pair(ResolvedAccount from, ResolvedAccount to) {
    final why = _base([from, to]);
    final partnerId = '$id-b';
    return TransactionDraft(
      _txn(from, TxnType.transfer, TxnDirection.debit, why, pairId: partnerId),
      partner: _txn(
        to,
        TxnType.transfer,
        TxnDirection.credit,
        why,
        txnId: partnerId,
        pairId: id,
      ),
      reason: why,
    );
  }

  /// Mandate / NACH debit (REAL sample R4): settles the matching bill, never
  /// a spend (BLUEPRINT §4.2, Persona A). Unmatched → still a fixed-cost
  /// payment (reduces free money, not today's allowance), reviewed.
  CaptureDraft autoDebit() {
    final account = _resolve(p.account, AccountKind.bank);
    if (account == null) return const SkippedDraft('no accounts');
    final (bill, confident) = CaptureMapper.matchBill(
      p.amount,
      date,
      p.payee,
      account.account.id,
      c.fixedCosts,
    );
    final why = confident ? _base([account]) : ReviewReason.billUnmatched;
    return TransactionDraft(
      _txn(
        account,
        TxnType.fixedCostPayment,
        p.direction,
        why,
        fixedCostId: bill?.id,
      ),
      reason: why,
    );
  }
}
