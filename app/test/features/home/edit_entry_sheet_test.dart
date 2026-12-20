// WP 1e-03 / B-36: a typed entry's details offer Change; the add sheet
// opens filled in, saves the change under the same id, and Undo puts the
// old entry back. Captured entries keep their review choices.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/home/home_sheets.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

Finder _inDay(Finder f) =>
    find.descendant(of: find.byKey(const Key('day-entries')), matching: f);

void main() {
  Future<(CaptureHarness, HomeController)> typed(
    WidgetTester tester, {
    int rupees = 500,
  }) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    final saving = home.addSpend(
      amount: Money.rupees(rupees),
      accountId: 'cash',
      merchant: 'Swiggy',
    );
    await settleHome(tester);
    await saving;
    await openDayList(tester);
    await tester.tap(_inDay(find.text('Swiggy')));
    await settleHome(tester);
    return (h, home);
  }

  Money leftToday(HomeController home) => switch (home.state) {
    HomeReady(:final snapshot) => snapshot.day.leftToday,
    _ => fail('not ready'),
  };

  testWidgets('Change ₹500 to ₹350, then Undo', (tester) async {
    final (h, home) = await typed(tester);
    final left = leftToday(home);
    final limit = switch (home.state) {
      HomeReady(:final snapshot) => snapshot.day.allowance,
      _ => fail('not ready'),
    };
    expect(find.byKey(const Key('entry-edit')), findsOneWidget);
    expect(find.byKey(const Key('entry-change')), findsNothing);
    await tester.tap(find.byKey(const Key('entry-edit')));
    await settleHome(tester);

    expect(find.text('Change spend'), findsOneWidget);
    expect(find.byKey(const Key('entry-kind')), findsNothing);
    expect(find.byKey(const Key('entry-when')), findsOneWidget);
    final amount = find.byKey(const Key('spend-amount'));
    expect(tester.widget<TextField>(amount).controller!.text, '500');
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('spend-note')),
              matching: find.byType(TextField),
            ),
          )
          .controller!
          .text,
      'Swiggy',
    );
    await tester.enterText(amount, '350');
    final saving = tester.tap(find.byKey(const Key('save-spend')));
    await settleHome(tester);
    await saving;
    await settleHome(tester);

    final txns = (await tester.runAsync(h.all))!;
    expect(txns.single.amount, const Money.rupees(350));
    expect(txns.single.source, TxnSource.manual);
    expect(leftToday(home), left + const Money.rupees(150));
    expect(
      switch (home.state) {
        HomeReady(:final snapshot) => snapshot.day.allowance,
        _ => null,
      },
      limit,
      reason: 'no re-price of today',
    );
    expect(find.byKey(const Key('undo-toast')), findsOneWidget);

    await tester.tap(find.byKey(const Key('undo')));
    await settleHome(tester);
    expect(
      (await tester.runAsync(h.all))!.single.amount,
      const Money.rupees(500),
    );
    expect(leftToday(home), left);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('the day can move back with the wheels', (tester) async {
    final (h, home) = await typed(tester, rupees: 80);
    await tester.tap(find.byKey(const Key('entry-edit')));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('entry-when')));
    await settleHome(tester);
    expect(find.text('When was it?'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
    // One row down the day wheel: yesterday.
    await tester.drag(find.byKey(const Key('wheel-day')), const Offset(0, -48));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('when-save')));
    await settleHome(tester);
    expect(find.textContaining('14 Dec'), findsWidgets);
    final saving = tester.tap(find.byKey(const Key('save-spend')));
    await settleHome(tester);
    await saving;
    await settleHome(tester);
    final txn = (await tester.runAsync(h.all))!.single;
    expect(txn.date, CalendarDate(2026, 12, 14));
    expect(txn.amount, const Money.rupees(80));
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('captured, salary and transfers offer no Change of this kind', (
    tester,
  ) async {
    await calmHome(tester);
    Future<void> show(LedgerTransaction t) async {
      final [entry] = buildDayEntries(
        [t],
        prints: const {},
        accountNames: const {'hdfc': 'HDFC Salary'},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: Scaffold(body: EntryDetailSheet(entry: entry, hidden: false)),
        ),
      );
      await tester.pump();
    }

    LedgerTransaction txn(TxnType type, TxnSource source) => LedgerTransaction(
      id: 'x-${type.name}-${source.name}',
      accountId: 'hdfc',
      amount: const Money.rupees(100),
      direction: type == TxnType.spend
          ? TxnDirection.debit
          : TxnDirection.credit,
      type: type,
      date: homeToday,
      timestamp: DateTime(2026, 12, 15, 9),
      source: source,
    );

    await show(txn(TxnType.spend, TxnSource.manual));
    expect(find.byKey(const Key('entry-edit')), findsOneWidget);
    await show(txn(TxnType.income, TxnSource.manual));
    expect(find.byKey(const Key('entry-edit')), findsOneWidget);
    await show(txn(TxnType.salary, TxnSource.manual));
    expect(find.byKey(const Key('entry-edit')), findsNothing);
    await show(txn(TxnType.spend, TxnSource.notification));
    expect(find.byKey(const Key('entry-edit')), findsNothing);
    expect(find.byKey(const Key('entry-change')), findsOneWidget);
  });
}
