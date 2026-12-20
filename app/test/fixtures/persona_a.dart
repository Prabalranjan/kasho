/// Test Persona A: salaried, home loan, multi-bank, credit card.
///
/// Builders for the canonical Phase 1 scenario persona described in
/// `docs/test-data/persona-A-salaried-homeloan.md`. Every value here is either
/// copied from that document or an **assumed fixture value**, marked as such.
///
/// Usage:
/// ```dart
/// final ledger = PersonaALedger()
///   ..salary(PersonaA.dec(5))
///   ..spend(rs(450), on: PersonaA.dec(6));
/// final input = PersonaA.budgetInput(
///   cycle: PersonaA.decCycle,
///   goals: [PersonaA.savingsGoal()],
///   transactions: ledger.transactions,
/// );
/// ```
library;

import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/salary_attribution.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

/// Shorthand for whole rupees, so expectations read like the persona doc:
/// `rs(1669)` is ₹1,669.
Money rs(int rupees) => Money.rupees(rupees);

/// Persona A constants and builders.
abstract final class PersonaA {
  // ---------------------------------------------------------------------------
  // Dates and cycles
  // ---------------------------------------------------------------------------

  /// Salary is credited on the 5th (persona doc, Profile).
  static const int salaryDay = 5;

  /// Salary-day calendar used everywhere (stub until WP 1a-01 lands).
  static const CycleCalendar calendar = SalaryCycleCalendar(salaryDay: 5);

  /// A December 2026 date.
  static CalendarDate dec(int day) => CalendarDate(2026, 12, day);

  /// Day in November 2026 (history before tracking starts).
  static CalendarDate nov(int day) => CalendarDate(2026, 11, day);

  /// A January 2027 date.
  static CalendarDate jan(int day) => CalendarDate(2027, 1, day);

  /// A February 2027 date.
  static CalendarDate feb(int day) => CalendarDate(2027, 2, day);

  /// A March 2027 date.
  static CalendarDate mar(int day) => CalendarDate(2027, 3, day);

  /// A May 2027 date.
  static CalendarDate may(int day) => CalendarDate(2027, 5, day);

  /// Cycle 2026-12-05 → 2027-01-04, 31 days (persona doc, golden numbers).
  static final Cycle decCycle = Cycle(start: dec(5), end: jan(4));

  /// Cycle 2027-01-05 → 2027-02-04, 31 days (persona doc, Stage 4).
  static final Cycle janCycle = Cycle(start: jan(5), end: feb(4));

  /// Cycle 2027-02-05 → 2027-03-04, 28 days (2027 is not a leap year).
  static final Cycle febCycle = Cycle(start: feb(5), end: mar(4));

  /// Cycle 2027-05-05 → 2027-06-04, 31 days (the gift's deadline cycle).
  static final Cycle mayCycle = Cycle(
    start: may(5),
    end: CalendarDate(2027, 6, 4),
  );

  // ---------------------------------------------------------------------------
  // Money
  // ---------------------------------------------------------------------------

  /// Monthly salary, ₹78,000.
  static final Money salaryAmount = rs(78000);

  // ---------------------------------------------------------------------------
  // Accounts
  // ---------------------------------------------------------------------------

  /// Id of the HDFC savings account (salary + daily spending).
  static const String hdfcId = 'hdfc-bank';

  /// Id of the TMB savings account (spending + occasional savings).
  static const String tmbId = 'tmb-bank';

  /// Id of the HDFC credit card.
  static const String hdfcCardId = 'hdfc-card';

  /// Id of the cash wallet.
  static const String cashId = 'cash';

  /// HDFC savings account.
  ///
  /// Opening balance ₹10,000 is an **assumed fixture value** (the persona doc
  /// gives no balances). It is the balance at the start of [openedOn], before
  /// that day's salary credit. Tracking starts on the salary day (Dec 5) so the
  /// truth check can be reconstructed from cycle transactions alone.
  static Account hdfcBank({Money? openingBalance, CalendarDate? openedOn}) =>
      Account(
        id: hdfcId,
        name: 'HDFC Savings',
        kind: AccountKind.bank,
        openingBalance: openingBalance ?? rs(10000),
        openedOn: openedOn ?? dec(5),
      );

