/// What a spending plan means for the month (ADR-0013 §2).
///
/// The advice is computed by the existing [BudgetEngine], not by a separate
/// formula: the same [BudgetInput] plus synthetic spends at the plan amount,
/// compared with a baseline where each day spends its allowance. Pure and
/// deterministic; the engine contract is unchanged.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../budget/budget_engine.dart';
import '../ledger/ledger.dart';
import 'spending_plan.dart';

/// The single piece of advice for a plan.
sealed class PlanOutcome {
  const PlanOutcome();
}

/// The plan is the allowance, near enough.
final class OnTrack extends PlanOutcome {
  /// Creates the outcome.
  const OnTrack();
}

/// Spending less: about [extra] more stays with the user (by salary day for
/// an until-salary plan; for the days ahead for a today plan).
final class SaveMore extends PlanOutcome {
  /// Creates the outcome.
  const SaveMore(this.extra);

  /// How much more is kept.
  final Money extra;
}

/// Spending more today: each later day gets [perDayAfter] instead of
/// [usualPerDay].
final class LeavesLess extends PlanOutcome {
  /// Creates the outcome.
  const LeavesLess({required this.perDayAfter, required this.usualPerDay});

  /// Allowance per day after today with the plan.
  final Money perDayAfter;

  /// Allowance per day after today when today spends its allowance.
  final Money usualPerDay;
}

/// The month would go over by [amount]: the main saving (or every goal
/// reserve) can't be kept.
final class SavingShort extends PlanOutcome {
  /// Creates the outcome.
  const SavingShort(this.amount);

  /// How far short.
  final Money amount;
}

/// The month would go over and the first goal to lose money is [goalId],
/// short by [amount]. Show [publicName] only (D13).
final class GoalShort extends PlanOutcome {
  /// Creates the outcome.
  const GoalShort({
    required this.goalId,
    required this.publicName,
    required this.isSurprise,
    required this.amount,
  });

  /// The goal's id.
  final String goalId;

  /// `Goal.publicName`: never the private name of a surprise goal.
  final String publicName;

  /// Whether it is a surprise goal.
  final bool isSurprise;

  /// How much it would lose.
  final Money amount;
}

/// Projects a [SpendingPlan] with the engine.
final class PlanProjection {
  /// Creates the projection over [engine].
  const PlanProjection(this.engine);

  /// The app's budget engine.
  final BudgetEngine engine;

  /// Differences under a rupee are "on track".
  static const _noise = Money.rupees(1);

