/// Default budget engine: "every rupee has a job" (BLUEPRINT §4, ADR-0005,
/// ADR-0006).
///
/// Pure and deterministic. All arithmetic is integer paise ([Money]).
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../goals/goal.dart';
import '../goals/goal_ordering.dart';
import '../goals/priority_goal_planner.dart';
import '../ledger/ledger.dart';
import 'budget_engine.dart';
import 'cycle.dart';
import 'cycle_close.dart';
import 'salary_attribution.dart';
import 'spending_floor.dart';

/// Implements [BudgetEngine] per BLUEPRINT §4 and ADR-0005/0006.
///
/// How a cycle is evaluated (BLUEPRINT §4.2):
/// 1. **Base** = income − fixed-cost reserve − opening liabilities.
///    Income is the salary funding this cycle, else the expected salary
///    (A-12), plus any extra income (bonus, cashback; B-02). Extra income
///    the user kept for spending (B-90) is left out when goals are planned. A fixed cost reserves its max until a linked payment arrives,
///    then its actual amount (surplus released A-02, overflow A-03).
/// 2. **Goal reserves**: goals that existed at cycle start are planned against
///    the base. A goal created mid-cycle is planned on its creation day
///    against the money still free at the start of that day (A-15), so it
///    never takes money already spent or already promised to other goals.
/// 3. **Remaining** = free pool − net spend − goal overflow, where goal
///    spending first consumes its goal's balance and only the excess counts
///    against free money (A-17, A-19).
/// 4. **Release after the deadline**: from the day after a by-date goal's
///    deadline (deadline inside this cycle), whatever is left in its
///    envelope goes back to free money (BLUEPRINT §4.2 range goals, A-16,
///    A-18, A-25). The released amount is added to [CycleBudget.freePool];
///    the purse asks where it goes (app layer). Goal spending tagged to the
///    goal after the deadline still draws on the envelope first, so a trip
///    that runs past its deadline (Dec 30–31) is charged exactly once
///    (A-18, A-19).
/// 5. **Deposits fill the reserve first** (ADR-0010 §4, B-06): a real
///    deposit tagged to a goal costs free money only for the part beyond
///    that goal's reserve this cycle.
/// 6. **Cycle close** (ADR-0010): [closeCycle] evaluates the finished cycle
///    and reports each goal's movement and the leftover.
/// 7. **Spending floor** (CEO ruling 2026-12-21, B-07): all goals together
///    receive at most [goalCapFor] of the base in a cycle, so at least
///    [spendingFloorPercent]% of what is left after bills stays for daily
///    spending. Lower-priority goals absorb the cut and are reported
///    underfunded (A-20, A-21).
final class DefaultBudgetEngine implements BudgetEngine {
  /// Creates the engine.
  const DefaultBudgetEngine({
    this.planner = const PriorityGoalPlanner(),
    this.spendingFloorPercent = spendingFloorShare,
  });

  /// Goal planner used for reserves.
  final GoalPlanner planner;

  /// Percent of what is left after bills that goals can never take
  /// (B-07 ruling; default [spendingFloorShare]).
  final int spendingFloorPercent;

  @override
  CycleBudget cycleBudget(BudgetInput input, CalendarDate asOf) {
    final state = _evaluate(input, txnsThrough: asOf, knownThrough: asOf);
    return CycleBudget(
      cycle: input.cycle,
      asOf: asOf,
      income: state.income,
      carriedOver: input.carriedOver,
      fixedCostReserve: state.fixedCostReserve,
      openingLiabilities: state.openingLiabilities,
      goalPlan: state.goalPlan,
      freePool: state.freePool,
      netSpend: state.effects.netSpend,
      goalOverflow: state.effects.goalOverflow,
      extraGoalSaving: state.effects.extraGoalSaving,
      releasedGoalSurplus: state.released,
      releasedByGoal: state.releasedByGoal,
      remaining: state.remaining,
      truthCheck: state.truthCheck,
    );
  }

