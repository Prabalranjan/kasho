import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import '../../fixtures/persona_a.dart';
import 'home_support.dart';

Future<(CaptureHarness, HomeController)> _open(
  WidgetTester tester, {
  bool hidden = false,
}) async {
  await calmHome(tester);
  final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
  await tester.runAsync(() async {
    for (var d = 12; d <= 14; d++) {
      await h.services.transactions.upsert(
        LedgerTransaction(
          id: 'tea-$d',
          accountId: 'hdfc',
          amount: const Money.rupees(40),
          date: PersonaA.dec(d),
          type: TxnType.spend,
          direction: TxnDirection.debit,
          timestamp: DateTime.utc(2026, 12, d, 9),
          source: TxnSource.manual,
          merchant: 'Anna Tea Stall',
        ),
      );
    }
  });
  final home = await pumpHome(tester, h, hidden: hidden);
  await tester.tap(find.byKey(const Key('open-menu')));
  await settleHome(tester);
  return (h, home);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await settleHome(tester);
}

void main() {
  final payee = find.byKey(const Key('payee-anna tea stall'));

  testWidgets('a payee paid three days running is asked about; one tap '
      'answers, Undo takes it back', (tester) async {
    final (h, home) = await _open(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('menu-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(const Key('menu-categories')));
    expect(find.byKey(const Key('categories-needed')), findsOneWidget);
    expect(find.text('3 payments lately. Looks like Food?'), findsOneWidget);

    await _tap(tester, payee);
    await _tap(tester, find.byKey(const Key('pick-Food')));
    expect(find.byKey(const Key('categories-needed')), findsNothing);
    expect(find.byKey(const Key('category-Food')), findsOneWidget);
    expect(find.text('100% of regular spending'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settleHome(tester);
    expect(find.byKey(const Key('categories-needed')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('the user’s own name, then taken away again', (tester) async {
    final (h, home) = await _open(tester);
    await _tap(tester, find.byKey(const Key('menu-categories')));
    await _tap(tester, payee);
    await _tap(tester, find.byKey(const Key('save-category')));
    expect(find.text('Pick one above, or type your own'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('own-category')), 'chai');
    await _tap(tester, find.byKey(const Key('save-category')));
    expect(find.byKey(const Key('category-chai')), findsOneWidget);
    await _tap(tester, payee);
    expect(find.byKey(const Key('pick-chai')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('clear-category')));
    // Still paid again and again, so it asks again.
    expect(find.byKey(const Key('categories-needed')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('one tap takes Kasho’s suggestion', (tester) async {
    final (h, home) = await _open(tester);
    await _tap(tester, find.byKey(const Key('menu-categories')));
    await _tap(tester, find.textContaining('Yes, Food'));
    expect(find.byKey(const Key('categories-needed')), findsNothing);
    expect(find.byKey(const Key('category-Food')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('amounts stay hidden', (tester) async {
    final (h, home) = await _open(tester, hidden: true);
    await _tap(tester, find.byKey(const Key('menu-categories')));
    expect(find.textContaining('120'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });
}
