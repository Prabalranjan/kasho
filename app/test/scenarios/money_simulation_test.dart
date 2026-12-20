// Money simulator: many synthetic users, months of random activity, money
// rules checked after every action (CEO 2026-12-20: "simulate on your own,
// I don't have 10 other phones").
//
// Every user is set up through the real onboarding (completeOnboarding) on
// a random day, then lives through ~2.5 salary cycles over the real
// database and HomeController: spends from every account, extra money in,
// pay early / on time / late / different, deletes, balance corrections up
// and down, goals and bills added and changed, spending accounts switched,
// leftover decisions, Refresh offers taken, app restarts.
//
// The checks come from the money rules, not from what the app prints:
//   balance    every account equals an independent shadow ledger
//   spent      spent today = the spends made today; left = limit − spent
//   fixed      spending / money in never moves today's limit (ADR-0005)
//   fresh      after a setup change today's limit = a fresh computation;
//              never above it (no stale limit); Refresh offered iff higher
//   rollover   tomorrow starts with exactly what today ended with
//   leftover   a closed cycle's leftover = what it ended with
//   restart    a new controller over the same data shows the same numbers
//   sane       limit ≥ 0, days left within the cycle
//
// Synthetic data only. SIM_USERS / SIM_DAYS / SIM_SEED override the size.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/bills_editor.dart';
import 'package:kasho/app/goals_editor.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

int _env(String name, int fallback) =>
    int.tryParse(Platform.environment[name] ?? '') ?? fallback;

Money _rs(int rupees) => Money.rupees(rupees);

/// One broken rule.
final class Violation {
  Violation(this.rule, this.where, this.detail);
  final String rule;
  final String where;
  final String detail;
  @override
  String toString() => '[$rule] $where: $detail';
}

final class _Sim {
  _Sim(this.seed) : rnd = Random(seed);

  final int seed;
  final Random rnd;
  final violations = <Violation>[];
  final log = <String>[];
  final counts = <String, int>{};

  late KashoDatabase db;
  late KashoServices services;
  late KashoProfile profile;
  late HomeController home;
  late GoalsEditor goals;
  late BillsEditor bills;
  late CalendarDate today;
  var minute = 0;

  /// Shadow balances (a card: what is owed), from our own actions only.
  final shadow = <String, Money>{};
  final kinds = <String, AccountKind>{};

  /// Spends we made today, by entry id.
  var spentToday = Money.zero;
  var _lastAction = 'open';
  String get lastAction => _lastAction;
  set lastAction(String a) {
    _lastAction = a;
    final kind = a
        .split(' ')
        .take(2)
        .join(' ')
        .replaceAll(RegExp(r'[₹\d.,]+'), '#');
    counts[kind] = (counts[kind] ?? 0) + 1;
    dayLog.add(a);
  }

  var salaryPaidForCycle = <CalendarDate>{};

  String get where => 'seed $seed ${today.toString()} after $lastAction';

  /// The day's actions so far (for a violation's story).
  final dayLog = <String>[];

  static String budgetLine(CycleBudget b) =>
      'income ${b.income} carried ${b.carriedOver} bills ${b.fixedCostReserve} '
      'liab ${b.openingLiabilities} goals ${b.goalPlan.totalAllocated} '
      'free ${b.freePool} net ${b.netSpend} overflow ${b.goalOverflow} '
      'extra ${b.extraGoalSaving} released ${b.releasedGoalSurplus} '
      'remaining ${b.remaining}';

  void check(String rule, bool ok, String detail) {
    if (!ok) violations.add(Violation(rule, where, detail));
  }

  DateTime now() {
    minute++;
    final m = 8 * 60 + minute % (14 * 60);
    return DateTime.utc(today.year, today.month, today.day, m ~/ 60, m % 60);
  }