  /// TMB savings account. Opening balance ₹20,000 is an assumed fixture value.
  static Account tmbBank({Money? openingBalance, CalendarDate? openedOn}) =>
      Account(
        id: tmbId,
        name: 'TMB Savings',
        kind: AccountKind.bank,
        openingBalance: openingBalance ?? rs(20000),
        openedOn: openedOn ?? dec(5),
      );

  /// HDFC credit card. Bill due on the 3rd (persona doc, Profile).
  ///
  /// [owedAtInstall] is the amount owed when tracking starts; it becomes a
  /// one-time opening liability in cycle 1 (BLUEPRINT §4.2, A-05). Defaults to
  /// zero so that only A-05 exercises it. The statement day (18th) is an
  /// assumed fixture value; nothing in the engine contract depends on it.
  static Account hdfcCard({Money? owedAtInstall, CalendarDate? openedOn}) =>
      Account(
        id: hdfcCardId,
        name: 'HDFC Credit Card',
        kind: AccountKind.creditCard,
        openingBalance: owedAtInstall ?? Money.zero,
        openedOn: openedOn ?? dec(5),
        billDay: 18,
        dueDay: 3,
      );

  /// Cash wallet. Opening balance ₹1,000 is an assumed fixture value.
  static Account cashWallet({Money? openingBalance, CalendarDate? openedOn}) =>
      Account(
        id: cashId,
        name: 'Cash',
        kind: AccountKind.cash,
        openingBalance: openingBalance ?? rs(1000),
        openedOn: openedOn ?? dec(5),
      );

  /// All four Persona A accounts. With default balances the liquid money
  /// before the salary is ₹31,000 (₹10,000 + ₹20,000 + ₹1,000 − ₹0 owed).
  static List<Account> accounts({Money? cardOwedAtInstall}) => [
    hdfcBank(),
    tmbBank(),
    hdfcCard(owedAtInstall: cardOwedAtInstall),
    cashWallet(),
  ];

  // ---------------------------------------------------------------------------
  // Fixed costs
  // ---------------------------------------------------------------------------

  /// Home-loan EMI, variable ₹8,000–₹12,000 (persona doc, Profile).
  ///
  /// Due day 10 is the fixture choice (the persona doc only says "auto-debit
  /// monthly"). It falls inside every 5th→4th cycle.
  static FixedCost homeLoanEmi() => FixedCost(
    id: 'emi',
    name: 'Home loan EMI',
    minAmount: rs(7000),
    maxAmount: rs(11000),
    dueDayOfMonth: 10,
    accountId: hdfcId,
  );

  /// Netflix ₹499 on the 10th (persona doc, fixture subscription amounts).
  static FixedCost netflix() => _subscription('netflix', 'Netflix', 499, 10);

  /// Amazon Prime ₹299 on the 15th.
  static FixedCost amazonPrime() =>
      _subscription('prime', 'Amazon Prime', 299, 15);

  /// JioHotstar ₹299 on the 20th.
  static FixedCost jioHotstar() =>
      _subscription('jiohotstar', 'JioHotstar', 299, 20);

  /// YouTube Premium ₹149 on the 22nd.
  static FixedCost youtubePremium() =>
      _subscription('youtube', 'YouTube Premium', 149, 22);

  /// Claude ₹2,000 on the 25th.
  static FixedCost claude() => _subscription('claude', 'Claude', 2000, 25);

  /// The five subscriptions; total ₹3,246.
  static List<FixedCost> subscriptions() => [
    netflix(),
    amazonPrime(),
    jioHotstar(),
    youtubePremium(),
    claude(),
  ];

  /// EMI + subscriptions. Reserved at max: ₹12,000 + ₹3,246 = ₹14,246.
  static List<FixedCost> fixedCosts() => [homeLoanEmi(), ...subscriptions()];

