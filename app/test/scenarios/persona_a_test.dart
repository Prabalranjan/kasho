// Persona A scenario suite, A-01 … A-26 (WP 1a-04).
//
// Source of truth: docs/test-data/persona-A-salaried-homeloan.md (golden
// numbers and scenario table), BLUEPRINT §4, ADR-0004/0005/0006 and the
// contract clarifications in docs/phases/phase-1a.md.
//
// Written test-first against the Phase 1A contracts. Until WP 1a-01
// (SalaryCycleCalendar, DefaultBudgetEngine, PriorityGoalPlanner) and WP 1a-03
// (DefaultPersonaEngine) land, the stubs throw UnimplementedError and most of
// these tests fail by design.
//
// Fixture conventions (see test/fixtures/persona_a.dart):
// - Tracking starts on Dec 5 2026 (salary day) for all accounts, with assumed
//   opening balances HDFC ₹10,000, TMB ₹20,000, Cash ₹1,000, card owed ₹0.
// - EMI (₹8,000–₹12,000) is due on the 10th; subscriptions as in the persona
//   doc. Fixed costs are reserved at max: ₹12,000 + ₹3,246 = ₹14,246.
// - "Remaining at day start" uses transactions dated before the day; the
//   allowance is floorToRupee(remaining ÷ daysLeft), never negative.
//
// Interpretation notes that the persona doc leaves open are marked
// "READING:" and are listed as open questions in the WP report.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/goals/priority_goal_planner.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/persona/default_persona_engine.dart';
import 'package:kasho/domain/persona/persona.dart';

import '../fixtures/persona_a.dart';

const BudgetEngine engine = DefaultBudgetEngine();
const GoalPlanner planner = PriorityGoalPlanner();
const PersonaEngine persona = DefaultPersonaEngine();

/// Allocation for [goalId] in [plan]; fails the test if missing.
GoalAllocation allocationFor(GoalPlan plan, String goalId) =>
    plan.allocations.singleWhere(
      (a) => a.goalId == goalId,
      orElse: () => fail('no allocation for $goalId'),
    );

/// Stage 2 setup: salary on Dec 5 plus [spentDec5To13] spread over Dec 5–13
/// as daily HDFC debits (persona doc, Stage 2 fixture assumption).
PersonaALedger decemberLedger({required Money spentDec5To13}) {
  final ledger = PersonaALedger()..salary(PersonaA.dec(5));
  ledger.spendEveryDay(
    total: spentDec5To13,
    from: PersonaA.dec(5),
    through: PersonaA.dec(13),
  );
  return ledger;
}

/// December input with Savings + NYE Trip goals.
BudgetInput decemberWithTrip(PersonaALedger ledger, {Goal? trip}) =>
    PersonaA.budgetInput(
      cycle: PersonaA.decCycle,
      goals: [PersonaA.savingsGoal(), trip ?? PersonaA.nyeTripGoal()],
      transactions: ledger.transactions,
    );