  @override
  CycleClose closeCycle(BudgetInput input) {
    final cycle = input.cycle;
    // Only what existed during the cycle; release is judged as of the day
    // after the end so a deadline on the last day still releases (ADR-0010 §5).
    final scoped = BudgetInput(
      cycle: cycle,
      calendar: input.calendar,
      expectedIncome: input.expectedIncome,
      accounts: input.accounts
          .where((a) => !a.openedOn.isAfter(cycle.end))
          .toList(),
      fixedCosts: input.fixedCosts,
      goals: input.goals.where((g) => !g.createdOn.isAfter(cycle.end)).toList(),
      goalSavedBeforeCycle: input.goalSavedBeforeCycle,
      transactions: input.transactions,
      carriedOver: input.carriedOver,
      salaries: input.salaries,
      accountBalancesAtCycleStart: input.accountBalancesAtCycleStart,
      openingFunds: input.openingFunds,
    );
    final state = _evaluate(
      scoped,
      txnsThrough: cycle.end,
      knownThrough: cycle.end.addDays(1),
    );
    final saved = input.goalSavedBeforeCycle;
    final goals = <GoalCycleResult>[];
    for (final goal in scoped.goals.toList()..sort(compareGoalsByPriority)) {
      final id = goal.id;
      final savedBefore = saved[id] ?? Money.zero;
      // Spending from and deposits to a completed or cancelled goal are part
      // of this cycle's math too, so they are always recorded; only release
      // is limited to goals still in the plan.
      final credited = state.effects.creditedTo(id, state.allocations);
      final spent = state.effects.consumedBy(id);
      final balance = savedBefore + credited - spent;
      final released =
          state.goalsById.containsKey(id) &&
              _isReleased(goal, cycle, cycle.end.addDays(1))
          ? Money.max(balance, Money.zero)
          : Money.zero;
      goals.add(
        GoalCycleResult(
          goalId: id,
          savedBefore: savedBefore,
          credited: credited,
          spent: spent,
          released: released,
        ),
      );
    }
    return CycleClose(
      cycle: cycle,
      leftover: state.remaining,
      goals: List.unmodifiable(goals),
    );
  }

  /// Throws [ArgumentError] if [day] is outside `input.cycle`: an allowance
  /// only exists for days of the cycle it divides.
  @override
  DayStatus dayStatus(
    BudgetInput input,
    CalendarDate day, {
    Money? persistedAllowance,
  }) {
    if (!input.cycle.contains(day)) {
      throw ArgumentError.value(day, 'day', 'must fall within input.cycle');
    }
    // ADR-0005: start-of-day state = transactions dated before [day], goals
    // and accounts that exist on [day] (phase-1a "mid-cycle goals").
    final state = _evaluate(
      input,
      txnsThrough: day.addDays(-1),
      knownThrough: day,
    );
    final daysLeft = input.cycle.daysLeftFrom(day);
    final remaining = state.remaining;
    // BLUEPRINT §4.2 / ADR-0005: floorToRupee(remaining ÷ daysLeft), ≥ 0.
    final computed = Money.max(
      remaining.floorDiv(daysLeft).floorToRupee(),
      Money.zero,
    );

    // Today's spending is measured against the start-of-day goal plan, so a
    // goal purchase today is covered by the balance the goal had this morning.
    final throughToday = state.counted
        .where((t) => !t.date.isAfter(day))
        .toList();
    final todayEffects = _applyEffects(
      throughToday,
      allocations: state.allocations,
      savedBefore: input.goalSavedBeforeCycle,
      byId: state.byId,
    );
    // Goal spending today that eats an envelope already released this
    // morning is free money spent today (ADR-0005: left today moves
    // rupee-for-rupee with remaining).
    final releasedEndOfDay = _released(
      state.goalsById.values,
      todayEffects,
      allocations: state.allocations,
      savedBefore: input.goalSavedBeforeCycle,
      cycle: input.cycle,
      knownThrough: day,
    );

    return DayStatus(
      date: day,
      allowance: persistedAllowance ?? computed,
      spentToday:
          todayEffects.costOn(day) + (state.released - releasedEndOfDay),
      daysLeft: daysLeft,
      remainingAtDayStart: remaining,
    );
  }