  /// Subscriptions are debited from HDFC savings in the fixture (assumed; the
  /// persona doc does not say which account pays them).
  static FixedCost _subscription(String id, String name, int rupees, int day) =>
      FixedCost(
        id: id,
        name: name,
        minAmount: rs(rupees),
        maxAmount: rs(rupees),
        dueDayOfMonth: day,
        accountId: hdfcId,
      );

  // ---------------------------------------------------------------------------
  // Goals
  // ---------------------------------------------------------------------------

  /// Id of the Savings goal.
  static const String savingsId = 'savings';

  /// Id of the NYE Trip goal.
  static const String tripId = 'nye-trip';

  /// Id of the Gift goal.
  static const String giftId = 'gift';

  /// "Savings": recurring ₹15,000 per cycle, priority 1.
  ///
  /// Created on Dec 5 (the first tracked day), so it counts from day 1.
  static Goal savingsGoal({CalendarDate? createdOn}) => Goal(
    id: savingsId,
    name: 'Savings',
    kind: GoalKind.recurring,
    priority: 1,
    createdOn: createdOn ?? dec(5),
    recurringAmount: rs(12000),
  );

  /// "NYE Trip": by-date range ₹10,000–₹14,000, deadline 2026-12-31 (the
  /// trip's last day: a deadline is the last day the goal may be spent),
  /// created mid-cycle on 2026-12-14, priority 2.
  ///
  /// Pass equal [targetMin]/[targetMax] to model the user choosing a single
  /// amount (e.g. the lower end of the range, A-20).
  static Goal nyeTripGoal({
    Money? targetMin,
    Money? targetMax,
    CalendarDate? createdOn,
    GoalStatus status = GoalStatus.active,
  }) => Goal(
    id: tripId,
    name: 'NYE Trip',
    kind: GoalKind.byDate,
    priority: 2,
    createdOn: createdOn ?? dec(14),
    targetMin: targetMin ?? rs(10000),
    targetMax: targetMax ?? rs(14000),
    deadline: dec(31),
    status: status,
  );

  /// "Gift": by-date range ₹36,000–₹45,000, deadline 2027-05-20 (fixture day),
  /// created 2027-01-05, priority 3, surprise mode on (D13).
  ///
  /// [name] can be overridden with a distinctive string so redaction tests
  /// (A-26) cannot pass by accident.
  static Goal giftGoal({
    String name = 'Gift',
    CalendarDate? deadline,
    CalendarDate? createdOn,
    bool isSurprise = true,
  }) => Goal(
    id: giftId,
    name: name,
    kind: GoalKind.byDate,
    priority: 3,
    createdOn: createdOn ?? jan(5),
    targetMin: rs(36000),
    targetMax: rs(45000),
    deadline: deadline ?? may(20),
    isSurprise: isSurprise,
  );

  // ---------------------------------------------------------------------------
  // Budget input
  // ---------------------------------------------------------------------------

  /// Builds a [BudgetInput] for [cycle] with Persona A defaults.
  ///
  /// Passes on the transactions dated inside [cycle], and the salaries that
  /// fund it, attributed over [salaryHistory] (default: all of
  /// [transactions]) (B-02,
  /// `attributeSalaries`; tracking starts Dec 5, so nothing is pre-paid
  /// unless [firstCycleAlreadyPaid]).
  static BudgetInput budgetInput({
    required Cycle cycle,
    List<Goal>? goals,
    List<LedgerTransaction> transactions = const [],
    Map<String, Money> goalSavedBeforeCycle = const {},
    List<Account>? accounts,
    List<FixedCost>? fixedCosts,
    Money? expectedIncome,
    Money carriedOver = Money.zero,
    bool firstCycleAlreadyPaid = false,
    List<LedgerTransaction>? salaryHistory,
    Map<String, Money> accountBalancesAtCycleStart = const {},
  }) => BudgetInput(
    cycle: cycle,
    calendar: calendar,
    expectedIncome: expectedIncome ?? salaryAmount,
    accounts: accounts ?? PersonaA.accounts(),
    fixedCosts: fixedCosts ?? PersonaA.fixedCosts(),
    goals: goals ?? [savingsGoal()],
    goalSavedBeforeCycle: goalSavedBeforeCycle,
    carriedOver: carriedOver,
    accountBalancesAtCycleStart: accountBalancesAtCycleStart,
    transactions: [
      for (final t in transactions)
        if (cycle.contains(t.date)) t,
    ],
    salaries:
        attributeSalaries(
          salaries: salaryHistory ?? transactions,
          calendar: calendar,
          expectedSalary: expectedIncome ?? salaryAmount,
          trackingStart: dec(5),
          firstCycleAlreadyPaid: firstCycleAlreadyPaid,
        )[cycle.start] ??
        const [],
  );
}