void main() {
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;

  group('Stage 1: cycle start (Dec 5)', () {
    test('A-01 salary on the 5th starts a 31-day cycle with ₹1,669 day-1 '
        'allowance', () {
      expect(
        PersonaA.calendar.cycleContaining(dec(5)),
        PersonaA.decCycle,
        reason: 'salary day 5 → cycle Dec 5 2026 … Jan 4 2027',
      );
      expect(
        PersonaA.calendar.cycleContaining(dec(4)),
        Cycle(start: CalendarDate(2026, 11, 5), end: dec(4)),
        reason: 'the day before salary day belongs to the previous cycle',
      );
      expect(PersonaA.calendar.nextCycle(PersonaA.decCycle), PersonaA.janCycle);
      expect(PersonaA.decCycle.lengthInDays, 31);

      final ledger = PersonaALedger()..salary(dec(5));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(5));
      expect(budget.income, rs(78000), reason: 'actual salary credited');
      expect(
        budget.fixedCostReserve,
        rs(14246),
        reason: 'EMI reserved at max ₹11,000 + subscriptions ₹3,246',
      );
      expect(budget.openingLiabilities, Money.zero);
      expect(
        budget.goalPlan.totalAllocated,
        rs(12000),
        reason: 'Savings recurring ₹12,000 is the only goal',
      );
      expect(
        budget.freePool,
        rs(51754),
        reason: 'persona doc Stage 1: 78,000 − 11,000 − 3,246 − 12,000',
      );
      expect(budget.netSpend, Money.zero);
      expect(budget.remaining, rs(51754));

      final day1 = engine.dayStatus(input, dec(5));
      expect(day1.daysLeft, 31);
      expect(day1.remainingAtDayStart, rs(51754));
      expect(
        day1.allowance,
        rs(1669),
        reason: 'golden: floor(51,754 ÷ 31) = ₹1,669',
      );
      expect(day1.spentToday, Money.zero);
    });

    test('A-12 late salary on the 6th keeps the cycle anchored and the 5th '
        'non-negative', () {
      // READING: phase-1a clarification A-12 overrides the persona doc's
      // "cycle start shifts": the cycle stays Dec 5 → Jan 4 and expectedIncome
      // is used until the actual salary arrives.
      expect(PersonaA.calendar.cycleContaining(dec(5)), PersonaA.decCycle);

      final ledger = PersonaALedger()..salary(dec(6));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final onFifth = engine.dayStatus(input, dec(5));
      expect(
        onFifth.allowance,
        rs(1669),
        reason: 'expected income ₹78,000 stands in for the late salary',
      );
      expect(onFifth.remainingAtDayStart.isNegative, isFalse);
      expect(engine.cycleBudget(input, dec(5)).income, rs(78000));

      final onSixth = engine.dayStatus(input, dec(6));
      expect(
        onSixth.allowance,
        rs(1725),
        reason: 'no spending yet: floor(51,754 ÷ 30 days left) = ₹1,725',
      );

      expect(
        engine.cycleBudget(input, dec(6)).income,
        rs(78000),
        reason: 'actual salary replaces expected income, never adds to it',
      );
      expect(
        engine.dayStatus(input, dec(7)).allowance,
        rs(1784),
        reason: 'floor(51,754 ÷ 29) = ₹1,784; the salary is not counted twice',
      );
    });
  });

  group('Fixed costs', () {
    test('A-02 variable EMI below max releases surplus', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.fixedCostPayment(PersonaA.homeLoanEmi(), rs(9500), on: dec(10));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(10));
      expect(
        budget.netSpend,
        Money.zero,
        reason: 'an EMI matched to its fixed cost is never a Spend (§4.2)',
      );
      expect(
        budget.fixedCostReserve,
        rs(12746),
        reason: 'EMI actual ₹9,500 replaces the ₹11,000 reserve, + ₹3,246',
      );
      expect(
        budget.freePool,
        rs(53254),
        reason: '₹51,754 + ₹1,500 released surplus',
      );
      expect(budget.remaining, rs(53254));

      final debitDay = engine.dayStatus(input, dec(10));
      expect(
        debitDay.allowance,
        rs(1990),
        reason:
            'start-of-day value (ADR-0005), before the debit: '
            'floor(51,754 ÷ 26)',
      );
      expect(debitDay.spentToday, Money.zero, reason: 'EMI is not a spend');

      expect(
        engine.dayStatus(input, dec(11)).allowance,
        rs(2130),
        reason: 'surplus raises the following days: floor(53,254 ÷ 25)',
      );
    });

    test('A-03 EMI above max reduces free-to-spend by the excess', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.fixedCostPayment(PersonaA.homeLoanEmi(), rs(11800), on: dec(10));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(10));
      expect(budget.netSpend, Money.zero, reason: 'still not a Spend');
      expect(
        budget.fixedCostReserve,
        rs(15046),
        reason: 'actual ₹11,800 + subscriptions ₹3,246',
      );
      expect(
        budget.freePool,
        rs(50954),
        reason: '₹51,754 − ₹800 excess over the EMI max',
      );
      expect(
        engine.dayStatus(input, dec(11)).allowance,
        rs(2038),
        reason: 'floor(50,954 ÷ 25)',
      );
    });

    test('A-03 purse warns gently about the EMI above max', () {
      final m = persona.messageFor(
        const FixedCostExceeded(
          costName: 'Home loan EMI',
          excess: Money.rupees(500),
        ),
        settings: const PersonaSettings(),
        surface: MessageSurface.notification,
      );
      expect(m.text, contains('Home loan EMI'));
      expect(m.text, contains('₹500'));
      expect(m.mood, Mood.nervous);
    });

    test('A-07 Netflix debit is a fixed-cost payment, not a Spend', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.fixedCostPayment(PersonaA.netflix(), rs(499), on: dec(10));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(10));
      expect(budget.netSpend, Money.zero);
      expect(
        budget.fixedCostReserve,
        rs(14246),
        reason: 'paid exactly the reserved ₹499: reserve unchanged',
      );
      expect(budget.remaining, rs(51754));
      expect(engine.dayStatus(input, dec(10)).spentToday, Money.zero);
      expect(
        engine.dayStatus(input, dec(11)).allowance,
        rs(2070),
        reason: 'nothing released or spent: floor(51,754 ÷ 25)',
      );
    });
  });

  group('Transfers and credit card', () {
    test('A-04 CC bill paid via CRED is a transfer; free-to-spend '
        'unchanged', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.cardSwipe(rs(4200), on: dec(12), merchant: 'Electronics');
      final beforeBill = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );
      ledger.cardBillPayment(rs(4200), on: jan(3));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      expect(
        engine.dayStatus(input, dec(12)).spentToday,
        rs(4200),
        reason: 'card purchases count on the swipe day (D2)',
      );

      final budget = engine.cycleBudget(input, jan(3));
      expect(budget.netSpend, rs(4200), reason: 'only the swipe counts');
      expect(budget.remaining, rs(47554), reason: '51,754 − 4,200');
      expect(
        budget.remaining,
        engine.cycleBudget(beforeBill, jan(3)).remaining,
        reason: 'paying the bill must not change free-to-spend',
      );
      expect(engine.dayStatus(input, jan(3)).spentToday, Money.zero);
    });

    test('A-05 outstanding card balance at install is a one-time opening '
        'liability', () {
      final accounts = PersonaA.accounts(cardOwedAtInstall: rs(5000));
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.cardBillPayment(rs(5000), on: jan(3));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        accounts: accounts,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(5));
      expect(budget.openingLiabilities, rs(5000));
      expect(
        budget.freePool,
        rs(46754),
        reason: '51,754 − ₹5,000 pre-Kasho swipes that were never counted',
      );
      expect(
        engine.dayStatus(input, dec(5)).allowance,
        rs(1508),
        reason: 'floor(46,754 ÷ 31)',
      );
      expect(
        engine.cycleBudget(input, jan(3)).remaining,
        rs(46754),
        reason: 'the later bill payment is a transfer, not a second charge',
      );

      final janLedger = PersonaALedger()..salary(jan(5));
      final janInput = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        accounts: accounts,
        transactions: janLedger.transactions,
      );
      final janBudget = engine.cycleBudget(janInput, jan(5));
      expect(
        janBudget.openingLiabilities,
        Money.zero,
        reason: "only in the card's first cycle (§4.2)",
      );
      expect(engine.dayStatus(janInput, jan(5)).allowance, rs(1669));
    });

    test('A-06 CC bill in the last 2 days does not drain the final '
        'allowance; truth check holds', () {
      // Spending: ₹1,600/day from HDFC Dec 5 … Jan 2 (29 days = ₹46,400),
      // one ₹4,200 card swipe on Dec 20, all fixed costs paid at max.
      final ledger = PersonaALedger()..salary(dec(5));
      ledger
        ..spendDaily(rs(1600), from: dec(5), through: jan(2))
        ..cardSwipe(rs(4200), on: dec(20))
        ..payAllDecemberFixedCostsAtMax();
      final beforeBill = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );
      ledger.cardBillPayment(rs(4200), on: jan(3));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final jan3 = engine.dayStatus(input, jan(3));
      expect(
        jan3.remainingAtDayStart,
        rs(1154),
        reason: '51,754 − 46,400 − 4,200',
      );
      expect(jan3.daysLeft, 2);
      expect(jan3.allowance, rs(577), reason: 'floor(1,154 ÷ 2)');
      expect(jan3.spentToday, Money.zero, reason: 'bill is a transfer');

      final jan4 = engine.dayStatus(input, jan(4));
      expect(
        jan4.allowance,
        rs(1154),
        reason: 'nothing spent on Jan 3; the bill did not drain the last day',
      );

      final truth = engine.cycleBudget(input, jan(3)).truthCheck;
      expect(
        truth.liquidMoney,
        rs(44154),
        reason:
            'HDFC 10,000 + 78,000 − 46,400 − 14,246 − 4,200 = 23,154; '
            '+ TMB 20,000 + Cash 1,000 − card owed 0',
      );
      expect(
        truth.liquidMoney,
        engine.cycleBudget(beforeBill, jan(2)).truthCheck.liquidMoney,
        reason: 'paying the card moves money, it does not destroy it',
      );
      expect(
        truth.isHealthy,
        isTrue,
        reason: 'real money covers the Savings reserve; no gap',
      );
    });

    test('A-10 HDFC → TMB savings move is never a Spend', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.transfer(
        rs(5000),
        from: PersonaA.hdfcId,
        to: PersonaA.tmbId,
        on: dec(15),
      );
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(15));
      expect(budget.netSpend, Money.zero);
      expect(budget.remaining, rs(51754), reason: 'transfers are neutral');
      expect(engine.dayStatus(input, dec(15)).spentToday, Money.zero);
      expect(
        budget.truthCheck.liquidMoney,
        rs(109000),
        reason: 'HDFC 83,000 + TMB 25,000 + Cash 1,000: total unchanged',
      );
    });

    test('A-10 savings move tagged to the Savings goal is GoalSaving, never '
        'a Spend', () {
      // A real deposit tagged to a goal is a linked goalSaving pair
      // (ADR-0006). ADR-0010 §4 (B-06): it fills the existing ₹12,000
      // reserve, so free money is unchanged.
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.transfer(
        rs(5000),
        from: PersonaA.hdfcId,
        to: PersonaA.tmbId,
        on: dec(15),
        goalId: PersonaA.savingsId,
      );
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(15));
      expect(budget.netSpend, Money.zero);
      expect(budget.extraGoalSaving, Money.zero);
      expect(budget.remaining, rs(51754), reason: 'fills the reserve');
      expect(engine.dayStatus(input, dec(15)).spentToday, Money.zero);
    });

    test('A-11 ATM withdrawal is a transfer bank → cash', () {
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.atmWithdrawal(rs(2000), on: dec(9));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, dec(9));
      expect(budget.netSpend, Money.zero, reason: 'withdrawal is not a spend');
      expect(budget.remaining, rs(51754));
      expect(engine.dayStatus(input, dec(9)).spentToday, Money.zero);
      // The contract exposes no per-account balance, so "Cash +₹2,000" is
      // checked through the liquid total (HDFC −2,000, Cash +2,000).
      expect(
        budget.truthCheck.liquidMoney,
        rs(109000),
        reason: 'HDFC 86,000 + TMB 20,000 + Cash 3,000',
      );
    });
  });

  group('Capture (Phase 1C)', () {
    test('A-08 a single deduplicated TMB PhonePe payment counts once', () {
      // Engine-observable part: the one surviving auto-captured transaction
      // (needsReview, D3) is counted provisionally, exactly once.
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.spend(
        rs(200),
        on: dec(8),
        from: PersonaA.tmbId,
        merchant: 'PhonePe',
        source: TxnSource.notification,
        status: TxnStatus.needsReview,
      );
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      expect(engine.cycleBudget(input, dec(8)).netSpend, rs(200));
      expect(engine.dayStatus(input, dec(8)).spentToday, rs(200));
    });

    test(
      'A-08 PhonePe + TMB notifications are deduplicated to one transaction',
      () {},
      skip:
          'Phase 1C: notification dedup lives in domain/capture, which has '
          'no contract yet.',
    );

    test(
      'A-09 GPay payment learns the GPay → HDFC mapping after first '
      'confirmation',
      () {},
      skip:
          'Phase 1C: UPI-app → account learning lives in domain/capture, '
          'which has no contract yet; nothing engine-observable.',
    );
  });

  group('Daily allowance', () {
    test('A-13 overspend on day 3 makes today negative and lowers '
        'tomorrow', () {
      // Day 3 (Dec 7) with nothing spent yet: floor(51,754 ÷ 29) = ₹1,784.
      final ledger = PersonaALedger()..salary(dec(5));
      ledger.spend(rs(3000), on: dec(7), merchant: 'Shoes');
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final day3 = engine.dayStatus(input, dec(7));
      expect(day3.allowance, rs(1784), reason: 'floor(51,754 ÷ 29)');
      expect(day3.spentToday, rs(3000));
      expect(day3.leftToday, rs(-1216), reason: '1,784 − 3,000');
      expect(day3.isOverspent, isTrue);

      final day4 = engine.dayStatus(input, dec(8));
      expect(
        day4.allowance,
        rs(1741),
        reason: 'recomputed lower: floor((51,754 − 3,000) ÷ 28)',
      );
    });

    test('A-13 purse mood is dizzy after the overspend', () {
      expect(
        persona.moodFor(allowance: rs(1784), spentToday: rs(3000)),
        Mood.dizzy,
        reason: 'Mood.dizzy = over today\'s allowance (persona contract)',
      );
    });

    test('A-14 month-end leftover of ₹3,200 is what remains on the last '
        'day', () {
      // ₹1,600/day Dec 5 … Jan 3 (30 days = ₹48,000) + ₹554 on Jan 4.
      final ledger = PersonaALedger()..salary(dec(5));
      ledger
        ..spendDaily(rs(1600), from: dec(5), through: jan(3))
        ..spend(rs(554), on: jan(4));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.decCycle,
        transactions: ledger.transactions,
      );

      final lastDay = engine.dayStatus(input, jan(4));
      expect(lastDay.daysLeft, 1);
      expect(lastDay.allowance, rs(3754), reason: '51,754 − 48,000, 1 day');
      expect(
        lastDay.leftToday,
        rs(3200),
        reason: 'the leftover offered at the ceremony',
      );
      expect(engine.cycleBudget(input, jan(4)).remaining, rs(3200));
    });

    test(
      'A-14 leftover ceremony defaults to the top-priority goal after ~2 days',
      () {},
      skip:
          'Persona/UI layer: the ceremony (D4) and its 2-day default are an '
          'app flow; the engine only reports the leftover (tested above).',
    );
  });

  group('Stage 2: mid-cycle trip goal (Dec 14)', () {
    test('A-15 trip goal created Dec 14 drops the allowance to ₹943', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      final input = decemberWithTrip(ledger);

      final budget = engine.cycleBudget(input, dec(14));
      expect(budget.netSpend, rs(17000));
      final trip = allocationFor(budget.goalPlan, PersonaA.tripId);
      expect(trip.required, rs(14000), reason: 'range → reserve the max');
      expect(trip.allocated, rs(14000));
      expect(
        allocationFor(budget.goalPlan, PersonaA.savingsId).allocated,
        rs(12000),
      );
      expect(budget.freePool, rs(37754), reason: '51,754 − 14,000');
      expect(budget.remaining, rs(20754), reason: 'golden: remaining free');

      final dec14 = engine.dayStatus(input, dec(14));
      expect(dec14.daysLeft, 22);
      expect(dec14.remainingAtDayStart, rs(20754));
      expect(
        dec14.allowance,
        rs(943),
        reason: 'golden: floor(20,754 ÷ 22) = ₹943',
      );
    });

    test('A-15 the day before creation is untouched by the trip goal', () {
      // Clarification: a goal counts for a day only if createdOn ≤ day.
      // ₹17,000 over 9 days is ₹1,888 a day: × 8 spent Dec 5–12 = ₹15,104.
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      final input = decemberWithTrip(ledger);

      final dec13 = engine.dayStatus(input, dec(13));
      expect(dec13.remainingAtDayStart, rs(36650), reason: '51,754 − 15,104');
      expect(dec13.allowance, rs(1593), reason: 'floor(36,650 ÷ 23)');

      expect(
        engine
            .dayStatus(input, dec(13), persistedAllowance: rs(1593))
            .allowance,
        rs(1593),
        reason: 'a persisted snapshot is used as-is (ADR-0005)',
      );
    });

    test('A-16 range goal ₹10,000–14,000 reserves the max', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      final input = decemberWithTrip(ledger);
      expect(PersonaA.nyeTripGoal().isRange, isTrue);

      final trip = allocationFor(
        engine.cycleBudget(input, dec(14)).goalPlan,
        PersonaA.tripId,
      );
      expect(trip.required, rs(14000), reason: 'targetMax, not ₹10,000');
      expect(trip.isUnderfunded, isFalse);
    });

    test('A-16 unused range reserve is released after the deadline', () {
      // READING (§4.2 "after the deadline, release the unused part"): a trip
      // costing only the lower end, ₹10,000, frees ₹4,000 once the deadline
      // (Dec 31, the trip's last day) has passed. No other spending
      // Dec 14 … Dec 31.
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      ledger.goalSpending(PersonaA.tripId, rs(10000), on: dec(30));
      final input = decemberWithTrip(ledger);

      expect(
        engine.dayStatus(input, dec(30)).allowance,
        rs(3459),
        reason: 'before the release: floor(20,754 ÷ 6)',
      );
      final jan1 = engine.dayStatus(input, jan(1));
      expect(
        jan1.remainingAtDayStart,
        rs(24754),
        reason: '20,754 + ₹4,000 released',
      );
      expect(jan1.allowance, rs(6188), reason: 'floor(24,754 ÷ 4)');
    });

    test('A-20 unaffordable trip goal is underfunded, never a negative '
        'allowance', () {
      // ₹40,000 spent Dec 5–13 leaves ₹11,754 < ₹14,000 reserve.
      // READING: the planner funds greedily in priority order, so the trip
      // gets everything that is left (₹11,754) and is marked underfunded;
      // the allowance bottoms out at zero instead of going negative.
      final ledger = decemberLedger(spentDec5To13: rs(40000));
      final input = decemberWithTrip(ledger);

      final trip = allocationFor(
        engine.cycleBudget(input, dec(14)).goalPlan,
        PersonaA.tripId,
      );
      expect(trip.required, rs(14000));
      expect(trip.allocated, rs(11754), reason: 'all remaining free money');
      expect(trip.isUnderfunded, isTrue);
      expect(trip.shortfall, rs(2246));

      final dec14 = engine.dayStatus(input, dec(14));
      expect(dec14.remainingAtDayStart, Money.zero, reason: 'not negative');
      expect(dec14.allowance, Money.zero);
    });

    test('A-20 using the lower end of the range (₹10,000) makes the trip '
        'affordable', () {
      final ledger = decemberLedger(spentDec5To13: rs(40000));
      final lowerEnd = PersonaA.nyeTripGoal(
        targetMin: rs(10000),
        targetMax: rs(10000),
      );
      final input = decemberWithTrip(ledger, trip: lowerEnd);

      final trip = allocationFor(
        engine.cycleBudget(input, dec(14)).goalPlan,
        PersonaA.tripId,
      );
      expect(trip.allocated, rs(10000));
      expect(trip.isUnderfunded, isFalse);
      expect(
        engine.dayStatus(input, dec(14)).allowance,
        rs(79),
        reason: 'floor((11,754 − 10,000) ÷ 22)',
      );
    });

    test(
      'A-20 purse offers: lower the amount, use ₹10,000, or move money from '
      'a lower-priority goal',
      () {},
      skip:
          'Persona/UI layer: the options sheet is an app flow. Engine '
          'signals (isUnderfunded, shortfall) are tested above.',
    );

    test('A-21 Savings (priority 1) is protected before the trip '
        '(priority 2)', () {
      final plan = planner.plan(
        GoalPlanInput(
          cycle: PersonaA.decCycle,
          asOf: dec(14),
          goals: [PersonaA.nyeTripGoal(), PersonaA.savingsGoal()],
          savedSoFar: const {},
          availableForGoals: rs(20000),
          calendar: PersonaA.calendar,
        ),
      );

      expect(plan.allocations.map((a) => a.goalId).toList(), [
        PersonaA.savingsId,
        PersonaA.tripId,
      ], reason: 'allocations come back in priority order');
      final savings = allocationFor(plan, PersonaA.savingsId);
      expect(savings.allocated, rs(12000), reason: 'funded fully first');
      expect(savings.isUnderfunded, isFalse);
      final trip = allocationFor(plan, PersonaA.tripId);
      expect(trip.required, rs(14000));
      expect(trip.allocated, rs(8000), reason: '20,000 − 12,000');
      expect(trip.shortfall, rs(6000));
      expect(plan.totalAllocated, rs(20000), reason: 'never more than given');
    });

    test('A-21 engine keeps Savings fully reserved when the trip is '
        'short', () {
      final ledger = decemberLedger(spentDec5To13: rs(40000));
      final plan = engine
          .cycleBudget(decemberWithTrip(ledger), dec(14))
          .goalPlan;

      expect(allocationFor(plan, PersonaA.savingsId).allocated, rs(12000));
      expect(allocationFor(plan, PersonaA.tripId).isUnderfunded, isTrue);
    });
  });

  group('Stage 3: the trip (Dec 30–31)', () {
    test('A-17 trip spending tagged to NYE Trip leaves the daily allowance '
        'untouched', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      ledger.goalSpending(PersonaA.tripId, rs(8000), on: dec(30));
      final input = decemberWithTrip(ledger);

      final dec30 = engine.dayStatus(input, dec(30));
      expect(dec30.allowance, rs(3459), reason: 'floor(20,754 ÷ 6)');
      expect(
        dec30.spentToday,
        Money.zero,
        reason: 'GoalSpending comes from the ₹14,000 reserve',
      );
      expect(dec30.leftToday, rs(3459));

      final budget = engine.cycleBudget(input, dec(30));
      expect(budget.netSpend, rs(17000), reason: 'trip cost is not a Spend');
      expect(budget.goalOverflow, Money.zero);
      expect(budget.remaining, rs(20754));
    });

    test('A-18 trip costing ₹11,500 releases ₹2,500', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      ledger
        ..goalSpending(PersonaA.tripId, rs(8000), on: dec(30))
        ..goalSpending(PersonaA.tripId, rs(3500), on: dec(31));
      final input = decemberWithTrip(ledger);

      // Architect ruling 2026-12-14: the deadline is the trip's last day, so
      // nothing is released mid-trip and Dec 31 is also untouched (A-17).
      final dec31 = engine.dayStatus(input, dec(31));
      expect(dec31.allowance, rs(4150), reason: 'floor(20,754 ÷ 5)');
      expect(
        dec31.spentToday,
        Money.zero,
        reason: 'the ₹3,500 comes from the trip reserve, not today',
      );

      final jan1 = engine.dayStatus(input, jan(1));
      expect(
        jan1.remainingAtDayStart,
        rs(23254),
        reason: '20,754 + (14,000 − 11,500) released',
      );
      expect(jan1.allowance, rs(5813), reason: 'floor(23,254 ÷ 4)');
      expect(engine.cycleBudget(input, jan(1)).remaining, rs(23254));
    });

    test('A-18 purse asks: add the ₹2,500 to Savings, or spend?', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000))
        ..goalSpending(PersonaA.tripId, rs(11500), on: dec(31));
      final budget = engine.cycleBudget(decemberWithTrip(ledger), jan(1));
      expect(budget.releasedGoalSurplus, rs(2500));
      expect(budget.releasedByGoal, {PersonaA.tripId: rs(2500)});
      final text = persona
          .messageFor(
            GoalSurplusReleased(
              goalName: 'NYE Trip',
              isSurprise: false,
              amount: budget.releasedByGoal[PersonaA.tripId]!,
            ),
            settings: const PersonaSettings(),
            surface: MessageSurface.home,
          )
          .text;
      expect(text, contains('NYE Trip'));
      expect(text, contains('₹2,500'));
    });

    test('A-19 trip costing ₹15,200 takes the ₹1,200 overflow from '
        'Jan 1–4', () {
      final ledger = decemberLedger(spentDec5To13: rs(17000));
      ledger
        ..goalSpending(PersonaA.tripId, rs(8000), on: dec(30))
        ..goalSpending(PersonaA.tripId, rs(7200), on: dec(31));
      final input = decemberWithTrip(ledger);

      final budget = engine.cycleBudget(input, jan(1));
      expect(budget.goalOverflow, rs(1200), reason: '15,200 − 14,000');
      expect(budget.remaining, rs(19554), reason: '20,754 − 1,200');

      final jan1 = engine.dayStatus(input, jan(1));
      expect(jan1.remainingAtDayStart, rs(19554));
      expect(jan1.daysLeft, 4);
      expect(jan1.allowance, rs(4888), reason: 'floor(19,554 ÷ 4)');
    });
  });

  group('Stage 4: long-range gift goal (from Jan 2027)', () {
    test('A-22 gift ₹45,000 by 2027-05-20 reserves ₹9,000 for each of 5 '
        'cycles', () {
      expect(
        PersonaA.calendar.cyclesUntil(jan(5), PersonaA.may(20)),
        5,
        reason: 'cycles starting Jan 5, Feb 5, Mar 5, Apr 5, May 5',
      );

      final gift = PersonaA.giftGoal();
      var cycle = PersonaA.janCycle;
      var saved = Money.zero;
      for (var i = 0; i < 5; i++) {
        final plan = planner.plan(
          GoalPlanInput(
            cycle: cycle,
            asOf: cycle.start,
            goals: [PersonaA.savingsGoal(), gift],
            savedSoFar: {PersonaA.giftId: saved},
            availableForGoals: rs(63754),
            calendar: PersonaA.calendar,
          ),
        );
        final allocation = allocationFor(plan, PersonaA.giftId);
        expect(
          allocation.required,
          rs(9000),
          reason: 'cycle starting ${cycle.start}: (45,000 − $saved) ÷ cycles',
        );
        expect(allocation.allocated, rs(9000));
        saved += allocation.allocated;
        cycle = PersonaA.calendar.nextCycle(cycle);
      }
      expect(saved, rs(45000), reason: 'progress reaches the target in May');
    });

    test('A-22 Jan 5 2027 allowance is ₹1,379 with Savings + Gift', () {
      final ledger = PersonaALedger()..salary(jan(5));
      // READING: the trip goal is finished and excluded from January
      // ("assuming EMI max and no trip", persona doc Stage 4).
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
        goalSavedBeforeCycle: {PersonaA.giftId: Money.zero},
        transactions: ledger.transactions,
      );

      final budget = engine.cycleBudget(input, jan(5));
      expect(
        allocationFor(budget.goalPlan, PersonaA.giftId).allocated,
        rs(9000),
      );
      expect(budget.freePool, rs(42754), reason: '51,754 − 9,000 gift');

      final day1 = engine.dayStatus(input, jan(5));
      expect(day1.daysLeft, 31);
      expect(
        day1.allowance,
        rs(1379),
        reason: 'golden: floor(42,754 ÷ 31) = ₹1,379',
      );
    });

    test('A-23 a ₹3,000 shortfall in January is spread over the remaining '
        'cycles', () {
      // January funded only ₹6,000 of the ₹9,000.
      final plan = planner.plan(
        GoalPlanInput(
          cycle: PersonaA.febCycle,
          asOf: PersonaA.feb(5),
          goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
          savedSoFar: {PersonaA.giftId: rs(6000)},
          availableForGoals: rs(63754),
          calendar: PersonaA.calendar,
        ),
      );
      expect(
        allocationFor(plan, PersonaA.giftId).required,
        rs(9750),
        reason: 'ceil((45,000 − 6,000) ÷ 4 cycles Feb…May)',
      );

      final ledger = PersonaALedger()..salary(PersonaA.feb(5));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.febCycle,
        goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
        goalSavedBeforeCycle: {PersonaA.giftId: rs(6000)},
        transactions: ledger.transactions,
      );
      final day1 = engine.dayStatus(input, PersonaA.feb(5));
      expect(day1.daysLeft, 28, reason: 'Feb 5 … Mar 4 2027');
      expect(
        day1.allowance,
        rs(1500),
        reason: 'floor((63,754 − 12,000 − 9,750) ÷ 28) = floor(42,004 ÷ 28)',
      );
    });

    test('A-23 purse explains why the gift reserve rose', () {
      final m = persona.messageFor(
        GoalReserveChanged(
          goalName: 'Asha birthday',
          isSurprise: true,
          previous: rs(9000),
          current: rs(9750),
        ),
        settings: const PersonaSettings(),
        surface: MessageSurface.home,
      );
      expect(m.text, contains('₹9,000'));
      expect(m.text, contains('₹9,750'));
      expect(m.text, contains('🎁'), reason: 'surprise stays hidden (D13)');
      expect(m.text, isNot(contains('Asha')));
      expect(m.mood, Mood.nervous);
      final detail = persona.messageFor(
        GoalReserveChanged(
          goalName: 'Asha birthday',
          isSurprise: true,
          previous: rs(9000),
          current: rs(9750),
        ),
        settings: const PersonaSettings(),
        surface: MessageSurface.goalDetail,
      );
      expect(detail.text, contains('Asha birthday'));
    });

    test('A-24 moving the gift date earlier recalculates the per-cycle '
        'reserve', () {
      // Moved to May 3: before May 5, so only 4 cycles (persona doc Stage 4).
      final earlier = PersonaA.giftGoal(deadline: PersonaA.may(3));
      expect(PersonaA.calendar.cyclesUntil(jan(5), PersonaA.may(3)), 4);

      final janPlan = planner.plan(
        GoalPlanInput(
          cycle: PersonaA.janCycle,
          asOf: jan(5),
          goals: [PersonaA.savingsGoal(), earlier],
          savedSoFar: {PersonaA.giftId: Money.zero},
          availableForGoals: rs(63754),
          calendar: PersonaA.calendar,
        ),
      );
      expect(
        allocationFor(janPlan, PersonaA.giftId).required,
        rs(11250),
        reason: 'ceil(45,000 ÷ 4)',
      );

      final ledger = PersonaALedger()..salary(jan(5));
      final input = PersonaA.budgetInput(
        cycle: PersonaA.janCycle,
        goals: [PersonaA.savingsGoal(), earlier],
        transactions: ledger.transactions,
      );
      expect(
        engine.dayStatus(input, jan(5)).allowance,
        rs(1306),
        reason: 'floor((51,754 − 11,250) ÷ 31) = floor(40,504 ÷ 31)',
      );

      // Moved in February after ₹10,000 saved: 3 cycles (Feb, Mar, Apr).
      final febPlan = planner.plan(
        GoalPlanInput(
          cycle: PersonaA.febCycle,
          asOf: PersonaA.feb(5),
          goals: [PersonaA.savingsGoal(), earlier],
          savedSoFar: {PersonaA.giftId: rs(10000)},
          availableForGoals: rs(63754),
          calendar: PersonaA.calendar,
        ),
      );
      expect(
        allocationFor(febPlan, PersonaA.giftId).required,
        const Money.paise(1166667),
        reason:
            'ceil to the paisa (phase-1a clarification): 35,000 ÷ 3 = '
            '₹11,666.66… → ₹11,666.67',
      );
    });

    test(
      'A-24 purse warns if the new date is unrealistic and offers options',
      () {
        final text = persona
            .messageFor(
              GoalUnrealistic(
                goalName: 'Asha birthday',
                isSurprise: true,
                neededPerCycle: rs(25000),
                shortPerCycle: rs(5246),
              ),
              settings: const PersonaSettings(personality: Personality.calm),
              surface: MessageSurface.notification,
            )
            .text;
        expect(text, contains('₹25,000'));
        expect(text, contains('₹5,246'));
        expect(text, isNot(contains('Asha')));
        expect(text.toLowerCase(), contains('date'), reason: 'offers options');
      },
    );

    test('A-25 gift bought for ₹39,000 is GoalSpending; ₹6,000 surplus '
        'released', () {
      // May cycle: ₹36,000 carried in + ₹9,000 reserved this cycle.
      // READING: as in A-16, the unused part is released once the deadline
      // (May 20) has passed.
      final ledger = PersonaALedger()..salary(PersonaA.may(5));
      ledger.goalSpending(
        PersonaA.giftId,
        rs(39000),
        on: PersonaA.may(20),
        merchant: 'Jeweller',
      );
      final input = PersonaA.budgetInput(
        cycle: PersonaA.mayCycle,
        goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
        goalSavedBeforeCycle: {PersonaA.giftId: rs(36000)},
        transactions: ledger.transactions,
      );

      final may20 = engine.dayStatus(input, PersonaA.may(20));
      expect(may20.daysLeft, 16);
      expect(may20.allowance, rs(2672), reason: 'floor(42,754 ÷ 16)');
      expect(
        may20.spentToday,
        Money.zero,
        reason: 'paid from the gift envelope, not the daily allowance',
      );

      final may21 = engine.dayStatus(input, PersonaA.may(21));
      expect(
        may21.remainingAtDayStart,
        rs(48754),
        reason: '42,754 + (45,000 − 39,000) released',
      );
      expect(may21.allowance, rs(3250), reason: 'floor(48,754 ÷ 15)');
      expect(
        engine.cycleBudget(input, PersonaA.may(21)).goalOverflow,
        Money.zero,
      );
    });

    test('A-25 purse asks where the ₹6,000 surplus goes', () {
      final ledger = PersonaALedger()
        ..salary(PersonaA.may(5))
        ..goalSpending(PersonaA.giftId, rs(39000), on: PersonaA.may(20));
      final budget = engine.cycleBudget(
        PersonaA.budgetInput(
          cycle: PersonaA.mayCycle,
          goals: [PersonaA.savingsGoal(), PersonaA.giftGoal()],
          goalSavedBeforeCycle: {PersonaA.giftId: rs(36000)},
          transactions: ledger.transactions,
        ),
        PersonaA.may(21),
      );
      expect(budget.releasedByGoal, {PersonaA.giftId: rs(6000)});
      final text = persona
          .messageFor(
            GoalSurplusReleased(
              goalName: 'Asha birthday',
              isSurprise: true,
              amount: budget.releasedGoalSurplus,
            ),
            settings: const PersonaSettings(language: PurseLanguage.hinglish),
            surface: MessageSurface.notification,
          )
          .text;
      expect(text, contains('₹6,000'));
      expect(text, isNot(contains('Asha')));
    });

    test('A-26 surprise gift goal shows only 🎁 as its public name', () {
      final gift = PersonaA.giftGoal(name: 'Silver watch');
      expect(gift.isSurprise, isTrue);
      expect(gift.publicName, '🎁');
      expect(
        PersonaA.giftGoal(name: 'Silver watch', isSurprise: false).publicName,
        'Silver watch',
      );
    });

    test('A-26 surprise goal name never appears in home, notification or '
        'review messages', () {
      const secret = 'Silver watch';
      final events = <PersonaEvent>[
        const GoalProgress(
          goalName: secret,
          isSurprise: true,
          percent: 40,
          remaining: Money.rupees(30000),
        ),
        const GoalReached(goalName: secret, isSurprise: true),
      ];
      for (final event in events) {
        for (final surface in [
          MessageSurface.home,
          MessageSurface.notification,
          MessageSurface.review,
        ]) {
          for (final personality in Personality.values) {
            for (final language in PurseLanguage.values) {
              final text = persona
                  .messageFor(
                    event,
                    settings: PersonaSettings(
                      personality: personality,
                      language: language,
                    ),
                    surface: surface,
                  )
                  .text;
              expect(
                text.toLowerCase(),
                isNot(contains(secret.toLowerCase())),
                reason: 'D13: $surface must redact the surprise goal',
              );
            }
          }
        }
      }
    });

    test(
      'A-26 surprise goal name never appears in widgets',
      () {},
      skip: 'Widgets are v2 (BLUEPRINT §6); no widget surface in the contract.',
    );
  });
}