  /// Evaluates the cycle using transactions dated ≤ [txnsThrough] and
  /// goals/accounts that exist on [knownThrough].
  _CycleState _evaluate(
    BudgetInput input, {
    required CalendarDate txnsThrough,
    required CalendarDate knownThrough,
  }) {
    final cycle = input.cycle;
    final counted =
        input.transactions
            .where((t) => t.isCounted && cycle.contains(t.date))
            .toList()
          ..sort(_chronological);
    final byId = {for (final t in counted) t.id: t};
    final upTo = counted.where((t) => !t.date.isAfter(txnsThrough)).toList();

    // B-02: salaries come from their own list (attributed elsewhere), so
    // one dated here but funding the next cycle never counts twice.
    final salaries = input.salaries
        .where(
          (t) =>
              t.type == TxnType.salary &&
              t.isCounted &&
              !t.date.isAfter(txnsThrough),
        )
        .toList();
    final income =
        _income(upTo, salaries, input.expectedIncome, cycle) +
        input.openingFunds;
    final fixed = _fixedCosts(upTo, input.fixedCosts, cycle);
    final liabilities = _openingLiabilities(
      input.accounts,
      cycle,
      knownThrough,
    );
    final base = freeAfterBills(
      income: income,
      fixedCostReserve: fixed.reserve,
      openingLiabilities: liabilities,
    );
    // B-07 ruling: goals together never take more than this in the cycle.
    final goalCap = goalCapFor(base, floorShare: spendingFloorPercent);
    // B-90: money in the user kept for spending is never planned for goals.
    final keptForSpending = Money.sum(
      upTo.where((t) => t.type == TxnType.income).map((t) {
        final kept = input.moneyInForSpending[t.id];
        if (kept == null || !kept.isPositive) return Money.zero;
        return kept > t.amount ? t.amount : kept;
      }),
    );
    // ADR-0010 §6: carried-over money joins free money but never changes the
    // reserves planned at cycle start, so a deficit can't cut goals. A goal
    // created mid-cycle plans from what is really left, carry included.
    final carried = input.carriedOver;

    // Group goals by the day they are planned on: the cycle start for goals
    // that already existed, otherwise their creation day (BLUEPRINT §4.2
    // "mid-cycle goals reserve from the remaining free money immediately").
    final goalsById = <String, Goal>{};
    final groups = <CalendarDate, List<Goal>>{};
    for (final goal in input.goals) {
      if (!isPlannable(goal) || goal.createdOn.isAfter(knownThrough)) {
        continue;
      }
      goalsById[goal.id] = goal;
      final planDay = goal.createdOn.isAfter(cycle.start)
          ? goal.createdOn
          : cycle.start;
      (groups[planDay] ??= <Goal>[]).add(goal);
    }

    final allocations = <String, Money>{};
    final planned = <GoalAllocation>[];
    for (final planDay in groups.keys.toList()..sort()) {
      final before = upTo.where((t) => t.date.isBefore(planDay)).toList();
      final effects = _applyEffects(
        before,
        allocations: allocations,
        savedBefore: input.goalSavedBeforeCycle,
        byId: byId,
      );
      // Envelopes released before this plan day are free money again.
      final released = _released(
        goalsById.values.where((g) => allocations.containsKey(g.id)),
        effects,
        allocations: allocations,
        savedBefore: input.goalSavedBeforeCycle,
        cycle: cycle,
        knownThrough: planDay,
      );
      final available =
          base -
          Money.sum(allocations.values) +
          released -
          effects.netSpend -
          effects.goalOverflow -
          effects.extraGoalSaving -
          keptForSpending +
          (planDay == cycle.start ? Money.zero : carried);
      final plan = planner.plan(
        GoalPlanInput(
          cycle: cycle,
          asOf: planDay,
          goals: groups[planDay]!,
          savedSoFar: input.goalSavedBeforeCycle,
          // B-07: never more than the cap still unused this cycle; an
          // envelope released back to free money no longer uses its share.
          availableForGoals: Money.min(
            available,
            goalCap - Money.sum(allocations.values) + released,
          ),
          calendar: input.calendar,
        ),
      );
      for (final a in plan.allocations) {
        allocations[a.goalId] =
            (allocations[a.goalId] ?? Money.zero) + a.allocated;
        planned.add(a);
      }
    }
    planned.sort((a, b) {
      final ga = goalsById[a.goalId];
      final gb = goalsById[b.goalId];
      if (ga == null || gb == null) return a.goalId.compareTo(b.goalId);
      return compareGoalsByPriority(ga, gb);
    });
    final goalPlan = GoalPlan(List.unmodifiable(planned));

    final effects = _applyEffects(
      upTo,
      allocations: allocations,
      savedBefore: input.goalSavedBeforeCycle,
      byId: byId,
    );
    final releasedByGoal = _releasedByGoal(
      goalsById.values,
      effects,
      allocations: allocations,
      savedBefore: input.goalSavedBeforeCycle,
      cycle: cycle,
      knownThrough: knownThrough,
    );
    final released = Money.sum(releasedByGoal.values);
    final freePool = base + carried - goalPlan.totalAllocated + released;

    // A released envelope is free money again, so it is no longer committed.
    final committed =
        fixed.unpaidReserve +
        Money.sum(
          goalsById.values
              .where((g) => !_isReleased(g, cycle, knownThrough))
              .map(
                (g) => Money.max(
                  effects.balanceOf(
                    g.id,
                    input.goalSavedBeforeCycle,
                    allocations,
                  ),
                  Money.zero,
                ),
              ),
        );

    return _CycleState(
      counted: counted,
      byId: byId,
      goalsById: goalsById,
      allocations: allocations,
      released: released,
      releasedByGoal: Map.unmodifiable(releasedByGoal),
      income: income,
      fixedCostReserve: fixed.reserve,
      openingLiabilities: liabilities,
      goalPlan: goalPlan,
      freePool: freePool,
      effects: effects,
      truthCheck: TruthCheck(
        // Real money moves on its own date, whichever cycle a salary funds.
        liquidMoney: _liquidMoney(
          input.accounts
              .where((a) => !a.openedOn.isAfter(knownThrough))
              .toList(),
          upTo,
          input.accountBalancesAtCycleStart,
        ),
        committedMoney: committed,
      ),
    );
  }

