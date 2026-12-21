/// First-run setup: turns onboarding answers into accounts, bills, a savings
/// goal and the saved profile (BLUEPRINT §6 onboarding, §4.2).
library;

import 'package:drift/drift.dart';

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../data/database/kasho_database.dart';
import '../domain/budget/cycle.dart';
import '../domain/goals/goal.dart';
import '../domain/ledger/ledger.dart';
import '../domain/persona/persona.dart';
import 'kasho_services.dart';
import 'kasho_settings.dart';

/// How often a bill repeats (ui-direction §8, ADR-0011).
enum BillFrequency {
  /// Every month: a fixed cost.
  monthly,

  /// Every 3 months: set aside monthly until the next renewal.
  quarterly,

  /// Once a year: set aside monthly until renewal (sinking fund).
  yearly,
}

/// A bill entered during setup (rent, EMI, subscription;
/// BLUEPRINT §4.2 fixed costs, ADR-0011 for non-monthly bills).
final class BillAnswer {
  /// Creates a bill.
  const BillAnswer({
    required this.name,
    required this.maxAmount,
    required this.dueDay,
    this.minAmount,
    this.frequency = BillFrequency.monthly,
    this.renewalMonth,
  });

  /// How often it repeats.
  final BillFrequency frequency;

  /// For quarterly/yearly bills: a month it renews in (1–12).
  final int? renewalMonth;

  /// Display name.
  final String name;

  /// Highest expected amount (what gets reserved, BLUEPRINT §4.2).
  final Money maxAmount;

  /// Lowest expected amount; defaults to [maxAmount] (a fixed bill).
  final Money? minAmount;

  /// Day of month it is debited.
  final int dueDay;
}

/// A credit card entered during setup (BLUEPRINT §4.2 opening liability).
final class CardAnswer {
  /// Creates a card.
  const CardAnswer({required this.name, required this.owed, this.dueDay});

  /// Card name, e.g. "HDFC Card".
  final String name;

  /// Amount owed right now (set aside this month).
  final Money owed;

  /// Bill due day.
  final int? dueDay;
}

/// Another bank account used for spending (CEO 2026-12-18).
final class BankAnswer {
  /// Creates an account.
  const BankAnswer({required this.name, required this.balance});

  /// Bank name, e.g. "TMB".
  final String name;

  /// Its balance right now.
  final Money balance;
}

/// Everything the setup screen asks (BLUEPRINT §6 onboarding).
final class OnboardingAnswers {
  /// Creates answers.
  const OnboardingAnswers({
    required this.salaryDay,
    required this.expectedSalary,
    required this.bankName,
    required this.bankBalance,
    required this.salaryAlreadyArrived,
    this.cashInHand = Money.zero,
    this.monthlySavings = Money.zero,
    this.bills = const [],
    this.persona = const PersonaSettings(),
    this.displayName,
    this.birthday,
    this.card,
    this.otherBanks = const [],
  });

  /// Bank accounts besides the salary account, also used for spending.
  final List<BankAnswer> otherBanks;

  /// What the purse calls the user.
  final String? displayName;

  /// Birthday (greetings only).
  final Birthday? birthday;

  /// Credit card, if any.
  final CardAnswer? card;

  /// Day of month salary is credited.
  final int salaryDay;

  /// Monthly salary.
  final Money expectedSalary;

  /// Main bank account name, e.g. "HDFC".
  final String bankName;

  /// Its balance right now.
  final Money bankBalance;

  /// Cash in the wallet right now (D5); zero means no cash account.
  final Money cashInHand;

  /// "Has this month's salary already arrived?" (B-02).
  final bool salaryAlreadyArrived;

  /// Amount to save every month (a recurring goal, priority 1); zero skips.
  final Money monthlySavings;

  /// Monthly bills.
  final List<BillAnswer> bills;

  /// Purse voice and language.
  final PersonaSettings persona;
}

/// Stable ids for what setup creates (BLUEPRINT §6 onboarding).
abstract final class OnboardingIds {
  /// Main bank account.
  static const bank = 'bank-main';

  /// Cash wallet.
  static const cash = 'cash';

  /// Monthly savings goal.
  static const savings = 'goal-savings';

  /// Credit card entered at setup.
  static const card = 'card-main';

  /// Prefix of the savings pots behind quarterly/yearly bills.
  static const billFundPrefix = 'billfund-';