/// Readable builder for Persona A ledger transactions.
///
/// Ids are generated deterministically (`t1`, `t2`, …) and timestamps are
/// noon on the transaction date plus one minute per transaction, so ordering
/// is stable. All amounts must be positive; direction carries the sign.
final class PersonaALedger {
  final List<LedgerTransaction> _txns = [];
  int _seq = 0;

  /// Everything recorded so far, in insertion order.
  List<LedgerTransaction> get transactions => List.unmodifiable(_txns);

  /// Salary credit into HDFC (default ₹78,000).
  LedgerTransaction salary(CalendarDate on, {Money? amount}) => _add(
    accountId: PersonaA.hdfcId,
    amount: amount ?? PersonaA.salaryAmount,
    direction: TxnDirection.credit,
    type: TxnType.salary,
    on: on,
    merchant: 'Salary',
  );

  /// The employer reversing a salary credit (a salary-type debit).
  LedgerTransaction salaryReversal(CalendarDate on, {Money? amount}) => _add(
    accountId: PersonaA.hdfcId,
    amount: amount ?? PersonaA.salaryAmount,
    direction: TxnDirection.debit,
    type: TxnType.salary,
    on: on,
    merchant: 'Salary reversal',
  );

  /// Extra income (bonus, cashback, a friend paying back for a dinner)
  /// into HDFC: adds to the salary, never replaces it (B-02).
  LedgerTransaction extraIncome(Money amount, {required CalendarDate on}) =>
      _add(
        accountId: PersonaA.hdfcId,
        amount: amount,
        direction: TxnDirection.credit,
        type: TxnType.income,
        on: on,
        merchant: 'Cashback',
      );

  /// Everyday spend (default from HDFC savings).
  LedgerTransaction spend(
    Money amount, {
    required CalendarDate on,
    String from = PersonaA.hdfcId,
    String? merchant,
    TxnSource source = TxnSource.manual,
    TxnStatus status = TxnStatus.confirmed,
  }) => _add(
    accountId: from,
    amount: amount,
    direction: TxnDirection.debit,
    type: TxnType.spend,
    on: on,
    merchant: merchant,
    source: source,
    status: status,
  );

  /// A credit card swipe: counted as a spend on the swipe day (D2).
  LedgerTransaction cardSwipe(
    Money amount, {
    required CalendarDate on,
    String? merchant,
  }) => spend(amount, on: on, from: PersonaA.hdfcCardId, merchant: merchant);

  /// Spends [total] spread over every day from [from] through [through]
  /// inclusive, one debit per day.
  ///
  /// Each day gets `floor(total ÷ days)` whole rupees and the last day also
  /// takes the remainder, so the sum is exactly [total]. Example: ₹17,000
  /// over Dec 5–13 → ₹1,888 × 8 days + ₹1,896 on Dec 13.
  List<LedgerTransaction> spendEveryDay({
    required Money total,
    required CalendarDate from,
    required CalendarDate through,
    String account = PersonaA.hdfcId,
  }) {
    final days = from.inclusiveDaysThrough(through);
    final perDay = total.floorDiv(days).floorToRupee();
    final out = <LedgerTransaction>[];
    for (var i = 0; i < days; i++) {
      final isLast = i == days - 1;
      final amount = isLast ? total - perDay.times(days - 1) : perDay;
      out.add(spend(amount, on: from.addDays(i), from: account));
    }
    return out;
  }

