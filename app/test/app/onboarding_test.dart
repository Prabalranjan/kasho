import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;

  Money rs(int r) => Money.rupees(r);

  // Persona A as a user would enter it on Dec 5 (salary day).
  OnboardingAnswers personaA({bool arrived = false}) => OnboardingAnswers(
    salaryDay: 5,
    expectedSalary: rs(78000),
    bankName: 'HDFC',
    bankBalance: rs(95000),
    cashInHand: rs(1000),
    salaryAlreadyArrived: arrived,
    monthlySavings: rs(12000),
    bills: [
      BillAnswer(
        name: 'Home loan EMI',
        minAmount: rs(7000),
        maxAmount: rs(11000),
        dueDay: 10,
      ),
      for (final c in PersonaA.subscriptions())
        BillAnswer(
          name: c.name,
          maxAmount: c.maxAmount,
          dueDay: c.dueDayOfMonth,
        ),
    ],
  );

  setUp(() {
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  test('setup on salary day reproduces the golden ₹1,669', () async {
    final profile = await completeOnboarding(
      services,
      personaA(),
      today: PersonaA.dec(5),
    );
    final home = services.home(
      profile,
      today: () => PersonaA.dec(5),
      now: () => DateTime.utc(2026, 12, 5, 9),
    );
    await home.refresh();
    final s = (home.state as HomeReady).snapshot;
    expect(s.day.allowance, rs(1669));
    expect(s.budget.fixedCostReserve, rs(14246));
    expect(await services.settings.load(), isNotNull);
  });

  group('setup part-way through the month (review finding 1)', () {
    Future<HomeReady> setUpOn(
      CalendarDate day, {
      required int bank,
      bool arrived = true,
    }) async {
      final answers = personaA(arrived: arrived);
      final profile = await completeOnboarding(
        services,
        OnboardingAnswers(
          salaryDay: answers.salaryDay,
          expectedSalary: answers.expectedSalary,
          bankName: 'HDFC',
          bankBalance: rs(bank),
          salaryAlreadyArrived: arrived,
          monthlySavings: rs(12000),
          bills: answers.bills,
        ),
        today: day,
      );
      final home = services.home(
        profile,
        today: () => day,
        now: () => DateTime.utc(day.year, day.month, day.day, 9),
      );
      await home.refresh();
      return home.state as HomeReady;
    }

    test('budgets from the balance, not the salary', () async {
      // Dec 25, ₹40,000 left. Bills still to come this cycle: Claude ₹2,000
      // (25th) and the subscriptions due on the 1st–4th of January.
      final s = (await setUpOn(PersonaA.dec(25), bank: 40000)).snapshot;
      expect(s.budget.income, rs(40000));
      final upcoming = Money.sum(
        PersonaA.fixedCosts()
            .where(
              (c) => !dueDatesIn(
                PersonaA.decCycle,
                c.dueDayOfMonth,
              ).single.isBefore(PersonaA.dec(25)),
            )
            .map((c) => c.maxAmount),
      );
      expect(s.budget.fixedCostReserve, upcoming);
      expect(
        s.day.allowance,
        (rs(40000) - upcoming - rs(12000)).floorDiv(11).floorToRupee(),
        reason: '11 days to Jan 4; savings reserved first',
      );
    });

    test('a low balance means a small, honest number', () async {
      final s = (await setUpOn(PersonaA.dec(25), bank: 10000)).snapshot;
      // B-07 ruling (2026-12-21): savings get at most half of what is left
      // after bills, so the days keep a small number instead of ₹0.
      expect(s.day.allowance.isPositive, isTrue);
      expect(
        s.budget.goalPlan.allocations.single.isUnderfunded,
        isTrue,
        reason: 'savings get at most half of what is left, never more',
      );
    });

    test('salary not arrived yet: balance plus the coming salary', () async {
      final s = (await setUpOn(
        PersonaA.dec(4).addDays(1),
        bank: 2000,
        arrived: false,
      )).snapshot;
      expect(s.cycle, PersonaA.decCycle, reason: 'Dec 5 is cycle start');
      // On cycle start nothing changes: the salary budgets the month.
      expect(s.budget.income, rs(78000));
    });

    test('mid-cycle, not paid yet: balance + expected salary', () async {
      final s = (await setUpOn(
        PersonaA.dec(6),
        bank: 2000,
        arrived: false,
      )).snapshot;
      expect(s.budget.income, rs(80000));
    });
  });

  group('companion setup extras (UI-05)', () {
    OnboardingAnswers base({
      List<BillAnswer> bills = const [],
      CardAnswer? card,
    }) => OnboardingAnswers(
      salaryDay: 5,
      expectedSalary: rs(78000),
      bankName: 'HDFC',
      bankBalance: rs(95000),
      salaryAlreadyArrived: false,
      displayName: 'Asha',
      birthday: Birthday(month: 5, year: 1998),
      bills: bills,
      card: card,
    );

    test('name and birthday are saved', () async {
      await completeOnboarding(services, base(), today: PersonaA.dec(5));
      final p = (await services.settings.load())!;
      expect(p.displayName, 'Asha');
      expect(p.birthday!.month, 5);
      expect(p.birthday!.day, isNull);
    });

    test('a credit card sets aside what is owed', () async {
      final profile = await completeOnboarding(
        services,
        base(
          card: CardAnswer(name: 'HDFC Card', owed: rs(4400), dueDay: 3),
        ),
        today: PersonaA.dec(5),
      );
      final home = services.home(
        profile,
        today: () => PersonaA.dec(5),
        now: () => DateTime.utc(2026, 12, 5, 9),
      );
      await home.refresh();
      expect(
        (home.state as HomeReady).snapshot.budget.openingLiabilities,
        rs(4400),
      );
    });

    test(
      'a yearly bill fills a pot monthly instead of a monthly bill',
      () async {
        final profile = await completeOnboarding(
          services,
          base(
            bills: [
              BillAnswer(
                name: 'Prime',
                maxAmount: rs(1499),
                dueDay: 15,
                frequency: BillFrequency.yearly,
                renewalMonth: 3,
              ),
            ],
          ),
          today: PersonaA.dec(5),
        );
        expect(await services.fixedCosts.active(), isEmpty);
        final pot = (await services.goals.all()).single;
        expect(pot.deadline, CalendarDate(2027, 3, 15));
        expect(pot.priority, 0);
        final home = services.home(
          profile,
          today: () => PersonaA.dec(5),
          now: () => DateTime.utc(2026, 12, 5, 9),
        );
        await home.refresh();
        final plan = (home.state as HomeReady).snapshot.budget.goalPlan;
        expect(
          plan.allocations.single.allocated,
          rs(1499).ceilDiv(4),
          reason: 'Dec, Jan, Feb, Mar cycles until Mar 15',
        );
      },
    );

    test('nextRenewal walks to the next renewal on or after today', () {
      BillAnswer b(BillFrequency f, int month, {int day = 15}) => BillAnswer(
        name: 'x',
        maxAmount: rs(1),
        dueDay: day,
        frequency: f,
        renewalMonth: month,
      );
      final dec14 = PersonaA.dec(14);
      expect(
        nextRenewal(b(BillFrequency.yearly, 3), dec14),
        CalendarDate(2027, 3, 15),
      );
      expect(
        nextRenewal(b(BillFrequency.yearly, 12), dec14),
        CalendarDate(2026, 12, 15),
      );
      expect(
        nextRenewal(b(BillFrequency.yearly, 12, day: 10), dec14),
        CalendarDate(2027, 12, 10),
      );
      expect(
        nextRenewal(b(BillFrequency.quarterly, 2), dec14),
        CalendarDate(2027, 2, 15),
      );
      expect(
        nextRenewal(b(BillFrequency.quarterly, 11, day: 31), dec14),
        CalendarDate(2027, 2, 28),
      );
    });

    test('a non-monthly bill without a renewal month is refused', () async {
      await expectLater(
        completeOnboarding(
          services,
          base(
            bills: [
              const BillAnswer(
                name: 'Prime',
                maxAmount: Money.rupees(1499),
                dueDay: 15,
                frequency: BillFrequency.yearly,
              ),
            ],
          ),
          today: PersonaA.dec(5),
        ),
        throwsArgumentError,
      );
    });

    test('birthday rejects impossible dates and round-trips', () {
      expect(
        () => Birthday(month: 2, year: 2001, day: 29),
        throwsArgumentError,
      );
      expect(() => Birthday(month: 13, year: 2001), throwsArgumentError);
      expect(Birthday.tryParse('1998-05-07')!.day, 7);
      expect(Birthday.tryParse('1998-05')!.encode(), '1998-05');
      expect(Birthday.tryParse('nope'), isNull);
      expect(Birthday.tryParse('1998-02-30'), isNull);
    });
  });

  test('no cash and no savings create nothing extra', () async {
    await completeOnboarding(
      services,
      const OnboardingAnswers(
        salaryDay: 1,
        expectedSalary: Money.rupees(50000),
        bankName: 'TMB',
        bankBalance: Money.zero,
        salaryAlreadyArrived: true,
      ),
      today: PersonaA.dec(5),
    );
    expect((await services.accounts.all()).map((a) => a.id), [
      OnboardingIds.bank,
    ]);
    expect(await services.goals.all(), isEmpty);
    expect((await services.settings.load())!.firstCycleAlreadyPaid, isTrue);
  });

  test(
    'running setup again starts clean (no stale bills, cash or goal)',
    () async {
      await completeOnboarding(services, personaA(), today: PersonaA.dec(5));
      await completeOnboarding(
        services,
        const OnboardingAnswers(
          salaryDay: 5,
          expectedSalary: Money.rupees(78000),
          bankName: 'HDFC',
          bankBalance: Money.rupees(95000),
          salaryAlreadyArrived: false,
        ),
        today: PersonaA.dec(5),
      );
      expect(await services.fixedCosts.active(), isEmpty);
      expect(
        (await services.goals.all()).single.status,
        GoalStatus.cancelled,
        reason: 'retired, not deleted: history may point at it',
      );
      final cash = (await services.accounts.all()).singleWhere(
        (a) => a.id == OnboardingIds.cash,
      );
      expect(cash.isArchived, isTrue);
    },
  );

  test('setup can run again over real history (foreign keys)', () async {
    await completeOnboarding(services, personaA(), today: PersonaA.dec(5));
    await services.transactions.upsert(
      LedgerTransaction(
        id: 'cash-spend',
        accountId: OnboardingIds.cash,
        amount: rs(100),
        direction: TxnDirection.debit,
        type: TxnType.spend,
        date: PersonaA.dec(5),
        timestamp: DateTime.utc(2026, 12, 5, 10),
        source: TxnSource.manual,
      ),
    );
    await completeOnboarding(services, personaA(), today: PersonaA.dec(5));
    expect(await services.fixedCosts.active(), hasLength(6));
    expect((await services.goals.all()).single.status, GoalStatus.active);
  });

  test(
    'mid-month with salary in: recording that salary is not double',
    () async {
      final profile = await completeOnboarding(
        services,
        OnboardingAnswers(
          salaryDay: 5,
          expectedSalary: rs(78000),
          bankName: 'HDFC',
          bankBalance: rs(90000),
          salaryAlreadyArrived: true,
        ),
        today: PersonaA.dec(10),
      );
      final home = services.home(
        profile,
        today: () => PersonaA.dec(10),
        now: () => DateTime.utc(2026, 12, 10, 9),
      );
      await home.refresh();
      await home.addIncome(
        amount: rs(78000),
        accountId: OnboardingIds.bank,
        isSalary: true,
      );
      expect((home.state as HomeReady).snapshot.budget.income, rs(90000));
    },
  );

  test('invalid answers write nothing', () async {
    for (final bad in [
      const OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: Money.rupees(1),
        bankName: '  ',
        bankBalance: Money.zero,
        salaryAlreadyArrived: false,
      ),
      const OnboardingAnswers(
        salaryDay: 32,
        expectedSalary: Money.rupees(1),
        bankName: 'HDFC',
        bankBalance: Money.zero,
        salaryAlreadyArrived: false,
      ),
      const OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: Money.zero,
        bankName: 'HDFC',
        bankBalance: Money.zero,
        salaryAlreadyArrived: false,
      ),
      const OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: Money.rupees(1),
        bankName: 'HDFC',
        bankBalance: Money.rupees(-1),
        salaryAlreadyArrived: false,
      ),
      const OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: Money.rupees(1),
        bankName: 'HDFC',
        bankBalance: Money.zero,
        salaryAlreadyArrived: false,
        bills: [
          BillAnswer(
            name: 'EMI',
            minAmount: Money.rupees(9),
            maxAmount: Money.rupees(8),
            dueDay: 10,
          ),
        ],
      ),
    ]) {
      await expectLater(
        completeOnboarding(services, bad, today: PersonaA.dec(5)),
        throwsArgumentError,
      );
    }
    expect(await services.accounts.all(), isEmpty);
    expect(await services.settings.load(), isNull);
  });
}
