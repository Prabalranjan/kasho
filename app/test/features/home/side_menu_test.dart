// WP 1b-UI-08 item 4–5 (ui-direction v4 §4–§5): the side menu and its
// pages. Bills, goals and accounts moved here from home; yearly-bill pots
// sit with the bills, never with the goals.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/onboarding.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/goals/goal.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';
import '../../fixtures/persona_a.dart';
import 'home_support.dart';

Future<void> _open(WidgetTester tester, String row) async {
  await tester.tap(find.byKey(const Key('open-menu')));
  await settleHome(tester);
  await tester.tap(find.byKey(Key(row)));
  await settleHome(tester);
}

void main() {
  reachAndAdd();

  testWidgets('the menu lists every page, no Analytics, Home closes it', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await tester.tap(find.byKey(const Key('open-menu')));
    await settleHome(tester);
    expect(find.byKey(const Key('home-menu')), findsOneWidget);
    for (final label in [
      'Home',
      'All activity',
      'Bills & subscriptions',
      'Spend categories',
      'Goals',
      'Accounts',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const Key('home-menu')),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('Analytics'), findsNothing);
    expect(
      find.byKey(const Key('open-settings')),
      findsNothing,
      reason: 'no Settings row without a Settings page',
    );
    await tester.tap(find.byKey(const Key('menu-home')));
    await settleHome(tester);
    expect(find.byKey(const Key('home-menu')), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('All activity opens from the menu', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-activity');
    expect(find.byKey(const Key('activity-screen')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('bills: this month’s unpaid bills open their details', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(
      () => CaptureHarness.create(bills: [emi()]),
    ) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-bills');
    expect(find.byKey(const Key('bills-page')), findsOneWidget);
    expect(find.text('STILL TO PAY THIS MONTH'), findsOneWidget);
    // Once due this month, once in the Monthly bills list.
    expect(find.text('Home loan EMI'), findsNWidgets(2));
    expect(find.text('Was due 5 Dec'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bill-emi-2026-12-05')));
    await settleHome(tester);
    expect(find.text('Every month on'), findsOneWidget);
    expect(find.text('Day 5'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('bills: yearly-bill pots show here with their renewal, '
      'never on the Goals page (v4 §5)', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(() async {
      await h.services.goals.upsert(PersonaA.nyeTripGoal());
      await h.services.goals.upsert(
        Goal(
          id: '${OnboardingIds.billFundPrefix}prime',
          name: 'Prime',
          kind: GoalKind.recurring,
          priority: 2,
          createdOn: PersonaA.dec(1),
          deadline: PersonaA.dec(1).addDays(300),
          recurringAmount: const Money.rupees(125),
        ),
      );
    });
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-bills');
    expect(find.byKey(const Key('bills-none')), findsOneWidget);
    expect(find.text('SET ASIDE FOR YEARLY BILLS'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('pots-card')),
        matching: find.text('Prime'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Renews'), findsOneWidget);
    expect(find.text('NYE Trip'), findsNothing);
    Navigator.of(tester.element(find.byKey(const Key('bills-page')))).pop();
    await settleHome(tester);
    await _open(tester, 'menu-goals');
    expect(find.text('NYE Trip'), findsOneWidget);
    expect(find.text('Prime'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('bills: a yearly bill is added, changed and deleted with Undo', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-bills');
    expect(find.byKey(const Key('yearly-none')), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-yearly')));
    await settleHome(tester);
    await tester.enterText(find.byKey(const Key('yearly-name')), 'Prime');
    await tester.enterText(find.byKey(const Key('yearly-amount')), '1499');
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settleHome(tester);
    final card = find.byKey(const Key('pots-card'));
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(inCard('Prime'), findsOneWidget);
    expect(find.textContaining('Yearly bill added'), findsOneWidget);

    await tester.tap(inCard('Prime'));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('goal-edit')));
    await settleHome(tester);
    await tester.enterText(find.byKey(const Key('yearly-name')), 'Prime Max');
    await tester.tap(find.byKey(const Key('save-yearly')));
    await settleHome(tester);
    expect(inCard('Prime Max'), findsOneWidget);

    await tester.tap(inCard('Prime Max'));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('goal-delete')));
    await settleHome(tester);
    expect(card, findsNothing);
    await tester.tap(find.text('Undo'));
    await settleHome(tester);
    expect(inCard('Prime Max'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('goals: set-aside money; a surprise goal never its name', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    await tester.runAsync(() async {
      await h.services.goals.upsert(PersonaA.nyeTripGoal());
      await h.services.goals.upsert(
        PersonaA.giftGoal(name: 'Ring for Meena', createdOn: PersonaA.dec(1)),
      );
    });
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-goals');
    expect(find.byKey(const Key('goals-card')), findsOneWidget);
    expect(find.text('NYE Trip'), findsOneWidget);
    expect(find.text('Surprise'), findsOneWidget);
    expect(find.textContaining('Meena'), findsNothing);
    await tester.tap(find.text('NYE Trip'));
    await settleHome(tester);
    expect(find.text('Set aside so far'), findsOneWidget);
    expect(find.text('Target'), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('goals: + adds a goal by a date; a surprise stays hidden', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-goals');
    await tester.tap(find.byKey(const Key('add-goal')));
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('save-goal')));
    await settleHome(tester);
    expect(find.byKey(const Key('goal-error')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goal-name')), 'Goa trip');
    await tester.enterText(find.byKey(const Key('goal-amount')), '20000');
    await tester.tap(find.byKey(const Key('save-goal')));
    await settleHome(tester);
    expect(find.text('Goa trip'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-goal')));
    await settleHome(tester);
    await tester.tap(find.text('Every month'));
    await settleHome(tester);
    await tester.enterText(
      find.byKey(const Key('goal-name')),
      'Ring for Meena',
    );
    await tester.enterText(find.byKey(const Key('goal-amount')), '2000');
    await tester.tap(find.byKey(const Key('goal-surprise')));
    await tester.tap(find.byType(Switch).last);
    await settleHome(tester);
    await tester.tap(find.byKey(const Key('save-goal')));
    await settleHome(tester);
    expect(find.text('Surprise'), findsOneWidget);
    expect(find.textContaining('Meena'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('goals: an empty page says so', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-goals');
    expect(find.byKey(const Key('goals-none')), findsOneWidget);
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('accounts: balances; a tap opens that account’s activity', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-accounts');
    expect(
      find.descendant(
        of: find.byKey(const Key('account-hdfc')),
        matching: find.text('₹20,000'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('account-hdfc')));
    await settleHome(tester);
    expect(find.byKey(const Key('activity-screen')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('activity-account')),
        matching: find.text('HDFC Salary'),
      ),
      findsOneWidget,
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('accounts: hidden amounts stay masked on the page', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h, hidden: true);
    await _open(tester, 'menu-accounts');
    expect(find.text('₹20,000'), findsNothing);
    home.dispose();
    await tester.runAsync(h.close);
  });
}

// CEO 2026-12-16 items 1 and 3: the add button gets out of the way while
// scrolling; menu and eye are within reach; the right edge opens Settings.
void reachAndAdd() {
  testWidgets('Add an entry is a round + until home is scrolled to the '
      'bottom (CEO 2026-12-16)', (tester) async {
    await calmHome(tester);
    await tester.binding.setSurfaceSize(const Size(412, 640));
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    double width() =>
        tester.getSize(find.byKey(const Key('glass-button'))).width;
    expect(width(), 56, reason: 'round at the top, untouched');
    expect(find.text('Add an entry'), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
    await tester.pumpAndSettle();
    expect(width(), greaterThan(200), reason: 'full at the bottom');
    expect(find.text('Add an entry'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(width(), 56, reason: 'round again once away from the bottom');
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('menu and eye sit under the greeting, on the left', (
    tester,
  ) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    final greeting = tester.getRect(find.textContaining('Good ').first);
    final menu = tester.getRect(find.byKey(const Key('open-menu')));
    final eye = tester.getRect(find.byKey(const Key('toggle-amounts')));
    expect(menu.top, greaterThan(greeting.bottom));
    expect(menu.center.dx, lessThan(eye.center.dx));
    expect(eye.right, lessThan(200), reason: 'left side');
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('CEO 2026-12-20: edge swipes open nothing; they are only '
      'Android back', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    var opened = 0;
    final home = await pumpHome(tester, h, onOpenSettings: () => opened++);
    expect(find.byKey(const Key('settings-edge')), findsNothing);
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.flingFrom(
      Offset(size.width - 4, 400),
      const Offset(-250, 0),
      1500,
    );
    await tester.pumpAndSettle();
    await tester.flingFrom(const Offset(4, 400), const Offset(250, 0), 1500);
    await tester.pumpAndSettle();
    expect(opened, 0, reason: 'no Settings');
    expect(
      find.byKey(const Key('menu-bills')),
      findsNothing,
      reason: 'no side menu',
    );
    home.dispose();
    await tester.runAsync(h.close);
  });

  testWidgets('bills: add a monthly bill from the menu', (tester) async {
    await calmHome(tester);
    final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
    final home = await pumpHome(tester, h);
    await _open(tester, 'menu-bills');
    final add = find.byKey(const Key('add-monthly-bill'));
    await tester.scrollUntilVisible(add, 200);
    await tester.tap(add);
    await settleHome(tester);
    await tester.enterText(find.byKey(const Key('bill-name')), 'Rent');
    await tester.enterText(find.byKey(const Key('bill-max')), '15000');
    await tester.tap(find.byKey(const Key('save-bill')));
    await settleHome(tester);
    final bills = await tester.runAsync(h.services.fixedCosts.active);
    expect([for (final b in bills!) b.name], ['Rent']);
    expect(find.text('Rent'), findsWidgets);
    home.dispose();
    await tester.runAsync(h.close);
  });
}
