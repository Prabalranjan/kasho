// WP 1b-UI-07 A: every payment, paid or received, visible in one place
// (ui-direction v3 §10).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import 'home_support.dart';

/// Captures for today (a review-waiting HDFC spend, a PhonePe credit), a
/// captured spend yesterday and a typed cash spend today.
Future<CaptureHarness> _seed(WidgetTester tester) async {
  final h = await seedCaptures(tester);
  h.post(
    CapturePackages.googleMessages,
    'Sent Rs.90.00\nFrom HDFC Bank A/C *1234\nTo YESTERDAY SHOP\n'
    'On 14/12/26\nRef 600000000077\nNot You?',
    at: DateTime(2026, 12, 14, 9, 30),
  );
  await tester.runAsync(h.service.run);
  return h;
}

/// Opens All activity on the full list ("Every payment").
Future<void> _open(WidgetTester tester, {bool everyPayment = true}) async {
  await tester.tap(find.byKey(const Key('all-activity')));
  await settleHome(tester);
  expect(find.byKey(const Key('activity-screen')), findsOneWidget);
  if (!everyPayment) return;
  await tester.tap(find.text('Every payment'));
  await settleHome(tester);
}

Future<void> _pick(WidgetTester tester, Key dropdown, String option) async {
  await tester.tap(find.byKey(dropdown));
  await settleHome(tester);
  await tester.tap(find.text(option).last);
  await settleHome(tester);
}

void main() {
  testWidgets('every entry, grouped by day, newest first; waiting ones '
      'marked', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h);
    final saving = home.addSpend(
      amount: const Money.rupees(40),
      accountId: 'cash',
      merchant: 'Chai',
    );
    await settleHome(tester);
    await saving;
    await settleHome(tester);
    await _open(tester);

    final today = find.byKey(const Key('activity-day-2026-12-15'));
    final yesterday = find.byKey(const Key('activity-day-2026-12-14'));
    expect(today, findsOneWidget);
    expect(yesterday, findsOneWidget);
    expect(
      tester.getTopLeft(today).dy,
      lessThan(tester.getTopLeft(yesterday).dy),
    );
    expect(find.text('SAMPLE RESTAURANT'), findsOneWidget);
    expect(find.text('YESTERDAY SHOP'), findsOneWidget);
    expect(find.text('Chai'), findsOneWidget);
    expect(find.textContaining('Priya'), findsOneWidget);
    expect(find.text('+₹300'), findsOneWidget, reason: 'money in is listed');
    expect(find.text('Waiting for your review'), findsWidgets);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('filters: paid, received, and one account', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h);
    final saving = home.addSpend(
      amount: const Money.rupees(40),
      accountId: 'cash',
      merchant: 'Chai',
    );
    await settleHome(tester);
    await saving;
    await settleHome(tester);
    await _open(tester);

    await _pick(tester, const Key('activity-filter'), 'Received');
    expect(find.textContaining('Priya'), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsNothing);
    expect(find.text('Chai'), findsNothing);

    await _pick(tester, const Key('activity-filter'), 'Paid');
    expect(find.textContaining('Priya'), findsNothing);
    expect(find.text('SAMPLE RESTAURANT'), findsOneWidget);
    expect(find.text('Chai'), findsOneWidget);

    await _pick(tester, const Key('activity-account'), 'Cash');
    expect(find.text('Chai'), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsNothing);
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('dates: today, yesterday, any date, with totals', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h);
    await _open(tester);
    expect(find.text('YESTERDAY SHOP'), findsOneWidget);

    await _pick(tester, const Key('activity-period'), 'Today');
    expect(find.text('YESTERDAY SHOP'), findsNothing);
    expect(find.text('SAMPLE RESTAURANT'), findsOneWidget);
    expect(find.textContaining('Received ₹300'), findsOneWidget);

    await _pick(tester, const Key('activity-period'), 'Yesterday');
    expect(find.text('YESTERDAY SHOP'), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsNothing);
    expect(find.text('Paid ₹90 · Received ₹0'), findsOneWidget);

    await _pick(tester, const Key('activity-period'), 'Any date');
    expect(find.text('YESTERDAY SHOP'), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('a row opens the same line-item details', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h);
    await _open(tester);
    await tester.tap(find.text('YESTERDAY SHOP'));
    await settleHome(tester);
    expect(find.text('Paid to'), findsOneWidget);
    expect(find.text('From HDFC Bank SMS'), findsOneWidget);
    expect(find.textContaining('9:30 AM'), findsWidgets);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('amounts follow the privacy mask', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h, hidden: true);
    await _open(tester);
    expect(find.text('+₹300'), findsNothing);
    expect(find.text('−₹480'), findsNothing);
    expect(find.textContaining(amountMask), findsWidgets);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('by category first; a line opens its payments; the choice is '
      'remembered', (tester) async {
    await calmHome(tester);
    final h = await _seed(tester);
    final home = await pumpHome(tester, h);
    await _open(tester, everyPayment: false);
    expect(find.byKey(const Key('activity-groups')), findsOneWidget);
    expect(find.byKey(const Key('activity-day-2026-12-15')), findsNothing);
    final other = find.byKey(const Key('activity-group-other'));
    expect(other, findsOneWidget);
    expect(find.byKey(const Key('activity-group-in')), findsOneWidget);
    expect(find.text('SAMPLE RESTAURANT'), findsNothing);
    await tester.tap(other);
    await settleHome(tester);
    expect(find.text('SAMPLE RESTAURANT'), findsOneWidget);

    await tester.tap(find.text('Every payment'));
    await settleHome(tester);
    expect(
      await tester.runAsync(h.services.settings.activityEveryPayment),
      isTrue,
    );
    home.dispose();
    await tester.runAsync(h.close);
  });
}
