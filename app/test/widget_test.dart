// The whole first run on the widget level: companion setup → reveal →
// "spent today?" → home, with the real engine and an in-memory database.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_app.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:material_ui/material_ui.dart';

import 'data/support/fixtures.dart' show openTestDatabase;

/// What is left today, in the hero.
Finder _left(String rupees) => find.descendant(
  of: find.byKey(const Key('left-today')),
  matching: find.text(rupees),
);

void main() {
  late KashoDatabase db;

  setUp(() => db = openTestDatabase());

  Future<void> settle(WidgetTester tester) async {
    // Drift runs queries on real async work; let it finish, then pump.
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Waits (in real time: a slow machine needs longer) until [finder] shows.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(finder, findsWidgets);
  }

  Future<void> start(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 2600));
    // The purse breathes forever; tests run with animations removed
    // (Android's "Remove animations"), which the UI honours everywhere.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpWidget(
      KashoApp(
        openDatabase: () => db,
        today: () => CalendarDate(2026, 12, 1),
        // The first-payment guide has its own tests (first_payment_test,
        // first_payment_sheets_test); here it would cover home after setup.
        firstPaymentGuide: false,
      ),
    );
    await waitFor(tester, find.byKey(const Key('setup-continue')));
    await settle(tester);
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-continue')));
    await settle(tester);
    await tester.pumpAndSettle();
  }

  Future<void> skip(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-skip')));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.byKey(ValueKey('kasho-key-$d')).first);
      await tester.pump();
    }
  }

  /// Salary ₹78,000 on day 1 (already in), HDFC ₹95,000, no cash, card,
  /// bills or savings. Today is Dec 1: 31 days → ₹78,000 ÷ 31 = ₹2,516.
  Future<void> setUpKasho(
    WidgetTester tester, {
    String? spentToday,
    bool showAmounts = true,
  }) async {
    await start(tester);
    expect(find.text('Know what you can spend, every day.'), findsOneWidget);
    await next(tester); // welcome
    await tester.enterText(find.byKey(const Key('setup-name')), 'Asha');
    await next(tester); // name
    await skip(tester); // birthday
    await type(tester, '78000');
    await next(tester); // salary
    await next(tester); // salary day (1)
    await tester.tap(find.byKey(const Key('arrived-yes')));
    await tester.pump();
    await next(tester); // arrived
    await type(tester, '95000');
    await next(tester); // bank
    await skip(tester); // cash
    await tester.tap(find.byKey(const Key('card-no')));
    await tester.pump();
    await next(tester); // card
    await skip(tester); // bills
    await skip(tester); // savings
    await next(tester); // voice
    expect(find.text('Check the details'), findsOneWidget);
    await next(tester); // review → thinking → reveal
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('2,516'), findsWidgets, reason: 'first reveal');
    await tester.tap(find.byKey(const Key('reveal-next')));
    await tester.pumpAndSettle();
    if (spentToday == null) {
      await tester.tap(find.byKey(const Key('today-spend-none')));
    } else {
      await type(tester, spentToday);
      await tester.tap(find.byKey(const Key('today-spend-done')));
    }
    await settle(tester);
    await tester.pumpAndSettle();
    if (showAmounts) {
      // Amounts start hidden (UI-06 privacy mask); the eye shows them.
      await tester.tap(find.byKey(const Key('toggle-amounts')));
      await settle(tester);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('first run: companion setup, reveal, then home', (tester) async {
    await setUpKasho(tester);
    expect(find.byKey(const Key('allowance')), findsOneWidget);
    expect(find.text('2,516'), findsOneWidget);
    expect(_left('2,516'), findsOneWidget);
    expect(find.textContaining('Asha'), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('a rough "spent today" lands in today right away', (
    tester,
  ) async {
    await setUpKasho(tester, spentToday: '16');
    expect(
      find.text(' left of ₹2,516'),
      findsOneWidget,
      reason: 'stable for the day',
    );
    expect(_left('2,500'), findsOneWidget);
    expect(find.text('1 payment'), findsOneWidget, reason: 'collapsed day');
    await tester.tap(find.byKey(const Key('day-view')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('day-show-entries')));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('day-entries')),
        matching: find.text('Earlier today'),
      ),
      findsOneWidget,
    );
    await tester.runAsync(db.close);
  });

  testWidgets('back keeps answers; Continue waits for required ones', (
    tester,
  ) async {
    await start(tester);
    await next(tester); // welcome
    await next(tester); // name (none)
    await skip(tester); // birthday
    await tester.tap(find.byKey(const Key('setup-continue')));
    await tester.pumpAndSettle();
    expect(
      find.text('Monthly salary'),
      findsOneWidget,
      reason: 'no salary yet: Continue does nothing',
    );
    await type(tester, '50000');
    await next(tester);
    await tester.tap(find.byKey(const Key('setup-back')));
    await tester.pumpAndSettle();
    expect(find.textContaining('50,000'), findsWidgets, reason: 'value kept');
    await tester.runAsync(db.close);
  });

  testWidgets('amounts are hidden by default and the choice is kept', (
    tester,
  ) async {
    await setUpKasho(tester, showAmounts: false);
    expect(find.text('2,516'), findsNothing);
    expect(find.textContaining('2,516'), findsNothing, reason: 'no leaks');
    expect(_left('2,516'), findsNothing);
    // Press and hold peeks without changing the choice.
    final hold = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('allowance'))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('2,516'), findsOneWidget, reason: 'peek');
    await hold.up();
    await tester.pumpAndSettle();
    expect(find.text('2,516'), findsNothing);
    await tester.tap(find.byKey(const Key('toggle-amounts')));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(_left('2,516'), findsOneWidget);
    expect(
      await tester.runAsync(() => KashoServices(db).settings.hideAmounts()),
      isFalse,
      reason: 'remembered',
    );
    await tester.runAsync(db.close);
  });

  testWidgets('add spend from home updates left today', (tester) async {
    await setUpKasho(tester);
    await tester.tap(find.byKey(const Key('add-spend')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('spend-amount')), '516');
    await tester.tap(find.byKey(const Key('save-spend')));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(_left('2,000'), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('settings: a credit card sets its debt aside', (tester) async {
    await setUpKasho(tester);
    await tester.tap(find.byKey(const Key('open-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cat-accounts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-account')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'HDFC Card');
    await tester.enterText(find.byKey(const Key('account-balance')), '3100');
    await tester.tap(find.byKey(const Key('save-account')));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-back')));
    await settle(tester);
    await tester.pumpAndSettle();
    // 78,000 − 3,100 = 74,900 free this month; today's number stays fixed.
    expect(find.text('₹74,900'), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('settings: light, dark or system is applied and kept '
      '(v3 §11)', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await setUpKasho(tester);
    Color bg() => KashoTokens.of(tester.element(find.byType(Scaffold).last)).bg;
    expect(bg(), KashoTokens.dark.bg, reason: 'system, on a dark phone');
    SystemUiOverlayStyle bars() => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byKey(const Key('system-bars')),
        )
        .value;
    expect(bars().statusBarIconBrightness, Brightness.light);
    await tester.tap(find.byKey(const Key('open-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cat-look')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('appearance')));
    await tester.tap(find.text('Light'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(bg(), KashoTokens.light.bg);
    // Review finding 8: dark status-bar icons on the light theme, even on
    // a dark phone; the navigation bar takes the background colour.
    expect(bars().statusBarIconBrightness, Brightness.dark);
    expect(bars().systemNavigationBarIconBrightness, Brightness.dark);
    expect(bars().systemNavigationBarColor, KashoTokens.light.bg);
    expect(
      await tester.runAsync(() => KashoServices(db).settings.appearance()),
      AppearanceMode.light,
    );
    await tester.tap(find.text('System'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(bg(), KashoTokens.dark.bg);
    expect(bars().statusBarIconBrightness, Brightness.light);
    await tester.runAsync(db.close);
  });

  testWidgets('double-tapping Done records today once; balance stays real', (
    tester,
  ) async {
    await start(tester);
    await next(tester);
    await next(tester);
    await skip(tester);
    await type(tester, '78000');
    await next(tester);
    await next(tester);
    await tester.tap(find.byKey(const Key('arrived-yes')));
    await tester.pump();
    await next(tester);
    await type(tester, '95000');
    await next(tester);
    await skip(tester);
    await tester.tap(find.byKey(const Key('card-no')));
    await tester.pump();
    await next(tester);
    await skip(tester);
    await skip(tester);
    await next(tester);
    await next(tester);
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reveal-next')));
    await tester.pumpAndSettle();
    await type(tester, '16');
    await tester.tap(find.byKey(const Key('today-spend-done')));
    await tester.tap(
      find.byKey(const Key('today-spend-done')),
      warnIfMissed: false,
    );
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggle-amounts')));
    await tester.pumpAndSettle();
    expect(_left('2,500'), findsOneWidget, reason: 'once');
    final balances = await tester.runAsync(
      () => DriftAccountRepository(db).balancesAt(CalendarDate(2026, 12, 2)),
    );
    expect(
      balances!['bank-main'],
      const Money.rupees(95000),
      reason: 'the entered balance was already after today',
    );
    await tester.runAsync(db.close);
  });
}
