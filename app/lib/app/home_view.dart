/// What the interactive home shows besides the hero (ui-direction v3 §5–9):
/// the day's entries with where they came from, the review list, and the
/// working cards (bills due soon, this week, goals, accounts).
///
/// Plain view models built by `HomeController` from repositories; no
/// Flutter, no raw notification text (none is stored, ADR-0012).
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/cycle.dart';
import '../domain/capture/capture_packages.dart';
import '../domain/capture/fingerprint.dart';
import '../domain/capture/parsed_transaction.dart';
import '../domain/goals/goal.dart';
import '../domain/ledger/ledger.dart';
import '../domain/persona/rupee_format.dart';
import 'capture/capture_review_controller.dart';
import 'onboarding.dart' show OnboardingIds;

/// Where an entry came from (v3 §6–7).
enum EntrySource {
  /// Typed by the user.
  typed,

  /// Read from a bank SMS.
  sms,

  /// Read from a bank or UPI app's notification.
  app,
}

/// One counted ledger entry as the day list and the detail sheet show it.
/// A transfer pair is one entry (its debit leg, with [partner]).
final class DayEntry {
  /// Creates an entry.
  const DayEntry({
    required this.transaction,
    required this.accountName,
    this.partner,
    this.partnerAccountName,
    this.source = EntrySource.typed,
    this.sourceLabel = 'Typed by you',
    this.hint = const AccountHint(),
    this.packageName,
    this.reviewReason,
    this.hintIsOwn = true,
  });

  /// The entry.
  final LedgerTransaction transaction;

  /// Name of [transaction]'s account.
  final String accountName;

  /// The other leg of a transfer.
  final LedgerTransaction? partner;

  /// Name of [partner]'s account.
  final String? partnerAccountName;

  /// Typed, SMS or app.
  final EntrySource source;

  /// "Typed by you", "HDFC Bank SMS", "PhonePe"…
  final String sourceLabel;

  /// Account named in the alert (captured entries).
  final AccountHint hint;

  /// App that posted the alert (captured entries).
  final String? packageName;

  /// Why it waits for review, if it does.
  final ReviewReason? reviewReason;

  /// Whether [hint] and [packageName] come from this entry's own alert.
  /// False when they were borrowed from the other leg of a transfer: an
  /// answer must then not teach Kasho that the alert's account is this
  /// entry's account (ADR-0012 §7).
  final bool hintIsOwn;

  /// Id of the entry.
  String get id => transaction.id;

  /// Read from an alert rather than typed.
  bool get isCaptured => source != EntrySource.typed;

  /// Still waiting for the user's answer (counted meanwhile).
  bool get waitsForReview => transaction.status == TxnStatus.needsReview;

  /// Money in.
  bool get isCredit => transaction.direction == TxnDirection.credit;

  /// The row title: the payee or payer, else the kind of entry.
  String get title {
    final who = transaction.merchant ?? transaction.counterpartyName;
    if (who != null && who.trim().isNotEmpty) return who.trim();
    return typeLabel(transaction.type);
  }

  /// Whether the saved time of day falls on [LedgerTransaction.date]. A
  /// captured entry is dated from the alert's text, which can name an
  /// earlier day than the one the alert arrived on; its time of day then
  /// belongs to the arrival, not to the entry's date.
  bool get timeIsOnDate =>
      CalendarDate.fromDateTime(transaction.timestamp) == transaction.date;

  /// "Paid to" or "Received from" for the detail sheet.
  String get counterpartyLabel => isCredit ? 'Received from' : 'Paid to';

  /// The same entry as a review item, so a captured entry can be changed
  /// with the review choices (and Kasho still learns from the answer).
  ReviewItem toReviewItem() => ReviewItem(
    transaction: transaction,
    partner: partner,
    reason: reviewReason,
    hint: hint,
    packageName: packageName,
    hintIsOwn: hintIsOwn,
  );
}

/// Plain name of an entry type.
String typeLabel(TxnType type) => switch (type) {
  TxnType.spend => 'Spend',
  TxnType.income => 'Money in',
  TxnType.salary => 'Salary',
  TxnType.refund => 'Refund',
  TxnType.transfer => 'Transfer',
  TxnType.goalSaving => 'Saved to a goal',
  TxnType.goalSpending => 'Spent from a goal',
  TxnType.fixedCostPayment => 'Bill payment',
  TxnType.lent => 'Lent',
  TxnType.lentRepaid => 'Repaid to you',
  TxnType.borrowed => 'Borrowed',
  TxnType.borrowedRepaid => 'Repaid by you',
};

