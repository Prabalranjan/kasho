import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import '../../fixtures/persona_a.dart' show rs;
import 'home_support.dart';

Future<(CaptureHarness, HomeController)> _home(
  WidgetTester tester, {
  bool hidden = false,
}) async {
  await calmHome(tester);
  final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
  await tester.runAsync(() async {
    await h.services.settings.setSpendingAccount('hdfc', on: true);
    await h.services.settings.setSpendingAccount('tmb', on: true);
  });
  return (h, await pumpHome(tester, h, hidden: hidden));
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await settleHome(tester);
}

Future<void> _edit(WidgetTester tester, String account) async {
  await _tap(tester, 'open-menu');
  await _tap(tester, 'menu-accounts');
  await _tap(tester, 'edit-account-$account');
}

void main() {
  testWidgets('the balance line shows the total and opens Accounts', (
    tester,
  ) async {
    final (h, home) = await _home(tester);
    expect(find.text('In your spending accounts  ₹25,500'), findsOneWidget);
    await _tap(tester, 'balance-line');
    expect(find.byKey(const Key('edit-account-tmb')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a hidden balance stays hidden', (tester) async {
    final (h, home) = await _home(tester, hidden: true);
    expect(find.textContaining('25,500'), findsNothing);
    await _tap(tester, 'balance-line');
    expect(find.textContaining('5,000'), findsNothing, reason: 'Accounts too');
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a lower balance asks what happened; correcting adds nothing '
      'and can be undone', (tester) async {
    final (h, home) = await _home(tester);
    await _edit(tester, 'tmb');
    await tester.enterText(find.byKey(const Key('balance-amount')), '4800');
    await settleHome(tester);
    expect(find.textContaining('₹200 less than Kasho has'), findsOneWidget);
    await _tap(tester, 'save-balance');
    expect(find.byKey(const Key('balance-error')), findsOneWidget);
    await _tap(tester, 'balance-correct');
    await _tap(tester, 'save-balance');
    expect(find.text('₹4,800'), findsOneWidget);
    // Lower: re-priced at once (ADR-0005 amendment); not the first month,
    // so the limit stays.
    expect(
      find.text('Balance corrected. Today’s limit stays the same'),
      findsOneWidget,
    );
    expect(await tester.runAsync(h.all), isEmpty);
    await tester.tap(find.text('Undo'));
    await settleHome(tester);
    expect(find.text('₹5,000'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a missed payment is recorded as spent today', (tester) async {
    final (h, home) = await _home(tester);
    await _edit(tester, 'tmb');
    await tester.enterText(find.byKey(const Key('balance-amount')), '4800');
    await settleHome(tester);
    await _tap(tester, 'balance-missed');
    await _tap(tester, 'save-balance');
    final t = (await tester.runAsync(h.all))!.single;
    expect((t.amount, t.type), (const Money.rupees(200), TxnType.spend));
    expect(t.accountId, 'tmb');
    expect(find.text('₹4,800'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('the switch keeps savings out of the total', (tester) async {
    final (h, home) = await _home(tester);
    await _edit(tester, 'tmb');
    await _tap(tester, 'account-spending');
    await _tap(tester, 'save-balance');
    expect(
      find.text(
        'TMB is kept out of daily spending. Today’s limit stays the same',
      ),
      findsOneWidget,
    );
    expect(
      (home.state as HomeReady).snapshot.balance!.amount,
      const Money.rupees(20500), // HDFC and cash
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('spending from two accounts shows which', (tester) async {
    final (h, home) = await _home(tester);
    for (final (account, rupees) in [('hdfc', 260), ('tmb', 100)]) {
      // Pumped, not awaited in runAsync: the write finishes in the test's
      // own zone.
      final saving = home.addSpend(
        amount: Money.rupees(rupees),
        accountId: account,
      );
      await settleHome(tester);
      await saving;
    }
    await settleHome(tester);
    expect(find.text('HDFC Salary ₹260 · TMB ₹100'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('first month: an account added after setup is asked the '
      'moved-in amount; the message says how today moved; a correction '
      'below it is refused before anything is saved', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(() async {
      await h.services.settings.setSpendingAccount('hdfc', on: true);
      await h.services.settings.setSpendingAccount('tmb', on: true);
      // Added on Dec 2, after setup on Dec 1.
      await h.services.accounts.upsert(
        Account(
          id: 'later',
          name: 'Later',
          kind: AccountKind.bank,
          openingBalance: rs(5000),
          openedOn: CalendarDate(2026, 12, 2),
        ),
      );
      await h.services.settings.setSpendingAccount('later', on: true);
    });
    // Dec 3: still the first month (tracking from Dec 1, salary on the 5th;
    // salary already in). Funds = HDFC 20,000 + TMB 5,000 + cash 500 +
    // Later 5,000 = 30,500; Dec 3 → Dec 4 = 2 days: 30,500 ÷ 2 = ₹15,250.
    final home = await pumpHome(
      tester,
      h,
      controller: h.services.home(
        captureProfile(),
        today: () => CalendarDate(2026, 12, 3),
        now: () => DateTime(2026, 12, 3, 18),
      ),
    );
    Money limit() => (home.state as HomeReady).snapshot.day.allowance;
    expect(limit(), rs(15250));

    // A setup account is never asked (review of WP 1e-01).
    await _edit(tester, 'tmb');
    expect(find.byKey(const Key('moved-in')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('edit-account-later')));
    await settleHome(tester);

    await tester.enterText(find.byKey(const Key('moved-in')), '5001');
    await _tap(tester, 'save-balance');
    expect(
      find.text('That is more than the balance you started with'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('moved-in')), '2000');
    await _tap(tester, 'save-balance');
    // 30,500 − 2,000 = 28,500; ÷ 2 = ₹14,250.
    expect(
      find.text('Saved. Today’s limit is now ₹14,250 (was ₹15,250)'),
      findsOneWidget,
    );
    expect(limit(), rs(14250));

    // Correcting Later to ₹1,000 would make its start 5,000 − 4,000 =
    // ₹1,000, below the ₹2,000 moved in: refused in the form, nothing
    // saved.
    await tester.tap(find.byKey(const Key('edit-account-later')));
    await settleHome(tester);
    await tester.enterText(find.byKey(const Key('balance-amount')), '1000');
    await settleHome(tester);
    await _tap(tester, 'balance-correct');
    await _tap(tester, 'save-balance');
    expect(
      find.text('That is more than the balance you started with'),
      findsOneWidget,
    );
    final later = (await tester.runAsync(h.services.accounts.all))!
        .firstWhere((a) => a.id == 'later');
    expect(later.openingBalance, rs(5000));
    expect(limit(), rs(14250));
    home.dispose();
    await tester.runAsync(h.close);
  });
}
