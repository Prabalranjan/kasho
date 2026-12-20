// WP 1b-06: editing setup after the fact.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/settings_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/persona/persona.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late SettingsController settings;
  late CalendarDate today;

  Money rs(int r) => Money.rupees(r);

  Future<HomeSnapshot> home() async {
    final h = services.home(
      await settings.profile(),
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 9),
    );
    await h.refresh();
    return (h.state as HomeReady).snapshot;
  }

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    today = PersonaA.dec(14);
    // The CEO's real setup: mid-month, salary already in, no bills yet.
    await completeOnboarding(
      services,
      OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: rs(78000),
        bankName: 'HDFC',
        bankBalance: rs(70000),
        salaryAlreadyArrived: true,
        monthlySavings: rs(15000),
      ),
      today: today,
    );
    settings = SettingsController(
      services: services,
      today: () => today,
      now: () => DateTime.utc(2026, 12, 14, 9),
    );
  });
  tearDown(() => db.close());

  test('a credit card sets aside what is owed this month', () async {
    final before = await home();
    await settings.addAccount(
      name: 'HDFC Card',
      kind: AccountKind.creditCard,
      balance: rs(4400),
      dueDay: 3,
    );
    final after = await home();
    expect(after.budget.openingLiabilities, rs(4400));
    expect(after.budget.remaining, before.budget.remaining - rs(4400));
    expect(
      (await settings.accounts()).map((a) => a.kind),
      containsAll([AccountKind.bank, AccountKind.creditCard]),
    );
  });

  test(
    'accounts added later are a cushion, not money for this month',
    () async {
      final before = await home();
      await settings.addAccount(
        name: 'TMB',
        kind: AccountKind.bank,
        balance: rs(20000),
      );
      expect((await home()).budget.remaining, before.budget.remaining);
    },
  );

  test('a new bill due later this month is reserved now', () async {
    await settings.saveBill(name: 'Claude', maxAmount: rs(2000), dueDay: 25);
    expect((await home()).budget.fixedCostReserve, rs(2000));
  });

  test('a new bill already due this month starts next month', () async {
    await settings.saveBill(
      name: 'Home loan EMI',
      minAmount: rs(8000),
      maxAmount: rs(12000),
      dueDay: 10,
    );
    expect((await home()).budget.fixedCostReserve, Money.zero);
    today = PersonaA.jan(5);
    expect((await home()).budget.fixedCostReserve, rs(12000));
  });

  test(
    'editing keeps the bill and its start; removing switches it off',
    () async {
      await settings.saveBill(name: 'Netflix', maxAmount: rs(499), dueDay: 20);
      final bill = (await settings.bills()).single;
      await settings.saveBill(
        id: bill.id,
        name: 'Netflix',
        maxAmount: rs(649),
        dueDay: 20,
      );
      final edited = (await settings.bills()).single;
      expect(edited.maxAmount, rs(649));
      expect(edited.activeFrom, bill.activeFrom);
      await settings.removeBill(edited);
      expect(await settings.bills(), isEmpty);
      expect((await home()).budget.fixedCostReserve, Money.zero);
    },
  );

  test('bills come back in due-day order', () async {
    await settings.saveBill(name: 'B', maxAmount: rs(1), dueDay: 25);
    await settings.saveBill(name: 'A', maxAmount: rs(1), dueDay: 20);
    expect((await settings.bills()).map((b) => b.name), ['A', 'B']);
  });

  test('salary amount and voice can change; salary day stays', () async {
    final p = await settings.updateProfile(
      expectedSalary: rs(90000),
      persona: const PersonaSettings(personality: Personality.calm),
    );
    expect(p.expectedSalary, rs(90000));
    expect(p.salaryDay, 5);
    expect((await settings.profile()).persona.personality, Personality.calm);
  });

  test('invalid input is refused', () async {
    for (final call in [
      () => settings.saveBill(name: ' ', maxAmount: rs(1), dueDay: 1),
      () => settings.saveBill(name: 'X', maxAmount: Money.zero, dueDay: 1),
      () => settings.saveBill(
        name: 'X',
        minAmount: rs(2),
        maxAmount: rs(1),
        dueDay: 1,
      ),
      () => settings.saveBill(name: 'X', maxAmount: rs(1), dueDay: 32),
      () => settings.addAccount(
        name: '',
        kind: AccountKind.bank,
        balance: Money.zero,
      ),
      () => settings.addAccount(
        name: 'TMB',
        kind: AccountKind.bank,
        balance: rs(-1),
      ),
    ]) {
      await expectLater(call(), throwsArgumentError);
    }
  });
}