  /// Advice for [plan] on [today], where the day's fixed allowance is
  /// [allowance] (ADR-0005) and [input] is today's cycle input.
  /// [savingsGoalId] is the user's main savings goal, if any: a shortfall
  /// that lands on it is reported as [SavingShort].
  PlanOutcome project({
    required BudgetInput input,
    required CalendarDate today,
    required Money allowance,
    required SpendingPlan plan,
    String? savingsGoalId,
  }) {
    final accountId = _spendAccount(input);
    if (accountId == null) return const OnTrack();
    final spent = engine
        .dayStatus(input, today, persistedAllowance: allowance)
        .spentToday;
    final planToday = Money.max(plan.daily - spent, Money.zero);
    final usualToday = Money.max(allowance - spent, Money.zero);
    final diff = planToday - usualToday;
    final hasTomorrow = input.cycle.daysLeftFrom(today) > 1;
    final tomorrow = today.addDays(1);
    // Already over today's allowance: a today plan can't undo that, so say
    // what it costs instead of "right in line" (review of WP 1d-04).
    final over = spent > allowance;
    if (over && plan.scope == PlanScope.today) {
      if (!hasTomorrow) {
        final leftover = engine.closeCycle(input).leftover;
        return leftover.isNegative
            ? _short(input, today, -leftover, savingsGoalId)
            : const OnTrack();
      }
      final after = engine.dayStatus(input, tomorrow);
      if (after.remainingAtDayStart.isNegative) {
        return _short(input, today, -after.remainingAtDayStart, savingsGoalId);
      }
      return LeavesLess(perDayAfter: after.allowance, usualPerDay: allowance);
    }
    if (diff.paise.abs() < _noise.paise && plan.scope == PlanScope.today) {
      return const OnTrack();
    }

    BudgetInput withSpends(Money first, Money? everyLaterDay) {
      final extra = <LedgerTransaction>[
        if (first.isPositive) _spend(accountId, today, first),
        if (everyLaterDay != null && everyLaterDay.isPositive)
          for (var d = tomorrow; !d.isAfter(input.cycle.end); d = d.addDays(1))
            _spend(accountId, d, everyLaterDay),
      ];
      return _plus(input, extra);
    }

    if (plan.scope == PlanScope.today) {
      if (diff.isNegative) return SaveMore(-diff);
      if (!hasTomorrow) {
        final leftover = engine
            .closeCycle(withSpends(planToday, null))
            .leftover;
        return leftover.isNegative
            ? _short(input, today, -leftover, savingsGoalId)
            : const OnTrack();
      }
      final after = engine.dayStatus(withSpends(planToday, null), tomorrow);
      if (after.remainingAtDayStart.isNegative) {
        return _short(input, today, -after.remainingAtDayStart, savingsGoalId);
      }
      final usual = engine.dayStatus(withSpends(usualToday, null), tomorrow);
      return LeavesLess(
        perDayAfter: after.allowance,
        usualPerDay: usual.allowance,
      );
    }

    // Until salary: the plan every remaining day.
    final planned = engine
        .closeCycle(withSpends(planToday, plan.daily))
        .leftover;
    if (planned.isNegative) {
      return _short(input, today, -planned, savingsGoalId);
    }
    final usualPerDay = hasTomorrow
        ? engine.dayStatus(withSpends(usualToday, null), tomorrow).allowance
        : Money.zero;
    final usual = engine
        .closeCycle(withSpends(usualToday, usualPerDay))
        .leftover;
    final more = planned - usual;
    return more >= _noise ? SaveMore(more) : const OnTrack();
  }

  /// Walks this cycle's goal reserves from the lowest priority up.
  PlanOutcome _short(
    BudgetInput input,
    CalendarDate today,
    Money shortfall,
    String? savingsGoalId,
  ) {
    final allocations = engine.cycleBudget(input, today).goalPlan.allocations;
    final reserved = Money.sum(allocations.map((a) => a.allocated));
    if (shortfall > reserved) return SavingShort(shortfall);
    final byId = {for (final g in input.goals) g.id: g};
    for (final a in allocations.reversed) {
      if (!a.allocated.isPositive) continue;
      final goal = byId[a.goalId];
      if (goal == null) continue;
      final taken = Money.min(shortfall, a.allocated);
      if (goal.id == savingsGoalId) return SavingShort(taken);
      return GoalShort(
        goalId: goal.id,
        publicName: goal.publicName,
        isSurprise: goal.isSurprise,
        amount: taken,
      );
    }
    return SavingShort(shortfall);
  }

  static String? _spendAccount(BudgetInput input) {
    final open = input.accounts.where((a) => !a.isArchived).toList();
    return (open.where((a) => a.kind != AccountKind.creditCard).firstOrNull ??
            open.firstOrNull)
        ?.id;
  }

  static LedgerTransaction _spend(
    String accountId,
    CalendarDate day,
    Money m,
  ) => LedgerTransaction(
    id: 'plan-projection-$day',
    accountId: accountId,
    amount: m,
    direction: TxnDirection.debit,
    type: TxnType.spend,
    date: day,
    timestamp: DateTime.utc(day.year, day.month, day.day, 12),
    source: TxnSource.manual,
  );

  static BudgetInput _plus(BudgetInput i, List<LedgerTransaction> extra) =>
      BudgetInput(
        cycle: i.cycle,
        calendar: i.calendar,
        expectedIncome: i.expectedIncome,
        accounts: i.accounts,
        fixedCosts: i.fixedCosts,
        goals: i.goals,
        goalSavedBeforeCycle: i.goalSavedBeforeCycle,
        transactions: [...i.transactions, ...extra],
        salaries: i.salaries,
        carriedOver: i.carriedOver,
        accountBalancesAtCycleStart: i.accountBalancesAtCycleStart,
        openingFunds: i.openingFunds,
      );
}
