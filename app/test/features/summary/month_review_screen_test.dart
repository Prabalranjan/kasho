// WP 1e-03 Month in review on screen: the closed December of Persona A
// with its equation to the rupee, the running month one tap away, the eye
// masking every amount, and the menu and leftover card leading here.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/amount_privacy.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/budget/cycle_close.dart';
import 'package:kasho/features/home/home_screen.dart';
import 'package:kasho/features/summary/month_review_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;
import '../../fixtures/persona_a.dart';

void main() {
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;
  Money rs(int r) => Money.rupees(r);
  final profile = KashoProfile(
    salaryDay: 5,
    expectedSalary: rs(78000),
    trackingStart: dec(5),
    firstCycleAlreadyPaid: false,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<(KashoDatabase, HomeController)> seeded(
    WidgetTester tester,
    CalendarDate today, {
    Future<void> Function(KashoServices services)? before,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.binding.setSurfaceSize(const Size(420, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    KashoHaptics.enabled = false;
    addTearDown(() => KashoHaptics.enabled = true);
    final db = (await tester.runAsync(() async => openTestDatabase()))!;
    final services = KashoServices(db);
    final home = services.home(
      profile,
      today: () => today,
      now: () => DateTime(today.year, today.month, today.day, 10),
    );
    await tester.runAsync(() async {
      for (final a in PersonaA.accounts()) {
        await services.accounts.upsert(a);
      }
      for (final c in PersonaA.fixedCosts()) {
        await services.fixedCosts.upsert(c);
      }
      await services.goals.upsert(PersonaA.savingsGoal());
      await services.settings.save(profile);
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..spendDaily(rs(1600), from: dec(5), through: jan(3))
        ..spend(rs(554), on: jan(4));
      for (final t in ledger.transactions) {
        await services.transactions.upsert(t);
      }
    });
    if (before != null) await tester.runAsync(() => before(services));
    // In the test's zone, next to the screen's own reads (home's close
    // chain started there).
    final refreshing = home.refresh();
    await settle(tester);
    await refreshing;
    return (db, home);
  }

  String amountOf(WidgetTester tester, String key) {
    final texts = tester.widgetList<Text>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
    );
    return texts.map((t) => t.data ?? '').join(' ');
  }

  testWidgets(
    'closed December reconciles on screen; the eye masks it',
    timeout: const Timeout(Duration(seconds: 90)),
    (tester) async {
      final (db, home) = await seeded(tester, jan(5));
      final privacy = AmountPrivacy(hidden: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: monthReviewPage(
            controller: home,
            privacy: privacy,
            initial: PersonaA.decCycle,
          ),
        ),
      );
      await settle(tester);

      expect(amountOf(tester, 'review-left'), contains('₹3,200'));
      expect(amountOf(tester, 'review-in'), contains('+₹78,000'));
      expect(amountOf(tester, 'review-bills'), contains('−₹14,246'));
      expect(amountOf(tester, 'review-goals'), contains('−₹12,000'));
      expect(amountOf(tester, 'review-spent'), contains('−₹48,554'));
      expect(
        tester.widget<Text>(find.byKey(const Key('review-equation'))).data,
        '₹78,000 in − ₹14,246 bills − ₹12,000 goals − ₹48,554 spent = '
        '₹3,200 left',
      );
      expect(find.text('Left at the end'), findsOneWidget);
      expect(find.byKey(const Key('review-category-other')), findsOneWidget);
      expect(find.byKey(const Key('review-line')), findsOneWidget);

      await tester.runAsync(privacy.toggle);
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const Key('review-equation'))).data,
        isNot(contains('3,200')),
      );

      // The running month is one tap away.
      await tester.tap(find.text('This month'));
      await settle(tester);
      expect(find.text('Free so far'), findsOneWidget);
      home.dispose();
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'the menu and the leftover card open it',
    timeout: const Timeout(Duration(seconds: 90)),
    (tester) async {
      final (db, home) = await seeded(tester, jan(5));
      final accounts = await tester.runAsync(
        () => KashoServices(db).accounts.all(),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: HomeScreen(
            controller: home,
            accounts: accounts!,
            privacy: AmountPrivacy(hidden: false),
          ),
        ),
      );
      await settle(tester);

      // The ₹3,200 leftover waits for a choice: its card has "See your month".
      await tester.tap(
        find.byKey(ValueKey(('see-month', PersonaA.decCycle.start))),
      );
      await settle(tester);
      expect(find.byKey(const Key('month-review-page')), findsOneWidget);
      expect(find.text('Left at the end'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('month-review-page'))))
          .pop();
      await settle(tester);

      await tester.tap(find.byKey(const Key('open-menu')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('menu-review')));
      await settle(tester);
      expect(find.byKey(const Key('month-review-page')), findsOneWidget);
      expect(find.text('Free so far'), findsOneWidget, reason: 'this month');
      home.dispose();
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'two pending leftovers each get their own card and month row',
    timeout: const Timeout(Duration(seconds: 90)),
    (tester) async {
      final nov = Cycle(start: CalendarDate(2026, 11, 5), end: dec(4));
      final (db, home) = await seeded(
        tester,
        jan(5),
        before: (services) async {
          for (final (cycle, left) in [
            (nov, rs(1000)),
            (PersonaA.decCycle, rs(3200)),
          ]) {
            await services.closes.save(
              CycleClose(cycle: cycle, leftover: left, goals: const []),
              closedOn: jan(5),
            );
          }
        },
      );
      final accounts = await tester.runAsync(
        () => KashoServices(db).accounts.all(),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: KashoTheme.dark,
          home: HomeScreen(
            controller: home,
            accounts: accounts!,
            privacy: AmountPrivacy(hidden: false),
          ),
        ),
      );
      await settle(tester);

      Finder see(Cycle c) => find.byKey(ValueKey(('see-month', c.start)));
      Finder card(Cycle c) => find.byKey(ValueKey(('leftover-card', c.start)));
      for (final c in [nov, PersonaA.decCycle]) {
        expect(see(c), findsOneWidget);
        expect(card(c), findsOneWidget);
      }
      double y(Finder f) => tester.getTopLeft(f).dy;
      expect(y(card(nov)), lessThan(y(see(nov))));
      expect(y(see(nov)), lessThan(y(card(PersonaA.decCycle))));
      expect(y(card(PersonaA.decCycle)), lessThan(y(see(PersonaA.decCycle))));
      home.dispose();
      await tester.runAsync(db.close);
    },
  );
}
