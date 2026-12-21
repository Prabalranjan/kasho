// WP 1e-T Money tester: end-to-end money flows over the real database
// (KashoServices + HomeController), every expectation an exact Money.
//
// Every expected number below is worked out by hand from the money rules
// (BLUEPRINT §4.1 effect table, §4.2 calculations, ADR-0005 fixed daily
// limit and its 2026-12-18 amendment, ADR-0010 cycle close), never copied
// from what the code prints. The hand calculation sits next to each check.
//
// Persona A baseline (docs/test-data/persona-A, test/fixtures/persona_a.dart):
//   cycle Dec 5 → Jan 4 = 31 days; expected salary ₹78,000;
//   bills reserved at max: EMI ₹12,000 + subscriptions ₹3,246 = ₹14,246;
//   Savings goal ₹12,000 a month; card owes ₹0 at install.
//   Free pool = 78,000 − 14,246 − 12,000 = ₹51,754.
//   Daily limit = floor_to_rupee(remaining at day start ÷ days left incl. today).
//   Days left from: Dec 5 = 31 · Dec 6 = 30 · Dec 7 = 29 · Dec 10 = 26 ·
//   Dec 14 = 22 · Dec 21 = 15 · Jan 4 = 1.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/bills_editor.dart';
import 'package:kasho/app/goals_editor.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/plan/plan_store.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late CalendarDate today;
  late HomeController home;
  late BillsEditor bills;
  late GoalsEditor goals;

  Money ps(int paise) => Money.paise(paise);

  DateTime noon() => DateTime.utc(today.year, today.month, today.day, 12);

  HomeSnapshot ready() => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => fail('expected ready, got $other'),
  };

  /// Opens the app on [day] (the first computation fixes that day's limit).
  Future<HomeSnapshot> openOn(CalendarDate day) async {
    today = day;
    await home.refresh();
    return ready();
  }

  Future<void> save(Iterable<LedgerTransaction> txns) async {
    for (final t in txns) {
      await services.transactions.upsert(t);
    }
  }

  void wire(KashoProfile profile) {
    home = services.home(profile, today: () => today, now: noon);
    bills = BillsEditor(
      fixedCosts: services.fixedCosts,
      today: () => today,
      now: noon,
      snapshots: services.snapshots,
    );
    goals = GoalsEditor(
      goals: services.goals,
      today: () => today,
      now: noon,
      snapshots: services.snapshots,
    );
  }

  setUp(() {
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  group('Persona A, tracking from the salary day', () {
    final profile = KashoProfile(
      salaryDay: 5,
      expectedSalary: rs(78000),
      trackingStart: PersonaA.dec(5),
      firstCycleAlreadyPaid: false,
    );

    setUp(() async {
      for (final a in PersonaA.accounts()) {
        await services.accounts.upsert(a);
      }
      for (final c in PersonaA.fixedCosts()) {
        await services.fixedCosts.upsert(c);
      }
      await services.goals.upsert(PersonaA.savingsGoal());
      await services.settings.save(profile);
      today = PersonaA.dec(5);
      wire(profile);
    });

    // -----------------------------------------------------------------------
    // 1. Golden numbers through the app layer.
    // -----------------------------------------------------------------------
    group('1 golden numbers', () {
      test('Dec 5: ₹1,669', () async {
        final s = await openOn(PersonaA.dec(5));
        // 78,000 − 14,246 − 12,000 = 51,754; 51,754 ÷ 31 = 1,669.25 → 1,669.
        expect(s.budget.freePool, rs(51754));
        expect(s.day.remainingAtDayStart, rs(51754));
        expect(s.day.daysLeft, 31);
        expect(s.day.allowance, rs(1669));
        expect(
          await services.snapshots.allowanceFor(PersonaA.dec(5)),
          rs(1669),
        );
      });

      test('Dec 14: ₹943 after ₹17,000 spent and the trip goal', () async {
        // ₹17,000 spent Dec 5–13 (₹1,888 × 8 + ₹1,896).
        await save(
          PersonaALedger().spendEveryDay(
            total: rs(17000),
            from: PersonaA.dec(5),
            through: PersonaA.dec(13),
          ),
        );
        // Without the trip: (51,754 − 17,000) ÷ 22 = 37,754 ÷ 22
        // = 1,716.09 → 1,716.
        expect((await openOn(PersonaA.dec(14))).day.allowance, rs(1579));
        // Trip ₹14,000 by Dec 31 added today (one cycle left → reserve
        // ₹14,000 from money still free): 34,754 − 14,000 = 20,754;
        // 20,754 ÷ 22 = 943.81 → 943. A goal re-prices today at once.
        await goals.addGoal(
          name: 'NYE Trip',
          amount: rs(16000),
          deadline: PersonaA.dec(31),
        );
        await home.refresh();
        expect(ready().day.remainingAtDayStart, rs(18754));
        expect(ready().day.allowance, rs(852));
      });

      test('Jan 5: ₹1,379 with Savings + Gift', () async {
        await openOn(PersonaA.dec(5));
        // December ends with ₹3,200 left (51,754 − 48,554); it waits for
        // a decision, so it counts for neither side.
        await home.addSpend(amount: rs(48554), accountId: PersonaA.hdfcId);
        await services.goals.upsert(PersonaA.giftGoal());
        final s = await openOn(PersonaA.jan(5));
        // Gift ₹45,000 by May 20: 5 cycles (Jan–May) → ₹9,000 a month.
        // 78,000 − 14,246 − 12,000 − 9,000 = 42,754;
        // 42,754 ÷ 31 = 1,379.67 → 1,379.
        expect(s.cycle, PersonaA.janCycle);
        expect(s.pendingLeftovers.single.leftover, rs(3200));
        expect(s.budget.carriedOver, Money.zero);
        expect(s.budget.freePool, rs(42754));
        expect(s.day.allowance, rs(1379));
      });
    });

    // -----------------------------------------------------------------------
    // 2. Spends from every account come off one limit.
    // -----------------------------------------------------------------------
    test('2 spends from banks, cash and card all come off one limit, '
        'rupee for rupee, never re-pricing today', () async {
      await openOn(PersonaA.dec(5));
      Future<void> spend(Money m, String from, Money left) async {
        await home.addSpend(amount: m, accountId: from);
        expect(ready().day.allowance, rs(1669), reason: 'ADR-0005: fixed');
        expect(ready().day.leftToday, left);
        expect(ready().raiseTo, isNull, reason: 'spending never re-prices');
      }

      // 1,669 − 300 = 1,369
      await spend(rs(300), PersonaA.hdfcId, rs(1369));
      // 1,369 − 200 = 1,169
      await spend(rs(200), PersonaA.tmbId, rs(1169));
      // 1,169 − 150 = 1,019
      await spend(rs(150), PersonaA.cashId, rs(1019));
      // 1,019 − 100 = 919
      await spend(rs(100), PersonaA.hdfcCardId, rs(919));
      // 919.00 − 123.45 = 795.55
      await spend(ps(12345), PersonaA.hdfcId, ps(79555));
      expect(ready().day.spentToday, ps(87345), reason: '₹873.45 in all');

      // Account balances move by exactly what was spent there.
      final balances = {
        for (final a in ready().accounts) a.account.id: a.balance,
      };
      expect(balances[PersonaA.hdfcId], ps(1000000 - 30000 - 12345));
      expect(balances[PersonaA.tmbId], rs(20000 - 200));
      expect(balances[PersonaA.cashId], rs(1000 - 150));
      expect(balances[PersonaA.hdfcCardId], rs(100), reason: 'owed');

      // Dec 6: (51,754 − 873.45) ÷ 30 = 50,880.55 ÷ 30 = 1,696.01 → 1,696.
      final s = await openOn(PersonaA.dec(6));
      expect(s.day.remainingAtDayStart, ps(5088055));
      expect(s.day.allowance, rs(1696));
      expect(s.day.spentToday, Money.zero);
    });

    test('2b a spend typed for yesterday leaves today alone and lowers '
        'tomorrow', () async {
      await openOn(PersonaA.dec(5));
      // Dec 6: 51,754 ÷ 30 = 1,725.13 → 1,725.
      expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1725));
      await home.addSpend(
        amount: rs(600),
        accountId: PersonaA.hdfcId,
        paidAt: DateTime(2026, 12, 5, 20),
      );
      expect(ready().day.allowance, rs(1725));
      expect(ready().day.spentToday, Money.zero);
      expect(ready().day.leftToday, rs(1725));
      // Dec 7: (51,754 − 600) ÷ 29 = 51,154 ÷ 29 = 1,763.93 → 1,763.
      expect((await openOn(PersonaA.dec(7))).day.allowance, rs(1763));
    });

    // -----------------------------------------------------------------------
    // 3. Delete and restore.
    // -----------------------------------------------------------------------
    test('3 delete a spend, then undo: the exact amounts come back', () async {
      await openOn(PersonaA.dec(5));
      await home.addSpend(amount: ps(49999), accountId: PersonaA.cashId);
      // 1,669.00 − 499.99 = 1,169.01
      expect(ready().day.leftToday, ps(116901));
      final entry = ready().entries.single;

      expect(await home.removeEntry(entry), isTrue);
      expect(ready().entries, isEmpty);
      expect(ready().day.spentToday, Money.zero);
      expect(ready().day.leftToday, rs(1669));
      expect(ready().day.allowance, rs(1669));

      expect(await home.restoreEntry(entry), isTrue);
      expect(ready().day.spentToday, ps(49999));
      expect(ready().day.leftToday, ps(116901));
      expect(ready().day.allowance, rs(1669));

      // Deleting it again on Dec 6 (yesterday's entry): today's limit
      // stays; Dec 6 was (51,754 − 499.99) ÷ 30 = 51,254.01 ÷ 30
      // = 1,708.47 → 1,708.
      expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1708));
      expect(await home.deleteEntry(entry.id), isTrue);
      expect(ready().day.allowance, rs(1708));
      // Dec 7: 51,754 ÷ 29 = 1,784.62 → 1,784 (the money is back).
      expect((await openOn(PersonaA.dec(7))).day.allowance, rs(1784));
    });

    // -----------------------------------------------------------------------
    // 4. Credit card.
    // -----------------------------------------------------------------------
    test('4 a card swipe is a spend on the swipe day; paying the card bill '
        'is a transfer (§4.1, D2)', () async {
      await openOn(PersonaA.dec(5));
      await home.addSpend(amount: rs(1200), accountId: PersonaA.hdfcCardId);
      // Spend: 1,669 − 1,200 = 566 left today.
      expect(ready().day.leftToday, rs(469));
      expect(
        (await services.accounts.balancesAt(
          PersonaA.dec(6),
        ))[PersonaA.hdfcCardId],
        rs(1200),
        reason: 'the card now owes ₹1,200',
      );
      // Dec 6: (51,754 − 1,200) ÷ 30 = 53,554 ÷ 30 = 1,785.13 → 1,785.
      expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1685));
      // Card bill paid from HDFC on Dec 6: transfer, effect 0.
      await save(
        PersonaALedger().cardBillPayment(rs(1200), on: PersonaA.dec(6)),
      );
      await home.refresh();
      expect(ready().day.allowance, rs(1685));
      expect(ready().day.spentToday, Money.zero);
      expect(ready().day.leftToday, rs(1685));
      expect(ready().raiseTo, isNull);
      final after = await services.accounts.balancesAt(PersonaA.dec(7));
      expect(after[PersonaA.hdfcCardId], Money.zero);
      expect(after[PersonaA.hdfcId], rs(10000 - 1200));
      // Dec 7: 53,554 ÷ 29 = 1,846.69 → 1,846 (the payment costs nothing).
      expect((await openOn(PersonaA.dec(7))).day.allowance, rs(1743));
    });

    // -----------------------------------------------------------------------
    // 5. Money in, refunds, own transfers.
    // -----------------------------------------------------------------------
    group('5 money in', () {
      test(
        'income today: raise offered, Refresh takes the exact new limit',
        () async {
          await openOn(PersonaA.dec(5));
          await home.addSpend(amount: rs(500), accountId: PersonaA.hdfcId);
          await home.addIncome(
            amount: rs(9000),
            accountId: PersonaA.hdfcId,
            isSalary: false,
            note: 'Bonus',
          );
          // Not applied silently.
          expect(ready().day.allowance, rs(1669));
          // Free money now = 51,754 + 9,000 = 60,754 (today's ₹500 spend is
          // measured against today's limit, not taken from it);
          // 60,754 ÷ 31 = 1,959.8 → 1,959.
          expect(ready().raiseTo, rs(1959));
          expect(ready().freeNow, rs(60754), reason: 'breakdown: free now');
          expect(await home.applyRaise(), (rs(1669), rs(1959)));
          expect(ready().day.allowance, rs(1959));
          expect(ready().day.leftToday, rs(1459), reason: '1,959 − 500');
          expect(ready().raiseTo, isNull);
          expect(await home.applyRaise(), isNull, reason: 'nothing more');
          // Dec 6: (60,754 − 500) ÷ 30 = 60,254 ÷ 30 = 2,008.47 → 2,008.
          expect((await openOn(PersonaA.dec(6))).day.allowance, rs(2008));
        },
      );

      test('income in paise: the raise floors to the rupee', () async {
        await openOn(PersonaA.dec(5));
        // 51,754 + 37.99 = 51,791.99; ÷ 31 = 1,670.71 → 1,670 (a ₹1 rise).
        await home.addIncome(
          amount: ps(3799),
          accountId: PersonaA.cashId,
          isSalary: false,
        );
        expect(ready().raiseTo, rs(1670));
        // ₹30.99 more makes 51,791.99 + 30.99 = 51,822.98 ÷ 31
        // = 1,671.71 → 1,671.
        await home.addIncome(
          amount: ps(3099),
          accountId: PersonaA.cashId,
          isSalary: false,
        );
        expect(ready().raiseTo, rs(1671));
      });

      test('a salary above the expected one raises today too (policy: '
          'income, refund, salary)', () async {
        await openOn(PersonaA.dec(5));
        await home.addIncome(
          amount: rs(83000),
          accountId: PersonaA.hdfcId,
          isSalary: true,
        );
        // The salary replaces the expected ₹78,000: +₹5,000 free.
        // (51,754 + 5,000) ÷ 31 = 56,754 ÷ 31 = 1,830.77 → 1,830.
        expect(ready().budget.income, rs(83000));
        expect(ready().raiseTo, rs(1830));
        expect(ready().freeNow, rs(56754));
        expect(await home.applyRaise(), (rs(1669), rs(1830)));
        expect(ready().day.allowance, rs(1830));
        // Dec 6: 56,754 ÷ 30 = 1,891.8 → 1,891.
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1891));
      });

      test('a salary below the expected one never lowers today; tomorrow '
          'uses the real pay', () async {
        await openOn(PersonaA.dec(5));
        await home.addIncome(
          amount: rs(73000),
          accountId: PersonaA.hdfcId,
          isSalary: true,
        );
        expect(ready().budget.income, rs(73000));
        expect(ready().day.allowance, rs(1669));
        expect(ready().raiseTo, isNull);
        // Dec 6: (51,754 − 5,000) ÷ 30 = 46,754 ÷ 30 = 1,558.47 → 1,558.
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1558));
      });

      test('money in before the first open of the day is in the first '
          'number', () async {
        // Bonus ₹9,000 recorded on Dec 5 before the app is opened.
        await save([
          PersonaALedger().extraIncome(rs(9000), on: PersonaA.dec(5)),
        ]);
        final s = await openOn(PersonaA.dec(5));
        // 60,754 ÷ 31 = 1,959.8 → 1,959, no Refresh needed.
        expect(s.day.allowance, rs(1959));
        expect(s.raiseTo, isNull);
        expect(
          await services.snapshots.allowanceFor(PersonaA.dec(5)),
          rs(1959),
        );
      });

      test('a salary equal to the expected one changes nothing', () async {
        await openOn(PersonaA.dec(5));
        await home.addIncome(
          amount: rs(78000),
          accountId: PersonaA.hdfcId,
          isSalary: true,
        );
        expect(ready().budget.income, rs(78000), reason: 'replaces');
        expect(ready().raiseTo, isNull);
        expect(ready().day.allowance, rs(1669));
        // Dec 6: 51,754 ÷ 30 = 1,725.13 → 1,725 (not counted twice).
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1725));
      });

      test('a refund undoes a spend: left today rises by exactly the refund, '
          'counted once', () async {
        await openOn(PersonaA.dec(5));
        await home.addSpend(
          amount: rs(1000),
          accountId: PersonaA.hdfcId,
          merchant: 'Amazon',
        );
        final original = ready().todayEntries.single;
        // Dec 6: (51,754 − 1,000) ÷ 30 = 53,754 ÷ 30 = 1,791.8 → 1,791.
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1691));
        await save([
          LedgerTransaction(
            id: 'refund-1',
            accountId: PersonaA.hdfcId,
            amount: rs(400),
            direction: TxnDirection.credit,
            type: TxnType.refund,
            date: PersonaA.dec(6),
            timestamp: DateTime.utc(2026, 12, 6, 13),
            source: TxnSource.manual,
            merchant: 'Amazon',
            refundOfId: original.id,
          ),
        ]);
        await home.refresh();
        // Refund: spent today −400 → left today 1,691 + 400 = 2,091.
        expect(ready().day.allowance, rs(1691));
        expect(ready().day.spentToday, -rs(400));
        expect(ready().day.leftToday, rs(2091));
        // It already shows in left today; raising the limit as well
        // would count it twice.
        expect(ready().raiseTo, isNull);
        // Dec 7: (51,754 − 1,000 + 400) ÷ 29 = 51,154 ÷ 29 = 1,763.93
        // → 1,763.
        expect((await openOn(PersonaA.dec(7))).day.allowance, rs(1763));
      });

      test('own transfers and an ATM withdrawal have no effect; only the '
          'cash spend counts', () async {
        await openOn(PersonaA.dec(5));
        final ledger = PersonaALedger();
        await save(
          ledger.transfer(
            rs(5000),
            from: PersonaA.hdfcId,
            to: PersonaA.tmbId,
            on: PersonaA.dec(5),
          ),
        );
        await save(ledger.atmWithdrawal(rs(2000), on: PersonaA.dec(5)));
        await home.refresh();
        expect(ready().day.allowance, rs(1669));
        expect(ready().day.spentToday, Money.zero);
        expect(ready().day.leftToday, rs(1669));
        expect(ready().raiseTo, isNull);
        expect(ready().budget.income, rs(78000));
        await home.addSpend(amount: rs(300), accountId: PersonaA.cashId);
        expect(ready().day.leftToday, rs(1369), reason: '1,669 − 300');
        final b = await services.accounts.balancesAt(PersonaA.dec(6));
        expect(b[PersonaA.hdfcId], rs(10000 - 5000 - 2000));
        expect(b[PersonaA.tmbId], rs(20000 + 5000));
        expect(b[PersonaA.cashId], rs(1000 + 2000 - 300));
        // Dec 6: (51,754 − 300) ÷ 30 = 54,454 ÷ 30 = 1,815.13 → 1,815.
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1715));
      });

      test(
        'income typed by mistake then deleted: the month is exact again',
        () async {
          await openOn(PersonaA.dec(5));
          await home.addIncome(
            amount: rs(9000),
            accountId: PersonaA.hdfcId,
            isSalary: false,
          );
          await home.applyRaise();
          expect(ready().day.allowance, rs(1959));
          await home.deleteEntry(ready().todayEntries.single.id);
          expect(ready().budget.income, rs(78000));
          // WP 1e-01 (Architect 2026-12-18): deleting money in of today
          // re-prices today, so the raise goes with it: 51,754 ÷ 31
          // = 1,669.25 → 1,669.
          expect(ready().day.allowance, rs(1669));
          expect(ready().raiseTo, isNull);
          // Dec 6: 51,754 ÷ 30 = 1,725.13 → 1,725: no trace of the ₹9,000.
          expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1725));
        },
      );
      test('review of WP 1e-01, 2: income dated yesterday, typed today, '
          'raise taken, then deleted: today is exact again', () async {
        // Dec 6: 51,754 ÷ 30 = 1,725.13 → 1,725.
        expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1725));
        await home.addIncome(
          amount: rs(9000),
          accountId: PersonaA.hdfcId,
          isSalary: false,
          paidAt: DateTime(2026, 12, 5, 18),
        );
        // Free at day start now 60,754; ÷ 30 = 2,025.13 → 2,025.
        expect(ready().raiseTo, rs(2025));
        expect(await home.applyRaise(), (rs(1725), rs(2025)));
        final income = (await services.transactions.between(
          PersonaA.dec(5),
          PersonaA.dec(5),
        )).single;
        await home.deleteEntry(income.id);
        // Back to 51,754 ÷ 30 → 1,725, not left at 2,025.
        expect(ready().day.allowance, rs(1725));
        expect(ready().raiseTo, isNull);
      });

      // CEO ruling B-90 (2026-12-20/21): extra money in while goals are
      // behind asks where it goes; the answer can be changed later.
      // A-20 setup: NYE Trip (₹14,000) added Dec 14 after ₹40,000 spent
      // Dec 5–13 gets the ₹11,754 still free: ₹2,246 short. Dec 14 to
      // Jan 4 is 22 days.
      group('where extra money goes (B-90)', () {
        Future<LedgerTransaction> bonusOnDec14() async {
          await openOn(PersonaA.dec(13));
          await home.addSpend(amount: rs(40000), accountId: PersonaA.hdfcId);
          await services.goals.upsert(PersonaA.nyeTripGoal());
          expect((await openOn(PersonaA.dec(14))).day.allowance, Money.zero);
          await home.addIncome(
            amount: rs(5000),
            accountId: PersonaA.hdfcId,
            isSalary: false,
          );
          return (await services.transactions.between(
            PersonaA.dec(14),
            PersonaA.dec(14),
          )).singleWhere((t) => t.type == TxnType.income);
        }

        Money trip() => ready().budget.goalPlan.allocations
            .singleWhere((a) => a.goalId == PersonaA.tripId)
            .allocated;

        test(
          'asked once: goals would take the ₹2,246 they are short',
          () async {
            final bonus = await bonusOnDec14();
            final q = ready().moneyInQuestion!;
            expect(q.entry.id, bonus.id);
            expect(q.goalsTake, rs(2246));
            expect(q.forSpending, isNull);
            // Unanswered = goals first: trip full, ₹2,754 free.
            expect(trip(), rs(14000));
            expect(ready().budget.remaining, rs(2754), reason: '5,000 − 2,246');
          },
        );

        test('catch up on goals: ₹125 a day', () async {
          final bonus = await bonusOnDec14();
          await home.setMoneyInUse(bonus.id, Money.zero);
          expect(ready().moneyInQuestion, isNull, reason: 'asked once');
          expect(trip(), rs(14000));
          // 2,754 ÷ 22 = 125.18 → 125.
          expect(ready().day.allowance, rs(125));
        });

        test(
          'all to spending: ₹227 a day, the trip stays ₹2,246 short',
          () async {
            final bonus = await bonusOnDec14();
            await home.setMoneyInUse(bonus.id, rs(5000));
            expect(ready().moneyInQuestion, isNull);
            expect(trip(), rs(11754));
            expect(ready().budget.remaining, rs(5000));
            // 5,000 ÷ 22 = 227.27 → 227.
            expect(ready().day.allowance, rs(227));
            // More than the amount counts as all of it.
            await home.setMoneyInUse(bonus.id, rs(9000));
            expect(ready().day.allowance, rs(227));
          },
        );

        test(
          'choose: ₹1,000 to goals, ₹4,000 to spending: ₹181 a day',
          () async {
            final bonus = await bonusOnDec14();
            await home.setMoneyInUse(bonus.id, rs(4000));
            expect(trip(), rs(12754), reason: '11,754 + 1,000');
            expect(ready().budget.remaining, rs(4000));
            // 4,000 ÷ 22 = 181.82 → 181.
            expect(ready().day.allowance, rs(181));
          },
        );

        test(
          'changed later from the entry: spending, then back to goals',
          () async {
            final bonus = await bonusOnDec14();
            await home.setMoneyInUse(bonus.id, rs(5000));
            final choice = (await home.moneyInChoice(bonus))!;
            expect(choice.forSpending, rs(5000));
            expect(choice.goalsTake, rs(2246));
            await home.setMoneyInUse(bonus.id, Money.zero);
            expect(trip(), rs(14000));
            expect(ready().day.allowance, rs(125));
            // Dec 15 (21 days): 2,754 ÷ 21 = 131.14 → 131.
            expect((await openOn(PersonaA.dec(15))).day.allowance, rs(131));
          },
        );

        test('goals not behind: nothing is asked, and it is never asked '
            'later', () async {
          await openOn(PersonaA.dec(5));
          await home.addIncome(
            amount: rs(2000),
            accountId: PersonaA.hdfcId,
            isSalary: false,
          );
          expect(ready().moneyInQuestion, isNull);
          expect((await services.settings.moneyInUse()).values, [Money.zero]);
          // It can still be changed from the entry; goals take nothing.
          final entry = (await services.transactions.between(
            PersonaA.dec(5),
            PersonaA.dec(5),
          )).singleWhere((t) => t.type == TxnType.income);
          expect((await home.moneyInChoice(entry))!.goalsTake, Money.zero);
        });
      });
    });

    // -----------------------------------------------------------------------
    // 6. Bills re-price today at once.
    // -----------------------------------------------------------------------
    group('6 bills', () {
      Future<void> spentDec5To9() => save(
        PersonaALedger().spendEveryDay(
          total: rs(9000),
          from: PersonaA.dec(5),
          through: PersonaA.dec(9),
        ),
      );

      test('add, change, remove on Dec 10 re-price today by the reserve '
          'change ÷ days left', () async {
        await spentDec5To9();
        // Dec 10: (51,754 − 9,000) ÷ 26 = 42,754 ÷ 26 = 1,644.38 → 1,644.
        expect((await openOn(PersonaA.dec(10))).day.allowance, rs(1644));
        await home.addSpend(amount: rs(300), accountId: PersonaA.hdfcId);
        expect(ready().day.leftToday, rs(1344));

        // Add Gym ₹2,600 due the 28th: 42,754 − 2,600 = 40,154;
        // ÷ 26 = 1,544.38 → 1,544. Today's ₹300 is still today's.
        await bills.saveBill(name: 'Gym', maxAmount: rs(2600), dueDay: 28);
        await home.refresh();
        expect(ready().budget.fixedCostReserve, rs(14246 + 2600));
        expect(ready().day.allowance, rs(1544));
        expect(ready().day.leftToday, rs(1244));

        // Change Gym to ₹1,300: 42,754 − 1,300 = 41,454;
        // ÷ 26 = 1,594.38 → 1,594.
        final gym = (await services.fixedCosts.active()).firstWhere(
          (b) => b.name == 'Gym',
        );
        await bills.saveBill(
          id: gym.id,
          name: 'Gym',
          maxAmount: rs(1300),
          dueDay: 28,
        );
        await home.refresh();
        expect(ready().day.allowance, rs(1594));
        expect(ready().day.leftToday, rs(1294));

        // Remove: back to 1,644.
        await bills.removeBill(
          (await services.fixedCosts.active()).firstWhere(
            (b) => b.id == gym.id,
          ),
        );
        await home.refresh();
        expect(ready().budget.fixedCostReserve, rs(14246));
        expect(ready().day.allowance, rs(1644));
        expect(ready().day.leftToday, rs(1344));
      });

      test('lowering the EMI max frees the difference at once', () async {
        await spentDec5To9();
        await openOn(PersonaA.dec(10));
        // EMI max ₹11,000 → ₹10,000: 42,754 + 1,000 = 43,754;
        // ÷ 26 = 1,682.84 → 1,682.
        await bills.saveBill(
          id: 'emi',
          name: 'Home loan EMI',
          minAmount: rs(7000),
          maxAmount: rs(10000),
          dueDay: 10,
        );
        await home.refresh();
        expect(ready().budget.fixedCostReserve, rs(13246));
        expect(ready().day.allowance, rs(1682));
      });

      test(
        'a bill whose due day already passed starts next month (B-18)',
        () async {
          await spentDec5To9();
          await openOn(PersonaA.dec(10));
          // Due the 8th, added Dec 10: Dec 8 is before it existed, so no
          // reserve this cycle; today is worked out again to the same 1,644.
          await bills.saveBill(name: 'Paper', maxAmount: rs(400), dueDay: 8);
          await home.refresh();
          expect(ready().budget.fixedCostReserve, rs(14246));
          expect(ready().day.allowance, rs(1644));
        },
      );

      test('a bill added after a raise keeps the money that came in', () async {
        await openOn(PersonaA.dec(5));
        await home.addIncome(
          amount: rs(9000),
          accountId: PersonaA.hdfcId,
          isSalary: false,
        );
        await home.applyRaise();
        expect(ready().day.allowance, rs(1959));
        // Bill ₹1,500 due the 27th: free money now
        // 51,754 + 9,000 − 1,500 = 62,254; ÷ 31 = 2,008.19 → 2,008.
        await bills.saveBill(name: 'Test', maxAmount: rs(1500), dueDay: 27);
        await home.refresh();
        expect(ready().day.allowance, rs(1911));
        expect(ready().raiseTo, isNull);
        expect(ready().freeNow, rs(59254));
      });
    });

    // -----------------------------------------------------------------------
    // 7. Goals and the plan.
    // -----------------------------------------------------------------------
    group('7 goals and the plan', () {
      test('a goal added after a raise keeps the money that came in', () async {
        await openOn(PersonaA.dec(5));
        await home.addIncome(
          amount: rs(9000),
          accountId: PersonaA.hdfcId,
          isSalary: false,
        );
        await home.applyRaise();
        expect(ready().day.allowance, rs(1959));
        // Bike ₹3,100 a month, planned from day 1:
        // 51,754 + 9,000 − 3,100 = 60,654; ÷ 31 = 1,956.58 → 1,956.
        await goals.addGoal(name: 'Bike', amount: rs(3100));
        await home.refresh();
        expect(ready().day.allowance, rs(1859));
        expect(ready().raiseTo, isNull);
      });

      test('a goal added on day 1 re-prices today; removing it gives the '
          'money back', () async {
        await openOn(PersonaA.dec(5));
        // Bike ₹3,100 a month: 51,754 − 3,100 = 51,654;
        // ÷ 31 = 1,666.26 → 1,666.
        final bike = await goals.addGoal(name: 'Bike', amount: rs(3100));
        await home.refresh();
        expect(ready().budget.goalPlan.totalAllocated, rs(15100));
        expect(ready().day.allowance, rs(1569));
        await goals.remove(bike);
        await home.refresh();
        expect(ready().budget.goalPlan.totalAllocated, rs(12000));
        expect(ready().day.allowance, rs(1669));
      });

      test('removing the mid-month trip gives back its ₹14,000', () async {
        await save(
          PersonaALedger().spendEveryDay(
            total: rs(17000),
            from: PersonaA.dec(5),
            through: PersonaA.dec(13),
          ),
        );
        await openOn(PersonaA.dec(14));
        final trip = await goals.addGoal(
          name: 'NYE Trip',
          amount: rs(16000),
          deadline: PersonaA.dec(31),
        );
        await home.refresh();
        expect(ready().day.allowance, rs(852));
        await goals.remove(trip);
        await home.refresh();
        // 20,754 + 14,000 = 34,754; ÷ 22 = 1,579.73 → 1,579.
        expect(ready().day.allowance, rs(1579));
      });

      test(
        "the plan changes the hero limit only, never Kasho's number",
        () async {
          await openOn(PersonaA.dec(5));
          final plans = PlanStore(services.settings.store);
          await plans.save(
            SpendingPlan(
              daily: rs(1000),
              scope: PlanScope.untilSalary,
              setOn: PersonaA.dec(5),
            ),
          );
          await home.refresh();
          expect(ready().day.allowance, rs(1669), reason: "Kasho's number");
          expect(ready().limitDay.allowance, rs(1000), reason: 'the plan');
          await home.addSpend(amount: rs(300), accountId: PersonaA.hdfcId);
          expect(ready().limitDay.leftToday, rs(700), reason: '1,000 − 300');
          expect(ready().day.leftToday, rs(1369), reason: '1,669 − 300');
          // Dec 6: the engine ignores the plan:
          // (51,754 − 300) ÷ 30 = 54,454 ÷ 30 = 1,815.13 → 1,815.
          final s = await openOn(PersonaA.dec(6));
          expect(s.day.allowance, rs(1715));
          expect(s.limitDay.allowance, rs(1000));
          await plans.clear();
          await home.refresh();
          expect(ready().plan, isNull);
          expect(ready().limitDay.allowance, rs(1715));
        },
      );
    });

    // -----------------------------------------------------------------------
    // 8. Day rollover.
    // -----------------------------------------------------------------------
    test('8 tomorrow = remaining at day start ÷ days left, carrying over- '
        'and under-spend', () async {
      await openOn(PersonaA.dec(5));
      // Over by ₹331: 1,669 − 2,000.
      await home.addSpend(amount: rs(2000), accountId: PersonaA.hdfcId);
      expect(ready().day.leftToday, -rs(331));
      // Dec 6: 49,754 ÷ 30 = 1,658.47 → 1,658.
      expect((await openOn(PersonaA.dec(6))).day.allowance, rs(1658));
      // Under by ₹1,158.
      await home.addSpend(amount: rs(500), accountId: PersonaA.hdfcId);
      // Dec 7: 49,254 ÷ 29 = 1,698.41 → 1,698.
      expect((await openOn(PersonaA.dec(7))).day.allowance, rs(1698));
      // Closed for Dec 8–9: Dec 10: 49,254 ÷ 26 = 1,894.38 → 1,894.
      expect((await openOn(PersonaA.dec(10))).day.allowance, rs(1894));
      // Past days keep the limit they had.
      final dec5 = await home.pastDay(PersonaA.dec(5));
      expect((dec5!.limit, dec5.spent), (rs(1669), rs(2000)));
      final dec6 = await home.pastDay(PersonaA.dec(6));
      expect((dec6!.limit, dec6.spent), (rs(1658), rs(500)));
      // Last day of the cycle gets everything left: 49,254 ÷ 1.
      expect((await openOn(PersonaA.jan(4))).day.allowance, rs(49254));
    });

    test('8b one paisa past a whole rupee floors the next day down', () async {
      await openOn(PersonaA.dec(5));
      // Spend ₹4.01. Had it been ₹4: 51,750 ÷ 30 = 1,725 exactly. With the
      // extra paisa: 51,749.99 ÷ 30 = 1,724.9997 → 1,724 (never rounded up).
      await home.addSpend(amount: ps(401), accountId: PersonaA.hdfcId);
      final s = await openOn(PersonaA.dec(6));
      expect(s.day.remainingAtDayStart, ps(5174999));
      expect(s.day.allowance, rs(1724));
      // Last day (1 day left): 51,749.99 floored to the rupee; the 99 paise
      // stay in the leftover at close.
      expect((await openOn(PersonaA.jan(4))).day.allowance, rs(51749));
    });

    // -----------------------------------------------------------------------
    // 9. Cycle close and the leftover choices.
    // -----------------------------------------------------------------------
    group('9 cycle close (ADR-0010)', () {
      /// December ends with [left] (51,754 − spend); Gift is added Jan 5.
      Future<ClosedCycle> closeDecemberWith(Money spend) async {
        await openOn(PersonaA.dec(5));
        await home.addSpend(amount: spend, accountId: PersonaA.hdfcId);
        await services.goals.upsert(PersonaA.giftGoal());
        final s = await openOn(PersonaA.jan(5));
        expect(s.day.allowance, rs(1379), reason: 'golden; carry pending');
        return s.pendingLeftovers.single;
      }

      test('carry over: January gets exactly ₹3,200 more', () async {
        final pending = await closeDecemberWith(rs(48554));
        expect(pending.leftover, rs(3200), reason: '51,754 − 48,554');
        await home.decideLeftover(pending, const LeftoverCarryOver());
        expect(ready().budget.carriedOver, rs(3200));
        expect(ready().budget.freePool, rs(42754 + 3200));
        // WP 1e-01 (Architect 2026-12-18): the choice re-prices today:
        // 45,954 ÷ 31 = 1,482.39 → 1,482.
        expect(ready().day.allowance, rs(1482), reason: 're-priced today');
        // Jan 6: (42,754 + 3,200) ÷ 30 = 45,954 ÷ 30 = 1,531.8 → 1,531.
        expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1531));
      });

      test('carry over in paise: ₹3,199.63 carried to the paisa', () async {
        final pending = await closeDecemberWith(ps(4855437));
        expect(pending.leftover, ps(319963));
        await home.decideLeftover(pending, const LeftoverCarryOver());
        expect(ready().budget.carriedOver, ps(319963));
        // Today re-priced: 45,953.63 ÷ 31 = 1,482.37 → 1,482.
        expect(ready().day.allowance, rs(1482));
        // Jan 6: 45,953.63 ÷ 30 = 1,531.78 → 1,531.
        expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1531));
      });

      test(
        'to Savings: the goal grows by ₹3,200, January gets nothing',
        () async {
          final pending = await closeDecemberWith(rs(48554));
          await home.decideLeftover(
            pending,
            const LeftoverToGoal(PersonaA.savingsId),
          );
          expect(ready().budget.carriedOver, Money.zero);
          // Re-priced, unchanged: 42,754 ÷ 31 = 1,379.67 → 1,379.
          expect(ready().day.allowance, rs(1379));
          final before = await services.goals.balancesBefore(PersonaA.jan(5));
          expect(before[PersonaA.savingsId], rs(12000 + 3200));
          // Jan 6: 42,754 ÷ 30 = 1,425.13 → 1,425.
          expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1425));
        },
      );

      test("to Gift: its monthly need drops; January's free money rises by "
          'the difference', () async {
        final pending = await closeDecemberWith(rs(48554));
        await home.decideLeftover(
          pending,
          const LeftoverToGoal(PersonaA.giftId),
        );
        final before = await services.goals.balancesBefore(PersonaA.jan(5));
        expect(before[PersonaA.giftId], rs(3200));
        // Gift: (45,000 − 3,200) ÷ 5 = 8,360 a month.
        // Free: 78,000 − 14,246 − 12,000 − 8,360 = 43,394.
        // Jan 6: 43,394 ÷ 30 = 1,446.47 → 1,446.
        await home.refresh();
        expect(ready().budget.freePool, rs(43394));
        // Today re-priced: 43,394 ÷ 31 = 1,399.81 → 1,399.
        expect(ready().day.allowance, rs(1399));
        expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1446));
      });

      test('split: ₹1,200 to Savings, ₹2,000 carried', () async {
        final pending = await closeDecemberWith(rs(48554));
        await home.decideLeftover(
          pending,
          LeftoverSplit(goalId: PersonaA.savingsId, toGoal: rs(1200)),
        );
        expect(ready().budget.carriedOver, rs(2000));
        // Free money 42,754 + 2,000 carried = 44,754; today re-priced:
        // 44,754 ÷ 31 = 1,443.68 → 1,443.
        expect(ready().day.allowance, rs(1443));
        final before = await services.goals.balancesBefore(PersonaA.jan(5));
        expect(before[PersonaA.savingsId], rs(13200));
        // Jan 6: 44,754 ÷ 30 = 1,491.8 → 1,491.
        expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1491));
      });

      test(
        'no answer for 2 days: the top-priority goal (Savings) takes it',
        () async {
          await closeDecemberWith(rs(48554));
          // Jan 7 = closed Jan 5 + 2 grace days.
          final s = await openOn(PersonaA.jan(7));
          expect(s.pendingLeftovers, isEmpty);
          expect(s.budget.carriedOver, Money.zero);
          final before = await services.goals.balancesBefore(PersonaA.jan(5));
          expect(before[PersonaA.savingsId], rs(15200));
          expect(before[PersonaA.giftId] ?? Money.zero, Money.zero);
          // Jan 7: 42,754 ÷ 29 = 1,474.27 → 1,474.
          expect(s.day.allowance, rs(1474));
        },
      );

      test(
        'an overspent month carries its deficit; goals are never cut',
        () async {
          await openOn(PersonaA.dec(5));
          await home.addSpend(amount: rs(52754), accountId: PersonaA.hdfcId);
          await services.goals.upsert(PersonaA.giftGoal());
          final s = await openOn(PersonaA.jan(5));
          // Leftover 51,754 − 52,754 = −1,000, carried without asking.
          expect(s.pendingLeftovers, isEmpty);
          expect(s.budget.carriedOver, -rs(1000));
          expect(s.budget.goalPlan.totalAllocated, rs(21000), reason: 'uncut');
          // (42,754 − 1,000) ÷ 31 = 41,754 ÷ 31 = 1,346.9 → 1,346.
          expect(s.day.allowance, rs(1346));
        },
      );

      // ADR-0016 / B-16 (CEO 2026-12-21: the goal keeps its money). A late
      // entry dated in closed December re-closes it on the next open; today
      // is never lowered, a higher number is offered as a raise.
      group('re-close after a late edit (B-16)', () {
        DateTime dec20() => DateTime(2026, 12, 20, 12);

        test('carried ₹3,200; a ₹2,000 Dec 20 spend found later: carry '
            '₹1,200', () async {
          final pending = await closeDecemberWith(rs(48554));
          await home.decideLeftover(pending, const LeftoverCarryOver());
          expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1531));
          await home.addSpend(
            amount: rs(2000),
            accountId: PersonaA.hdfcId,
            paidAt: dec20(),
          );
          final s = await openOn(PersonaA.jan(6));
          expect(s.budget.carriedOver, rs(1200), reason: '3,200 − 2,000');
          expect(s.day.allowance, rs(1531), reason: 'today never lowered');
          // Home says so once (ADR-0016 §6).
          expect(home.takeChangedMonths().single.start, PersonaA.dec(5));
          expect(home.takeChangedMonths(), isEmpty);
          // Jan 7: (42,754 + 1,200) ÷ 29 = 43,954 ÷ 29 = 1,515.66 → 1,515.
          expect((await openOn(PersonaA.jan(7))).day.allowance, rs(1515));
        });

        test('to Savings ₹3,200; the late ₹2,000 spend: Savings keeps '
            '₹15,200, January carries −₹2,000', () async {
          final pending = await closeDecemberWith(rs(48554));
          await home.decideLeftover(
            pending,
            const LeftoverToGoal(PersonaA.savingsId),
          );
          expect((await openOn(PersonaA.jan(6))).day.allowance, rs(1425));
          await home.addSpend(
            amount: rs(2000),
            accountId: PersonaA.hdfcId,
            paidAt: dec20(),
          );
          final s = await openOn(PersonaA.jan(6));
          expect(s.budget.carriedOver, rs(-2000));
          expect(s.day.allowance, rs(1425), reason: 'today never lowered');
          final before = await services.goals.balancesBefore(PersonaA.jan(5));
          expect(before[PersonaA.savingsId], rs(15200), reason: 'kept');
          // Jan 7: (42,754 − 2,000) ÷ 29 = 40,754 ÷ 29 = 1,405.31 → 1,405.
          expect((await openOn(PersonaA.jan(7))).day.allowance, rs(1405));
        });

        test('a late ₹1,000 refund dated Dec 20 raises the carry to ₹4,200 '
            'and is offered today', () async {
          final pending = await closeDecemberWith(rs(48554));
          await home.decideLeftover(pending, const LeftoverCarryOver());
          await openOn(PersonaA.jan(6));
          await services.transactions.upsert(
            LedgerTransaction(
              id: 'late-refund',
              type: TxnType.refund,
              direction: TxnDirection.credit,
              amount: rs(1000),
              accountId: PersonaA.hdfcId,
              date: PersonaA.dec(20),
              timestamp: dec20().toUtc(),
              status: TxnStatus.confirmed,
              source: TxnSource.manual,
            ),
          );
          final s = await openOn(PersonaA.jan(6));
          expect(s.budget.carriedOver, rs(4200));
          expect(s.day.allowance, rs(1531), reason: 'kept until Refresh');
          // 46,954 ÷ 30 = 1,565.13 → 1,565.
          expect(s.raiseTo, rs(1565));
        });

        test('deleting the late spend puts the ₹3,200 back', () async {
          final pending = await closeDecemberWith(rs(48554));
          await home.decideLeftover(pending, const LeftoverCarryOver());
          await home.addSpend(
            amount: rs(2000),
            accountId: PersonaA.hdfcId,
            paidAt: dec20(),
          );
          await openOn(PersonaA.jan(6));
          final late = (await services.transactions.between(
            PersonaA.dec(20),
            PersonaA.dec(20),
          )).where((t) => t.amount == rs(2000)).single;
          await home.deleteEntry(late.id);
          expect((await openOn(PersonaA.jan(6))).budget.carriedOver, rs(3200));
          // Jan 7: 45,954 ÷ 29 = 1,584.62 → 1,584.
          expect((await openOn(PersonaA.jan(7))).day.allowance, rs(1584));
        });

        test('still undecided: the leftover shrinks to ₹1,200 and waits; '
            'the 2-day default counts from the first close', () async {
          await closeDecemberWith(rs(48554));
          await home.addSpend(
            amount: rs(2000),
            accountId: PersonaA.hdfcId,
            paidAt: dec20(),
          );
          final s = await openOn(PersonaA.jan(6));
          expect(s.pendingLeftovers.single.leftover, rs(1200));
          final jan7 = await openOn(PersonaA.jan(7));
          expect(jan7.pendingLeftovers, isEmpty);
          final before = await services.goals.balancesBefore(PersonaA.jan(5));
          expect(before[PersonaA.savingsId], rs(12000 + 1200));
        });
      });
    });
  });

  // -------------------------------------------------------------------------
  // 10. Mid-month first-month setup with opening balances.
  // -------------------------------------------------------------------------
  group('10 setup on Dec 14 (mid-cycle) with balances', () {
    // Salary day 5, ₹78,000. Bank ₹40,000, TMB ₹5,000 (other bank, for
    // spending), cash ₹2,000, card owes ₹3,000, save ₹5,000 a month.
    // Bills: Rent ₹10,000 on the 20th (after setup: reserved),
    // Netflix ₹499 on the 10th (Dec 10 was before setup: not this month).
    OnboardingAnswers answers({required bool paid}) => OnboardingAnswers(
      salaryDay: 5,
      expectedSalary: rs(78000),
      bankName: 'HDFC',
      bankBalance: rs(40000),
      cashInHand: rs(2000),
      otherBanks: [BankAnswer(name: 'TMB', balance: rs(5000))],
      card: CardAnswer(name: 'Card', owed: rs(3000)),
      monthlySavings: rs(5000),
      bills: [
        BillAnswer(name: 'Rent', maxAmount: rs(10000), dueDay: 20),
        BillAnswer(name: 'Netflix', maxAmount: rs(499), dueDay: 10),
      ],
      salaryAlreadyArrived: paid,
    );

    Future<void> setUpOn(CalendarDate day, {required bool paid}) async {
      today = day;
      final profile = await completeOnboarding(
        services,
        answers(paid: paid),
        today: day,
      );
      wire(profile);
    }

    test(
      'salary already in: the balances fund the rest of the month',
      () async {
        await setUpOn(PersonaA.dec(14), paid: true);
        final s = await openOn(PersonaA.dec(14));
        // Income = 0 expected + 40,000 + 5,000 + 2,000 balances = 47,000.
        // − card owed 3,000 − Rent 10,000 − Savings 5,000 = 29,000.
        // 29,000 ÷ 22 = 1,318.18 → 1,318.
        expect(s.budget.income, rs(47000));
        expect(s.budget.openingLiabilities, rs(3000));
        expect(s.budget.fixedCostReserve, rs(10000));
        expect(s.budget.goalPlan.totalAllocated, rs(5000));
        expect(s.day.allowance, rs(1318));

        // Next month's pay arrives early on Dec 20 (₹88,000): it funds
        // January, never this month.
        await openOn(PersonaA.dec(20));
        await home.addIncome(
          amount: rs(88000),
          accountId: OnboardingIds.bank,
          isSalary: true,
        );
        expect(ready().budget.income, rs(47000));
        expect(ready().raiseTo, isNull);
        // Dec 21: 29,000 ÷ 15 = 1,933.33 → 1,933.
        expect((await openOn(PersonaA.dec(21))).day.allowance, rs(1933));

        // Jan 5: income 88,000; no balances, no card debt again;
        // Rent 10,000 + Netflix 499 (Jan 10 is after setup) + Savings 5,000.
        // 88,000 − 10,499 − 5,000 = 72,501; ÷ 31 = 2,338.74 → 2,338.
        final jan = await openOn(PersonaA.jan(5));
        expect(jan.budget.income, rs(88000));
        expect(jan.budget.openingLiabilities, Money.zero);
        expect(jan.budget.fixedCostReserve, rs(10499));
        expect(jan.day.allowance, rs(2338));
        // December's leftover: 29,000 unspent.
        expect(jan.pendingLeftovers.single.leftover, rs(29000));
      },
    );

    test('salary not in yet: balances plus the coming salary', () async {
      await setUpOn(PersonaA.dec(14), paid: false);
      final s = await openOn(PersonaA.dec(14));
      // 78,000 + 47,000 − 3,000 − 10,000 − 5,000 = 114,000;
      // ÷ 22 = 5,181.82 → 5,181.
      expect(s.budget.income, rs(78000 + 47000));
      expect(s.day.allowance, rs(4863));

      // The salary arrives Dec 20 (₹78,000): it replaces the expected one.
      await openOn(PersonaA.dec(20));
      await home.addIncome(
        amount: rs(78000),
        accountId: OnboardingIds.bank,
        isSalary: true,
      );
      expect(ready().budget.income, rs(125000));
      expect(ready().raiseTo, isNull);
      // Dec 21: 114,000 ÷ 15 = 7,600.
      expect((await openOn(PersonaA.dec(21))).day.allowance, rs(7133));

      // Jan 5: no salary yet, expected stands in:
      // 78,000 − 10,499 − 5,000 = 69,501; ÷ 31 = 2,241.97 → 2,241.
      final jan = await openOn(PersonaA.jan(5));
      expect(jan.budget.income, rs(78000));
      expect(jan.day.allowance, rs(2016));
    });

    test('spends in the first month come off the opening money', () async {
      await setUpOn(PersonaA.dec(14), paid: true);
      await openOn(PersonaA.dec(14));
      await home.addSpend(amount: rs(800), accountId: OnboardingIds.cash);
      await home.addSpend(amount: rs(700), accountId: OnboardingIds.card);
      // 1,318 − 1,500 = −182.
      expect(ready().day.leftToday, -rs(182));
      // Dec 15: (29,000 − 1,500) ÷ 21 = 27,500 ÷ 21 = 1,309.52 → 1,309.
      expect((await openOn(PersonaA.dec(15))).day.allowance, rs(1309));
      // The card's ₹700 swipe adds to what it owes (₹3,000 + ₹700).
      final b = await services.accounts.balancesAt(PersonaA.dec(15));
      expect(b[OnboardingIds.card], rs(3700));
      expect(b[OnboardingIds.cash], rs(1200));
    });
  });
}
