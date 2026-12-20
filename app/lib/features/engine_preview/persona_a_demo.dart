/// Persona A demo data for the temporary Engine Preview screen.
///
/// Mirrors docs/test-data/persona-A-salaried-homeloan.md so the CEO can see
/// the real engine produce the golden numbers on the phone. Replaced by real
/// onboarding in Phase 1B.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/default_budget_engine.dart';
import '../../domain/budget/salary_cycle_calendar.dart';
import '../../domain/goals/goal.dart';
import '../../domain/ledger/ledger.dart';

/// Builds Persona A inputs and runs the real engine.
final class PersonaADemo {
  /// Creates the demo.
  PersonaADemo();

  /// Salary on the 5th.
  final calendar = const SalaryCycleCalendar(salaryDay: 5);

  /// The real engine.
  final engine = const DefaultBudgetEngine();

  static Money _rs(int r) => Money.rupees(r);

  static final _hdfc = Account(
    id: 'hdfc',
    name: 'HDFC Salary',
    kind: AccountKind.bank,
    openingBalance: _rs(0),
    openedOn: CalendarDate(2026, 12, 5),
  );

  static final List<FixedCost> _fixedCosts = [
    FixedCost(
      id: 'emi',
      name: 'Home loan EMI',
      minAmount: _rs(7000),
      maxAmount: _rs(11000),
      dueDayOfMonth: 10,
    ),
    FixedCost(
      id: 'netflix',
      name: 'Netflix',
      minAmount: _rs(499),
      maxAmount: _rs(499),
      dueDayOfMonth: 10,
    ),
    FixedCost(
      id: 'prime',
      name: 'Amazon Prime',
      minAmount: _rs(299),
      maxAmount: _rs(299),
      dueDayOfMonth: 15,
    ),
    FixedCost(
      id: 'hotstar',
      name: 'JioHotstar',
      minAmount: _rs(299),
      maxAmount: _rs(299),
      dueDayOfMonth: 20,
    ),
    FixedCost(
      id: 'youtube',
      name: 'YouTube Premium',
      minAmount: _rs(149),
      maxAmount: _rs(149),
      dueDayOfMonth: 22,
    ),
    FixedCost(
      id: 'claude',
      name: 'Claude',
      minAmount: _rs(2000),
      maxAmount: _rs(2000),
      dueDayOfMonth: 25,
    ),
  ];

  /// Savings ₹15,000 every cycle, priority 1.
  static final savings = Goal(
    id: 'savings',
    name: 'Savings',
    kind: GoalKind.recurring,
    priority: 1,
    createdOn: CalendarDate(2026, 12, 5),
    recurringAmount: _rs(12000),
  );

  /// NYE trip ₹12–16k, created Dec 14, deadline Dec 31.
  static final trip = Goal(
    id: 'trip',
    name: 'NYE Trip',
    kind: GoalKind.byDate,
    priority: 2,
    createdOn: CalendarDate(2026, 12, 14),
    targetMin: _rs(10000),
    targetMax: _rs(14000),
    deadline: CalendarDate(2026, 12, 31),
    emoji: '🏖️',
  );

  /// Birthday gift ₹40–50k by May 2027, surprise mode.
  static final gift = Goal(
    id: 'gift',
    name: 'Birthday gift',
    kind: GoalKind.byDate,
    priority: 3,
    createdOn: CalendarDate(2027, 1, 5),
    targetMin: _rs(36000),
    targetMax: _rs(45000),
    deadline: CalendarDate(2027, 5, 20),
    isSurprise: true,
  );

  /// ₹17,000 spent Dec 5–13 (fixture), plus optional extra spend on [extraOn].
  List<LedgerTransaction> _decemberSpends({
    Money? extra,
    CalendarDate? extraOn,
  }) {
    const daily = [2100, 1800, 1950, 2200, 1700, 1600, 2050, 1900, 1700];
    final txns = <LedgerTransaction>[
      for (var i = 0; i < daily.length; i++)
        _spend('d$i', CalendarDate(2026, 12, 5 + i), _rs(daily[i])),
    ];
    if (extra != null && extra.isPositive && extraOn != null) {
      txns.add(_spend('extra', extraOn, extra));
    }
    return txns;
  }

  static LedgerTransaction _spend(String id, CalendarDate date, Money amount) =>
      LedgerTransaction(
        id: id,
        accountId: 'hdfc',
        amount: amount,
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: date,
        timestamp: DateTime.utc(date.year, date.month, date.day, 13),
        source: TxnSource.manual,
      );

  /// December cycle input (Dec 5 2026 → Jan 4 2027).
  BudgetInput december({Money? extraSpend, CalendarDate? extraOn}) =>
      BudgetInput(
        cycle: calendar.cycleContaining(CalendarDate(2026, 12, 5)),
        calendar: calendar,
        expectedIncome: _rs(78000),
        accounts: [_hdfc],
        fixedCosts: _fixedCosts,
        goals: [savings, trip],
        goalSavedBeforeCycle: const {},
        transactions: _decemberSpends(extra: extraSpend, extraOn: extraOn),
        // The demo has no salary transactions: expected income is used.
        salaries: const [],
      );

  /// January cycle input (Jan 5 → Feb 4 2027) with savings + surprise gift.
  BudgetInput january() => BudgetInput(
    cycle: calendar.cycleContaining(CalendarDate(2027, 1, 5)),
    calendar: calendar,
    expectedIncome: _rs(78000),
    accounts: [_hdfc],
    fixedCosts: _fixedCosts,
    goals: [savings, gift],
    goalSavedBeforeCycle: const {},
    transactions: const [],
    salaries: const [],
  );

  /// Status for [day] in the cycle of [input].
  DayStatus status(BudgetInput input, CalendarDate day) =>
      engine.dayStatus(input, day);
}