/// Where a captured entry came from, from its first alert's fingerprint:
/// "HDFC Bank SMS" for a bank SMS, the app's name otherwise.
(EntrySource, String) captureSource(CaptureFingerprint? fp) {
  if (fp == null) return (EntrySource.app, 'Bank alert');
  final bank = fp.hint.institution?.fullName;
  if (CapturePackages.isSms(fp.packageName)) {
    return (EntrySource.sms, bank == null ? 'Bank SMS' : '$bank SMS');
  }
  final app = CapturePackages.label(fp.packageName);
  return (EntrySource.app, app);
}

/// Spending on one day (the "This week" card).
final class DaySpend {
  /// Creates a bar.
  const DaySpend(this.date, this.spent, {this.limit});

  /// The day.
  final CalendarDate date;

  /// Spends minus refunds that day (never below zero).
  final Money spent;

  /// That day's limit as fixed at its start (ADR-0005); null when none was
  /// recorded (before tracking, or a day Kasho wasn't opened).
  final Money? limit;

  /// How much of [limit] was used (1 = all, more = over), for the tank's
  /// colours on the day's bar (CEO 2026-12-21); null without a limit.
  double? get used {
    final l = limit;
    if (l == null) return null;
    if (!l.isPositive) return spent.isPositive ? 1.0 : null;
    return spent.paise / l.paise;
  }
}

/// A bill in the "Bills due soon" card.
final class BillDue {
  /// Creates a row.
  const BillDue({required this.cost, required this.dueOn});

  /// The bill.
  final FixedCost cost;

  /// Its due date in this cycle.
  final CalendarDate dueOn;
}

/// A goal in the "Goals" card.
final class GoalStanding {
  /// Creates a row.
  const GoalStanding({
    required this.goal,
    required this.setAside,
    this.target,
    this.plannedThisMonth = Money.zero,
  });

  /// The goal (show [Goal.publicName] only, D13).
  final Goal goal;

  /// Saved before this month plus this month's reserve.
  final Money setAside;

  /// What it is saving towards, if it has a target.
  final Money? target;

  /// This cycle's reserve from the goal plan (what is planned to go in
  /// this month).
  final Money plannedThisMonth;

  /// The monthly pot behind a quarterly or yearly bill (`billfund-*`),
  /// not a savings goal (ui-direction v4 §5): shown with the bills.
  bool get isBillPot => goal.id.startsWith(OnboardingIds.billFundPrefix);

  /// 0–1 towards [target]; null without a target.
  double? get fraction {
    final t = target;
    if (t == null || !t.isPositive) return null;
    return (setAside.paise / t.paise).clamp(0.0, 1.0);
  }

  /// The name for public surfaces (D13): never a surprise goal's name.
  String get label => goal.isSurprise ? 'Surprise' : goal.publicName;
}

/// An account in the "Accounts" card.
final class AccountBalance {
  /// Creates a row.
  const AccountBalance(this.account, this.balance, {this.forSpending = false});

  /// The account.
  final Account account;

  /// Tracked balance now (a credit card's is the amount owed).
  final Money balance;

  /// Counts in home's total and funds the first month (`usedForSpending`).
  final bool forSpending;
}

/// What home's balance line shows: one account, or the total of the
/// accounts used for daily spending (CEO 2026-12-18). It never changes the
/// daily limit.
final class BalanceView {
  /// Creates the view.
  const BalanceView({
    required this.label,
    required this.amount,
    this.accountId,
  });

  /// The view of [accounts] for the remembered choice [accountId] (one that
  /// is gone falls back to the total); null when nothing can be shown.
  static BalanceView? of(List<AccountBalance> accounts, String? accountId) {
    for (final a in accounts) {
      if (a.account.id == accountId &&
          a.account.kind != AccountKind.creditCard) {
        return BalanceView(
          label: a.account.name,
          amount: a.balance,
          accountId: accountId,
        );
      }
    }
    final counted = [
      for (final a in accounts)
        if (a.forSpending) a,
    ];
    if (counted.isEmpty) return null;
    return BalanceView(
      label: counted.length == 1
          ? counted.single.account.name
          : 'In your spending accounts',
      amount: Money.sum(counted.map((a) => a.balance)),
    );
  }

  /// Account name, or "In your spending accounts".
  final String label;

  /// Balance now.
  final Money amount;

  /// The one account chosen; null for the total.
  final String? accountId;
}