  /// True once [goal]'s envelope is released: it is a by-date goal whose
  /// deadline falls inside [cycle] and [knownThrough] is after that deadline
  /// (BLUEPRINT §4.2 "after the deadline, release the unused part"; A-16).
  ///
  /// A deadline in an earlier cycle is not released again here: its leftover
  /// was released in the cycle that contained the deadline.
  static bool _isReleased(Goal goal, Cycle cycle, CalendarDate knownThrough) {
    final deadline = goal.deadline;
    return goal.kind == GoalKind.byDate &&
        deadline != null &&
        cycle.contains(deadline) &&
        knownThrough.isAfter(deadline);
  }

  /// Unused envelope money of released [goals] (A-16, A-18, A-25): each
  /// goal's positive balance after [effects]. An overspent goal releases
  /// nothing; its excess is already goal overflow (A-19).
  static Money _released(
    Iterable<Goal> goals,
    _Effects effects, {
    required Map<String, Money> allocations,
    required Map<String, Money> savedBefore,
    required Cycle cycle,
    required CalendarDate knownThrough,
  }) => Money.sum(
    _releasedByGoal(
      goals,
      effects,
      allocations: allocations,
      savedBefore: savedBefore,
      cycle: cycle,
      knownThrough: knownThrough,
    ).values,
  );

  /// [_released] per goal id; goals that release nothing are left out
  /// (B-04: the purse names the goal the money came from).
  static Map<String, Money> _releasedByGoal(
    Iterable<Goal> goals,
    _Effects effects, {
    required Map<String, Money> allocations,
    required Map<String, Money> savedBefore,
    required Cycle cycle,
    required CalendarDate knownThrough,
  }) => {
    for (final g in goals)
      if (_isReleased(g, cycle, knownThrough))
        if (effects.balanceOf(g.id, savedBefore, allocations) case final b
            when b.isPositive)
          g.id: b,
  };

  /// Salary plus extra income (BLUEPRINT §4.2, B-02: a small credit before
  /// the salary adds to it instead of replacing it).
  ///
  /// Salary = credits − reversals, where credits are:
  /// - [expected] when none has arrived (A-12 late salary);
  /// - what arrived once any pay dated in this cycle has come, or once the
  ///   early money reaches `salaryTopUpShare`% of [expected] (an unpaid
  ///   month shows its real, lower pay);
  /// - otherwise (only a small early advance so far) never less than
  ///   [expected], so the advance can't starve the cycle.
  /// Reversals always subtract, so a bigger reversal can never leave more.
  static Money _income(
    List<LedgerTransaction> txns,
    List<LedgerTransaction> salaries,
    Money expected,
    Cycle cycle,
  ) {
    final credits = salaries
        .where((t) => t.direction == TxnDirection.credit)
        .toList();
    final arrived = Money.sum(credits.map((t) => t.amount));
    final reversed = Money.sum(
      salaries
          .where((t) => t.direction == TxnDirection.debit)
          .map((t) => t.amount),
    );
    final paidHere = credits.any((t) => cycle.contains(t.date));
    final Money credited;
    if (credits.isEmpty) {
      credited = expected;
    } else if (paidHere ||
        arrived >= shareOfSalary(expected, salaryTopUpShare)) {
      credited = arrived;
    } else {
      credited = Money.max(arrived, expected);
    }
    final extra = Money.sum(
      txns.where((t) => t.type == TxnType.income).map((t) => -_outflow(t)),
    );
    return credited - reversed + extra;
  }

