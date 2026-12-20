/// The one first-of-day limit function (ADR-0005, CEO 2026-12-18): home and
/// every background path (plan, alerts) fix the day's snapshot with it, so
/// whichever runs first gives the same number.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/ledger/ledger.dart';

/// Today's limit and the free money it comes from, worked out now with the
/// money that came in today (CEO 2026-12-18): the engine's start-of-day free
/// money leaves today's entries out, so what today's income, refunds and pay
/// above the expected salary add to the month's free money is put back.
/// Today's spending stays out (ADR-0005). Never below the engine's
/// start-of-day number.
({Money limit, Money freeNow}) todayLimit(
  BudgetEngine engine,
  BudgetInput input,
  CalendarDate day,
) {
  final status = engine.dayStatus(input, day);
  bool inToday(LedgerTransaction t) =>
      t.date == day &&
      (t.type == TxnType.income ||
          t.type == TxnType.refund ||
          t.type == TxnType.salary);
  if (!input.transactions.any(inToday) && !input.salaries.any(inToday)) {
    return (limit: status.allowance, freeNow: status.remainingAtDayStart);
  }
  final without = BudgetInput(
    cycle: input.cycle,
    calendar: input.calendar,
    expectedIncome: input.expectedIncome,
    accounts: input.accounts,
    fixedCosts: input.fixedCosts,
    goals: input.goals,
    goalSavedBeforeCycle: input.goalSavedBeforeCycle,
    transactions: [
      for (final t in input.transactions)
        if (!inToday(t)) t,
    ],
    salaries: [
      for (final t in input.salaries)
        if (!inToday(t)) t,
    ],
    carriedOver: input.carriedOver,
    accountBalancesAtCycleStart: input.accountBalancesAtCycleStart,
    openingFunds: input.openingFunds,
  );
  final added = Money.max(
    engine.cycleBudget(input, day).freePool -
        engine.cycleBudget(without, day).freePool,
    Money.zero,
  );
  final now = status.remainingAtDayStart + added;
  return (
    limit: Money.max(
      now.floorDiv(status.daysLeft).floorToRupee(),
      status.allowance,
    ),
    freeNow: now,
  );
}