  /// Prefix of the other bank accounts entered at setup.
  static const otherBankPrefix = 'bank-other-';

  /// Accounts whose setup balance funds the first month.
  static const setupAccounts = {bank, cash};
}

/// True when [id] is a yearly-bill pot's (ADR-0011,
/// [OnboardingIds.billFundPrefix]). Pots count as bills for the level the
/// goal sheet keeps safe (B-07, B-167, decision log 2026-12-22).
bool isBillPotId(String id) => id.startsWith(OnboardingIds.billFundPrefix);

/// Whether [account] is for daily spending: its balance funds the first
/// month's limit and counts in home's total. [choices] are the user's
/// switches (`KashoSettings.spendingAccounts`); without one, the accounts
/// entered at setup are in and accounts added later are a cushion. Never a
/// credit card: what is owed on it is not money to spend.
bool usedForSpending(Account account, Map<String, bool> choices) =>
    account.kind != AccountKind.creditCard &&
    !account.isArchived &&
    (choices[account.id] ??
        (OnboardingIds.setupAccounts.contains(account.id) ||
            account.id.startsWith(OnboardingIds.otherBankPrefix)));

/// Saves [answers] as of [today] and returns the profile (BLUEPRINT §6).
///
/// Everything is written in one database transaction (BLUEPRINT §6), so an
/// interrupted setup leaves nothing behind and simply runs again. Throws
/// [ArgumentError] for invalid answers before anything is written.
Future<KashoProfile> completeOnboarding(
  KashoServices services,
  OnboardingAnswers answers, {
  required CalendarDate today,
}) async {
  if (answers.bankName.trim().isEmpty) {
    throw ArgumentError.value(answers.bankName, 'bankName', 'is empty');
  }
  if (answers.bankBalance.isNegative || answers.cashInHand.isNegative) {
    throw ArgumentError('balances cannot be negative');
  }
  for (final b in answers.otherBanks) {
    if (b.name.trim().isEmpty || b.balance.isNegative) {
      throw ArgumentError.value(b.name, 'otherBanks', 'invalid account');
    }
  }
  final card = answers.card;
  if (card != null && (card.name.trim().isEmpty || card.owed.isNegative)) {
    throw ArgumentError.value(card.name, 'card', 'invalid card');
  }
  for (final b in answers.bills) {
    if (b.frequency != BillFrequency.monthly &&
        (b.renewalMonth == null ||
            b.renewalMonth! < 1 ||
            b.renewalMonth! > 12)) {
      throw ArgumentError.value(b.name, 'bills', 'renewal month needed');
    }
    final min = b.minAmount ?? b.maxAmount;
    if (b.name.trim().isEmpty ||
        !b.maxAmount.isPositive ||
        min.isNegative ||
        min > b.maxAmount ||
        b.dueDay < 1 ||
        b.dueDay > 31) {
      throw ArgumentError.value(b.name, 'bills', 'invalid bill');
    }
  }
  if (answers.salaryDay < 1 || answers.salaryDay > 31) {
    throw ArgumentError.value(answers.salaryDay, 'salaryDay', 'must be 1–31');
  }
  if (!answers.expectedSalary.isPositive) {
    throw ArgumentError.value(answers.expectedSalary, 'expectedSalary');
  }
  final profile = KashoProfile(
    salaryDay: answers.salaryDay,
    expectedSalary: answers.expectedSalary,
    trackingStart: today,
    firstCycleAlreadyPaid: answers.salaryAlreadyArrived,
    persona: answers.persona,
    displayName: answers.displayName,
    birthday: answers.birthday,
  );

  // One transaction: an interrupted setup leaves nothing behind, and a
  // second run starts clean (review finding: stale bills/cash/goal).
  await services.db.transaction(() async {
    await _clearPreviousSetup(services);
    await _write(services, answers, profile, today);
  });
  return profile;
}

