/// Persona A test fixture for engine unit tests
/// (docs/test-data/persona-A-salaried-homeloan.md).
///
/// Salary ₹78,000 on the 5th, home-loan EMI ₹8–12k, five subscriptions
/// totalling ₹3,246. Not a public API; shared by the budget unit tests only.
library;

import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

/// Shorthand for a date.
CalendarDate d(int y, int m, int day) => CalendarDate(y, m, day);

/// Shorthand for whole rupees.
Money rs(int rupees) => Money.rupees(rupees);

/// Persona A salary calendar.
const calendar = SalaryCycleCalendar(salaryDay: 5);

/// Dec 2026 cycle: 2026-12-05 → 2027-01-04 (31 days).
final decCycle = Cycle(start: d(2026, 12, 5), end: d(2027, 1, 4));

/// Jan 2027 cycle: 2027-01-05 → 2027-02-04 (31 days).
final janCycle = Cycle(start: d(2027, 1, 5), end: d(2027, 2, 4));

/// Account ids.
const hdfc = 'hdfc';

/// TMB account id.
const tmb = 'tmb';

/// Cash account id.
const cash = 'cash';

/// Credit card account id.
const card = 'hdfc-cc';

/// Fixed cost ids.
const emi = 'emi';

/// Netflix fixed cost id.
const netflix = 'netflix';

/// Persona A fixed costs: EMI ₹8–12k + subscriptions ₹3,246.
final fixedCosts = <FixedCost>[
  FixedCost(
    id: emi,
    name: 'Home loan EMI',
    minAmount: rs(7000),
    maxAmount: rs(11000),
    dueDayOfMonth: 5,
    accountId: hdfc,
  ),
  _sub(netflix, 499, 10),
  _sub('prime', 299, 15),
  _sub('hotstar', 299, 20),
  _sub('youtube', 149, 22),
  _sub('claude', 2000, 25),
];

FixedCost _sub(String id, int rupees, int day) => FixedCost(
  id: id,
  name: id,
  minAmount: rs(rupees),
  maxAmount: rs(rupees),
  dueDayOfMonth: day,
  accountId: hdfc,
);

/// Persona A accounts (opened before the Dec cycle, zero balances).
final accounts = <Account>[
  Account(
    id: hdfc,
    name: 'HDFC',
    kind: AccountKind.bank,
    openingBalance: Money.zero,
    openedOn: d(2026, 11, 1),
  ),
  Account(
    id: tmb,
    name: 'TMB',
    kind: AccountKind.bank,
    openingBalance: Money.zero,
    openedOn: d(2026, 11, 1),
  ),
];

/// "Savings" ₹15,000 recurring, priority 1.
final savingsGoal = Goal(
  id: 'savings',
  name: 'Savings',
  kind: GoalKind.recurring,
  priority: 1,
  createdOn: d(2026, 12, 1),
  recurringAmount: rs(12000),
);

/// "NYE Trip" ₹12–16k by Dec 30, created Dec 14, priority 2.
final tripGoal = Goal(
  id: 'trip',
  name: 'NYE Trip',
  kind: GoalKind.byDate,
  priority: 2,
  createdOn: d(2026, 12, 14),
  targetMin: rs(10000),
  targetMax: rs(14000),
  deadline: d(2026, 12, 30),
);

/// "Gift" ₹40–50k by 2027-05-20, priority 3, surprise mode.
final giftGoal = Goal(
  id: 'gift',
  name: 'Gift',
  kind: GoalKind.byDate,
  priority: 3,
  createdOn: d(2026, 12, 20),
  targetMin: rs(36000),
  targetMax: rs(45000),
  deadline: d(2027, 5, 20),
  isSurprise: true,
);

var _seq = 0;

/// Builds a transaction; ids are unique and timestamps follow call order.
LedgerTransaction txn(
  TxnType type,
  CalendarDate date,
  Money amount, {
  TxnDirection direction = TxnDirection.debit,
  String account = hdfc,
  String? goalId,
  String? fixedCostId,
  String? refundOfId,
  String? id,
  TxnStatus status = TxnStatus.confirmed,
}) {
  _seq++;
  return LedgerTransaction(
    id: id ?? 't$_seq',
    accountId: account,
    amount: amount,
    direction: direction,
    type: type,
    date: date,
    timestamp: DateTime.utc(date.year, date.month, date.day, 12, 0, _seq % 60),
    source: TxnSource.manual,
    status: status,
    goalId: goalId,
    fixedCostId: fixedCostId,
    refundOfId: refundOfId,
  );
}

/// Salary credit of ₹78,000.
LedgerTransaction salary(CalendarDate date, {int rupees = 78000}) =>
    txn(TxnType.salary, date, rs(rupees), direction: TxnDirection.credit);

/// Everyday spend.
LedgerTransaction spend(CalendarDate date, int rupees, {String? id}) =>
    txn(TxnType.spend, date, rs(rupees), id: id);

/// ₹17,000 spent Dec 5–13 (golden stage 2 fixture): 9 × ₹1,800 + ₹800.
List<LedgerTransaction> decSpendsTo13() => [
  for (var day = 5; day <= 13; day++) spend(d(2026, 12, day), 1800),
  spend(d(2026, 12, 13), 800),
];

/// Persona A input for the Dec 2026 cycle.
BudgetInput decInput({
  List<Goal>? goals,
  List<LedgerTransaction> transactions = const [],
  List<Account>? accountList,
  List<FixedCost>? costs,
  Map<String, Money> saved = const {},
  Cycle? cycle,
}) => BudgetInput(
  cycle: cycle ?? decCycle,
  calendar: calendar,
  expectedIncome: rs(78000),
  accounts: accountList ?? accounts,
  fixedCosts: costs ?? fixedCosts,
  goals: goals ?? [savingsGoal],
  goalSavedBeforeCycle: saved,
  transactions: transactions,
  // Unit tests pass this cycle's salaries directly (attribution has its
  // own tests in salary_attribution_test.dart).
  salaries: [
    for (final t in transactions)
      if (t.type == TxnType.salary) t,
  ],
);
