import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/database/kasho_database.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

/// Unencrypted in-memory database for host tests.
KashoDatabase openTestDatabase() {
  // Several tests open a fresh database each; drift warns about multiple
  // instances only when they share an executor, which these do not.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return KashoDatabase(NativeDatabase.memory());
}

/// Persona A cycle start (docs/test-data/persona-A-salaried-homeloan.md).
final CalendarDate dec5 = CalendarDate(2026, 12, 5);

/// Persona A HDFC savings account.
Account hdfc({String id = 'hdfc'}) => Account(
  id: id,
  name: 'HDFC Salary',
  kind: AccountKind.bank,
  openingBalance: const Money.rupees(20000),
  openedOn: dec5,
);

/// A spend of [rupees] on [date].
LedgerTransaction spend(
  String id,
  CalendarDate date, {
  int rupees = 100,
  String accountId = 'hdfc',
  TxnStatus status = TxnStatus.confirmed,
  DateTime? at,
}) => LedgerTransaction(
  id: id,
  accountId: accountId,
  amount: Money.rupees(rupees),
  direction: TxnDirection.debit,
  type: TxnType.spend,
  date: date,
  timestamp: at ?? DateTime.utc(date.year, date.month, date.day, 12),
  source: TxnSource.manual,
  status: status,
);

/// A goal-linked transaction.
LedgerTransaction goalTxn(
  String id,
  String goalId,
  TxnType type,
  CalendarDate date,
  int rupees, {
  TxnDirection direction = TxnDirection.debit,
  TxnStatus status = TxnStatus.confirmed,
  String accountId = 'hdfc',
  String? transferPairId,
}) => LedgerTransaction(
  id: id,
  accountId: accountId,
  amount: Money.rupees(rupees),
  direction: direction,
  type: type,
  date: date,
  timestamp: DateTime.utc(date.year, date.month, date.day, 9),
  source: TxnSource.manual,
  status: status,
  goalId: goalId,
  transferPairId: transferPairId,
);

/// Persona A goals.
Goal savingsGoal() => Goal(
  id: 'savings',
  name: 'Savings',
  kind: GoalKind.recurring,
  priority: 1,
  createdOn: dec5,
  recurringAmount: const Money.rupees(15000),
);

/// Persona A NYE trip (range, by date, created mid-cycle).
Goal tripGoal() => Goal(
  id: 'trip',
  name: 'NYE Trip',
  kind: GoalKind.byDate,
  priority: 2,
  createdOn: CalendarDate(2026, 12, 14),
  targetMin: const Money.rupees(12000),
  targetMax: const Money.rupees(16000),
  deadline: CalendarDate(2026, 12, 30),
);

/// Persona A home-loan EMI (variable).
FixedCost emi() => const FixedCost(
  id: 'emi',
  name: 'Home loan EMI',
  minAmount: Money.rupees(8000),
  maxAmount: Money.rupees(12000),
  dueDayOfMonth: 7,
  accountId: 'hdfc',
);
