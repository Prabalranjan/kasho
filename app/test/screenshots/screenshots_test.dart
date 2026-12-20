// Renders the key screens to PNG for design review (UI-06 self-check).
//
// Skipped unless KASHO_SHOTS names an output folder:
//   KASHO_SHOTS=/path/to/dir bash tool/locked.sh flutter test test/screenshots
//
// Uses the real bundled fonts, at 412×915 dp (S26 Ultra), dark and light.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/kasho_app.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/features/onboarding/companion/companion_setup.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../features/screen.dart';

final _out = Platform.environment['KASHO_SHOTS'];
const _shotKey = Key('shot');

void main() {
  setUpAll(loadKashoFonts);

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_shotKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_out/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
    });
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup-continue')));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.byKey(ValueKey('kasho-key-$d')).first);
      await tester.pump();
    }
  }

  for (final (mode, theme) in [
    ('dark', KashoTheme.dark),
    ('light', KashoTheme.light),
  ]) {
    testWidgets('$mode: setup', skip: _out == null, (tester) async {
      final db = openTestDatabase();
      Screen.s26.apply(tester);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _shotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: CompanionSetup(
              services: KashoServices(db),
              today: () => CalendarDate(2026, 12, 1),
              onDone: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '$mode-01-welcome');
      await next(tester);
      await tester.enterText(find.byKey(const Key('setup-name')), 'Asha');
      await shot(tester, '$mode-02-name');
      Screen.s26.openKeyboard(tester);
      await shot(tester, '$mode-03-name-keyboard');
      Screen.s26.closeKeyboard(tester);
      await next(tester);
      await shot(tester, '$mode-04-birthday');
      await tester.tap(find.byKey(const Key('setup-skip')));
      await tester.pumpAndSettle();
      await type(tester, '78000');
      await shot(tester, '$mode-05-salary');
      await next(tester);
      await shot(tester, '$mode-06-salary-day');
      await next(tester);
      await tester.tap(find.byKey(const Key('arrived-yes')));
      await tester.pump();
      await shot(tester, '$mode-07-arrived');
      await next(tester);
      await type(tester, '95000');
      await shot(tester, '$mode-08-bank');
      await next(tester);
      await next(tester); // cash
      await tester.tap(find.byKey(const Key('card-no')));
      await tester.pump();
      await next(tester);
      await shot(tester, '$mode-09-bills');
      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await type(tester, '18000');
      await shot(tester, '$mode-10-bill-sheet-amount');
      await tester.tap(find.text('Varies'));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-11-bill-sheet-varies');
      Navigator.of(tester.element(find.text('Varies'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setup-skip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setup-skip'))); // savings
      await tester.pumpAndSettle();
      await shot(tester, '$mode-12-voice');
      await next(tester);
      await shot(tester, '$mode-13-review');
      await tester.tap(find.byKey(const Key('setup-continue')));
      await settle(tester);
      await shot(tester, '$mode-14-reveal');
      await tester.runAsync(db.close);
    });

    testWidgets('$mode: home', skip: _out == null, (tester) async {
      final db = openTestDatabase();
      final services = KashoServices(db);
      await tester.runAsync(() async {
        final profile = await completeOnboarding(
          services,
          const OnboardingAnswers(
            salaryDay: 1,
            expectedSalary: Money.rupees(78000),
            bankName: 'HDFC',
            bankBalance: Money.rupees(95000),
            salaryAlreadyArrived: true,
            displayName: 'Asha',
            bills: [
              BillAnswer(
                name: 'Rent',
                maxAmount: Money.rupees(18000),
                dueDay: 5,
              ),
            ],
          ),
          today: CalendarDate(2026, 12, 1),
        );
        final home = services.home(
          profile,
          today: () => CalendarDate(2026, 12, 1),
          now: () => DateTime(2026, 12, 1, 13),
        );
        await home.refresh();
        await home.addSpend(
          amount: const Money.rupees(240),
          accountId: OnboardingIds.bank,
          merchant: 'Swiggy',
        );
        await home.addSpend(
          amount: const Money.rupees(60),
          accountId: OnboardingIds.bank,
          merchant: 'Auto',
        );
        home.dispose();
      });
      Screen.s26.apply(tester);
      tester.platformDispatcher.platformBrightnessTestValue = mode == 'dark'
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _shotKey,
          child: KashoApp(
            openDatabase: () => db,
            today: () => CalendarDate(2026, 12, 1),
          ),
        ),
      );
      await settle(tester);
      await shot(tester, '$mode-20-home-hidden');
      await tester.tap(find.byKey(const Key('toggle-amounts')));
      await settle(tester);
      await shot(tester, '$mode-21-home-shown');
      // v3 interactive home (WP 1b-UI-07).
      Future<void> close(Finder inSheet) async {
        Navigator.of(tester.element(inSheet)).pop();
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('balance-line')));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-21b-balance');
      await close(find.byKey(const Key('balance-all')));
      await tester.tap(find.byKey(const Key('allowance')));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-24-breakdown');
      await close(find.byKey(const Key('breakdown-allowance')));
      await tester.ensureVisible(find.byKey(const Key('day-summary')));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-25-day');
      await tester.tap(find.byKey(const Key('day-view')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('day-stats')));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-25b-day-stats');
      await tester.ensureVisible(find.byKey(const Key('day-show-entries')));
      await tester.tap(find.byKey(const Key('day-show-entries')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Swiggy').last);
      await tester.pumpAndSettle();
      await shot(tester, '$mode-25c-day-list');
      await tester.tap(find.text('Swiggy').last);
      await tester.pumpAndSettle();
      await shot(tester, '$mode-26-entry-detail');
      await close(find.byKey(const Key('entry-amount')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('week-card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await shot(tester, '$mode-27-cards');
      await tester.ensureVisible(find.byKey(const Key('all-activity')));
      await tester.tap(find.byKey(const Key('all-activity')));
      await settle(tester);
      await shot(tester, '$mode-28-activity');
      Navigator.of(tester.element(find.byKey(const Key('activity-screen'))))
          .pop();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      // v4 side menu and its pages (WP 1b-UI-08).
      for (final (key, name, page) in [
        ('menu-bills', '30-bills', 'bills-page'),
        ('menu-categories', '34-categories', 'categories-page'),
        ('menu-goals', '31-goals', 'goals-page'),
        ('menu-accounts', '32-accounts', 'accounts-page'),
      ]) {
        await tester.tap(find.byKey(const Key('open-menu')));
        await tester.pumpAndSettle();
        if (key == 'menu-bills') await shot(tester, '$mode-29-menu');
        await tester.tap(find.byKey(Key(key)));
        await settle(tester);
        await shot(tester, '$mode-$name');
        if (key == 'menu-accounts') {
          await tester.tap(find.byKey(const Key('edit-account-bank-main')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const Key('balance-amount')),
            '90000',
          );
          await tester.pumpAndSettle();
          await shot(tester, '$mode-33-edit-balance');
          await close(find.byKey(const Key('balance-amount')));
        }
        Navigator.of(tester.element(find.byKey(Key(page)))).pop();
        await tester.pumpAndSettle();
      }
      // Collapsed to a circle at the right, so not the widget's centre.
      await tester.tapAt(
        tester.getBottomRight(find.byKey(const Key('add-spend'))) -
            const Offset(28, 28),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('spend-amount')), '120');
      Screen.s26.openKeyboard(tester);
      await shot(tester, '$mode-22-add-entry-keyboard');
      Screen.s26.closeKeyboard(tester);
      Navigator.of(tester.element(find.byKey(const Key('spend-amount')))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-settings')));
      await settle(tester);
      await shot(tester, '$mode-23-settings');
      await tester.tap(find.byKey(const Key('cat-bills')));
      await tester.pumpAndSettle();
      await shot(tester, '$mode-23b-settings-bills');
      await tester.tap(find.byKey(const Key('settings-back')));
      await tester.pumpAndSettle();
      await tester.runAsync(db.close);
    });
  }
}