  /// BLUEPRINT §4.2 variable fixed costs: reserve the max until paid, then
  /// the actual amount (A-02 surplus released, A-03 overflow). A
  /// `fixedCostPayment` with no matching active cost still reduces free money
  /// (as an ad-hoc fixed cost) rather than vanishing, but is never a spend
  /// (A-07).
  ///
  /// A cost counts as paid only while its net paid amount (debits − credited
  /// reversals) is positive: a bounced auto-debit that is fully reversed
  /// leaves the cost unpaid, so the max stays reserved until the retry lands
  /// (CycleBudget.fixedCostReserve, BLUEPRINT §4.2 "reserve the max"). The
  /// unmatched total is clamped at zero so an unmatched credit can never add
  /// free money.
  static _FixedCosts _fixedCosts(
    List<LedgerTransaction> txns,
    List<FixedCost> costs,
    Cycle cycle,
  ) {
    // B-18: a cost added after its due date in this cycle starts next cycle.
    final active = {
      for (final c in costs)
        if (c.appliesIn(cycle)) c.id: c,
    };
    final paid = <String, Money>{};
    var unmatched = Money.zero;
    for (final t in txns) {
      if (t.type != TxnType.fixedCostPayment) continue;
      final id = t.fixedCostId;
      if (id != null && active.containsKey(id)) {
        paid[id] = (paid[id] ?? Money.zero) + _outflow(t);
      } else {
        unmatched += _outflow(t);
      }
    }
    var reserve = Money.max(unmatched, Money.zero);
    var unpaid = Money.zero;
    for (final c in active.values) {
      final actual = paid[c.id];
      if (actual != null && actual.isPositive) {
        reserve += actual;
      } else {
        reserve += c.maxAmount;
        unpaid += c.maxAmount;
      }
    }
    return _FixedCosts(reserve: reserve, unpaidReserve: unpaid);
  }

  /// A-05: credit card debt that existed at install is charged once, in the
  /// cycle containing the card's `openedOn` (those swipes were never counted).
  static Money _openingLiabilities(
    List<Account> accounts,
    Cycle cycle,
    CalendarDate knownThrough,
  ) => Money.sum(
    accounts
        .where(
          (a) =>
              a.kind == AccountKind.creditCard &&
              cycle.contains(a.openedOn) &&
              !a.openedOn.isAfter(knownThrough) &&
              a.openingBalance.isPositive,
        )
        .map((a) => a.openingBalance),
  );

  /// ADR-0006 truth check: bank + cash + wallet balances minus card debt,
  /// each balance = balance at cycle start (B-03; the opening balance when
  /// [startBalances] has none) + credits − debits over [txns].
  static Money _liquidMoney(
    List<Account> accounts,
    List<LedgerTransaction> txns,
    Map<String, Money> startBalances,
  ) {
    final net = <String, Money>{};
    for (final t in txns) {
      net[t.accountId] = (net[t.accountId] ?? Money.zero) - _outflow(t);
    }
    var liquid = Money.zero;
    for (final a in accounts) {
      final delta = net[a.id] ?? Money.zero;
      final start = startBalances[a.id] ?? a.openingBalance;
      if (a.kind == AccountKind.creditCard) {
        // The start value is the amount owed; debits add to it.
        liquid -= start - delta;
      } else {
        liquid += start + delta;
      }
    }
    return liquid;
  }