/// Retires what an earlier setup created without deleting it: transactions
/// and closed cycles may refer to those rows (foreign keys), so bills are
/// deactivated, the savings goal cancelled and the cash wallet archived.
/// [_write] re-activates whatever the new answers still include.
Future<void> _clearPreviousSetup(KashoServices services) async {
  final db = services.db;
  await (db.update(db.fixedCosts)..where((c) => c.id.like('bill-%'))).write(
    const FixedCostsCompanion(isActive: Value(false)),
  );
  await (db.update(db.goals)..where((g) => g.id.equals(OnboardingIds.savings)))
      .write(const GoalsCompanion(status: Value(GoalStatus.cancelled)));
  await (db.update(db.accounts)..where(
        (a) =>
            a.id.isIn([OnboardingIds.cash, OnboardingIds.card]) |
            a.id.like('${OnboardingIds.otherBankPrefix}%'),
      ))
      .write(const AccountsCompanion(isArchived: Value(true)));
  await (db.update(db.goals)
        ..where((g) => g.id.like('${OnboardingIds.billFundPrefix}%')))
      .write(const GoalsCompanion(status: Value(GoalStatus.cancelled)));
}

Future<void> _write(
  KashoServices services,
  OnboardingAnswers answers,
  KashoProfile profile,
  CalendarDate today,
) async {
  await services.accounts.upsert(
    Account(
      id: OnboardingIds.bank,
      name: answers.bankName.trim(),
      kind: AccountKind.bank,
      openingBalance: answers.bankBalance,
      openedOn: today,
    ),
  );
  // Fresh ids on every setup: reusing a position-based id would bring an
  // earlier setup's archived bank back, with its transactions, learned
  // capture hints and daily-spending switch, under another bank's name.
  final db = services.db;
  final earlierOthers = await (db.select(
    db.accounts,
  )..where((a) => a.id.like('${OnboardingIds.otherBankPrefix}%'))).get();
  for (final (i, b) in answers.otherBanks.indexed) {
    await services.accounts.upsert(
      Account(
        id: '${OnboardingIds.otherBankPrefix}${earlierOthers.length + i}',
        name: b.name.trim(),
        kind: AccountKind.bank,
        openingBalance: b.balance,
        openedOn: today,
      ),
    );
  }
  if (answers.cashInHand.isPositive) {
    await services.accounts.upsert(
      Account(
        id: OnboardingIds.cash,
        name: 'Cash',
        kind: AccountKind.cash,
        openingBalance: answers.cashInHand,
        openedOn: today,
      ),
    );
  }
  final card = answers.card;
  if (card != null) {
    await services.accounts.upsert(
      Account(
        id: OnboardingIds.card,
        name: card.name.trim(),
        kind: AccountKind.creditCard,
        openingBalance: card.owed,
        openedOn: today,
        dueDay: card.dueDay,
      ),
    );
  }
  for (final (i, b) in answers.bills.indexed) {
    if (b.frequency != BillFrequency.monthly) {
      // ADR-0011 (interim): a savings pot that fills monthly until renewal,
      // ahead of the user's own goals.
      await services.goals.upsert(
        Goal(
          id: '${OnboardingIds.billFundPrefix}$i',
          name: b.name.trim(),
          kind: GoalKind.byDate,
          priority: 0,
          createdOn: today,
          targetMin: b.maxAmount,
          targetMax: b.maxAmount,
          deadline: nextRenewal(b, today),
        ),
      );
      continue;
    }
    await services.fixedCosts.upsert(
      FixedCost(
        id: 'bill-$i',
        name: b.name.trim(),
        minAmount: b.minAmount ?? b.maxAmount,
        maxAmount: b.maxAmount,
        dueDayOfMonth: b.dueDay,
        accountId: OnboardingIds.bank,
        activeFrom: today,
      ),
    );
  }
  if (answers.monthlySavings.isPositive) {
    await services.goals.upsert(
      Goal(
        id: OnboardingIds.savings,
        name: 'Savings',
        kind: GoalKind.recurring,
        priority: 1,
        createdOn: today,
        recurringAmount: answers.monthlySavings,
      ),
    );
  }
  await services.settings.save(profile);
}

/// The next renewal date of a quarterly/yearly [bill] on or after [today]
/// (ADR-0011): its due day in a renewal month, clamped to short months.
CalendarDate nextRenewal(BillAnswer bill, CalendarDate today) {
  final step = bill.frequency == BillFrequency.quarterly ? 3 : 12;
  final months = {
    for (var m = bill.renewalMonth! - 1; m < bill.renewalMonth! + 11; m += step)
      m % 12 + 1,
  };
  final candidates = [
    for (final year in [today.year, today.year + 1])
      for (final month in months)
        CalendarDate(
          year,
          month,
          bill.dueDay.clamp(1, CalendarDate.daysInMonth(year, month)),
        ),
  ]..sort();
  return candidates.firstWhere((d) => !d.isBefore(today));
}