/// Groups a day's counted entries for the list: newest first, a transfer
/// pair once (its debit leg). [prints] are capture fingerprints by
/// transaction id; [accountNames] names accounts by id.
List<DayEntry> buildDayEntries(
  List<LedgerTransaction> txns, {
  required Map<String, CaptureFingerprint> prints,
  required Map<String, String> accountNames,
}) {
  final counted = [
    for (final t in txns)
      if (t.isCounted) t,
  ];
  final byId = {for (final t in counted) t.id: t};
  final shown = <String>{};
  final out = <DayEntry>[];
  DayEntry entry(LedgerTransaction t, LedgerTransaction? partner) {
    final own = prints[t.id];
    final fp = own ?? (partner == null ? null : prints[partner.id]);
    final (source, label) = t.source == TxnSource.manual
        ? (EntrySource.typed, 'Typed by you')
        : captureSource(fp);
    return DayEntry(
      transaction: t,
      accountName: accountNames[t.accountId] ?? 'Account',
      partner: partner,
      partnerAccountName: partner == null
          ? null
          : accountNames[partner.accountId] ?? 'Account',
      source: source,
      sourceLabel: label,
      hint: fp?.hint ?? const AccountHint(),
      packageName: fp?.packageName,
      reviewReason: fp?.reviewReason,
      hintIsOwn: own != null,
    );
  }

  for (final t in counted) {
    final partner = t.transferPairId == null ? null : byId[t.transferPairId];
    // A pair shows once, from its debit leg.
    if (partner != null && t.direction == TxnDirection.credit) continue;
    shown
      ..add(t.id)
      ..addAll([?partner?.id]);
    out.add(entry(t, partner));
  }
  // Anything left (a pair with two credit legs): on its own.
  for (final t in counted) {
    if (shown.add(t.id)) out.add(entry(t, null));
  }
  // Newest first by date (lists group by date), then by time; entries
  // with the same time keep the later-saved first.
  final order = {for (final (i, t) in counted.indexed) t.id: i};
  out.sort((a, b) {
    final byDate = b.transaction.date.compareTo(a.transaction.date);
    if (byDate != 0) return byDate;
    final byTime = b.transaction.timestamp.compareTo(a.transaction.timestamp);
    return byTime != 0 ? byTime : order[b.id]!.compareTo(order[a.id]!);
  });
  return out;
}

/// Bills still to pay in [cycle] (the Bills page, v4 §4): one row per
/// bill, at its next unpaid due date, soonest first, at most [limit]
/// (all when null).
/// A bill with two due dates in one cycle (clamping, `dueDatesIn`) needs
/// two payments; each counted payment for it (by `fixedCostId`, in
/// [txns]) settles its earliest open date.
List<BillDue> billsDueIn(
  Cycle cycle,
  List<FixedCost> bills,
  List<LedgerTransaction> txns, {
  int? limit = 3,
}) {
  final payments = <String, int>{};
  for (final t in txns) {
    final id = t.fixedCostId;
    if (id == null || !t.isCounted || t.type != TxnType.fixedCostPayment) {
      continue;
    }
    if (!cycle.contains(t.date)) continue;
    payments[id] = (payments[id] ?? 0) + 1;
  }
  final due = <BillDue>[
    for (final c in bills)
      if (c.appliesIn(cycle))
        if (dueDatesIn(cycle, c.dueDayOfMonth).skip(payments[c.id] ?? 0)
            case final open when open.isNotEmpty)
          BillDue(cost: c, dueOn: open.first),
  ]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
  return limit == null ? due : due.take(limit).toList();
}

/// A day at a glance (ui-direction v4 §3): the collapsed summary and the
/// stats shown before the list. Paid and received follow All activity:
/// own transfers are neither.
final class DayStats {
  const DayStats._({
    required this.count,
    required this.paid,
    required this.received,
    required this.paidByAccount,
    required this.typed,
    required this.sms,
    required this.app,
    required this.topPayees,
    required this.paidByPart,
  });

