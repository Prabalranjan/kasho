// CEO 2026-12-18: several spending accounts, one daily limit, and balances
// that can be corrected.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/settings_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late HomeController home;
  var today = CalendarDate(2026, 12, 14);
  const other = '${OnboardingIds.otherBankPrefix}0';

  Money rs(int r) => Money.rupees(r);

  Future<void> start({List<BankAnswer> others = const []}) async {
    today = CalendarDate(2026, 12, 14);
    final profile = await completeOnboarding(
      services,
      OnboardingAnswers(
        salaryDay: 5,
        expectedSalary: rs(78000),
        bankName: 'HDFC',
        bankBalance: rs(22000),
        otherBanks: others,
        salaryAlreadyArrived: true,
      ),
      today: today,
    );
    home = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 9),
    );
    addTearDown(home.dispose);
    await home.refresh();
  }

  HomeSnapshot snap() => (home.state as HomeReady).snapshot;
  Money balance(String id) =>
      snap().accounts.firstWhere((a) => a.account.id == id).balance;

  Future<void> nextDay() async {
    today = today.addDays(1);
    await home.refresh();
  }

  setUp(() {
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  test('a second bank from setup funds the same daily limit', () async {
    // 14 Dec to 4 Jan: 22 days.
    await start(
      others: [BankAnswer(name: 'TMB', balance: rs(4400))],
    );
    expect(snap().day.allowance, rs(1200), reason: '26,400 over 22 days');
    expect(snap().balance!.label, 'In your spending accounts');
    expect(snap().balance!.amount, rs(26400));
  });

  test('spending from either account comes off one limit', () async {
    await start(
      others: [BankAnswer(name: 'TMB', balance: rs(4400))],
    );
    await home.addSpend(amount: rs(260), accountId: OnboardingIds.bank);
    await home.addSpend(amount: rs(100), accountId: other);
    expect(snap().day.spentToday, rs(360));
    expect(snap().day.leftToday, rs(840));
    expect(balance(other), rs(4300));
  });

  test('switching an account off re-prices today at once', () async {
    await start(
      others: [BankAnswer(name: 'TMB', balance: rs(4400))],
    );
    await home.setForSpending(other, on: false);
    // ADR-0005 amendment (WP 1e-01): 22,000 over 22 days = 1,000.
    expect(snap().day.allowance, rs(1000));
    expect(snap().balance!.amount, rs(22000));
    expect(snap().balance!.label, 'HDFC');
    await nextDay();
    expect(snap().day.allowance, rs(1047), reason: '22,000 over 21 days');
  });

  test('home shows the total of the spending accounts', () async {
    await start(
      others: [BankAnswer(name: 'TMB', balance: rs(4400))],
    );
    expect(snap().balance!.amount, rs(26400));
    expect(snap().balance!.accountId, isNull);
    expect(snap().day.allowance, rs(1200));
  });

  test('a later account funds this month only when switched on', () async {
    await start();
    final settings = SettingsController(
      services: services,
      today: () => today,
      now: () => DateTime.utc(2026, 12, 14, 10),
    );
    final savings = await settings.addAccount(
      name: 'Savings',
      kind: AccountKind.bank,
      balance: rs(90000),
    );
    await settings.addAccount(
      name: 'TMB',
      kind: AccountKind.bank,
      balance: rs(4200),
      forSpending: true,
    );
    await nextDay();
    expect(snap().balance!.amount, rs(26200));
    expect(snap().day.allowance, rs(1247), reason: '26,200 over 21 days');
    await home.setForSpending(savings.id, on: true);
    expect(snap().balance!.amount, rs(116200));
  });

  test('an account added after the first month never changes it', () async {
    await start();
    final first = snap().cycle;
    await services.accounts.upsert(
      Account(
        id: 'late',
        name: 'Late',
        kind: AccountKind.bank,
        openingBalance: rs(50000),
        openedOn: first.end.addDays(1),
      ),
    );
    await services.settings.setSpendingAccount('late', on: true);
    final input = await home.assembler.load(first);
    expect(input.openingFunds, rs(22000));
  });

  test('correcting a balance records no spending and can be undone', () async {
    await start();
    await home.addSpend(amount: rs(500), accountId: OnboardingIds.bank);
    final undo = await home.correctBalance(OnboardingIds.bank, rs(20450));
    expect(balance(OnboardingIds.bank), rs(20450));
    expect(snap().day.spentToday, rs(500));
    expect(snap().entries, hasLength(1));
    await undo!();
    expect(balance(OnboardingIds.bank), rs(21500));
    expect(
      await home.correctBalance(OnboardingIds.bank, rs(21500)),
      isNull,
      reason: 'nothing to correct',
    );
  });

  test('a card paid off outside Kasho: a transfer, never spending', () async {
    await start();
    await services.accounts.upsert(
      Account(
        id: 'card',
        name: 'Card',
        kind: AccountKind.creditCard,
        openingBalance: Money.zero,
        openedOn: today,
      ),
    );
    await home.addSpend(amount: rs(300), accountId: 'card');
    expect(balance('card'), rs(300));
    final undo = await home.correctBalance('card', Money.zero);
    expect(balance('card'), Money.zero);
    expect(snap().day.spentToday, rs(300));
    expect(
      (await services.accounts.all())
          .firstWhere((a) => a.id == 'card')
          .openingBalance,
      Money.zero,
      reason: 'owed at the start is never negative',
    );
    await undo!();
    expect(balance('card'), rs(300));
    expect(snap().balance!.label, 'HDFC', reason: 'cards never count');
  });

  test('setup refuses an unnamed or negative extra account', () async {
    for (final bad in [
      BankAnswer(name: ' ', balance: rs(1)),
      BankAnswer(name: 'TMB', balance: rs(-1)),
    ]) {
      await expectLater(start(others: [bad]), throwsArgumentError);
    }
  });

  test('switches survive junk in storage', () async {
    final s = services.settings;
    await s.store.write('spending_accounts', '{oops');
    expect(await s.spendingAccounts(), isEmpty);
    await s.setSpendingAccount('a', on: false);
    await s.setSpendingAccount('b', on: true);
    expect(await s.spendingAccounts(), {'a': false, 'b': true});
  });
}
