/// Budget engine contract: the "safe to spend today" brain
/// (BLUEPRINT §4, ADR-0005, ADR-0006).
///
/// Pure and deterministic: same input → same output. No I/O, no clock.
/// The app layer persists the start-of-day allowance (DailySnapshot) so the
/// hero number stays stable within a day.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../goals/goal.dart';
import '../ledger/ledger.dart';
import 'cycle.dart';
import 'cycle_close.dart';

/// Everything the engine needs for one cycle.
final class BudgetInput {
  /// Creates input.
  const BudgetInput({
    required this.cycle,
    required this.calendar,
    required this.expectedIncome,
    required this.accounts,
    required this.fixedCosts,
    required this.goals,
    required this.goalSavedBeforeCycle,
    required this.transactions,
    required this.salaries,
    this.carriedOver = Money.zero,
    this.accountBalancesAtCycleStart = const {},
    this.openingFunds = Money.zero,
    this.moneyInForSpending = const {},
  });

  /// The cycle being computed.
  final Cycle cycle;

  /// Calendar (for multi-cycle goals).
  final CycleCalendar calendar;

  /// Salary expected this cycle. Used until a salary in [salaries] has
  /// arrived; a late salary (e.g. 6th instead of 5th) never produces a
  /// negative allowance (Persona A A-12). Extra [TxnType.income] adds on top
  /// and never replaces it (BLUEPRINT §4.2, B-02).
  final Money expectedIncome;

  /// All tracked accounts (opening liabilities, truth check).
  final List<Account> accounts;

  /// Active fixed costs.
  final List<FixedCost> fixedCosts;

  /// Goals. Only goals with `createdOn ≤ day` count for a given day.
  final List<Goal> goals;

  /// Per goal id: balance carried into this cycle from earlier cycles
  /// (closed-cycle summaries, ADR-0010 §2).
  final Map<String, Money> goalSavedBeforeCycle;

  /// Per account id: its balance at the start of [cycle] (before any of the
  /// cycle's transactions), in the same convention as
  /// [Account.openingBalance] (a credit card's value is the amount owed).
  /// Used by the truth check (ADR-0006, backlog B-03). An account missing
  /// here starts from its opening balance, which is right only when it was
  /// opened during this cycle; load it with `AccountRepository.balancesAt`.
  final Map<String, Money> accountBalancesAtCycleStart;

  /// Money already in hand when tracking starts part-way through this cycle
  /// (bank + cash entered at setup). It funds the rest of the first cycle
  /// like income, goals first (BLUEPRINT §6 onboarding). Zero otherwise.
  final Money openingFunds;

  /// Free money carried over from the previous cycle's leftover; negative
  /// for an overspent cycle (ADR-0010 §6). Added to the free pool.
  final Money carriedOver;

  /// Counted transactions dated within [cycle] (any order). Salary
  /// transactions here only move real money (truth check); income comes
  /// from [salaries].
  final List<LedgerTransaction> transactions;

  /// The salaries that fund this cycle, whatever their date
  /// (`attributeSalaries`, BLUEPRINT §4.2, B-02). Each counts from its date
  /// (an early salary, dated before the cycle, from day 1). Required, so no
  /// caller can silently fall back to the expected salary.
  final List<LedgerTransaction> salaries;

  /// Per extra-income transaction id ([TxnType.income]): the part the user
  /// keeps for spending (CEO ruling B-90, 2026-12-20/21). Goals are planned
  /// as if that part had not come in, so it all reaches free money; the
  /// rest, and every income not listed (unanswered), tops up goals first
  /// (ADR-0010 §6 "never cut goals"). Clamped to 0 … the amount.
  final Map<String, Money> moneyInForSpending;

  /// This input with [moneyInForSpending] replaced (B-90: comparing goals
  /// first with spending first for one money in).
  BudgetInput withMoneyInForSpending(Map<String, Money> value) => BudgetInput(
    cycle: cycle,
    calendar: calendar,
    expectedIncome: expectedIncome,
    accounts: accounts,
    fixedCosts: fixedCosts,
    goals: goals,
    goalSavedBeforeCycle: goalSavedBeforeCycle,
    transactions: transactions,
    salaries: salaries,
    carriedOver: carriedOver,
    accountBalancesAtCycleStart: accountBalancesAtCycleStart,
    openingFunds: openingFunds,
    moneyInForSpending: value,
  );
}

/// Outcome of the continuous truth check (ADR-0006): does real money cover
/// what is promised?
final class TruthCheck {
  /// Creates a truth check.
  const TruthCheck({required this.liquidMoney, required this.committedMoney});

  /// Bank + cash + wallet balances minus credit card amounts owed.
  final Money liquidMoney;

  /// Unpaid fixed-cost reserves + goal balances.
  final Money committedMoney;

  /// True when real money covers commitments.
  bool get isHealthy => liquidMoney >= committedMoney;