  /// Spends a fixed [perDay] amount on every day from [from] through
  /// [through] inclusive.
  List<LedgerTransaction> spendDaily(
    Money perDay, {
    required CalendarDate from,
    required CalendarDate through,
  }) => [
    for (var i = 0; i < from.inclusiveDaysThrough(through); i++)
      spend(perDay, on: from.addDays(i)),
  ];

  /// A debit matched to [cost] (EMI, subscription), from the cost's account.
  LedgerTransaction fixedCostPayment(
    FixedCost cost,
    Money amount, {
    required CalendarDate on,
  }) => _add(
    accountId: cost.accountId ?? PersonaA.hdfcId,
    amount: amount,
    direction: TxnDirection.debit,
    type: TxnType.fixedCostPayment,
    on: on,
    merchant: cost.name,
    fixedCostId: cost.id,
  );

  /// Pays every Persona A fixed cost at its max amount on its due day within
  /// the December cycle (₹14,246 in total).
  List<LedgerTransaction> payAllDecemberFixedCostsAtMax() => [
    for (final cost in PersonaA.fixedCosts())
      fixedCostPayment(
        cost,
        cost.maxAmount,
        on: PersonaA.dec(cost.dueDayOfMonth),
      ),
  ];

  /// Linked transfer pair between two of the user's own accounts: a debit on
  /// [from] and a credit on [to] (ATM, own-account move, CC bill payment).
  ///
  /// Pass [goalId] to record a real deposit to a goal account as a
  /// [TxnType.goalSaving] pair instead (A-10 "if the user tags it to a goal").
  List<LedgerTransaction> transfer(
    Money amount, {
    required String from,
    required String to,
    required CalendarDate on,
    String? goalId,
    String? merchant,
  }) {
    final debitId = _nextId();
    final creditId = _nextId();
    final type = goalId == null ? TxnType.transfer : TxnType.goalSaving;
    final debit = _build(
      id: debitId,
      accountId: from,
      amount: amount,
      direction: TxnDirection.debit,
      type: type,
      on: on,
      merchant: merchant,
      goalId: goalId,
      transferPairId: creditId,
    );
    final credit = _build(
      id: creditId,
      accountId: to,
      amount: amount,
      direction: TxnDirection.credit,
      type: type,
      on: on,
      merchant: merchant,
      goalId: goalId,
      transferPairId: debitId,
    );
    _txns
      ..add(debit)
      ..add(credit);
    return [debit, credit];
  }

  /// ATM withdrawal: transfer HDFC → Cash (D5).
  List<LedgerTransaction> atmWithdrawal(
    Money amount, {
    required CalendarDate on,
  }) => transfer(
    amount,
    from: PersonaA.hdfcId,
    to: PersonaA.cashId,
    on: on,
    merchant: 'ATM',
  );

  /// Credit card bill paid via CRED: transfer HDFC bank → HDFC card (D2).
  List<LedgerTransaction> cardBillPayment(
    Money amount, {
    required CalendarDate on,
  }) => transfer(
    amount,
    from: PersonaA.hdfcId,
    to: PersonaA.hdfcCardId,
    on: on,
    merchant: 'CRED',
  );

  /// Spending paid from a goal (e.g. trip costs): consumes the goal, not the
  /// daily allowance (BLUEPRINT §4.1).
  LedgerTransaction goalSpending(
    String goalId,
    Money amount, {
    required CalendarDate on,
    String from = PersonaA.hdfcId,
    String? merchant,
  }) => _add(
    accountId: from,
    amount: amount,
    direction: TxnDirection.debit,
    type: TxnType.goalSpending,
    on: on,
    merchant: merchant,
    goalId: goalId,
  );

