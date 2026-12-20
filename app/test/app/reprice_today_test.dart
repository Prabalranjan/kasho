// WP 1e-01: every deliberate setup change re-prices today at once, both
// ways (ADR-0005 amendment, B-64), and a re-price never drops money that
// came in today; first-month money moved between known accounts counts
// once (B-63).
//
// Every expected number is worked out by hand from BLUEPRINT §4.2:
// daily limit = floor_to_rupee(free money at day start ÷ days left incl.
// today).
//
// Setup on Dec 14 (mid-cycle, salary already in), as in
// money_flows_test group 10: HDFC ₹40,000, TMB ₹5,000, cash ₹2,000 for
// daily spending; card owes ₹3,000; Rent ₹10,000 (20th); Savings ₹5,000.
// Free = 47,000 − 3,000 − 10,000 − 5,000 = 29,000. Dec 14 → Jan 4 = 22
// days. 29,000 ÷ 22 = 1,318.18 → ₹1,318.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/plan/plan_controller.dart';
import 'package:kasho/app/settings_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late KashoProfile profile;
  late HomeController home;
  late SettingsController settings;
  var today = PersonaA.dec(14);

  DateTime noon() => DateTime(today.year, today.month, today.day, 12);

  HomeSnapshot ready() => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => fail('expected ready, got $other'),
  };

  Money limit() => ready().day.allowance;

  Future<HomeSnapshot> openOn(CalendarDate day) async {
    today = day;
    await home.refresh();
    return ready();
  }

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    today = PersonaA.dec(14);
    profile = await completeOnboarding(
      services,
      OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: rs(78000),
        bankName: 'HDFC',
        bankBalance: rs(40000),
        cashInHand: rs(2000),
        otherBanks: [BankAnswer(name: 'TMB', balance: rs(5000))],
        card: CardAnswer(name: 'Card', owed: rs(3000)),
        monthlySavings: rs(5000),
        bills: [BillAnswer(name: 'Rent', maxAmount: rs(10000), dueDay: 20)],
        salaryAlreadyArrived: true,
      ),
      today: today,
    );
    home = services.home(profile, today: () => today, now: noon);
    settings = SettingsController(
      services: services,
      today: () => today,
      now: noon,
      home: home,
    );
    expect((await openOn(PersonaA.dec(14))).day.allowance, rs(1318));
  });
  tearDown(() => db.close());

  Future<Account> addSavings({
    Money? balance,
    Money movedIn = Money.zero,
    bool forSpending = true,
  }) => settings.addAccount(
    name: 'Savings',
    kind: AccountKind.bank,
    balance: balance ?? rs(11000),
    forSpending: forSpending,
    movedIn: movedIn,
  );

  group('account added or switched (B-64)', () {
    test('adding a ₹11,000 spending account re-prices at once; switching '
        'it off brings back exactly ₹1,318', () async {
      final a = await addSavings();
      // (29,000 + 11,000) ÷ 22 = 40,000 ÷ 22 = 1,818.18 → 1,818.
      expect(limit(), rs(1818));
      expect(ready().raiseTo, isNull);
      await home.setForSpending(a.id, on: false);
      expect(limit(), rs(1318));
      await home.setForSpending(a.id, on: true);
      expect(limit(), rs(1818));
    });

    test('an account kept out of daily spending changes nothing', () async {
      await addSavings(forSpending: false);
      expect(limit(), rs(1318));
    });

    test(
      'spent ₹300 first: spent stays ₹300, left = new limit − ₹300',
      () async {
        await home.addSpend(amount: rs(300), accountId: OnboardingIds.cash);
        expect(ready().day.leftToday, rs(1018), reason: '1,318 − 300');
        await addSavings();
        // Today's spend is measured against the new limit, not taken from it:
        // 40,000 ÷ 22 → 1,818; left 1,818 − 300 = 1,518.
        expect(limit(), rs(1818));
        expect(ready().day.spentToday, rs(300));
        expect(ready().day.leftToday, rs(1518));
      },
    );

    test('income ₹2,000 → Refresh → add an account: both count', () async {
      await home.addIncome(
        amount: rs(2000),
        accountId: OnboardingIds.bank,
        isSalary: false,
      );
      // (29,000 + 2,000) ÷ 22 = 1,409.09 → 1,409.
      expect(await home.applyRaise(), (rs(1318), rs(1409)));
      await addSavings();
      // (29,000 + 2,000 + 11,000) ÷ 22 = 42,000 ÷ 22 = 1,909.09 → 1,909.
      expect(limit(), rs(1909));
      await home.setForSpending(
        (await settings.accounts()).firstWhere((a) => a.name == 'Savings').id,
        on: false,
      );
      // Off again: the raise stays, 31,000 ÷ 22 → 1,409.
      expect(limit(), rs(1409));
    });

    test('outside the first month an account changes nothing', () async {
      final jan = await openOn(PersonaA.jan(5));
      final before = jan.day.allowance;
      await addSavings();
      expect(limit(), before);
    });
  });

  group('balance corrected without a record', () {
    test('lower: re-priced at once; Undo gives back ₹1,318 exactly', () async {
      final undo = await home.correctBalance(OnboardingIds.bank, rs(38000));
      // (29,000 − 2,000) ÷ 22 = 27,000 ÷ 22 = 1,227.27 → 1,227.
      expect(limit(), rs(1227));
      await undo!();
      expect(limit(), rs(1318));
    });

    test('higher: offered through Refresh, never applied silently', () async {
      final undo = await home.correctBalance(OnboardingIds.bank, rs(42200));
      expect(limit(), rs(1318), reason: 'not silently');
      // (29,000 + 2,200) ÷ 22 = 31,200 ÷ 22 = 1,418.18 → 1,418.
      expect(ready().raiseTo, rs(1418));
      expect(await home.applyRaise(), (rs(1318), rs(1418)));
      // Undo after the raise was taken: back to ₹1,318, not left raised.
      await undo!();
      expect(limit(), rs(1318));
      expect(ready().raiseTo, isNull);
    });

    test('card owes ₹1,000 more: re-priced at once', () async {
      await home.correctBalance(OnboardingIds.card, rs(4000));
      // (29,000 − 1,000) ÷ 22 = 28,000 ÷ 22 = 1,272.73 → 1,272.
      expect(limit(), rs(1272));
    });
  });

  group('first month, money moved between own accounts (B-63)', () {
    // Dec 15, the day after setup: 29,000 ÷ 21 = 1,380.95 → ₹1,380. Only
    // accounts added after the setup day are asked (review of WP 1e-01).
    setUp(() async {
      expect((await openOn(PersonaA.dec(15))).day.allowance, rs(1380));
    });

    test('₹10,000 account with ₹4,000 moved in adds exactly ₹6,000', () async {
      final cycle = ready().cycle;
      final before = await home.assembler.load(cycle);
      expect(before.openingFunds, rs(47000));
      final a = await addSavings(balance: rs(10000), movedIn: rs(4000));
      final after = await home.assembler.load(cycle);
      expect(
        after.openingFunds - before.openingFunds,
        const Money.paise(600000),
      );
      // (29,000 + 6,000) ÷ 21 = 35,000 ÷ 21 = 1,666.67 → 1,666.
      expect(limit(), rs(1666));
      expect(await services.settings.firstMonthMovedIn(), {a.id: rs(4000)});

      // Edited later on the account sheet: ₹0 moved in.
      await home.setFirstMonthMovedIn(a.id, Money.zero);
      // (29,000 + 10,000) ÷ 21 = 39,000 ÷ 21 = 1,857.14 → 1,857.
      expect(limit(), rs(1857));
      // All of it moved in: counts nothing extra.
      await home.setFirstMonthMovedIn(a.id, rs(10000));
      expect(limit(), rs(1380));
    });

    test('moved in above the balance is refused, nothing saved', () async {
      final count = (await settings.accounts()).length;
      await expectLater(
        addSavings(balance: rs(10000), movedIn: rs(12000)),
        throwsArgumentError,
      );
      expect(await settings.accounts(), hasLength(count));
      expect(limit(), rs(1380));
      final a = await addSavings(balance: rs(10000));
      await expectLater(
        home.setFirstMonthMovedIn(a.id, const Money.paise(1000001)),
        throwsArgumentError,
        reason: 'one paisa above ₹10,000',
      );
      expect(await services.settings.firstMonthMovedIn(), isEmpty);
    });

    test('3: a setup account is never asked and never reduced', () async {
      await expectLater(
        home.setFirstMonthMovedIn(OnboardingIds.bank, rs(4000)),
        throwsArgumentError,
      );
      // Even if one were stored, the setup bank's ₹40,000 counts whole.
      await services.settings.setFirstMonthMovedIn(
        OnboardingIds.bank,
        rs(4000),
      );
      await services.snapshots.forget(today);
      await home.refresh();
      expect(
        (await home.assembler.load(ready().cycle)).openingFunds,
        rs(47000),
      );
      expect(limit(), rs(1380));
    });

    test('3: an account added on the setup day is part of setup', () async {
      today = PersonaA.dec(14);
      expect(await settings.inFirstMonth(), isFalse);
      final a = await addSavings(balance: rs(10000), movedIn: rs(4000));
      expect(await services.settings.firstMonthMovedIn(), isEmpty);
      // Dec 14: (29,000 + 10,000) ÷ 22 = 1,772.73 → 1,772.
      expect(limit(), rs(1772));
      expect(a.openedOn, PersonaA.dec(14));
    });

    test('a moved-in amount never reaches the next cycle', () async {
      final a = await addSavings(balance: rs(10000), movedIn: rs(4000));
      final jan = PersonaA.janCycle;
      final withIt = await home.assembler.load(jan);
      final budgetWith = services.engine.cycleBudget(withIt, PersonaA.jan(5));
      await services.settings.setFirstMonthMovedIn(a.id, Money.zero);
      final without = await home.assembler.load(jan);
      final budgetWithout = services.engine.cycleBudget(
        without,
        PersonaA.jan(5),
      );
      expect(withIt.openingFunds, Money.zero);
      expect(without.openingFunds, Money.zero);
      expect(budgetWith.freePool, budgetWithout.freePool);
      expect(
        services.engine.dayStatus(withIt, PersonaA.jan(5)).allowance,
        services.engine.dayStatus(without, PersonaA.jan(5)).allowance,
      );
    });

    test('the question is asked only in the first month', () async {
      expect(await settings.inFirstMonth(), isTrue);
      expect(home.inFirstMonth, isTrue);
      today = PersonaA.jan(5);
      expect(await settings.inFirstMonth(), isFalse);
      expect(home.inFirstMonth, isFalse);
    });
  });

  test('4: holds are stored one key each, so two writers never lose one, '
      'and the old single map is read once', () async {
    await services.settings.store.write(
      'typed_links',
      '{"old":{"reason":"typed","typed":"m-1"}}',
    );
    await Future.wait([
      services.settings.setCaptureHold(
        'a',
        const CaptureHold(reason: HoldReason.typed, typedId: 'm-a'),
      ),
      services.settings.setCaptureHold(
        'b',
        const CaptureHold(reason: HoldReason.beforeSetup),
      ),
    ]);
    final holds = await services.settings.captureHoldsFor(['a', 'b', 'old']);
    expect(holds.keys, unorderedEquals(['a', 'b', 'old']));
    expect(holds['old']!.typedId, 'm-1');
    expect(await services.settings.store.read('typed_links'), '');
  });

  group('second review of WP 1e-01, 1: one first-of-day limit', () {
    // ₹2,000 income on Dec 15 before anything opens. Nothing spent on
    // Dec 14: free at Dec 15 start = 29,000; Dec 15 → Jan 4 = 21 days.
    // Without it: 29,000 ÷ 21 = 1,380.95 → ₹1,380. With it: 31,000 ÷ 21
    // = 1,476.19 → ₹1,476.
    Future<void> incomeThisMorning() => services.transactions.upsert(
      LedgerTransaction(
        id: 'm-income-dec15',
        accountId: OnboardingIds.bank,
        amount: rs(2000),
        direction: TxnDirection.credit,
        type: TxnType.income,
        date: PersonaA.dec(15),
        timestamp: DateTime(2026, 12, 15, 8),
        source: TxnSource.manual,
      ),
    );

    test('background (plan/alerts) first, then home: ₹1,476 both', () async {
      today = PersonaA.dec(15);
      await incomeThisMorning();
      final plan = await PlanController(services, today: () => today).load();
      expect(plan!.allowance, rs(1476));
      expect(await services.snapshots.allowanceFor(today), rs(1476));
      expect((await openOn(PersonaA.dec(15))).day.allowance, rs(1476));
    });

    test('home first, then background: ₹1,476 both', () async {
      today = PersonaA.dec(15);
      await incomeThisMorning();
      expect((await openOn(PersonaA.dec(15))).day.allowance, rs(1476));
      final plan = await PlanController(services, today: () => today).load();
      expect(plan!.allowance, rs(1476));
    });
  });
}