  /// How far short we are (zero when healthy).
  Money get gap => isHealthy ? Money.zero : committedMoney - liquidMoney;
}

/// Cycle-level breakdown ("every rupee has a job").
final class CycleBudget {
  /// Creates a breakdown.
  const CycleBudget({
    required this.cycle,
    required this.asOf,
    required this.income,
    required this.carriedOver,
    required this.fixedCostReserve,
    required this.openingLiabilities,
    required this.goalPlan,
    required this.freePool,
    required this.netSpend,
    required this.goalOverflow,
    required this.extraGoalSaving,
    required this.releasedGoalSurplus,
    required this.releasedByGoal,
    required this.remaining,
    required this.truthCheck,
  });

  /// Cycle.
  final Cycle cycle;

  /// Date the breakdown reflects (transactions dated ≤ asOf).
  final CalendarDate asOf;

  /// Actual income in the cycle, or expected income if none yet.
  final Money income;

  /// Previous cycle's leftover carried in (BudgetInput.carriedOver).
  final Money carriedOver;

  /// Sum over fixed costs of: actual paid amount if paid this cycle,
  /// otherwise maxAmount. (Paid below max → surplus released; above max →
  /// overflow reduces the free pool.)
  final Money fixedCostReserve;

  /// One-time credit card amounts owed at install, in the account's first cycle.
  final Money openingLiabilities;

  /// Goal reserves for this cycle.
  final GoalPlan goalPlan;

  /// income + carriedOver − fixedCostReserve − openingLiabilities − goal
  /// reserves (+ envelopes released after their deadline).
  final Money freePool;

  /// Spends − refunds (excluding transfers, fixed-cost payments, covered
  /// goal spending, lent/borrowed).
  final Money netSpend;

  /// Goal spending beyond a goal's balance, which counts against free money
  /// (Persona A A-19).
  final Money goalOverflow;

  /// Real deposits to goals beyond this cycle's reserve: they move free
  /// money into the goal (ADR-0010 §4, B-06). Deposits up to the reserve
  /// cost nothing extra; the reserve already paid for them.
  final Money extraGoalSaving;

  /// Unused money of by-date goals past their deadline, back in free money
  /// and already included in [freePool] (BLUEPRINT §4.2 range goals; A-18,
  /// A-25; backlog B-04). The purse asks where it goes.
  final Money releasedGoalSurplus;

  /// [releasedGoalSurplus] per goal id, so the purse can say
  /// "₹2,500 left over from the trip" (`GoalSurplusReleased`).
  final Map<String, Money> releasedByGoal;

  /// freePool − netSpend − goalOverflow − extraGoalSaving.
  final Money remaining;

  /// Real-money check.
  final TruthCheck truthCheck;
}

/// Today's hero numbers.
final class DayStatus {
  /// Creates a status.
  const DayStatus({
    required this.date,
    required this.allowance,
    required this.spentToday,
    required this.daysLeft,
    required this.remainingAtDayStart,
  });

  /// The day.
  final CalendarDate date;

  /// Stable allowance fixed at start of day:
  /// floorToRupee(remainingAtDayStart ÷ daysLeft); never negative
  /// (a negative remainder yields zero).
  final Money allowance;

  /// Net counted spending on [date] (spends − refunds + goal overflow +
  /// extra goal saving).
  final Money spentToday;

  /// Days from [date] through cycle end, inclusive.
  final int daysLeft;

  /// Remaining free money using only transactions dated before [date].
  final Money remainingAtDayStart;

  /// allowance − spentToday (negative = overspent today).
  Money get leftToday => allowance - spentToday;

  /// True if today's spending exceeded the allowance.
  bool get isOverspent => leftToday.isNegative;
}

/// The budget engine.
///
/// Golden numbers it must reproduce (docs/test-data/persona-A):
/// - Dec 5 2026, savings goal only → allowance ₹1,669
/// - Dec 14 2026, trip goal added, ₹17,000 spent Dec 5–13 → allowance ₹943
/// - Jan 5 2027, savings + gift → allowance ₹1,379
abstract interface class BudgetEngine {
  /// Full breakdown as of [asOf] (inclusive).
  CycleBudget cycleBudget(BudgetInput input, CalendarDate asOf);

  /// Status for [day]. If [persistedAllowance] is given (from the day's
  /// snapshot) it is used as-is so the number never jumps within a day
  /// (ADR-0005); otherwise it is computed from start-of-day state.
  DayStatus dayStatus(
    BudgetInput input,
    CalendarDate day, {
    Money? persistedAllowance,
  });

  /// Summary of the whole cycle once it has ended (ADR-0010): every
  /// transaction in the cycle counts, and by-date goals whose deadline falls
  /// in the cycle (even on its last day) release their unused envelope.
  /// Goals and accounts created after the cycle's end are ignored.
  CycleClose closeCycle(BudgetInput input);
}
