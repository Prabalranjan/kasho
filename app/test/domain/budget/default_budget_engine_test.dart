import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/budget_engine.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/default_budget_engine.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import 'persona_a_fixture.dart';

void main() {
  const engine = DefaultBudgetEngine();

  group('Persona A golden numbers', () {
    test('Dec 5 2026, savings only → ₹1,669 (A-01)', () {
      final input = decInput(transactions: [salary(d(2026, 12, 5))]);
      final status = engine.dayStatus(input, d(2026, 12, 5));
      expect(status.allowance, rs(1669));
      expect(status.daysLeft, 31);
      expect(status.remainingAtDayStart, rs(51754));

      final budget = engine.cycleBudget(input, d(2026, 12, 5));
      expect(budget.income, rs(78000));
      expect(budget.fixedCostReserve, rs(14246));
      expect(budget.openingLiabilities, Money.zero);
      expect(budget.goalPlan.totalAllocated, rs(12000));
      expect(budget.freePool, rs(51754));
      expect(budget.remaining, rs(51754));
      expect(budget.asOf, d(2026, 12, 5));
      expect(budget.cycle, decCycle);
    });

    test('Dec 14 2026, trip added after ₹17,000 spent → ₹943 (A-15)', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [
          salary(d(2026, 12, 5)),
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 10),
            rs(499),
            fixedCostId: netflix,
          ),
          ...decSpendsTo13(),
        ],
      );
      final status = engine.dayStatus(input, d(2026, 12, 14));
      expect(status.remainingAtDayStart, rs(20754));
      expect(status.daysLeft, 22);
      expect(status.allowance, rs(943));

      // The day before, the trip does not exist yet.
      final dec13 = engine.dayStatus(input, d(2026, 12, 13));
      expect(dec13.remainingAtDayStart, rs(51754 - 14400));

      final plan = engine.cycleBudget(input, d(2026, 12, 14)).goalPlan;
      expect(plan.allocations.map((a) => a.goalId), ['savings', 'trip']);
      expect(plan.allocations[1].allocated, rs(14000));
      expect(plan.allocations[1].isUnderfunded, isFalse);
    });

    test('Jan 5 2027, savings + gift → ₹1,379 (A-22)', () {
      final input = decInput(
        cycle: janCycle,
        goals: [savingsGoal, giftGoal],
        transactions: [salary(d(2027, 1, 5))],
      );
      final status = engine.dayStatus(input, d(2027, 1, 5));
      expect(status.daysLeft, 31);
      expect(status.remainingAtDayStart, rs(42754));
      expect(status.allowance, rs(1379));
      final gift = engine
          .cycleBudget(input, d(2027, 1, 5))
          .goalPlan
          .allocations
          .singleWhere((a) => a.goalId == 'gift');
      expect(gift.allocated, rs(9000));
    });
  });

  group('income', () {
    test('A-12 late salary: expected income used until it arrives', () {
      final input = decInput(transactions: [salary(d(2026, 12, 6))]);
      expect(engine.dayStatus(input, d(2026, 12, 5)).allowance, rs(1669));
      final dec6 = engine.dayStatus(input, d(2026, 12, 6));
      expect(dec6.remainingAtDayStart, rs(51754));
      expect(dec6.allowance, rs(1725)); // floor(51,754 ÷ 30)
      expect(engine.dayStatus(input, d(2026, 12, 7)).allowance, rs(1784));
      expect(engine.cycleBudget(input, d(2026, 12, 5)).income, rs(78000));
    });

    test('actual income replaces expected once it arrives', () {
      final input = decInput(
        transactions: [salary(d(2026, 12, 5), rupees: 86000)],
      );
      expect(engine.cycleBudget(input, d(2026, 12, 4)).income, rs(78000));
      final budget = engine.cycleBudget(input, d(2026, 12, 5));
      expect(budget.income, rs(86000));
      expect(budget.remaining, rs(59754));
    });

    test('several income transactions are summed', () {
      final input = decInput(
        transactions: [
          salary(d(2026, 12, 5)),
          salary(d(2026, 12, 20), rupees: 5000),
        ],
      );
      expect(engine.cycleBudget(input, d(2026, 12, 31)).income, rs(83000));
    });
  });

  group('fixed costs', () {
    test('A-02 EMI ₹8,500 releases ₹2,500 and is not a spend', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 7),
            rs(8500),
            fixedCostId: emi,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 7));
      expect(budget.fixedCostReserve, rs(14246 - 2500));
      expect(budget.netSpend, Money.zero);
      expect(budget.remaining, rs(51754 + 2500));
      // Released money lifts the following days.
      final dec8 = engine.dayStatus(input, d(2026, 12, 8));
      expect(dec8.remainingAtDayStart, rs(54254));
      expect(dec8.spentToday, Money.zero);
    });

    test('A-03 EMI ₹11,800 overflows by ₹800', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 7),
            rs(11800),
            fixedCostId: emi,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 7));
      expect(budget.fixedCostReserve, rs(14246 + 800));
      expect(budget.remaining, rs(51754 - 800));
    });

    test('A-07 Netflix ₹499 consumes its own reserve', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 10),
            rs(499),
            fixedCostId: netflix,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 10));
      expect(budget.fixedCostReserve, rs(14246));
      expect(budget.netSpend, Money.zero);
      expect(engine.dayStatus(input, d(2026, 12, 10)).spentToday, Money.zero);
    });

    test('unmatched fixed-cost payment reduces free money, not spend', () {
      final input = decInput(
        transactions: [
          txn(TxnType.fixedCostPayment, d(2026, 12, 9), rs(700)),
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 9),
            rs(300),
            fixedCostId: 'unknown',
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 9));
      expect(budget.fixedCostReserve, rs(14246 + 1000));
      expect(budget.netSpend, Money.zero);
    });

    test('a credited fixed-cost payment (reversal) lowers the actual', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 7),
            rs(9000),
            fixedCostId: emi,
          ),
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 8),
            rs(1000),
            fixedCostId: emi,
            direction: TxnDirection.credit,
          ),
        ],
      );
      expect(
        engine.cycleBudget(input, d(2026, 12, 8)).fixedCostReserve,
        rs(14246 - 3000),
      );
    });

    test('a fully reversed (bounced) EMI debit keeps the max reserved', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 7),
            rs(10000),
            fixedCostId: emi,
          ),
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 8),
            rs(10000),
            fixedCostId: emi,
            direction: TxnDirection.credit,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 9));
      expect(budget.fixedCostReserve, rs(14246));
      expect(
        engine.dayStatus(input, d(2026, 12, 9)).allowance,
        engine.dayStatus(decInput(), d(2026, 12, 9)).allowance,
      );
      // EMI max 11,000 is still committed, as in the no-payment case.
      expect(
        budget.truthCheck.committedMoney,
        engine
            .cycleBudget(decInput(), d(2026, 12, 9))
            .truthCheck
            .committedMoney,
      );
      expect(budget.truthCheck.committedMoney, rs(14246 + 12000));
    });

    test('an unmatched credited fixed-cost payment adds no free money', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 8),
            rs(500),
            direction: TxnDirection.credit,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 8));
      expect(budget.fixedCostReserve, rs(14246));
      expect(budget.netSpend, Money.zero);
    });

    test('inactive fixed costs are ignored', () {
      final input = decInput(
        costs: [
          ...fixedCosts,
          FixedCost(
            id: 'old',
            name: 'Old gym',
            minAmount: rs(1000),
            maxAmount: rs(1000),
            dueDayOfMonth: 1,
            isActive: false,
          ),
        ],
      );
      expect(
        engine.cycleBudget(input, d(2026, 12, 5)).fixedCostReserve,
        rs(14246),
      );
    });
  });

  group('credit cards and transfers', () {
    Account cardOpened(CalendarDate on, int owed) => Account(
      id: card,
      name: 'HDFC CC',
      kind: AccountKind.creditCard,
      openingBalance: rs(owed),
      openedOn: on,
      billDay: 18,
      dueDay: 3,
    );

    test('A-05 opening card debt is charged once in its first cycle', () {
      final input = decInput(
        accountList: [...accounts, cardOpened(d(2026, 12, 5), 4200)],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 5));
      expect(budget.openingLiabilities, rs(4200));
      expect(budget.freePool, rs(51754 - 4200));

      final later = decInput(
        cycle: janCycle,
        accountList: [...accounts, cardOpened(d(2026, 12, 5), 4200)],
      );
      expect(
        engine.cycleBudget(later, d(2027, 1, 5)).openingLiabilities,
        Money.zero,
      );
    });

    test('A-05 card opened mid-cycle counts from its opening day', () {
      final input = decInput(
        accountList: [...accounts, cardOpened(d(2026, 12, 10), 3000)],
      );
      expect(
        engine.dayStatus(input, d(2026, 12, 9)).remainingAtDayStart,
        rs(51754),
      );
      expect(
        engine.dayStatus(input, d(2026, 12, 10)).remainingAtDayStart,
        rs(48754),
      );
    });

    test('A-04/A-06 card bill on the 3rd is a transfer: no effect', () {
      final base = decInput(transactions: [salary(d(2026, 12, 5))]);
      final withBill = decInput(
        transactions: [
          salary(d(2026, 12, 5)),
          txn(TxnType.transfer, d(2027, 1, 3), rs(4200)),
          txn(
            TxnType.transfer,
            d(2027, 1, 3),
            rs(4200),
            account: card,
            direction: TxnDirection.credit,
          ),
        ],
      );
      final a = engine.dayStatus(base, d(2027, 1, 4));
      final b = engine.dayStatus(withBill, d(2027, 1, 4));
      expect(b.allowance, a.allowance);
      expect(b.remainingAtDayStart, a.remainingAtDayStart);
      expect(engine.dayStatus(withBill, d(2027, 1, 3)).spentToday, Money.zero);
    });

    test('A-10/A-11 own-account moves, ATM and goal saving: no effect', () {
      final input = decInput(
        transactions: [
          txn(TxnType.transfer, d(2026, 12, 8), rs(5000)),
          txn(
            TxnType.transfer,
            d(2026, 12, 8),
            rs(5000),
            account: tmb,
            direction: TxnDirection.credit,
          ),
          txn(TxnType.transfer, d(2026, 12, 9), rs(2000)),
          txn(
            TxnType.transfer,
            d(2026, 12, 9),
            rs(2000),
            account: cash,
            direction: TxnDirection.credit,
          ),
          txn(TxnType.goalSaving, d(2026, 12, 9), rs(5000), goalId: 'savings'),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 9));
      expect(budget.netSpend, Money.zero);
      expect(budget.remaining, rs(51754));
    });

    test('lent and borrowed do not touch free-to-spend', () {
      final input = decInput(
        transactions: [
          txn(TxnType.lent, d(2026, 12, 8), rs(500)),
          txn(
            TxnType.lentRepaid,
            d(2026, 12, 9),
            rs(500),
            direction: TxnDirection.credit,
          ),
          txn(
            TxnType.borrowed,
            d(2026, 12, 9),
            rs(1000),
            direction: TxnDirection.credit,
          ),
          txn(TxnType.borrowedRepaid, d(2026, 12, 10), rs(1000)),
        ],
      );
      expect(engine.cycleBudget(input, d(2026, 12, 10)).remaining, rs(51754));
    });
  });

  group('spending', () {
    test('refunds undo spend; credited spends reverse', () {
      final input = decInput(
        transactions: [
          spend(d(2026, 12, 6), 2000, id: 'amazon'),
          txn(
            TxnType.refund,
            d(2026, 12, 8),
            rs(1500),
            direction: TxnDirection.credit,
            refundOfId: 'amazon',
          ),
          txn(
            TxnType.spend,
            d(2026, 12, 8),
            rs(100),
            direction: TxnDirection.credit,
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 8));
      expect(budget.netSpend, rs(400));
      expect(engine.dayStatus(input, d(2026, 12, 8)).spentToday, rs(-1600));
    });

    test('ignored and out-of-cycle transactions are not counted', () {
      final input = decInput(
        transactions: [
          txn(
            TxnType.spend,
            d(2026, 12, 6),
            rs(999),
            status: TxnStatus.ignored,
          ),
          spend(d(2026, 12, 4), 5000),
          txn(
            TxnType.spend,
            d(2026, 12, 6),
            rs(10),
            status: TxnStatus.needsReview,
          ),
        ],
      );
      expect(engine.cycleBudget(input, d(2026, 12, 6)).netSpend, rs(10));
    });

    test('A-13 overspend: today goes negative, tomorrow recomputes lower', () {
      final input = decInput(
        transactions: [salary(d(2026, 12, 5)), spend(d(2026, 12, 7), 3000)],
      );
      final dec7 = engine.dayStatus(input, d(2026, 12, 7));
      expect(dec7.allowance, rs(1784)); // floor(51,754 ÷ 29)
      expect(dec7.spentToday, rs(3000));
      expect(dec7.leftToday, rs(-1216));
      expect(dec7.isOverspent, isTrue);
      final dec8 = engine.dayStatus(input, d(2026, 12, 8));
      expect(dec8.allowance, rs(1741)); // floor(51,754 ÷ 28)
      expect(dec8.isOverspent, isFalse);
    });

    test('allowance is never negative', () {
      final input = decInput(transactions: [spend(d(2026, 12, 6), 60000)]);
      final status = engine.dayStatus(input, d(2026, 12, 7));
      expect(status.remainingAtDayStart, rs(51754 - 60000));
      expect(status.allowance, Money.zero);
    });

    test('allowance floors to the rupee', () {
      final input = decInput(
        transactions: [
          txn(TxnType.spend, d(2026, 12, 5), const Money.paise(1)),
        ],
      );
      // (5,175,400 − 1) paise ÷ 30 days = 172,513.3 paise → ₹1,725.
      expect(engine.dayStatus(input, d(2026, 12, 6)).allowance, rs(1725));
    });

    test('persisted allowance is used as-is (ADR-0005)', () {
      final input = decInput(transactions: [spend(d(2026, 12, 5), 500)]);
      final status = engine.dayStatus(
        input,
        d(2026, 12, 5),
        persistedAllowance: rs(1700),
      );
      expect(status.allowance, rs(1700));
      expect(status.spentToday, rs(500));
      expect(status.leftToday, rs(1200));
      expect(status.remainingAtDayStart, rs(51754));
    });

    test('a day outside the cycle is rejected', () {
      expect(
        () => engine.dayStatus(decInput(), d(2027, 1, 5)),
        throwsArgumentError,
      );
    });
  });

  group('goals', () {
    List<LedgerTransaction> tripSetup() => [
      salary(d(2026, 12, 5)),
      ...decSpendsTo13(),
    ];

    test('A-17/A-18 trip ₹11,500 is paid from the goal; ₹2,500 released '
        'after the deadline', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [
          ...tripSetup(),
          txn(TxnType.goalSpending, d(2026, 12, 30), rs(8000), goalId: 'trip'),
          txn(TxnType.goalSpending, d(2026, 12, 31), rs(3500), goalId: 'trip'),
        ],
      );
      // Deadline day (Dec 30): the trip is paid from its envelope (A-17).
      final dec30 = engine.dayStatus(input, d(2026, 12, 30));
      expect(dec30.spentToday, Money.zero);
      expect(dec30.remainingAtDayStart, rs(20754));
      expect(
        engine.cycleBudget(input, d(2026, 12, 30)).truthCheck.committedMoney,
        rs(14246 + 12000 + 6000),
      );

      // Day after the deadline: the ₹6,000 still in the envelope is released
      // at day start (BLUEPRINT §4.2); the Dec 31 trip payment then eats
      // ₹3,500 of that released money, so it shows as spent today and the
      // remaining moves rupee-for-rupee (ADR-0005).
      final dec31 = engine.dayStatus(input, d(2026, 12, 31));
      expect(dec31.remainingAtDayStart, rs(20754 + 6000));
      expect(dec31.spentToday, rs(3500));
      final budget = engine.cycleBudget(input, d(2026, 12, 31));
      expect(budget.goalOverflow, Money.zero);
      expect(budget.netSpend, rs(17000));
      expect(budget.freePool, rs(51754 - 14000 + 2500));
      expect(budget.remaining, rs(20754 + 2500));
      expect(
        dec31.remainingAtDayStart - dec31.spentToday,
        budget.remaining,
        reason: 'start-of-day remaining − spent today = end-of-day remaining',
      );
      // A released envelope is no longer committed money.
      expect(budget.truthCheck.committedMoney, rs(14246 + 12000));
    });

    test('A-19 trip ₹15,200 overflows ₹1,200 into free money', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [
          ...tripSetup(),
          txn(TxnType.goalSpending, d(2026, 12, 30), rs(10000), goalId: 'trip'),
          txn(TxnType.goalSpending, d(2026, 12, 31), rs(5200), goalId: 'trip'),
        ],
      );
      expect(engine.dayStatus(input, d(2026, 12, 30)).spentToday, Money.zero);
      final dec31 = engine.dayStatus(input, d(2026, 12, 31));
      // ₹4,000 released at day start, then eaten by the ₹5,200 payment,
      // whose last ₹1,200 overflows the envelope.
      expect(dec31.remainingAtDayStart, rs(20754 + 4000));
      expect(dec31.spentToday, rs(5200));
      final jan1 = engine.dayStatus(input, d(2027, 1, 1));
      expect(jan1.remainingAtDayStart, dec31.remainingAtDayStart - rs(5200));
      expect(jan1.remainingAtDayStart, rs(20754 - 1200));
      expect(engine.cycleBudget(input, d(2027, 1, 1)).goalOverflow, rs(1200));
    });

    test('refund of goal spending undoes overflow first, then refills', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [
          ...tripSetup(),
          txn(
            TxnType.goalSpending,
            d(2026, 12, 30),
            rs(15200),
            goalId: 'trip',
            id: 'hotel',
          ),
          txn(
            TxnType.refund,
            d(2026, 12, 31),
            rs(2000),
            direction: TxnDirection.credit,
            refundOfId: 'hotel',
          ),
        ],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 31));
      expect(budget.goalOverflow, Money.zero);
      expect(budget.netSpend, rs(17000));
      // ₹1,200 undoes the overflow; the other ₹800 refills the envelope,
      // which is past its deadline and so released to free money at once.
      expect(engine.dayStatus(input, d(2026, 12, 31)).spentToday, rs(-2000));
      expect(budget.remaining, rs(20754 + 800));
      expect(budget.truthCheck.committedMoney, rs(14246 + 12000));
    });

    test('a goal created after another goal\'s deadline can use the '
        'released envelope', () {
      // Trip spends ₹10,000 of ₹14,000 on Dec 30; ₹4,000 is released from
      // Dec 31. A goal created on Jan 2 plans against the released money too.
      // B-07 ruling (2026-12-21): goals share at most half of the ₹63,754
      // left after bills (₹31,877); Savings and the trip took ₹26,000, so
      // ₹5,877 is left, plus the ₹4,000 released: ₹9,877.
      final late = Goal(
        id: 'late',
        name: 'Late',
        kind: GoalKind.byDate,
        priority: 3,
        createdOn: d(2027, 1, 2),
        targetMin: rs(8000),
        targetMax: rs(8000),
        deadline: d(2027, 1, 4),
      );
      final input = decInput(
        goals: [savingsGoal, tripGoal, late],
        transactions: [
          ...tripSetup(),
          txn(TxnType.goalSpending, d(2026, 12, 30), rs(10000), goalId: 'trip'),
        ],
      );
      final budget = engine.cycleBudget(input, d(2027, 1, 2));
      final lateAlloc = budget.goalPlan.allocations.singleWhere(
        (a) => a.goalId == 'late',
      );
      // Without the release only ₹5,877 of the goal share would be left
      // (< ₹8,000).
      expect(lateAlloc.allocated, rs(8000));
      expect(lateAlloc.isUnderfunded, isFalse);
      expect(budget.remaining, rs(20754 + 4000 - 8000));
    });

    test('an envelope whose deadline was in an earlier cycle is not released '
        'again', () {
      final input = decInput(
        cycle: janCycle,
        goals: [savingsGoal, tripGoal],
        saved: {'trip': rs(2500)},
        transactions: [salary(d(2027, 1, 5))],
      );
      final budget = engine.cycleBudget(input, d(2027, 1, 10));
      expect(budget.freePool, rs(78000 - 14246 - 12000));
      expect(
        budget.truthCheck.committedMoney,
        rs(14246 + 12000 + 2500),
        reason: 'still held until the app settles the old goal',
      );
    });

    test('credited goal spending refills the goal', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [
          ...tripSetup(),
          txn(TxnType.goalSpending, d(2026, 12, 30), rs(14000), goalId: 'trip'),
          txn(
            TxnType.goalSpending,
            d(2026, 12, 30),
            rs(1000),
            goalId: 'trip',
            direction: TxnDirection.credit,
          ),
          txn(TxnType.goalSpending, d(2026, 12, 31), rs(1000), goalId: 'trip'),
        ],
      );
      expect(
        engine.cycleBudget(input, d(2026, 12, 31)).goalOverflow,
        Money.zero,
      );
    });

    test('untagged goal spending counts fully against free money', () {
      final input = decInput(
        transactions: [txn(TxnType.goalSpending, d(2026, 12, 6), rs(700))],
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 6));
      expect(budget.goalOverflow, rs(700));
      expect(budget.remaining, rs(51754 - 700));
    });

    test('goal spending draws on the balance saved before the cycle', () {
      final input = decInput(
        cycle: janCycle,
        goals: [savingsGoal, giftGoal],
        saved: {'gift': rs(30000)},
        transactions: [
          txn(TxnType.goalSpending, d(2027, 1, 20), rs(44000), goalId: 'gift'),
        ],
      );
      final budget = engine.cycleBudget(input, d(2027, 1, 20));
      final gift = budget.goalPlan.allocations.singleWhere(
        (a) => a.goalId == 'gift',
      );
      expect(gift.allocated, rs(3000)); // ceil(15,000 ÷ 5)
      expect(budget.goalOverflow, rs(44000 - 33000));
    });

    test('A-20 unaffordable mid-cycle goal is underfunded, never negative', () {
      final input = decInput(
        goals: [savingsGoal, tripGoal],
        transactions: [salary(d(2026, 12, 5)), spend(d(2026, 12, 6), 42754)],
      );
      final status = engine.dayStatus(input, d(2026, 12, 14));
      expect(status.remainingAtDayStart, Money.zero);
      expect(status.allowance, Money.zero);
      final trip = engine
          .cycleBudget(input, d(2026, 12, 14))
          .goalPlan
          .allocations
          .singleWhere((a) => a.goalId == 'trip');
      expect(trip.allocated, rs(9000));
      expect(trip.shortfall, rs(5000));
    });

    test('A-21 savings is protected before the trip under shortfall', () {
      final input = withIncome(
        decInput(goals: [savingsGoal, createdOn(tripGoal, d(2026, 12, 5))]),
        rs(36246),
      );
      final budget = engine.cycleBudget(input, d(2026, 12, 5));
      final plan = budget.goalPlan;
      // B-07 ruling (2026-12-21): goals take at most half of the ₹22,000
      // left after bills, so Savings gets ₹11,000 (not ₹12,000) and the trip
      // nothing; before, the two took all ₹22,000 and left a ₹0 limit.
      expect(plan.allocations[0].allocated, rs(11000));
      expect(plan.allocations[1].allocated, Money.zero);
      expect(plan.allocations[1].isUnderfunded, isTrue);
      expect(budget.freePool, rs(11000), reason: 'the spending floor');
    });

    test('goals created after asOf and cancelled goals are ignored', () {
      final cancelled = Goal(
        id: 'old',
        name: 'Old',
        kind: GoalKind.recurring,
        priority: 1,
        createdOn: d(2026, 11, 1),
        recurringAmount: rs(5000),
        status: GoalStatus.cancelled,
      );
      final input = decInput(goals: [savingsGoal, tripGoal, cancelled]);
      final plan = engine.cycleBudget(input, d(2026, 12, 13)).goalPlan;
      expect(plan.allocations.map((a) => a.goalId), ['savings']);
    });

    test('plan is reported in priority order across creation days', () {
      final urgent = Goal(
        id: 'urgent',
        name: 'Urgent',
        kind: GoalKind.recurring,
        priority: 0,
        createdOn: d(2026, 12, 10),
        recurringAmount: rs(1000),
      );
      final input = decInput(goals: [savingsGoal, urgent]);
      final plan = engine.cycleBudget(input, d(2026, 12, 12)).goalPlan;
      expect(plan.allocations.map((a) => a.goalId), ['urgent', 'savings']);
    });

    test('allocations for goals the planner invents sort by id', () {
      const custom = DefaultBudgetEngine(planner: _FakePlanner());
      final plan = custom.cycleBudget(decInput(), d(2026, 12, 5)).goalPlan;
      expect(plan.allocations.map((a) => a.goalId), ['a', 'b', 'savings']);
      expect(plan.totalAllocated, rs(3));
    });
  });

  group('truth check (ADR-0006)', () {
    test('liquid money nets banks, cash, wallets and card debt', () {
      final accountList = [
        Account(
          id: hdfc,
          name: 'HDFC',
          kind: AccountKind.bank,
          openingBalance: rs(20000),
          openedOn: d(2026, 11, 1),
        ),
        Account(
          id: cash,
          name: 'Cash',
          kind: AccountKind.cash,
          openingBalance: rs(1000),
          openedOn: d(2026, 11, 1),
        ),
        Account(
          id: 'paytm',
          name: 'Paytm',
          kind: AccountKind.wallet,
          openingBalance: rs(500),
          openedOn: d(2026, 11, 1),
        ),
        Account(
          id: card,
          name: 'HDFC CC',
          kind: AccountKind.creditCard,
          openingBalance: rs(4000),
          openedOn: d(2026, 11, 1),
        ),
      ];
      final input = decInput(
        accountList: accountList,
        transactions: [
          salary(d(2026, 12, 5)),
          txn(TxnType.transfer, d(2026, 12, 6), rs(2000)),
          txn(
            TxnType.transfer,
            d(2026, 12, 6),
            rs(2000),
            account: cash,
            direction: TxnDirection.credit,
          ),
          txn(TxnType.spend, d(2026, 12, 7), rs(1500), account: card),
          txn(
            TxnType.fixedCostPayment,
            d(2026, 12, 7),
            rs(9500),
            fixedCostId: emi,
          ),
        ],
      );
      final check = engine.cycleBudget(input, d(2026, 12, 7)).truthCheck;
      // HDFC 20,000 + 78,000 − 2,000 − 9,500; cash 3,000; wallet 500;
      // card owes 5,500.
      expect(check.liquidMoney, rs(86500 + 3000 + 500 - 5500));
      // Unpaid: subscriptions 3,246 (EMI paid); savings reserve 12,000.
      expect(check.committedMoney, rs(3246 + 12000));
      expect(check.isHealthy, isTrue);
      expect(check.gap, Money.zero);
    });

    test('accounts opened after the evaluated day are not liquid yet', () {
      final input = decInput(
        accountList: [
          Account(
            id: 'later',
            name: 'Later',
            kind: AccountKind.bank,
            openingBalance: rs(7000),
            openedOn: d(2026, 12, 20),
          ),
        ],
      );
      expect(
        engine.cycleBudget(input, d(2026, 12, 10)).truthCheck.liquidMoney,
        Money.zero,
      );
      expect(
        engine.cycleBudget(input, d(2026, 12, 20)).truthCheck.liquidMoney,
        rs(7000),
      );
    });

    test('unhealthy when money does not cover commitments', () {
      final check = engine.cycleBudget(decInput(), d(2026, 12, 5)).truthCheck;
      expect(check.liquidMoney, Money.zero);
      expect(check.committedMoney, rs(14246 + 12000));
      expect(check.isHealthy, isFalse);
      expect(check.gap, rs(26246));
    });
  });
}