  /// Walks [txns] (chronological) and works out what each one costs free
  /// money (BLUEPRINT §4.1 effect table):
  /// - spend: + its amount; refund: − its amount (or back into the goal when
  ///   it refunds goal spending; a refund whose original is outside this
  ///   cycle cannot be matched, because BudgetInput carries only this
  ///   cycle's transactions, so it counts as a plain refund — backlog B-08);
  /// - goal spending: only the part beyond the goal's balance (A-19);
  /// - goal saving (real deposit tagged to a goal): only the part beyond the
  ///   goal's reserve this cycle (ADR-0010 §4, B-06); a linked pair counts
  ///   once (its credit leg); untagged goal saving is neutral;
  /// - income, transfers (incl. CC bill A-04/A-06, ATM A-11, own-account
  ///   A-10), fixed-cost payments, lent/borrowed: 0 here (income and fixed
  ///   costs are handled in the base).
  static _Effects _applyEffects(
    List<LedgerTransaction> txns, {
    required Map<String, Money> allocations,
    required Map<String, Money> savedBefore,
    required Map<String, LedgerTransaction> byId,
  }) {
    final effects = _Effects();
    for (final t in txns) {
      switch (t.type) {
        case TxnType.spend:
          effects.addSpend(t.date, _outflow(t));
        case TxnType.refund:
          final original = byId[t.refundOfId];
          final goalId = original?.type == TxnType.goalSpending
              ? original!.goalId
              : null;
          if (goalId != null) {
            effects.goalCredit(t.date, goalId, t.amount);
          } else {
            effects.addSpend(t.date, -t.amount);
          }
        case TxnType.goalSpending:
          final goalId = t.goalId;
          final out = _outflow(t);
          if (goalId == null) {
            // Untagged goal spending has no envelope to draw on.
            effects.addOverflow(t.date, out);
          } else if (out.isNegative) {
            effects.goalCredit(t.date, goalId, -out);
          } else {
            final balance = effects.balanceOf(goalId, savedBefore, allocations);
            final covered = Money.min(out, Money.max(balance, Money.zero));
            effects.consume(goalId, covered);
            effects.addOverflow(t.date, out - covered, goalId: goalId);
          }
        case TxnType.goalSaving:
          final goalId = t.goalId;
          if (goalId != null && _isDepositLeg(t, byId)) {
            effects.deposit(
              t.date,
              goalId,
              _depositAmount(t, byId),
              allocations,
            );
          }
        case TxnType.income:
        case TxnType.salary:
        case TxnType.transfer:
        case TxnType.fixedCostPayment:
        case TxnType.lent:
        case TxnType.lentRepaid:
        case TxnType.borrowed:
        case TxnType.borrowedRepaid:
          break;
      }
    }
    return effects;
  }

  /// A goal deposit recorded as a linked pair (both legs `goalSaving` for the
  /// same goal) counts once, on its credit leg; any other goal saving counts
  /// as itself.
  static bool _isDepositLeg(
    LedgerTransaction t,
    Map<String, LedgerTransaction> byId,
  ) {
    final partner = t.transferPairId == null ? null : byId[t.transferPairId];
    final isPair =
        partner != null &&
        partner.type == TxnType.goalSaving &&
        partner.goalId == t.goalId;
    return !isPair || t.direction == TxnDirection.credit;
  }

  /// Signed deposit: a pair's credit leg moves money into the goal account
  /// (+). A single leg is measured from the tracked account's side: a debit
  /// sends money to an untracked goal account (+), a credit brings it back
  /// (− withdrawal, e.g. a reversed RD deposit). Withdrawals recorded as a
  /// pair are not distinguishable yet (backlog B-17).
  static Money _depositAmount(
    LedgerTransaction t,
    Map<String, LedgerTransaction> byId,
  ) {
    final partner = t.transferPairId == null ? null : byId[t.transferPairId];
    if (partner != null && partner.type == TxnType.goalSaving) return t.amount;
    return _outflow(t);
  }

  /// Signed outflow: positive for a debit, negative for a credit.
  static Money _outflow(LedgerTransaction t) =>
      t.direction == TxnDirection.debit ? t.amount : -t.amount;

  static int _chronological(LedgerTransaction a, LedgerTransaction b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byTime = a.timestamp.compareTo(b.timestamp);
    if (byTime != 0) return byTime;
    return a.id.compareTo(b.id);
  }
}

/// Fixed-cost totals for one evaluation.
final class _FixedCosts {
  const _FixedCosts({required this.reserve, required this.unpaidReserve});

  /// Actual paid amounts + max of unpaid costs + unmatched payments.
  final Money reserve;

