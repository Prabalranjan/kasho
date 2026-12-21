// WP 1b-01 app core: the home controller over the real database, checked
// against Persona A golden numbers (docs/test-data/persona-A).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/bills_editor.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/persona/persona.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late CalendarDate today;
  late HomeController home;

  Money rs(int r) => Money.rupees(r);

  final profile = KashoProfile(
    salaryDay: 5,
    expectedSalary: rs(78000),
    trackingStart: PersonaA.dec(5),
    firstCycleAlreadyPaid: false,
  );

  HomeSnapshot ready() => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => fail('expected ready, got $other'),
  };

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    for (final a in PersonaA.accounts()) {
      await services.accounts.upsert(a);
    }
    for (final c in PersonaA.fixedCosts()) {
      await services.fixedCosts.upsert(c);
    }
    await services.goals.upsert(PersonaA.savingsGoal());
    await services.settings.save(profile);
    today = PersonaA.dec(5);
    home = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
    );
  });
  tearDown(() => db.close());

  test('v4 §5: yearly-bill pots are kept apart from savings goals', () async {
    await services.goals.upsert(
      Goal(
        id: '${OnboardingIds.billFundPrefix}prime',
        name: 'Prime',
        kind: GoalKind.recurring,
        priority: 2,
        createdOn: PersonaA.dec(5),
        recurringAmount: rs(125),
      ),
    );
    await home.refresh();
    final s = ready();
    expect([for (final g in s.savingsGoals) g.goal.name], ['Savings']);
    expect([for (final g in s.billPots) g.goal.name], ['Prime']);
    expect(
      s.savingsGoals.single.plannedThisMonth,
      rs(12000),
      reason: "this month's reserve from the goal plan",
    );
  });

  test('B-07: when the spending floor cuts a goal, home is told once a '
      'cycle', () async {
    await home.refresh();
    expect(home.takeGoalCapCut(), isNull, reason: 'Savings fits the cap');

    // ₹63,754 left after bills: goals may take ₹31,877; they ask ₹42,000.
    await services.goals.upsert(
      Goal(
        id: 'car',
        name: 'Secret car',
        kind: GoalKind.recurring,
        priority: 2,
        createdOn: PersonaA.dec(5),
        recurringAmount: rs(30000),
        isSurprise: true,
      ),
    );
    await services.snapshots.forget(today);
    await home.refresh();
    expect(ready().day.allowance, rs(1028), reason: 'floor(31,877 ÷ 31)');
    final cut = home.takeGoalCapCut();
    expect(cut?.goal.id, 'car');
    expect(cut?.less, rs(10123), reason: '30,000 − (31,877 − 12,000)');
    expect(cut?.label, 'Surprise', reason: 'D13');
    expect(home.takeGoalCapCut(), isNull, reason: 'taken once');

    await home.refresh();
    expect(home.takeGoalCapCut(), isNull, reason: 'once a cycle');
    final again = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
    );
    await again.refresh();
    expect(again.takeGoalCapCut(), isNull, reason: 'remembered in settings');
  });

  test('day 1 shows the golden ₹1,669 and saves it for the day', () async {
    await home.refresh();
    final s = ready();
    expect(s.day.allowance, rs(1669));
    expect(s.cycle, PersonaA.decCycle);
    expect(s.greeting.text, contains('₹1,669'));
    expect(await services.snapshots.allowanceFor(PersonaA.dec(5)), rs(1669));
  });

  test("a spend moves left-today but never today's allowance", () async {
    await home.refresh();
    final reaction = await home.addSpend(
      amount: rs(500),
      accountId: PersonaA.hdfcId,
      merchant: 'Swiggy',
    );
    final s = ready();
    expect(s.day.allowance, rs(1669), reason: 'ADR-0005: fixed for the day');
    expect(s.day.spentToday, rs(500));
    expect(s.day.leftToday, rs(1169));
    expect(reaction.text, anyOf(contains('₹500'), contains('₹1,169')));
    expect(reaction.mood, Mood.happy);

    today = PersonaA.dec(6);
    await home.refresh();
    expect(
      ready().day.allowance,
      rs(1708),
      reason: 'floor((51,754 − 500) ÷ 30)',
    );
  });

  test('overspending makes the purse dizzy, never shaming', () async {
    await home.refresh();
    final reaction = await home.addSpend(
      amount: rs(3000),
      accountId: PersonaA.hdfcId,
    );
    expect(ready().day.isOverspent, isTrue);
    expect(reaction.mood, Mood.dizzy);
    expect(ready().mood, Mood.dizzy);
  });

  test('today lists entries newest first; delete undoes a typo', () async {
    await home.refresh();
    await home.addSpend(
      amount: rs(5000),
      accountId: PersonaA.hdfcId,
      merchant: 'typo',
    );
    await home.addSpend(
      amount: rs(50),
      accountId: PersonaA.hdfcId,
      merchant: 'chai',
    );
    expect(ready().todayEntries.map((t) => t.merchant), ['chai', 'typo']);
    expect(ready().day.leftToday, rs(1669 - 5050));
    await home.deleteEntry(ready().todayEntries.last.id);
    expect(ready().todayEntries.map((t) => t.merchant), ['chai']);
    expect(ready().day.leftToday, rs(1619));
    expect(ready().day.allowance, rs(1669));
  });

  test('delete leaves the list at once and reports success', () async {
    await home.refresh();
    await home.addSpend(amount: rs(50), accountId: PersonaA.hdfcId);
    final id = ready().todayEntries.single.id;
    final pending = home.deleteEntry(id);
    expect(ready().todayEntries, isEmpty, reason: 'optimistic');
    expect(await pending, isTrue);
    expect(ready().todayEntries, isEmpty);
  });

  test('today lists every counted entry; a transfer pair shows once', () async {
    // CEO, 2026-12-15 (UI-07): captured spends, transfers and bills are
    // listed too, not only what was typed.
    final ledger = PersonaALedger();
    for (final t in ledger.atmWithdrawal(rs(2000), on: PersonaA.dec(5))) {
      await services.transactions.upsert(t);
    }
    await home.refresh();
    await home.addSpend(amount: rs(50), accountId: PersonaA.hdfcId);
    final entries = ready().entries;
    expect(entries, hasLength(2));
    final atm = entries.firstWhere((e) => e.partner != null);
    expect(atm.transaction.direction, TxnDirection.debit);
    expect(atm.partnerAccountName, isNotNull);
  });

  test('an older refresh never overwrites a newer one', () async {
    await home.refresh();
    final older = home.refresh();
    await home.addSpend(amount: rs(50), accountId: PersonaA.hdfcId);
    await older;
    expect(ready().todayEntries, hasLength(1));
  });

  test('rejects a zero spend', () async {
    await home.refresh();
    expect(
      () => home.addSpend(amount: Money.zero, accountId: PersonaA.hdfcId),
      throwsArgumentError,
    );
  });

  test('a new month closes the old one and asks about the leftover', () async {
    await home.refresh();
    await home.addSpend(amount: rs(48554), accountId: PersonaA.hdfcId);
    today = PersonaA.jan(5);
    await home.refresh();
    final s = ready();
    expect(s.cycle, PersonaA.janCycle);
    expect(s.pendingLeftovers.single.leftover, rs(3200));
    expect(
      s.day.allowance,
      rs(1669),
      reason: 'January: leftover pending, counts for neither side',
    );
  });

  group('leftover choice (D4)', () {
    Future<void> endDecemberWith3200Left() async {
      await home.refresh();
      await home.addSpend(amount: rs(48554), accountId: PersonaA.hdfcId);
      today = PersonaA.jan(5);
      await home.refresh();
    }

    test('carry over adds it to this month at once', () async {
      await endDecemberWith3200Left();
      final pending = ready().pendingLeftovers.single;
      await home.decideLeftover(pending, const LeftoverCarryOver());
      final s = ready();
      expect(s.pendingLeftovers, isEmpty);
      expect(s.budget.carriedOver, rs(3200));
      // The choice re-prices today (ADR-0005 amendment, WP 1e-01):
      // floor(54,954 ÷ 31) = floor(1,772.71) = 1,772.
      expect(s.day.allowance, rs(1772));
      today = PersonaA.jan(6);
      await home.refresh();
      expect(ready().day.allowance, rs(1831), reason: 'floor(54,954 ÷ 30)');
    });

    test('into a goal: the goal balance grows', () async {
      await endDecemberWith3200Left();
      final goals = await home.leftoverGoals();
      expect(goals.map((g) => g.id), [PersonaA.savingsId]);
      await home.decideLeftover(
        ready().pendingLeftovers.single,
        LeftoverToGoal(goals.single.id),
      );
      expect(ready().pendingLeftovers, isEmpty);
      final balances = await services.goals.balancesBefore(PersonaA.jan(5));
      expect(balances[PersonaA.savingsId], rs(15200));
    });

    test('only goals that can still take money are offered', () async {
      await services.goals.upsert(PersonaA.nyeTripGoal());
      await services.goals.upsert(PersonaA.giftGoal());
      await endDecemberWith3200Left();
      expect((await home.leftoverGoals()).map((g) => g.id), [
        PersonaA.savingsId,
        PersonaA.giftId,
      ], reason: 'the trip ended Dec 31');
    });
  });

  group('money in raises today on Refresh (CEO 2026-12-18)', () {
    test('golden Dec 5 stays ₹1,669 until money comes in', () async {
      await home.refresh();
      expect(ready().day.allowance, rs(1669));
      expect(ready().raiseTo, isNull);
    });

    test('extra money offers a higher limit; Refresh takes it', () async {
      await home.refresh();
      await home.addIncome(
        amount: rs(9000),
        accountId: PersonaA.hdfcId,
        isSalary: false,
      );
      final offer = ready().raiseTo;
      expect(ready().day.allowance, rs(1669), reason: 'not until Refresh');
      expect(offer, isNotNull);
      expect(offer! > rs(1669), isTrue);
      final raised = await home.applyRaise();
      expect(raised, (rs(1669), offer));
      expect(ready().day.allowance, offer);
      expect(ready().raiseTo, isNull);
    });

    test('spending never offers a rise, and Refresh changes nothing', () async {
      await home.refresh();
      await home.addSpend(amount: rs(500), accountId: PersonaA.hdfcId);
      expect(ready().raiseTo, isNull);
      expect(await home.applyRaise(), isNull);
      expect(ready().day.allowance, rs(1669));
    });

    test('pay above the expected salary raises today too', () async {
      await home.refresh();
      // Expected ₹78,000; ₹95,000 lands today: ₹10,000 more.
      await home.addIncome(
        amount: rs(95000),
        accountId: PersonaA.hdfcId,
        isSalary: true,
      );
      final offer = ready().raiseTo;
      expect(offer, isNotNull);
      expect(offer! > rs(1669), isTrue);
    });

    test('a bill after a taken rise keeps the money that came in', () async {
      await home.refresh();
      await home.addIncome(
        amount: rs(9000),
        accountId: PersonaA.hdfcId,
        isSalary: false,
      );
      final (_, raised) = (await home.applyRaise())!;
      final bills = BillsEditor(
        fixedCosts: services.fixedCosts,
        today: () => today,
        now: DateTime.now,
        snapshots: services.snapshots,
      );
      await bills.saveBill(name: 'Test bill', maxAmount: rs(310), dueDay: 27);
      await home.refresh();
      // ₹310 over 31 days is ₹10 a day: the ₹9,000 stays in.
      expect(raised - ready().day.allowance, rs(10));
      expect(ready().raiseTo, isNull);
      expect(
        ready().freeNow!.floorDiv(ready().day.daysLeft).floorToRupee(),
        ready().day.allowance,
        reason: 'the breakdown adds up',
      );
    });

    test('a ₹0 morning is corrected once money is there', () async {
      await services.snapshots.saveIfAbsent(today, Money.zero);
      await home.refresh();
      expect(ready().day.allowance, Money.zero);
      expect(ready().raiseTo, rs(1669));
      await home.applyRaise();
      expect(ready().day.allowance, rs(1669));
    });
  });

  test('a new bill lowers today at once (CEO 2026-12-18)', () async {
    await home.refresh();
    expect(ready().day.allowance, rs(1669));
    final bills = BillsEditor(
      fixedCosts: services.fixedCosts,
      today: () => today,
      now: DateTime.now,
      snapshots: services.snapshots,
    );
    await bills.saveBill(name: 'Test bill', maxAmount: rs(1500), dueDay: 27);
    await home.refresh();
    final lower = ready().day.allowance;
    expect(lower < rs(1669), isTrue);
    expect(
      rs(1669) - lower,
      rs(1500).floorDiv(31).floorToRupee(),
      reason:
          '₹1,500 over the 31 days left: 51,754 ÷ 31 = 1,669.48 and '
          '50,254 ÷ 31 = 1,621.10, so today drops by ₹48',
    );
    final bill = (await services.fixedCosts.active()).firstWhere(
      (b) => b.name == 'Test bill',
    );
    await bills.removeBill(bill);
    await home.refresh();
    expect(ready().day.allowance, rs(1669), reason: 'removed: back again');
  });

  group('income entry (B-19)', () {
    test('salary replaces the expected salary, never adds to it', () async {
      await home.refresh();
      final reaction = await home.addIncome(
        amount: rs(86000),
        accountId: PersonaA.hdfcId,
        isSalary: true,
      );
      expect(ready().budget.income, rs(86000));
      expect(reaction.mood, Mood.excited);
      final saved = await services.transactions.salaries();
      expect(saved.single.merchant, 'Salary');
    });

    test('other money in adds on top', () async {
      await home.refresh();
      final reaction = await home.addIncome(
        amount: rs(500),
        accountId: PersonaA.hdfcId,
        isSalary: false,
        note: 'Cashback',
      );
      expect(ready().budget.income, rs(78500));
      expect(reaction.text, contains('₹500'));
    });

    test('rejects a zero amount', () async {
      await home.refresh();
      expect(
        () => home.addIncome(
          amount: Money.zero,
          accountId: PersonaA.hdfcId,
          isSalary: true,
        ),
        throwsArgumentError,
      );
    });
  });

  test('loads an early salary for the month it pays', () async {
    final ledger = PersonaALedger();
    await services.transactions.upsert(ledger.salary(PersonaA.dec(5)));
    await services.transactions.upsert(
      ledger.salary(PersonaA.jan(2), amount: rs(90000)),
    );
    today = PersonaA.jan(5);
    await home.refresh();
    expect(ready().budget.income, rs(90000));
  });

  test('a storage failure shows a safe message', () async {
    await db.close();
    await home.refresh();
    expect(home.state, isA<HomeFailed>());
    expect((home.state as HomeFailed).message, isNot(contains('₹')));
  });

  group('KashoSettings', () {
    test('round-trips the profile', () async {
      final loaded = await services.settings.load();
      expect(loaded!.salaryDay, 5);
      expect(loaded.expectedSalary, rs(78000));
      expect(loaded.trackingStart, PersonaA.dec(5));
      expect(loaded.firstCycleAlreadyPaid, isFalse);
      expect(loaded.persona.personality, Personality.sassy);
    });

    test('missing or broken values mean onboarding runs again', () async {
      final fresh = KashoServices(openTestDatabase());
      expect(await fresh.settings.load(), isNull);
      await fresh.settings.store.write('salary_day', '5');
      await fresh.settings.store.write('expected_salary_paise', '7800000');
      await fresh.settings.store.write('tracking_start', 'not-a-date');
      await fresh.settings.store.write('first_cycle_already_paid', 'false');
      expect(await fresh.settings.load(), isNull);
      await fresh.settings.store.write('tracking_start', '2026-12-05');
      await fresh.settings.store.write('persona_language', 'klingon');
      expect(
        (await fresh.settings.load())!.persona.language,
        PurseLanguage.english,
      );
      await fresh.settings.store.write('salary_day', '40');
      expect(await fresh.settings.load(), isNull);
      await fresh.db.close();
    });

    test('rejects an invalid profile', () async {
      expect(
        () => services.settings.save(
          KashoProfile(
            salaryDay: 0,
            expectedSalary: rs(1),
            trackingStart: PersonaA.dec(5),
            firstCycleAlreadyPaid: false,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => services.settings.save(
          KashoProfile(
            salaryDay: 5,
            expectedSalary: Money.zero,
            trackingStart: PersonaA.dec(5),
            firstCycleAlreadyPaid: false,
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  test('review finding 5: a failing card never hides the allowance', () async {
    // A captured item waiting for review, then the capture table breaks:
    // the review list can't load, the rest of home still does.
    await services.transactions.upsert(
      LedgerTransaction(
        id: 'cap-1',
        accountId: PersonaA.hdfcId,
        amount: rs(90),
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: PersonaA.dec(4),
        timestamp: DateTime(2026, 12, 4, 9),
        source: TxnSource.notification,
        status: TxnStatus.needsReview,
      ),
    );
    await db.customStatement('DROP TABLE capture_fingerprints');
    await home.refresh();
    final s = ready();
    expect(s.day.allowance, rs(1669));
    expect(s.review, isEmpty);
    expect(s.accounts, isNotEmpty, reason: 'other cards still load');
  });
}