  HomeSnapshot get snap => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => throw StateError('home not ready: $other'),
  };

  void wire() {
    home = services.home(profile, today: () => today, now: now);
    goals = GoalsEditor(
      goals: services.goals,
      today: () => today,
      now: now,
      snapshots: services.snapshots,
    );
    bills = BillsEditor(
      fixedCosts: services.fixedCosts,
      today: () => today,
      now: now,
      snapshots: services.snapshots,
    );
  }

  int between(int lo, int hi) => lo + rnd.nextInt(hi - lo + 1);
  bool chance(double p) => rnd.nextDouble() < p;
  T pick<T>(List<T> xs) => xs[rnd.nextInt(xs.length)];

  Future<void> setUp() async {
    db = openTestDatabase();
    services = KashoServices(db);
    today = CalendarDate(2026, between(1, 12), between(1, 28));
    final salary = _rs(between(15, 300) * 1000);
    final others = [
      for (var i = 0; i < between(0, 2); i++)
        BankAnswer(name: 'Other $i', balance: _rs(between(0, 60) * 500)),
    ];
    final answers = OnboardingAnswers(
      // Sometimes set up on the salary day itself.
      salaryDay: chance(0.2) && today.day <= 28 ? today.day : between(1, 28),
      expectedSalary: salary,
      bankName: 'Main',
      bankBalance: _rs(between(0, 200) * 500),
      cashInHand: _rs(between(0, 40) * 100),
      otherBanks: others,
      card: chance(0.6)
          ? CardAnswer(name: 'Card', owed: _rs(between(0, 40) * 500))
          : null,
      monthlySavings: chance(0.7) ? _rs(between(1, 20) * 500) : Money.zero,
      bills: [
        for (var i = 0; i < between(0, 4); i++)
          BillAnswer(
            name: 'Bill $i',
            maxAmount: _rs(between(1, 40) * 250),
            dueDay: between(1, 28),
          ),
      ],
      salaryAlreadyArrived: chance(0.5),
    );
    profile = await completeOnboarding(services, answers, today: today);
    log.add(
      'setup ${today.toString()} salary ${salary.toString()} on day '
      '${answers.salaryDay}, banks ${1 + others.length}, '
      'card ${answers.card != null}, bills ${answers.bills.length}, '
      'paid ${answers.salaryAlreadyArrived}',
    );
    for (final a in await services.accounts.all()) {
      shadow[a.id] = a.openingBalance;
      kinds[a.id] = a.kind;
    }
    wire();
    await home.refresh();
  }

  List<String> get spendable => [
    for (final a in snap.accounts)
      if (!a.account.isArchived) a.account.id,
  ];

  List<String> get moneyAccounts => [
    for (final id in spendable)
      if (kinds[id] != AccountKind.creditCard) id,
  ];

  void effect(String account, Money amount, TxnDirection d) {
    final card = kinds[account] == AccountKind.creditCard;
    final sign = (d == TxnDirection.debit) != card ? -1 : 1;
    shadow[account] = shadow[account]! + amount.times(sign);
  }

  /// The month's money that is not spent: remaining plus the reserves of
  /// goals still holding money. A released goal's reserve is already back
  /// in remaining (rule 4 of default_budget_engine.dart), so it is not
  /// counted twice.
  static Money held(CycleBudget b) =>
      b.remaining +
      Money.sum([
        for (final a in b.goalPlan.allocations)
          if (!b.releasedByGoal.containsKey(a.goalId)) a.allocated,
      ]);

  Money fresh = Money.zero;

  /// A back-dated spend was added today and nothing re-priced since.
  var backdatedToday = false;

  /// Today's limit as a fresh computation (the day's snapshot forgotten),
  /// then puts the shown limit back.
  Future<Money> freshLimit() async {
    final shown = snap.day.allowance;
    await services.snapshots.forget(today);
    final probe = services.home(profile, today: () => today, now: now);
    await probe.refresh();
    final f = switch (probe.state) {
      HomeReady(:final snapshot) => snapshot.day.allowance,
      final other => throw StateError('probe: $other'),
    };
    probe.dispose();
    await services.snapshots.replace(today, shown);
    return f;
  }

  Future<void> checkAll({
    bool repriced = false,
    Money? fixedAt,
    (Money, Money)? remainingMoved,
    Money? remainingBefore,
  }) async {
    final s = snap;
    final d = s.day;
    // Money conservation, independent of the engine's own numbers: a spend
    // of X takes exactly X off the month's money, money in or a refund adds
    // exactly X, an own-account move nothing (BLUEPRINT §4.1 effect table;
    // §4.2 "Remaining = free pool − spends + refunds"). The month's money is
    // remaining + this cycle's goal reserves: while goals are underfunded,
    // money in fills them first (§4.2 shortfall rule, "Free pool = income −
    // fixed costs − goal reserves"), so it may land in a reserve rather than
    // in remaining, but never vanish, and never lowers remaining.
    if (remainingMoved case (final before, final by)) {
      final remBefore = remainingBefore!;
      final now = held(s.budget);
      check(
        'conserve',
        now == before + by,
        'remaining+goals $before → $now, expected change $by',
      );
      if (by.isPositive) {
        check(
          'conserve',
          s.budget.remaining >= remBefore,
          'money in lowered remaining $remBefore → ${s.budget.remaining}',
        );
      }
    }
    check('sane', !d.allowance.isNegative, 'limit ${d.allowance}');
    check(
      'sane',
      d.daysLeft >= 1 && d.daysLeft <= s.cycle.lengthInDays,
      'days left ${d.daysLeft}',
    );
    check(
      'spent',
      d.spentToday == spentToday,
      'app ${d.spentToday} vs made $spentToday',
    );
    check(
      'spent',
      d.leftToday == d.allowance - d.spentToday,
      'left ${d.leftToday} ≠ ${d.allowance} − ${d.spentToday}',
    );
    for (final a in s.accounts) {
      final want = shadow[a.account.id];
      if (want == null) continue;
      check(
        'balance',
        a.balance == want,
        '${a.account.name} app ${a.balance} vs ledger $want',
      );
    }
    if (fixedAt != null) {
      check(
        'fixed',
        d.allowance == fixedAt,
        'limit moved $fixedAt → ${d.allowance}',
      );
    }
    final f = await freshLimit();
    if (repriced) {
      check(
        'fresh',
        d.allowance == f,
        'after re-price ${d.allowance}, fresh $f',
      );
    }
    // A spend dated earlier in the cycle (a late alert) lowers the money at
    // day start, but spending never re-prices today (ADR-0005 amendment
    // 2026-12-18): today's limit may sit above the fresh number until the
    // next setup change or tomorrow. Any other way of being above it is a
    // stale limit.
    if (repriced) backdatedToday = false;
    if (!backdatedToday) {
      check('fresh', d.allowance <= f, 'stale limit ${d.allowance} > fresh $f');
    }
    final offered = f - d.allowance >= _rs(1);
    check(
      'fresh',
      offered == (s.raiseTo != null),
      'fresh $f limit ${d.allowance} raiseTo ${s.raiseTo}',
    );
  }

  Future<void> restartCheck() async {
    final before = snap;
    home.dispose();
    services = KashoServices(db);
    wire();
    await home.refresh();
    final after = snap;
    lastAction = 'restart';
    check(
      'restart',
      after.day.allowance == before.day.allowance &&
          after.day.spentToday == before.day.spentToday &&
          after.budget.remaining == before.budget.remaining &&
          after.budget.freePool == before.budget.freePool,
      'limit ${before.day.allowance}→${after.day.allowance} '
          'spent ${before.day.spentToday}→${after.day.spentToday} '
          'remaining ${before.budget.remaining}→${after.budget.remaining}',
    );
  }

  // --- actions ------------------------------------------------------------

  Future<void> spend() async {
    final acct = pick(spendable);
    final amt = Money.paise(between(1, 3000) * 100 + (chance(0.2) ? 45 : 0));
    lastAction = 'spend $amt from $acct';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    await home.addSpend(amount: amt, accountId: acct);
    effect(acct, amt, TxnDirection.debit);
    spentToday += amt;
    await checkAll(
      fixedAt: before,
      remainingMoved: (rem.$1, -amt),
      remainingBefore: rem.$2,
    );
  }

  /// A spend dated a day or two back (a late bank alert), inside this
  /// cycle and tracking: today's limit and spent today stay as they are
  /// (ADR-0005), the month's money drops by exactly the amount. Dates in a
  /// closed cycle are frozen (ADR-0010 §7, B-16), so they are not tried.
  Future<void> backdatedSpend() async {
    final day = today.addDays(-between(1, 2));
    if (!snap.cycle.contains(day) || day.isBefore(profile.trackingStart)) {
      return;
    }
    final acct = pick(spendable);
    final amt = _rs(between(1, 2000));
    lastAction = 'back-dated spend $amt on $day from $acct';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    await home.addSpend(
      amount: amt,
      accountId: acct,
      paidAt: DateTime.utc(day.year, day.month, day.day, 13),
    );
    effect(acct, amt, TxnDirection.debit);
    backdatedToday = true;
    await checkAll(
      fixedAt: before,
      remainingMoved: (rem.$1, -amt),
      remainingBefore: rem.$2,
    );
  }

  Future<void> extraIncome() async {
    final acct = pick(moneyAccounts);
    final amt = _rs(between(1, 200) * 50);
    lastAction = 'money in $amt to $acct';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    await home.addIncome(amount: amt, accountId: acct, isSalary: false);
    effect(acct, amt, TxnDirection.credit);
    await checkAll(
      fixedAt: before,
      remainingMoved: (rem.$1, amt),
      remainingBefore: rem.$2,
    );
  }

  Future<void> salary({bool early = false}) async {
    final amt = chance(0.7)
        ? profile.expectedSalary
        : profile.expectedSalary + _rs(between(-5, 10) * 1000);
    if (!amt.isPositive) return;
    lastAction = '${early ? 'early ' : ''}salary $amt';
    final before = snap.day.allowance;
    await home.addIncome(
      amount: amt,
      accountId: OnboardingIds.bank,
      isSalary: true,
    );
    effect(OnboardingIds.bank, amt, TxnDirection.credit);
    await checkAll(fixedAt: before);
  }

  Future<void> delete() async {
    final mine = [
      for (final t in snap.todayEntries)
        if (t.source == TxnSource.manual &&
            (t.type == TxnType.spend ||
                t.type == TxnType.income ||
                t.type == TxnType.salary))
          t,
    ];
    if (mine.isEmpty) return;
    final t = pick(mine);
    lastAction = 'delete ${t.type.name} ${t.amount}';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    await home.deleteEntry(t.id);
    effect(
      t.accountId,
      t.amount,
      t.direction == TxnDirection.debit
          ? TxnDirection.credit
          : TxnDirection.debit,
    );
    if (t.type == TxnType.spend) spentToday -= t.amount;
    await checkAll(
      fixedAt: t.type == TxnType.spend ? before : null,
      repriced: t.type != TxnType.spend,
      remainingMoved: switch (t.type) {
        TxnType.spend => (rem.$1, t.amount),
        TxnType.income => (rem.$1, -t.amount),
        _ => null,
      },
      remainingBefore: rem.$2,
    );
  }

  Future<void> correct() async {
    final acct = pick(spendable);
    final cur = shadow[acct]!;
    var target = cur + _rs(between(-40, 40) * 100);
    if (target.isNegative) target = Money.zero;
    final lower = kinds[acct] == AccountKind.creditCard
        ? target > cur
        : target < cur;
    lastAction = 'correct $acct $cur → $target';
    final before = snap.day.allowance;
    final undo = await home.correctBalance(acct, target);
    if (undo != null) {
      lastUndo = undo;
      lastUndoAccount = acct;
      lastUndoChange = target - cur;
    }
    shadow[acct] = target;
    await checkAll(
      repriced: lower,
      fixedAt: lower || target == cur ? null : before,
    );
  }

  Future<void> addGoal() async {
    final byDate = chance(0.5);
    lastAction = 'add goal';
    await goals.addGoal(
      name: 'G$minute',
      amount: _rs(between(1, 60) * 500),
      deadline: byDate ? today.addDays(between(10, 200)) : null,
    );
    await home.refresh();
    await checkAll(repriced: true);
  }

  Future<void> changeGoal() async {
    final all = await goals.savingsGoals();
    if (all.isEmpty) return;
    final g = pick(all);
    lastAction = 'change goal ${g.id}';
    await goals.updateGoal(
      g,
      name: g.name,
      amount: _rs(between(1, 60) * 500),
      deadline: g.deadline == null || !g.deadline!.isAfter(today)
          ? g.deadline == null
                ? null
                : today.addDays(30)
          : g.deadline,
    );
    await home.refresh();
    await checkAll(repriced: true);
  }

  Future<void> billChange() async {
    final active = await bills.bills();
    if (active.isNotEmpty && chance(0.3)) {
      final b = pick(active);
      lastAction = 'remove bill ${b.name}';
      await bills.removeBill(b);
    } else if (active.isNotEmpty && chance(0.5)) {
      final b = pick(active);
      lastAction = 'change bill ${b.name}';
      await bills.saveBill(
        id: b.id,
        name: b.name,
        maxAmount: _rs(between(1, 40) * 250),
        dueDay: b.dueDayOfMonth,
      );
    } else {
      lastAction = 'add bill';
      await bills.saveBill(
        name: 'B$minute',
        maxAmount: _rs(between(1, 40) * 250),
        dueDay: between(1, 28),
      );
    }
    await home.refresh();
    await checkAll(repriced: true);
  }

  Future<void> toggleSpending() async {
    final others = [
      for (final a in snap.accounts)
        if (a.account.id.startsWith(OnboardingIds.otherBankPrefix)) a,
    ];
    if (others.isEmpty) return;
    final a = pick(others);
    final on = chance(0.5);
    lastAction = 'spending ${a.account.id} $on';
    await home.setForSpending(a.account.id, on: on);
    await checkAll(repriced: true);
  }

  /// Undo of the last balance correction: re-prices today both ways
  /// (ADR-0005 amendment 2026-12-18 "Undo of any correction").
  Future<void> Function()? lastUndo;
  String? lastUndoAccount;
  Money? lastUndoChange;

  Future<void> undoCorrection() async {
    final undo = lastUndo;
    if (undo == null) return;
    lastAction = 'undo correction $lastUndoAccount';
    lastUndo = null;
    await undo();
    shadow[lastUndoAccount!] = shadow[lastUndoAccount!]! - lastUndoChange!;
    await checkAll(repriced: true);
  }

  LedgerTransaction _txn(
    String account,
    Money amount,
    TxnDirection d,
    TxnType type, {
    String? pair,
    String? refundOf,
    String? fixedCost,
  }) {
    final at = now();
    return LedgerTransaction(
      id: 'sim-${at.microsecondsSinceEpoch}-$minute-$account',
      accountId: account,
      amount: amount,
      direction: d,
      type: type,
      date: today,
      timestamp: at,
      source: TxnSource.manual,
      transferPairId: pair,
      refundOfId: refundOf,
      fixedCostId: fixedCost,
    );
  }

  /// Own-account move (ATM, card bill payment): never spending (§4.1).
  Future<void> transfer() async {
    final from = pick(moneyAccounts);
    final to = pick(spendable.where((id) => id != from).toList()..add(from));
    if (to == from) return;
    final amt = _rs(between(1, 100) * 100);
    lastAction = 'transfer $amt $from → $to';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    final out = _txn(from, amt, TxnDirection.debit, TxnType.transfer);
    final inn = _txn(
      to,
      amt,
      TxnDirection.credit,
      TxnType.transfer,
      pair: out.id,
    );
    await services.transactions.upsert(out);
    await services.transactions.upsert(inn);
    await home.refresh();
    effect(from, amt, TxnDirection.debit);
    effect(to, amt, TxnDirection.credit);
    await checkAll(
      fixedAt: before,
      remainingMoved: (rem.$1, Money.zero),
      remainingBefore: rem.$2,
    );
  }

  /// A refund of (part of) one of today's spends: undoes spending, never
  /// re-prices today (ADR-0005 amendment), comes off spent today.
  Future<void> refund() async {
    final spends = [
      for (final t in snap.todayEntries)
        if (t.type == TxnType.spend && t.source == TxnSource.manual) t,
    ];
    if (spends.isEmpty) return;
    final t = pick(spends);
    final amt = Money.max(
      t.amount.floorDiv(between(1, 3)).floorToRupee(),
      _rs(1),
    );
    if (amt > t.amount) return;
    final acct = t.accountId;
    lastAction = 'refund $amt of ${t.amount} to $acct';
    final before = snap.day.allowance;
    final rem = (held(snap.budget), snap.budget.remaining);
    await services.transactions.upsert(
      _txn(acct, amt, TxnDirection.credit, TxnType.refund, refundOf: t.id),
    );
    await home.refresh();
    effect(acct, amt, TxnDirection.credit);
    spentToday -= amt;
    await checkAll(
      fixedAt: before,
      remainingMoved: (rem.$1, amt),
      remainingBefore: rem.$2,
    );
  }

  /// A bill paid (below, at or above its maximum): never a spend (§4.2).
  Future<void> payBill() async {
    final active = await bills.bills();
    if (active.isEmpty) return;
    final b = pick(active);
    final acct = pick(moneyAccounts);
    final amt = _rs(between(1, 45) * 250);
    lastAction = 'pay bill ${b.name} $amt (max ${b.maxAmount}) from $acct';
    final before = snap.day.allowance;
    await services.transactions.upsert(
      _txn(
        acct,
        amt,
        TxnDirection.debit,
        TxnType.fixedCostPayment,
        fixedCost: b.id,
      ),
    );
    await home.refresh();
    effect(acct, amt, TxnDirection.debit);
    await checkAll(fixedAt: before);
  }

  Future<void> removeGoal() async {
    final all = await goals.savingsGoals();
    if (all.isEmpty) return;
    final g = pick(all);
    lastAction = 'remove goal ${g.id}';
    await goals.remove(g);
    await home.refresh();
    await checkAll(repriced: true);
    if (chance(0.3)) {
      lastAction = 'restore goal ${g.id}';
      await goals.restore(g);
      await home.refresh();
      await checkAll(repriced: true);
    }
  }

  Future<void> yearlyBill() async {
    lastAction = 'yearly bill';
    await goals.saveYearlyBill(
      name: 'Y$minute',
      amount: _rs(between(1, 40) * 250),
      renewsOn: today.addDays(between(0, 360)),
    );
    await home.refresh();
    await checkAll(repriced: true);
  }

  Future<void> raise() async {
    if (snap.raiseTo == null) return;
    lastAction = 'refresh raise';
    await home.applyRaise();
    await checkAll(repriced: true);
  }

  Future<void> leftovers() async {
    for (final p in snap.pendingLeftovers) {
      final targets = await home.leftoverGoals();
      final LeftoverDecision decision;
      if (targets.isNotEmpty && chance(0.4)) {
        decision = LeftoverToGoal(pick(targets).id);
      } else if (targets.isNotEmpty && chance(0.3) && p.leftover.isPositive) {
        decision = LeftoverSplit(
          goalId: pick(targets).id,
          toGoal: p.leftover.floorDiv(2).floorToRupee(),
        );
      } else {
        decision = const LeftoverCarryOver();
      }
      lastAction = 'leftover ${p.leftover} ${decision.runtimeType}';
      await home.decideLeftover(p, decision);
      await checkAll(repriced: true);
    }
  }

  // --- the run ------------------------------------------------------------

  Future<void> run(int days) async {
    await setUp();
    await checkAll(repriced: true);
    Money? lastRemaining;
    Cycle? lastCycle;
    CycleBudget? lastBudget;
    Money? lastAllowance;
    Money? lastSpent;
    var lastDayLog = <String>[];
    for (var day = 0; day < days; day++) {
      if (day > 0) {
        today = today.addDays(1);
        spentToday = Money.zero;
        lastDayLog = [...dayLog];
        lastUndo = null;
        backdatedToday = false;
        dayLog.clear();
        lastAction = 'new day';
        await home.opened();
        final s = snap;
        // History shows a past day as it was: its limit as shown that day
        // and what was spent (CEO 2026-12-16), also across a cycle close.
        final past = await home.pastDay(today.addDays(-1));
        if (past != null && lastAllowance != null) {
          check(
            'history',
            past.limit == lastAllowance && past.spent == lastSpent,
            'yesterday showed $lastAllowance spent $lastSpent, history says '
                '${past.limit} spent ${past.spent}',
          );
        }
        if (lastCycle != null && s.cycle == lastCycle) {
          // The only overnight change the rules allow: from the day after a
          // by-date goal's deadline its unused envelope is free money again
          // (BLUEPRINT §4.2 "after the deadline, release the unused part";
          // default_budget_engine.dart rule 4, A-16/A-18/A-25). So exactly
          // the newly released envelopes may be added, and only for goals
          // whose deadline was yesterday.
          final yesterday = today.addDays(-1);
          final byId = {for (final g in await services.goals.all()) g.id: g};
          final newly = [
            for (final id in s.budget.releasedByGoal.keys)
              if (!lastBudget!.releasedByGoal.containsKey(id)) id,
          ];
          for (final id in newly) {
            check(
              'rollover',
              byId[id]?.deadline == yesterday,
              'goal $id released on $today, deadline ${byId[id]?.deadline}',
            );
          }
          final released =
              s.budget.releasedGoalSurplus - lastBudget!.releasedGoalSurplus;
          check(
            'rollover',
            s.day.remainingAtDayStart == lastRemaining! + released,
            'ended with $lastRemaining, starts with '
                '${s.day.remainingAtDayStart}\n      was ${budgetLine(lastBudget)}'
                '\n      now ${budgetLine(s.budget)}\n      day: $lastDayLog',
          );
        } else if (lastCycle != null) {
          // Leftover = remaining at the end of the cycle (ADR-0010 §6), plus
          // the unused envelope of a by-date goal whose deadline is the
          // cycle's last day: it is released at close, judged as of the day
          // after (ADR-0010 §5). The envelope is worked out here from the
          // carried balance and this cycle's reserve (the simulator never
          // spends from or deposits to a goal).
          final saved = await services.goals.balancesBefore(lastCycle.start);
          final byId = {for (final g in await services.goals.all()) g.id: g};
          var atClose = Money.zero;
          for (final a in lastBudget!.goalPlan.allocations) {
            if (byId[a.goalId]?.deadline == lastCycle.end &&
                !lastBudget.releasedByGoal.containsKey(a.goalId)) {
              atClose += Money.max(
                (saved[a.goalId] ?? Money.zero) + a.allocated,
                Money.zero,
              );
            }
          }
          final leftover = lastRemaining! + atClose;
          final closed = [
            for (final p in s.pendingLeftovers)
              if (p.cycle == lastCycle) p,
          ];
          if (closed.isNotEmpty) {
            check(
              'leftover',
              closed.single.leftover == leftover,
              'cycle ended with $lastRemaining (+$atClose released at close), '
                  'leftover ${closed.single.leftover}',
            );
          } else {
            // Nothing waiting: zero or overspent, carried over on its own
            // (ADR-0010 §6).
            check(
              'leftover',
              !leftover.isPositive && s.budget.carriedOver == leftover,
              'cycle ended with $lastRemaining (+$atClose released at close), '
                  'carried ${s.budget.carriedOver}, nothing pending',
            );
          }
        }
        await checkAll(repriced: true);
      }
      // Pay: around the salary day, once per cycle, sometimes late/early.
      final cycle = snap.cycle;
      final offset = cycle.start.daysUntil(today);
      if (!salaryPaidForCycle.contains(cycle.start) &&
          today.isAfter(profile.trackingStart) &&
          (offset == 0 && chance(0.6) || offset > 0 && chance(0.35))) {
        salaryPaidForCycle.add(cycle.start);
        await salary();
      }
      // Early pay for the next cycle, once this one is paid (B-02: a salary
      // funds the next cycle when its own cycle is already paid).
      final next = cycle.end.addDays(1);
      final thisPaid =
          salaryPaidForCycle.contains(cycle.start) ||
          (profile.firstCycleAlreadyPaid &&
              cycle.contains(profile.trackingStart));
      if (thisPaid &&
          !salaryPaidForCycle.contains(next) &&
          today.daysUntil(cycle.end) < 4 &&
          chance(0.15)) {
        salaryPaidForCycle.add(next);
        await salary(early: true);
      }
      await leftovers();
      final n = between(0, 5);
      for (var i = 0; i < n; i++) {
        final r = rnd.nextDouble();
        if (r < 0.45) {
          await spend();
        } else if (r < 0.51) {
          await extraIncome();
        } else if (r < 0.58) {
          await delete();
        } else if (r < 0.64) {
          await correct();
        } else if (r < 0.66) {
          await undoCorrection();
        } else if (r < 0.69) {
          await addGoal();
        } else if (r < 0.71) {
          await changeGoal();
        } else if (r < 0.72) {
          await removeGoal();
        } else if (r < 0.73) {
          await yearlyBill();
        } else if (r < 0.77) {
          await billChange();
        } else if (r < 0.80) {
          await toggleSpending();
        } else if (r < 0.84) {
          await transfer();
        } else if (r < 0.87) {
          await refund();
        } else if (r < 0.90) {
          await payBill();
        } else if (r < 0.92) {
          await backdatedSpend();
        } else {
          await raise();
        }
      }
      if (chance(0.15)) await restartCheck();
      lastRemaining = snap.budget.remaining;
      lastAllowance = snap.day.allowance;
      lastSpent = snap.day.spentToday;
      lastCycle = snap.cycle;
      lastBudget = snap.budget;
    }
  }
}

