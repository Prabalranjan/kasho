// ui-direction v4 §6 and CEO 2026-12-16 item 4: Settings is a list of
// categories, each its own page; its eye hides every amount; yearly bills
// are edited there.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/amount_privacy.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/settings_controller.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/persona/rupee_format.dart';
import 'package:kasho/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../screen.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late AmountPrivacy privacy;
  final today = CalendarDate(2026, 12, 14);

  setUpAll(loadKashoFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  HomeController? home;

  Future<void> open(
    WidgetTester tester, {
    bool reset = false,
    bool withHome = false,
    CalendarDate? on,
  }) async {
    final day = on ?? today;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(412, 915) * 3;
    addTearDown(tester.view.reset);
    db = openTestDatabase();
    services = KashoServices(db);
    privacy = AmountPrivacy(hidden: false);
    final profile = await tester.runAsync(
      () => completeOnboarding(
        services,
        const OnboardingAnswers(
          salaryDay: 5,
          expectedSalary: Money.rupees(78000),
          bankName: 'HDFC',
          bankBalance: Money.rupees(70000),
          salaryAlreadyArrived: true,
          bills: [
            BillAnswer(
              name: 'Prime',
              maxAmount: Money.rupees(1499),
              dueDay: 10,
              frequency: BillFrequency.yearly,
              renewalMonth: 3,
            ),
          ],
        ),
        today: today,
      ),
    );
    home = null;
    if (withHome) {
      final h = services.home(
        profile!,
        today: () => day,
        now: () => DateTime(2026, 12, 14, 9),
      );
      await tester.runAsync(h.refresh);
      home = h;
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: KashoTheme.dark,
        home: SettingsScreen(
          controller: SettingsController(
            services: services,
            today: () => day,
            now: () => DateTime(2026, 12, 14, 9),
            home: home,
          ),
          privacy: privacy,
          onReset: reset ? () {} : null,
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('a list of categories; each opens its page; back returns', (
    tester,
  ) async {
    await open(tester, reset: true);
    for (final label in [
      'Salary & pay',
      'Security',
      'Bills & subscriptions',
      'Accounts & cards',
      'Automatic tracking',
      'Appearance & privacy',
      'Voice & language',
      'Data',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byKey(const Key('edit-salary')), findsNothing);

    await tester.tap(find.byKey(const Key('cat-salary')));
    await settle(tester);
    expect(find.byKey(const Key('edit-salary')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('settings-title'))).data,
      'Salary & pay',
    );
    await tester.tap(find.byKey(const Key('settings-back')));
    await settle(tester);
    expect(find.byKey(const Key('cat-salary')), findsOneWidget);

    // System back closes the page too, not the screen.
    await tester.tap(find.byKey(const Key('cat-data')));
    await settle(tester);
    expect(find.byKey(const Key('reset-kasho')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const Key('cat-data')), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('the eye hides the salary and every amount', (tester) async {
    await open(tester);
    expect(find.textContaining('₹78,000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-eye')));
    await settle(tester);
    expect(privacy.hidden, isTrue);
    expect(find.textContaining('₹78,000'), findsNothing);
    await tester.tap(find.byKey(const Key('cat-bills')));
    await settle(tester);
    expect(find.text('Prime'), findsOneWidget);
    expect(find.textContaining('1,499'), findsNothing);
    await tester.runAsync(db.close);
  });

  testWidgets('yearly bills: listed, changed and added', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('cat-bills')));
    await settle(tester);
    expect(find.text('YEARLY BILLS'), findsOneWidget);
    expect(find.text('Renews 10 Mar 2027'), findsOneWidget);
    expect(find.text('₹1,499'), findsOneWidget);

    await tester.tap(find.text('Prime'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('yearly-amount')), '1799');
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settle(tester);
    expect(find.text('₹1,799'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('add-yearly')));
    await tester.tap(find.byKey(const Key('add-yearly')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('yearly-name')), 'Insurance');
    await tester.enterText(find.byKey(const Key('yearly-amount')), '12000');
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settle(tester);
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('Renews 14 Jan 2027'), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('a yearly bill needs a name and an amount', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('cat-bills')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('add-yearly')));
    await tester.tap(find.byKey(const Key('add-yearly')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settle(tester);
    expect(find.text('Name this bill, e.g. Prime'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('yearly-name')), 'Gym');
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settle(tester);
    expect(find.text('Enter the amount, e.g. 1499'), findsOneWidget);
    await tester.runAsync(db.close);
  });

  testWidgets('search finds a setting by everyday words, and the user’s own '
      'bills', (tester) async {
    await open(tester);
    Future<void> type(String q) async {
      await tester.enterText(find.byKey(const Key('settings-search')), q);
      await settle(tester);
    }

    await type('theme');
    expect(find.byKey(const Key('found-0')), findsNothing, reason: 'no hook');
    expect(find.byKey(const Key('settings-none')), findsOneWidget);
    await type('NOTIF');
    expect(find.text('Automatic tracking'), findsWidgets);
    await type('lock');
    expect(find.text('Secure app'), findsWidgets);
    expect(find.text('Security'), findsWidgets, reason: 'its page');
    await type('backup');
    expect(find.text('Back up now'), findsOneWidget);
    expect(find.text('Security'), findsWidgets);
    await type('prime');
    expect(find.text('Prime'), findsOneWidget);
    expect(find.byKey(const Key('cat-bills')), findsNothing);
    await tester.tap(find.text('Prime'));
    await settle(tester);
    expect(find.byKey(const Key('add-yearly')), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-back')));
    await settle(tester);
    await type('');
    expect(find.byKey(const Key('cat-bills')), findsOneWidget);
    await tester.runAsync(db.close);
  });

  // WP 1e-01 (B-63, ADR-0005 amendment): setup on Dec 14 is mid-cycle;
  // Dec 15 is in the first month and after the setup day.
  Money? limitNow() => switch (home?.state) {
    HomeReady(:final snapshot) => snapshot.day.allowance,
    _ => null,
  };

  Future<void> addAccountSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('cat-accounts')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('add-account')));
    await tester.tap(find.byKey(const Key('add-account')));
    await settle(tester);
    await tester.tap(find.text('Bank'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('account-name')), 'Savings');
    await tester.enterText(find.byKey(const Key('account-balance')), '10000');
    await settle(tester);
  }

  testWidgets('first month: the moved-in question, capped at the balance, '
      'and the message says how today moved', (tester) async {
    await open(tester, withHome: true, on: CalendarDate(2026, 12, 15));
    final before = limitNow()!;
    await addAccountSheet(tester);
    expect(
      find.text(
        'Did any of this money come from your other accounts since you '
        'started Kasho?',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('moved-in')), '12000');
    await tester.tap(find.byKey(const Key('save-account')));
    await settle(tester);
    expect(find.text('That is more than the balance'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('moved-in')), '4000');
    await tester.tap(find.byKey(const Key('save-account')));
    await settle(tester);
    final moved = await tester.runAsync(services.settings.firstMonthMovedIn);
    expect(moved!.values.single, const Money.rupees(4000));
    final after = limitNow()!;
    expect(after > before, isTrue, reason: '₹6,000 more to spend');
    expect(
      find.text(
        'Savings added. Today’s limit is now ${formatRupees(after)} '
        '(was ${formatRupees(before)})',
      ),
      findsOneWidget,
    );
    home!.dispose();
    await tester.runAsync(db.close);
  });

  testWidgets('kept out of daily spending: no moved-in question', (
    tester,
  ) async {
    await open(tester, on: CalendarDate(2026, 12, 15));
    await addAccountSheet(tester);
    await tester.tap(find.byKey(const Key('account-spending')));
    await settle(tester);
    expect(find.byKey(const Key('moved-in')), findsNothing);
    await tester.runAsync(db.close);
  });

  testWidgets('on the setup day a new account is part of setup: no '
      'moved-in question (review of WP 1e-01)', (tester) async {
    await open(tester);
    await addAccountSheet(tester);
    expect(find.byKey(const Key('moved-in')), findsNothing);
    await tester.runAsync(db.close);
  });
}
