/// Month in review (WP 1e-03, BLUEPRINT §4.2 "every rupee has a job",
/// ADR-0010): one salary cycle's story in numbers that add up to the paise.
///
/// Pure: built only from the engine's own [CycleBudget] for the cycle, the
/// cycle's transactions and each day's fixed limit, so the page can never
/// tell a different story from the engine. The equation it shows is
///
///     moneyIn + openingFunds + carriedOver
///       − bills − cardOwed − goalsSetAside − spent + laterChanges = left
///
/// and it holds exactly, by construction ([balances]). For a closed cycle
/// `left` is the cycle's `CycleClose.leftover`.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../budget/budget_engine.dart';
import '../budget/cycle.dart';
import '../categories/spend_categories.dart';
import '../ledger/ledger.dart';

/// One finished day with a fixed limit (ADR-0005): the limit shown that day
/// and what was spent against it.
final class DayResult {
  /// Creates the day.
  const DayResult({
    required this.day,
    required this.limit,
    required this.spent,
  });

  /// The day.
  final CalendarDate day;

  /// That day's limit: its saved snapshot, or the user's plan when one
  /// applied (ADR-0013 §1).
  final Money limit;

  /// Counted spending that day (the engine's `DayStatus.spentToday`).
  final Money spent;

  /// limit − spent: positive was left over, negative was over.
  Money get left => limit - spent;

  /// Spending stayed within the limit (exactly at the limit counts).
  bool get isWithin => spent <= limit;
}

/// What one cycle's money did.
final class MonthReview {
  /// Creates a review. Prefer [MonthReview.build].
  const MonthReview({
    required this.cycle,
    required this.asOf,
    required this.isClosed,
    required this.moneyIn,
    required this.openingFunds,
    required this.carriedOver,
    required this.bills,
    required this.cardOwed,
    required this.goalsSetAside,
    required this.spent,
    required this.spentByCategory,
    required this.laterChanges,
    required this.left,
    required this.days,
  });

  /// Builds the review from the engine's [budget] for [input]'s cycle.
  ///
  /// [answers] maps a payee key (`payeeKeyOf`) to the user's category.
  /// [closedLeftover] is the frozen `CycleClose.leftover` of a closed
  /// cycle: when entries changed after the close, the difference shows as
  /// its own line ([laterChanges]) instead of being hidden, and [left] is
  /// the frozen number. [days] are the finished days with a fixed limit.
  factory MonthReview.build({
    required BudgetInput input,
    required CycleBudget budget,
    required Map<String, String> answers,
    required List<DayResult> days,
    Money? closedLeftover,
  }) {
    final cycle = input.cycle;
    final spent = budget.netSpend + budget.goalOverflow;
    final remaining = budget.remaining;
    return MonthReview(
      cycle: cycle,
      asOf: budget.asOf,
      isClosed: closedLeftover != null,
      moneyIn: budget.income - input.openingFunds,
      openingFunds: input.openingFunds,
      carriedOver: budget.carriedOver,
      bills: budget.fixedCostReserve,
      cardOwed: budget.openingLiabilities,
      // Reserved for goals, less what came back after a deadline, plus real
      // deposits beyond the reserve (ADR-0010 §4–5).
      goalsSetAside:
          budget.goalPlan.totalAllocated -
          budget.releasedGoalSurplus +
          budget.extraGoalSaving,
      spent: spent,
      spentByCategory: _byCategory(
        input,
        budget.asOf,
        answers: answers,
        spent: spent,
      ),
      laterChanges: closedLeftover == null
          ? Money.zero
          : closedLeftover - remaining,
      left: closedLeftover ?? remaining,
      days: List.unmodifiable(days),
    );
  }

  /// The cycle.
  final Cycle cycle;

  /// Last day counted (the cycle's end, or today while it runs).
  final CalendarDate asOf;

  /// The cycle has ended and was closed (ADR-0010).
  final bool isClosed;

  /// Salary (or the expected salary until it arrives) plus other money in.
  final Money moneyIn;

  /// Money already in hand when tracking started mid-cycle (BLUEPRINT §6).
  final Money openingFunds;

  /// Last month's leftover carried in; negative for an overspent month.
  final Money carriedOver;

