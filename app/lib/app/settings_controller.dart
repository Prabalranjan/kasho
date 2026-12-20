/// Changing setup after the fact (BLUEPRINT §6; WP 1b-06): bills, accounts
/// (including a credit card and what is owed on it), the salary amount and
/// the purse's voice.
///
/// Nothing is ever deleted: removed bills are switched off, so history that
/// points at them stays intact (foreign keys, ADR-0010 summaries).
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/cycle.dart';
import '../domain/budget/salary_cycle_calendar.dart';
import '../domain/ledger/ledger.dart';
import '../domain/persona/persona.dart';
import 'bills_editor.dart';
import 'budget_input_assembler.dart';
import 'goals_editor.dart';
import 'home_controller.dart';
import 'kasho_services.dart';
import 'kasho_settings.dart';

/// Reads and changes the setup.
final class SettingsController {
  /// Creates the controller.
  SettingsController({
    required this.services,
    required this.today,
    required this.now,
    this.home,
  });

  /// Home, to re-price today after an account change and say how the
  /// limit moved (ADR-0005 amendment); null: home picks it up on its next
  /// load.
  final HomeController? home;

  /// Storage.
  final KashoServices services;

  /// Today's date.
  final CalendarDate Function() today;

  /// Current instant (ids).
  final DateTime Function() now;

  int _seq = 0;

  /// Goals and yearly-bill pots (CEO 2026-12-16).
  late final GoalsEditor goals = GoalsEditor(
    goals: services.goals,
    today: today,
    now: now,
    snapshots: services.snapshots,
  );

  String _newId(String prefix) =>
      '$prefix-${now().microsecondsSinceEpoch}-${_seq++}';

  /// Monthly bills (shared with Menu → Bills & subscriptions).
  late final BillsEditor billsEditor = BillsEditor(
    fixedCosts: services.fixedCosts,
    today: today,
    now: now,
    snapshots: services.snapshots,
  );

  /// See [BillsEditor.bills].
  Future<List<FixedCost>> bills() => billsEditor.bills();

  /// See [BillsEditor.saveBill].
  Future<void> saveBill({
    required String name,
    required Money maxAmount,
    required int dueDay,
    Money? minAmount,
    String? id,
  }) => billsEditor.saveBill(
    name: name,
    maxAmount: maxAmount,
    dueDay: dueDay,
    minAmount: minAmount,
    id: id,
  );

  /// See [BillsEditor.removeBill].
  Future<void> removeBill(FixedCost bill) => billsEditor.removeBill(bill);

  /// Accounts in use, not archived (BLUEPRINT §4.3).
  Future<List<Account>> accounts() async => [
    for (final a in await services.accounts.all())
      if (!a.isArchived) a,
  ];

  /// Adds an account as of today (BLUEPRINT §4.3 mixed accounts).
  ///
  /// For [AccountKind.creditCard], [balance] is the amount **owed** now: it
  /// is set aside from this month's free money once, because those swipes
  /// were never counted (BLUEPRINT §4.2 opening liability). Later card bill
  /// payments are transfers. [forSpending] uses a bank, cash or wallet
  /// balance for daily spending (`usedForSpending`). In the first month,
  /// [movedIn] is the part of [balance] that came from accounts Kasho
  /// already counts (B-63); it counts once. Re-prices today at once
  /// (ADR-0005 amendment, B-64). Throws [ArgumentError] for an empty name,
  /// a negative balance, or [movedIn] below 0 or above [balance].
  Future<Account> addAccount({
    required String name,
    required AccountKind kind,
    required Money balance,
    int? billDay,
    int? dueDay,
    bool forSpending = false,
    Money movedIn = Money.zero,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (balance.isNegative) throw ArgumentError.value(balance, 'balance');
    checkMovedIn(movedIn, balance);
    final account = Account(
      id: _newId(kind.name),
      name: name.trim(),
      kind: kind,
      openingBalance: balance,
      openedOn: today(),
      billDay: billDay,
      dueDay: dueDay,
    );
    await services.accounts.upsert(account);
    if (kind != AccountKind.creditCard) {
      await services.settings.setSpendingAccount(account.id, on: forSpending);
      if (forSpending &&
          movedIn.isPositive &&
          asksMovedIn(account, (await profile()).trackingStart)) {
        await services.settings.setFirstMonthMovedIn(account.id, movedIn);
      }
    }
    await services.snapshots.forget(today());
    await home?.refresh();
    return account;
  }

  /// True while today is in the first month funded by the balances entered
  /// at setup and after the setup day, when the moved-in question is asked
  /// of a new account (B-63; an account added on the setup day is part of
  /// setup).
  Future<bool> inFirstMonth() async {
    final p = await profile();
    final calendar = SalaryCycleCalendar(salaryDay: p.salaryDay);
    return today().isAfter(p.trackingStart) &&
        firstMonthFromBalances(
          p.trackingStart,
          calendar,
          calendar.cycleContaining(today()),
        );
  }

  /// The saved profile (BLUEPRINT §6). Throws [StateError] if setup never
  /// finished (Settings is only reachable after it).
  Future<KashoProfile> profile() async {
    final p = await services.settings.load();
    if (p == null) throw StateError('setup not finished');
    return p;
  }

  /// Changes the expected salary and/or the purse's voice. The salary day
  /// can't change yet: it re-cuts every cycle boundary (backlog B-20).
  Future<KashoProfile> updateProfile({
    Money? expectedSalary,
    PersonaSettings? persona,
  }) async {
    final p = await profile();
    final updated = KashoProfile(
      salaryDay: p.salaryDay,
      expectedSalary: expectedSalary ?? p.expectedSalary,
      trackingStart: p.trackingStart,
      firstCycleAlreadyPaid: p.firstCycleAlreadyPaid,
      persona: persona ?? p.persona,
      displayName: p.displayName,
      birthday: p.birthday,
    );
    await services.settings.save(updated);
    return updated;
  }
}