void main() {
  final users = _env('SIM_USERS', 12);
  final days = _env('SIM_DAYS', 75);
  final first = _env('SIM_SEED', 1);

  test('money simulator: $users users × $days days', () async {
    final all = <Violation>[];
    final counts = <String, int>{};
    for (var seed = first; seed < first + users; seed++) {
      final sim = _Sim(seed);
      try {
        await sim.run(days);
      } on Object catch (e, st) {
        all.add(
          Violation(
            'crash',
            sim.where,
            '$e\n${st.toString().split('\n').take(6).join('\n')}',
          ),
        );
      } finally {
        await sim.db.close();
      }
      if (sim.violations.isNotEmpty) {
        // ignore: avoid_print
        print('seed $seed: ${sim.log.join(' | ')}');
      }
      all.addAll(sim.violations);
      for (final e in sim.counts.entries) {
        counts[e.key] = (counts[e.key] ?? 0) + e.value;
      }
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // ignore: avoid_print
    print('actions: ${top.map((e) => '${e.key} ${e.value}').join(', ')}');
    final byRule = <String, List<Violation>>{};
    for (final v in all) {
      (byRule[v.rule] ??= []).add(v);
    }
    for (final MapEntry(:key, :value) in byRule.entries) {
      // ignore: avoid_print
      print('== $key: ${value.length}');
      for (final v in value.take(6)) {
        // ignore: avoid_print
        print('   $v');
      }
    }
    expect(all, isEmpty, reason: '${all.length} money rule violations');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