  /// Monthly bills: paid amounts, and the full amount of bills not yet paid.
  final Money bills;

  /// Credit card amounts owed when tracking started (first month only).
  final Money cardOwed;

  /// Set aside for goals and yearly bills.
  final Money goalsSetAside;

  /// Counted spending: spends − refunds, plus goal spending beyond what the
  /// goal had.
  final Money spent;

  /// [spent] by the user's payee categories, biggest first, then "Other"
  /// (name null) holding the rest, so the totals add up to [spent] exactly.
  final List<CategoryTotal> spentByCategory;

  /// For a closed cycle: frozen leftover − the cycle as it reads today
  /// (entries changed after it closed). Zero otherwise.
  final Money laterChanges;

  /// Free money left: the engine's remaining, or the frozen leftover.
  final Money left;

  /// Finished days with a fixed limit, oldest first.
  final List<DayResult> days;

  /// The equation holds to the paise (always true for [MonthReview.build]).
  bool get balances =>
      moneyIn +
          openingFunds +
          carriedOver -
          bills -
          cardOwed -
          goalsSetAside -
          spent +
          laterChanges ==
      left;

  /// Days that stayed within their limit.
  int get daysWithinLimit => days.where((d) => d.isWithin).length;

  /// The day with the most left over, if any day had a limit.
  DayResult? get bestDay {
    DayResult? best;
    for (final d in days) {
      if (best == null || d.left > best.left) best = d;
    }
    return best;
  }

  /// The day closest to (or furthest over) its limit; null when it would be
  /// the same as [bestDay].
  DayResult? get toughestDay {
    DayResult? worst;
    for (final d in days) {
      if (worst == null || d.left < worst.left) worst = d;
    }
    final best = bestDay;
    return worst == null || best == null || worst.left == best.left
        ? null
        : worst;
  }

  /// Spending by category, the way the engine counts spending: spends and
  /// refunds (a refund of goal spending goes back to the goal, not here).
  /// Goal spending beyond the goal's money has no payee answer, so it is
  /// part of "Other".
  static List<CategoryTotal> _byCategory(
    BudgetInput input,
    CalendarDate asOf, {
    required Map<String, String> answers,
    required Money spent,
  }) {
    final cycle = input.cycle;
    final counted = [
      for (final t in input.transactions)
        if (t.isCounted && cycle.contains(t.date) && !t.date.isAfter(asOf)) t,
    ];
    final byId = {for (final t in counted) t.id: t};
    final totals = <String, Money>{};
    for (final t in counted) {
      final Money amount;
      switch (t.type) {
        case TxnType.spend:
          amount = t.direction == TxnDirection.debit ? t.amount : -t.amount;
        case TxnType.refund:
          if (byId[t.refundOfId]?.type == TxnType.goalSpending) continue;
          amount = -t.amount;
        default:
          continue;
      }
      // A refund with no answer of its own follows the spend it refunds.
      final original = t.type == TxnType.refund ? byId[t.refundOfId] : null;
      final category =
          answers[payeeKeyOf(t.merchant)] ??
          (original == null ? null : answers[payeeKeyOf(original.merchant)]);
      if (category == null) continue;
      totals[category] = (totals[category] ?? Money.zero) + amount;
    }
    final rows =
        <CategoryTotal>[
          for (final MapEntry(:key, :value) in totals.entries)
            if (value.isPositive) (name: key, total: value),
        ]..sort((a, b) {
          final byTotal = b.total.compareTo(a.total);
          return byTotal != 0 ? byTotal : a.name!.compareTo(b.name!);
        });
    // Refunds no answer can place may leave the named totals above `spent`:
    // trim the largest first, so "Other" is never negative and the lines
    // still add up to `spent` exactly.
    var excess = Money.sum(rows.map((c) => c.total)) - spent;
    final named = <CategoryTotal>[];
    for (final row in rows) {
      var total = row.total;
      if (excess.isPositive) {
        final cut = total < excess ? total : excess;
        total -= cut;
        excess -= cut;
      }
      if (total.isPositive) named.add((name: row.name, total: total));
    }
    final other = spent - Money.sum(named.map((c) => c.total));
    return [
      ...named,
      if (!other.isZero && (other.isPositive || named.isEmpty))
        (name: null, total: other),
    ];
  }
}