  /// The stats of [entries] (one day's).
  factory DayStats.of(List<DayEntry> entries) {
    var paid = Money.zero, received = Money.zero;
    final byAccount = <String, Money>{};
    final byPayee = <String, Money>{};
    final byPart = List<Money>.filled(DayPart.values.length, Money.zero);
    var typed = 0, sms = 0, app = 0;
    for (final e in entries) {
      switch (e.source) {
        case EntrySource.typed:
          typed++;
        case EntrySource.sms:
          sms++;
        case EntrySource.app:
          app++;
      }
      if (e.transaction.type == TxnType.transfer) continue;
      final amount = e.transaction.amount;
      if (e.isCredit) {
        received += amount;
        continue;
      }
      paid += amount;
      byAccount[e.accountName] =
          (byAccount[e.accountName] ?? Money.zero) + amount;
      byPayee[e.title] = (byPayee[e.title] ?? Money.zero) + amount;
      // Only a time that belongs to the entry's own day says when.
      if (e.timeIsOnDate) {
        final part = DayPart.of(e.transaction.timestamp.toLocal().hour);
        byPart[part.index] += amount;
      }
    }
    List<(String, Money)> sorted(Map<String, Money> m) =>
        [for (final e in m.entries) (e.key, e.value)]
          ..sort((a, b) => b.$2.compareTo(a.$2));
    return DayStats._(
      count: entries.length,
      paid: paid,
      received: received,
      paidByAccount: sorted(byAccount),
      typed: typed,
      sms: sms,
      app: app,
      topPayees: sorted(byPayee).take(3).toList(),
      paidByPart: byPart,
    );
  }

  /// Entries that day (a transfer pair once).
  final int count;

  /// Money out, without own transfers.
  final Money paid;

  /// Money in, without own transfers.
  final Money received;

  /// Money out per account name, biggest first.
  final List<(String, Money)> paidByAccount;

  /// Entries typed by the user.
  final int typed;

  /// Entries read from bank SMS.
  final int sms;

  /// Entries read from bank or UPI apps.
  final int app;

  /// Up to three biggest payees by money out.
  final List<(String, Money)> topPayees;

  /// Money out per part of the day, in [DayPart] order.
  final List<Money> paidByPart;
}

/// Parts of a day for the "When" bars.
enum DayPart {
  /// 5 AM to noon.
  morning('Morning'),

  /// Noon to 5 PM.
  afternoon('Afternoon'),

  /// 5 PM to 9 PM.
  evening('Evening'),

  /// 9 PM to 5 AM.
  night('Night');

  const DayPart(this.label);

  /// Shown under the bar.
  final String label;

  /// The part [hour] (0–23) falls in.
  static DayPart of(int hour) => hour < 5
      ? night
      : hour < 12
      ? morning
      : hour < 17
      ? afternoon
      : hour < 21
      ? evening
      : night;
}

/// A past day on home (CEO 2026-12-16): what was spent against that day's
/// fixed limit (ADR-0005 snapshot), and what the difference did to the
/// days after it in the same salary cycle.
final class PastDay {
  /// Creates the day.
  const PastDay({
    required this.day,
    required this.cycle,
    required this.limit,
    required this.spent,
    required this.recorded,
  });

  /// The day.
  final CalendarDate day;

  /// Its salary cycle.
  final Cycle cycle;

  /// That day's limit: the saved snapshot, or recomputed when the app was
  /// not opened that day (then [recorded] is false).
  final Money limit;

  /// Counted spending that day.
  final Money spent;

  /// Whether [limit] is the number shown that day.
  final bool recorded;

  /// limit − spent: positive was left over, negative was overspent.
  Money get difference => limit - spent;

  /// Share of the limit used, 0…1 (1 when there was no limit).
  double get used => limit.isPositive
      ? (spent.paise / limit.paise).clamp(0.0, 1.0)
      : (spent.isPositive ? 1.0 : 0.0);

  /// Days of the cycle after [day].
  int get daysAfter => day.daysUntil(cycle.end);

  /// What [difference] meant for each later day, in whole rupees rounded
  /// down: the engine
  /// spreads a leftover (or an overspend) over the rest of the cycle.
  Money get perDayAfter {
    final d = difference;
    return daysAfter <= 0
        ? Money.zero
        : (d.isNegative ? -d : d).floorDiv(daysAfter).floorToRupee();
  }

  /// One calm line on the effect, e.g. "₹420 unspent: about ₹30 more a
  /// day for the 14 days after".
  String get effectLine {
    final d = difference;
    if (d.isZero) return 'Right on the limit.';
    final amount = formatRupees(d.isNegative ? -d : d);
    if (daysAfter <= 0) {
      return d.isPositive
          ? '$amount unspent went to this month’s leftover.'
          : '$amount over came out of this month’s leftover.';
    }
    final days = daysAfter == 1 ? 'the day after' : 'the $daysAfter days after';
    if (perDayAfter.isZero) {
      return d.isPositive
          ? '$amount unspent, shared by $days.'
          : '$amount over, shared by $days.';
    }
    final each = formatRupees(perDayAfter);
    return d.isPositive
        ? '$amount unspent: about $each more a day for $days.'
        : '$amount over: about $each less a day for $days.';
  }
}