/// Same input with a different expected income.
BudgetInput withIncome(BudgetInput i, Money income) => BudgetInput(
  cycle: i.cycle,
  calendar: i.calendar,
  expectedIncome: income,
  accounts: i.accounts,
  fixedCosts: i.fixedCosts,
  goals: i.goals,
  goalSavedBeforeCycle: i.goalSavedBeforeCycle,
  transactions: i.transactions,
  salaries: i.salaries,
);

/// Copies a goal with another creation day.
Goal createdOn(Goal g, CalendarDate on) => Goal(
  id: g.id,
  name: g.name,
  kind: g.kind,
  priority: g.priority,
  createdOn: on,
  targetMin: g.targetMin,
  targetMax: g.targetMax,
  recurringAmount: g.recurringAmount,
  deadline: g.deadline,
);

/// Planner that returns one real and two invented allocations, to check the
/// engine's ordering is total even for ids it does not know.
final class _FakePlanner implements GoalPlanner {
  const _FakePlanner();

  @override
  GoalPlan plan(GoalPlanInput input) => GoalPlan([
    GoalAllocation(goalId: 'savings', required: rs(1), allocated: rs(1)),
    GoalAllocation(goalId: 'b', required: rs(1), allocated: rs(1)),
    GoalAllocation(goalId: 'a', required: rs(1), allocated: rs(1)),
  ]);
}