  /// A real deposit to a goal account Kasho does not track (e.g. an RD):
  /// a single [TxnType.goalSaving] debit from HDFC (ADR-0010 §4).
  LedgerTransaction goalDeposit(
    String goalId,
    Money amount, {
    required CalendarDate on,
  }) => _add(
    accountId: PersonaA.hdfcId,
    amount: amount,
    direction: TxnDirection.debit,
    type: TxnType.goalSaving,
    on: on,
    merchant: 'RD',
    goalId: goalId,
  );

  /// Money coming back from an untracked goal account (e.g. a reversed RD
  /// deposit): a single [TxnType.goalSaving] credit into HDFC.
  LedgerTransaction goalWithdrawal(
    String goalId,
    Money amount, {
    required CalendarDate on,
  }) => _add(
    accountId: PersonaA.hdfcId,
    amount: amount,
    direction: TxnDirection.credit,
    type: TxnType.goalSaving,
    on: on,
    merchant: 'RD',
    goalId: goalId,
  );

  /// Appends an existing [txn] as-is (order tests).
  void add(LedgerTransaction txn) => _txns.add(txn);

  /// Replaces [txn] with a copy whose merchant is [name] (test labels).
  void rename(LedgerTransaction txn, String name) =>
      _replace(txn.id, (t) => _copy(t, merchant: name));

  /// Marks the transaction whose merchant is [name] as ignored.
  void ignore(String name) => _replace(
    _txns.singleWhere((t) => t.merchant == name).id,
    (t) => _copy(t, status: TxnStatus.ignored),
  );

  void _replace(
    String id,
    LedgerTransaction Function(LedgerTransaction) change,
  ) {
    final i = _txns.indexWhere((t) => t.id == id);
    _txns[i] = change(_txns[i]);
  }

  static LedgerTransaction _copy(
    LedgerTransaction t, {
    String? merchant,
    TxnStatus? status,
  }) => LedgerTransaction(
    id: t.id,
    accountId: t.accountId,
    amount: t.amount,
    direction: t.direction,
    type: t.type,
    date: t.date,
    timestamp: t.timestamp,
    source: t.source,
    status: status ?? t.status,
    categoryId: t.categoryId,
    merchant: merchant ?? t.merchant,
    note: t.note,
    goalId: t.goalId,
    fixedCostId: t.fixedCostId,
    transferPairId: t.transferPairId,
    refundOfId: t.refundOfId,
    counterpartyName: t.counterpartyName,
  );

  String _nextId() => 't${++_seq}';

  LedgerTransaction _add({
    required String accountId,
    required Money amount,
    required TxnDirection direction,
    required TxnType type,
    required CalendarDate on,
    String? merchant,
    String? goalId,
    String? fixedCostId,
    TxnSource source = TxnSource.manual,
    TxnStatus status = TxnStatus.confirmed,
  }) {
    final txn = _build(
      id: _nextId(),
      accountId: accountId,
      amount: amount,
      direction: direction,
      type: type,
      on: on,
      merchant: merchant,
      goalId: goalId,
      fixedCostId: fixedCostId,
      source: source,
      status: status,
    );
    _txns.add(txn);
    return txn;
  }

  LedgerTransaction _build({
    required String id,
    required String accountId,
    required Money amount,
    required TxnDirection direction,
    required TxnType type,
    required CalendarDate on,
    String? merchant,
    String? goalId,
    String? fixedCostId,
    String? transferPairId,
    TxnSource source = TxnSource.manual,
    TxnStatus status = TxnStatus.confirmed,
  }) {
    if (!amount.isPositive) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    return LedgerTransaction(
      id: id,
      accountId: accountId,
      amount: amount,
      direction: direction,
      type: type,
      date: on,
      timestamp: DateTime.utc(on.year, on.month, on.day, 12, _seq),
      source: source,
      status: status,
      merchant: merchant,
      goalId: goalId,
      fixedCostId: fixedCostId,
      transferPairId: transferPairId,
    );
  }
}
