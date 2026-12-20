// UI-06 item 2: the add-entry sheet and the settings sheets keep their
// field and button above the keyboard, without scrolling, at 360×740 and
// 412×915.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/settings_controller.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:kasho/features/home/home_screen.dart';
import 'package:kasho/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../screen.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late HomeController home;
  late List<Account> accounts;

  setUpAll(loadKashoFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> prepare(WidgetTester tester) async {
    db = openTestDatabase();
    services = KashoServices(db);
    await tester.runAsync(() async {
      final profile = await completeOnboarding(
        services,
        const OnboardingAnswers(
          salaryDay: 1,
          expectedSalary: Money.rupees(78000),
          bankName: 'HDFC',
          bankBalance: Money.rupees(95000),
          salaryAlreadyArrived: true,
        ),
        today: CalendarDate(2026, 12, 1),
      );
      home = services.home(profile, today: () => CalendarDate(2026, 12, 1));
      accounts = await services.accounts.all();
    });
  }

  Widget host(WidgetBuilder sheet) => MaterialApp(
    theme: KashoTheme.dark,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () =>
                showKashoSheet<void>(context: context, builder: sheet),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  // Code review (UI-06) suspected an overflow here; it doesn't happen (the
  // sheet's ConstrainedBox is clamped to the route's room). Kept as a guard.
  testWidgets('a full-height sheet fits under a tall status bar with the '
      'keyboard open', (tester) async {
    // 800 dp tall, 48 dp status bar/notch, 300 dp keyboard.
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 800) * 3;
    tester.view.padding = const FakeViewPadding(top: 48 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 48 * 3);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        (_) => KashoSheet(
          title: 'New bill',
          expand: true,
          action: PrimaryButton(
            key: const Key('sheet-next'),
            label: 'Next',
            onPressed: () {},
          ),
          child: const Column(children: [TextField(autofocus: true)]),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final next = tester.getRect(find.byKey(const Key('sheet-next')));
    expect(next.bottom, lessThanOrEqualTo(800 - 300), reason: 'above keyboard');
    expect(
      tester.getRect(find.text('New bill')).top,
      greaterThanOrEqualTo(48),
      reason: 'below the status bar',
    );
  });

  for (final screen in Screen.all) {
    testWidgets('${screen.name}: add-entry sheet above the keyboard', (
      tester,
    ) async {
      await prepare(tester);
      screen.apply(tester);
      await tester.pumpWidget(
        host((_) => AddEntrySheet(controller: home, accounts: accounts)),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      screen.openKeyboard(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectOnScreen(tester, find.byKey(const Key('spend-amount')), screen);
      expectOnScreen(tester, find.byKey(const Key('spend-note')), screen);
      expectOnScreen(tester, find.byKey(const Key('save-spend')), screen);
      home.dispose();
      await tester.runAsync(db.close);
    });

    testWidgets('${screen.name}: settings sheets above the keyboard', (
      tester,
    ) async {
      await prepare(tester);
      screen.apply(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: SettingsScreen(
            controller: SettingsController(
              services: services,
              today: () => CalendarDate(2026, 12, 1),
              now: () => DateTime(2026, 12, 1, 9),
            ),
          ),
        ),
      );
      await settle(tester);
      for (final (category, open, field, save) in [
        ('cat-bills', 'add-bill', 'bill-name', 'save-bill'),
        ('cat-bills', 'add-yearly', 'yearly-name', 'save-yearly'),
        ('cat-accounts', 'add-account', 'account-name', 'save-account'),
        ('cat-salary', 'edit-salary', 'salary-input', null),
      ]) {
        await tester.tap(find.byKey(Key(category)));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(Key(open)),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(open)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(field)));
        screen.openKeyboard(tester);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: open);
        expectOnScreen(tester, find.byKey(Key(field)), screen, reason: open);
        expectOnScreen(
          tester,
          save == null ? find.text('Save') : find.byKey(Key(save)),
          screen,
          reason: open,
        );
        screen.closeKeyboard(tester);
        Navigator.of(tester.element(find.byKey(Key(field)))).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings-back')));
        await tester.pumpAndSettle();
      }
      home.dispose();
      await tester.runAsync(db.close);
    });
  }
}
