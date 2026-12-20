// WP 1b-UI-07 item 4: the day selector, every counted entry of the day
// (typed or captured) and the line-item details (ui-direction v3 §6–7).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

const _arjun =
    'Sent Rs.25.00\nFrom HDFC Bank A/C *1234\nTo ARJUN SAMPLE\n'
    'On 15/12/26\nRef 671500000086\nNot You?\n'
    'Call 18002586161/SMS BLOCK UPI to 7308080808';

Finder _inDay(Finder f) =>
    find.descendant(of: find.byKey(const Key('day-entries')), matching: f);

/// A harness where HDFC ··1234 is known, with the ₹25 to ARJUN captured
/// at 6:02 PM today (confirmed: a verified HDFC template).
Future<CaptureHarness> _seedSubhash(WidgetTester tester) async {
  final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
  await tester.runAsync(
    () => h.settings.learnAccount('hdfc:acct:1234', 'hdfc'),
  );
  h.post(
    CapturePackages.googleMessages,
    _arjun,
    title: 'AD-HDFCBK-T',
    at: DateTime(2026, 12, 15, 18, 2),
  );
  await tester.runAsync(h.service.run);
  return h;
}

void main() {
  testWidgets('a captured spend is listed today and its details say who, '
      'when and where from', (tester) async {
    await calmHome(tester);
    final h = await _seedSubhash(tester);
    final home = await pumpHome(tester, h);
    await openDayList(tester);

    expect(find.byKey(const Key('day-strip')), findsOneWidget);
    expect(_inDay(find.text('ARJUN SAMPLE')), findsOneWidget);
    expect(_inDay(find.textContaining('HDFC Bank SMS')), findsOneWidget);
    expect(_inDay(find.text('−₹25')), findsOneWidget);

    await tester.tap(_inDay(find.text('ARJUN SAMPLE')));
    await settleHome(tester);
    expect(find.text('Paid to'), findsOneWidget);
    expect(find.text('ARJUN SAMPLE'), findsWidgets);
    expect(find.textContaining('6:02 PM'), findsWidgets);
    expect(find.text('From HDFC Bank SMS'), findsOneWidget);
    expect(find.text('HDFC Salary'), findsWidgets, reason: 'the account');
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Spend'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('swipe left on a captured entry ignores it', (tester) async {
    await calmHome(tester);
    final h = await _seedSubhash(tester);
    final home = await pumpHome(tester, h);
    await openDayList(tester);

    await tester.drag(_inDay(find.text('ARJUN SAMPLE')), const Offset(-600, 0));
    await settleHome(tester);
    expect(find.text('ARJUN SAMPLE'), findsNothing);
    final t = (await tester.runAsync(h.all))!.single;
    expect(
      t.status,
      TxnStatus.ignored,
      reason:
          'kept, so the alert never '
          'comes back, but no longer counted',
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('CEO 2026-12-16: Undo brings a swiped entry straight back', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await _seedSubhash(tester);
    final home = await pumpHome(tester, h);
    await openDayList(tester);
    final before = (await tester.runAsync(h.all))!.single.status;
    await tester.drag(_inDay(find.text('ARJUN SAMPLE')), const Offset(-600, 0));
    await settleHome(tester);
    expect(find.byKey(const Key('undo-toast')), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settleHome(tester);
    expect(_inDay(find.text('ARJUN SAMPLE')), findsOneWidget);
    expect((await tester.runAsync(h.all))!.single.status, before);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('CEO 2026-12-16: an ignored payment counts again from All '
      'activity → Ignored payments', (tester) async {
    await calmHome(tester);
    final h = await _seedSubhash(tester);
    final home = await pumpHome(tester, h);
    await openDayList(tester);
    await tester.drag(_inDay(find.text('ARJUN SAMPLE')), const Offset(-600, 0));
    await settleHome(tester);
    expect(find.text('ARJUN SAMPLE'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('all-activity')));
    await tester.tap(find.byKey(const Key('all-activity')));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('open-ignored')));
    await settleHome(tester);
    expect(find.text('ARJUN SAMPLE'), findsOneWidget);
    await tester.tap(find.text('Count it again'));
    await settleHome(tester);
    expect(find.byKey(const Key('ignored-none')), findsOneWidget);
    expect((await tester.runAsync(h.all))!.single.status, TxnStatus.confirmed);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a typed entry is deleted from its detail sheet', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    // Saved in the test's fake zone, next to home's own reads (a real-zone
    // write would wait forever behind them).
    final saving = home.addSpend(
      amount: const Money.rupees(80),
      accountId: 'cash',
      merchant: 'Chai',
    );
    await settleHome(tester);
    await saving;
    await openDayList(tester);
    await tester.tap(_inDay(find.text('Chai')));
    await settleHome(tester);
    expect(find.text('Typed by you'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry-remove')));
    await settleHome(tester);
    expect(find.text('Chai'), findsNothing);
    expect(await tester.runAsync(h.all), isEmpty);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('the strip shows another day; today is selected first', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(
      () => h.settings.learnAccount('hdfc:acct:1234', 'hdfc'),
    );
    h.post(
      CapturePackages.googleMessages,
      _arjun
          .replaceAll('15/12/26', '14/12/26')
          .replaceAll('ARJUN SAMPLE', 'YESTERDAY SHOP'),
      at: DateTime(2026, 12, 14, 9, 30),
    );
    await tester.runAsync(h.service.run);
    final home = await pumpHome(tester, h);

    expect(find.byKey(const Key('day-empty')), findsOneWidget);
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await settleHome(tester);
    expect(find.text('1 payment'), findsOneWidget, reason: 'collapsed');
    await openDayList(tester);
    expect(_inDay(find.text('YESTERDAY SHOP')), findsOneWidget);
    expect(find.text('MON, 14 DEC'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day-2026-12-15')));
    await settleHome(tester);
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('CEO 2026-12-20: going from today to a past day never moves '
      'the day strip, and the hidden plan chip cannot be tapped', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    var plans = 0;
    final home = await pumpHome(tester, h, onEditPlan: () async => plans++);
    final strip = find.byKey(const Key('day-strip'));
    final before = tester.getTopLeft(strip);
    expect(find.byKey(const Key('plan-chip')).hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await settleHome(tester);
    expect(find.text('MON, 14 DEC'), findsOneWidget);
    expect(
      tester.getTopLeft(strip),
      before,
      reason: 'no jump under the finger',
    );
    expect(find.byKey(const Key('plan-chip')).hitTestable(), findsNothing);

    await tester.tap(find.byKey(const Key('day-2026-12-15')));
    await settleHome(tester);
    expect(tester.getTopLeft(strip), before);
    expect(plans, 0);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('CEO 2026-12-16: changing days never drops to a spinner, '
      'and a day seen before shows at once', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(
      () => h.settings.learnAccount('hdfc:acct:1234', 'hdfc'),
    );
    h.post(
      CapturePackages.googleMessages,
      _arjun
          .replaceAll('15/12/26', '14/12/26')
          .replaceAll('ARJUN SAMPLE', 'YESTERDAY SHOP'),
      at: DateTime(2026, 12, 14, 9, 30),
    );
    await tester.runAsync(h.service.run);
    final home = await pumpHome(tester, h);

    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await tester.pump();
    expect(find.byType(QuietProgress), findsNothing, reason: 'no spinner');
    await settleHome(tester);
    expect(find.text('1 payment'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-12-15')));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await tester.pump();
    expect(find.text('1 payment'), findsOneWidget, reason: 'cached');
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('review finding 2: a swiped entry on a past day stays gone', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(
      () => h.settings.learnAccount('hdfc:acct:1234', 'hdfc'),
    );
    h.post(
      CapturePackages.googleMessages,
      _arjun
          .replaceAll('15/12/26', '14/12/26')
          .replaceAll('ARJUN SAMPLE', 'YESTERDAY SHOP'),
      at: DateTime(2026, 12, 14, 9, 30),
    );
    await tester.runAsync(h.service.run);
    final ledger = GatedLedger(h.services.transactions);
    final home = await pumpHome(tester, h, controller: homeOver(h, ledger));
    await tester.tap(find.byKey(const Key('day-2026-12-14')));
    await settleHome(tester);
    await openDayList(tester);
    expect(_inDay(find.text('YESTERDAY SHOP')), findsOneWidget);

    // Hold the write: home hides the row at once, and no reload of the
    // day may bring it back before the write lands.
    ledger.hold = true;
    await tester.drag(
      _inDay(find.text('YESTERDAY SHOP')),
      const Offset(-600, 0),
    );
    await settleHome(tester);
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    expect(tester.takeException(), isNull);
    ledger.release();
    await settleHome(tester);
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    expect(tester.takeException(), isNull);
    final t = (await tester.runAsync(h.all))!.single;
    expect(t.status, TxnStatus.ignored);
    home.dispose();
    await tester.runAsync(h.close);
  });
}