  /// Max of costs not yet paid this cycle (truth check).
  final Money unpaidReserve;
}

/// Running free-money effects of a list of transactions.
final class _Effects {
  Money netSpend = Money.zero;
  Money goalOverflow = Money.zero;
  Money extraGoalSaving = Money.zero;
  final Map<String, Money> _consumed = {};
  final Map<String, Money> _deposited = {};
  final Map<String, Money> _overflowByGoal = {};
  final Map<CalendarDate, Money> _costByDay = {};

  void addSpend(CalendarDate day, Money amount) {
    netSpend += amount;
    _addCost(day, amount);
  }

  void addOverflow(CalendarDate day, Money amount, {String? goalId}) {
    if (amount.isZero) return;
    goalOverflow += amount;
    if (goalId != null) {
      _overflowByGoal[goalId] =
          (_overflowByGoal[goalId] ?? Money.zero) + amount;
    }
    _addCost(day, amount);
  }

  void consume(String goalId, Money amount) {
    _consumed[goalId] = (_consumed[goalId] ?? Money.zero) + amount;
  }

  /// Money returned to a goal (refund of goal spending): it first undoes any
  /// overflow that goal caused against free money, then refills the goal.
  void goalCredit(CalendarDate day, String goalId, Money amount) {
    final overflow = _overflowByGoal[goalId] ?? Money.zero;
    final back = Money.min(amount, overflow);
    if (back.isPositive) {
      _overflowByGoal[goalId] = overflow - back;
      goalOverflow -= back;
      _addCost(day, -back);
    }
    consume(goalId, -(amount - back));
  }

  /// Real deposit to [goalId]: it fills the goal's [allocations] reserve
  /// first; only the part beyond it moves free money into the goal
  /// (ADR-0010 §4).
  void deposit(
    CalendarDate day,
    String goalId,
    Money amount,
    Map<String, Money> allocations,
  ) {
    final before = creditedTo(goalId, allocations);
    _deposited[goalId] = (_deposited[goalId] ?? Money.zero) + amount;
    final extra = creditedTo(goalId, allocations) - before;
    if (extra.isZero) return;
    extraGoalSaving += extra;
    _addCost(day, extra);
  }

  /// This cycle's credit to [goalId]: max(reserve, deposits).
  Money creditedTo(String goalId, Map<String, Money> allocations) => Money.max(
    allocations[goalId] ?? Money.zero,
    _deposited[goalId] ?? Money.zero,
  );

  /// Net goal spending covered by [goalId] so far.
  Money consumedBy(String goalId) => _consumed[goalId] ?? Money.zero;

  /// savedBefore + this cycle's credit − goal spending so far.
  Money balanceOf(
    String goalId,
    Map<String, Money> savedBefore,
    Map<String, Money> allocations,
  ) =>
      (savedBefore[goalId] ?? Money.zero) +
      creditedTo(goalId, allocations) -
      consumedBy(goalId);

  /// Free money consumed on [day] (spends − refunds + goal overflow + extra
  /// goal saving).
  Money costOn(CalendarDate day) => _costByDay[day] ?? Money.zero;

  void _addCost(CalendarDate day, Money amount) {
    _costByDay[day] = (_costByDay[day] ?? Money.zero) + amount;
  }
}

/// Result of one evaluation of the cycle.
final class _CycleState {
  const _CycleState({
    required this.counted,
    required this.byId,
    required this.goalsById,
    required this.allocations,
    required this.released,
    required this.releasedByGoal,
    required this.income,
    required this.fixedCostReserve,
    required this.openingLiabilities,
    required this.goalPlan,
    required this.freePool,
    required this.effects,
    required this.truthCheck,
  });

  final List<LedgerTransaction> counted;
  final Map<String, LedgerTransaction> byId;
  final Map<String, Goal> goalsById;
  final Map<String, Money> allocations;

  /// Unused envelope money released back to free money (already in
  /// [freePool]).
  final Money released;

  /// [released] per goal id.
  final Map<String, Money> releasedByGoal;
  final Money income;
  final Money fixedCostReserve;
  final Money openingLiabilities;
  final GoalPlan goalPlan;
  final Money freePool;
  final _Effects effects;
  final TruthCheck truthCheck;

  Money get remaining =>
      freePool -
      effects.netSpend -
      effects.goalOverflow -
      effects.extraGoalSaving;
}
