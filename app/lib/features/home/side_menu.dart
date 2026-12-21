/// The side menu and its pages (ui-direction v4 §4): Home, All activity,
/// Bills & subscriptions, Goals, Accounts and Settings. Each page is a
/// real screen over the home snapshot, reusing the v3 cards and sheets;
/// there is no Analytics entry and no placeholder.
library;

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/budget_input_assembler.dart' show asksMovedIn;
import '../../app/goal_capacity.dart';
import '../../app/goals_editor.dart';
import '../../app/home_controller.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/categories/spend_categories.dart';
import '../../domain/goals/goal.dart';
import '../../domain/ledger/ledger.dart';
import '../common/components/components.dart';
import '../common/components/pop_message.dart';
import '../common/yearly_sheet.dart';
import '../goals/goal_sheet.dart';
import 'account_sheet.dart';
import 'home_cards.dart';
import 'home_sheets.dart';
import 'limit_text.dart';
import 'monthly_bills_card.dart';

/// Where the menu leads.
enum MenuDestination {
  /// Closes the menu.
  home('Home', LucideIcons300.house, Key('menu-home')),

  /// Every payment ([openActivity]).
  activity('All activity', LucideIcons300.listOrdered, Key('menu-activity')),

  /// Monthly bills and the yearly-bill pots.
  bills(
    'Bills & subscriptions',
    LucideIcons300.calendarClock,
    Key('menu-bills'),
  ),

  /// What the money goes on, by payee (CEO 2026-12-18).
  categories('Spend categories', LucideIcons300.tag, Key('menu-categories')),

  /// Each month's story in numbers (WP 1e-03).
  review('Month in review', LucideIcons300.calendarRange, Key('menu-review')),

  /// Savings goals only.
  goals('Goals', LucideIcons300.target, Key('menu-goals')),

  /// Balances per account.
  accounts('Accounts', LucideIcons300.landmark, Key('menu-accounts')),

  /// Settings by category (v4 §6).
  settings('Settings', LucideIcons300.settings, Key('open-settings'));

  const MenuDestination(this.label, this.icon, this.rowKey);

  /// Row text.
  final String label;

  /// Row icon.
  final IconData icon;

  /// Row key (Settings keeps the old `open-settings` key).
  final Key rowKey;
}

/// The glass drawer. [onSelect] gets the chosen destination after the
/// drawer has closed; Settings is left out when [showSettings] is false.
class HomeMenu extends StatelessWidget {
  /// Creates the menu.
  const HomeMenu({
    required this.onSelect,
    this.showSettings = true,
    this.toCategorise = 0,
    super.key,
  });

  /// Regular payees without a category: a small count beside the row.
  final int toCategorise;

  /// Called with the chosen row.
  final ValueChanged<MenuDestination> onSelect;

  /// Whether the Settings row shows.
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Drawer(
      key: const Key('home-menu'),
      backgroundColor: const Color(0x00000000),
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: KashoTokens.glassBlur,
            sigmaY: KashoTokens.glassBlur,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.glassFillStrong,
              border: Border(right: BorderSide(color: t.glassEdge)),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: KashoTokens.s4),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      KashoTokens.gutter,
                      KashoTokens.s2,
                      KashoTokens.gutter,
                      KashoTokens.s4,
                    ),
                    child: Text(
                      'Kasho',
                      style: KashoType.title.copyWith(color: t.textPrimary),
                    ),
                  ),
                  for (final d in MenuDestination.values)
                    if (d != MenuDestination.settings || showSettings)
                      _MenuRow(
                        destination: d,
                        count: d == MenuDestination.categories
                            ? toCategorise
                            : 0,
                        onTap: () {
                          Navigator.of(context).pop();
                          onSelect(d);
                        },
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.destination,
    required this.onTap,
    this.count = 0,
  });

  final MenuDestination destination;

  /// Things waiting there; none shown for 0.
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      label: count == 0
          ? destination.label
          : '${destination.label}, $count waiting',
      excludeSemantics: true,
      child: Pressable(
        key: destination.rowKey,
        onTap: onTap,
        haptic: KashoHaptic.light,
        scale: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.gutter,
            vertical: KashoTokens.s4,
          ),
          child: Row(
            children: [
              Icon(destination.icon, size: 20, color: t.textSecondary),
              const SizedBox(width: KashoTokens.s4),
              Expanded(
                child: Text(
                  destination.label,
                  style: KashoType.body.copyWith(color: t.textPrimary),
                ),
              ),
              if (count > 0)
                Container(
                  key: const Key('menu-count'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: KashoTokens.s2,
                    vertical: KashoTokens.s1,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(KashoTokens.rPill),
                    border: Border.all(color: t.accent),
                  ),
                  child: Text(
                    '$count',
                    style: KashoType.caption.copyWith(color: t.accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A side-menu page: back, title, the amount eye, and [content]'s cards
/// over the live home snapshot (a quiet progress while home loads).
class MenuPage extends StatelessWidget {
  /// Creates the page.
  const MenuPage({
    required this.title,
    required this.controller,
    required this.privacy,
    required this.content,
    super.key,
  });

  /// Page title.
  final String title;

  /// Home state; the page follows its changes.
  final HomeController controller;

  /// The amount mask, shared with home.
  final AmountPrivacy privacy;

  /// The page's content for a snapshot.
  final List<Widget> Function(BuildContext, HomeSnapshot) content;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, privacy]),
    builder: (context, _) {
      final t = KashoTokens.of(context);
      final state = controller.state;
      return Scaffold(
        backgroundColor: t.bg,
        body: GlassBackdrop(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    KashoTokens.s2,
                    KashoTokens.s2,
                    KashoTokens.gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      KashoIconButton(
                        icon: LucideIcons300.arrowLeft,
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: KashoTokens.s2),
                      Expanded(
                        child: Text(
                          title,
                          style: KashoType.title.copyWith(color: t.textPrimary),
                        ),
                      ),
                      KashoIconButton(
                        icon: privacy.hidden
                            ? LucideIcons300.eyeOff
                            : LucideIcons300.eye,
                        tooltip: privacy.hidden
                            ? 'Show amounts'
                            : 'Hide amounts',
                        onPressed: () {
                          KashoHaptics.play(KashoHaptic.light);
                          privacy.toggle();
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch (state) {
                    HomeReady(:final snapshot) => ListView(
                      padding: const EdgeInsets.fromLTRB(
                        KashoTokens.gutter,
                        KashoTokens.s4,
                        KashoTokens.gutter,
                        KashoTokens.s8,
                      ),
                      children: [
                        for (final (i, w) in content(context, snapshot).indexed)
                          Padding(
                            padding: EdgeInsets.only(
                              top: i == 0 ? 0 : KashoTokens.s6,
                            ),
                            child: w,
                          ),
                      ],
                    ),
                    _ => const Center(
                      child: SizedBox(width: 96, child: QuietProgress()),
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// A quiet line for a page with nothing to show yet.
class _Empty extends StatelessWidget {
  const _Empty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: KashoType.body.copyWith(
      color: KashoTokens.of(context).textSecondary,
    ),
  );
}

GoalsEditor _editorOf(HomeController controller) => GoalsEditor(
  goals: controller.goals,
  today: controller.today,
  now: controller.now,
  snapshots: controller.snapshots,
);

/// Runs a goal or yearly-bill change, refreshes home and says how it moved
/// today's limit (CEO 2026-12-16). [undo] adds an Undo action, which says
/// [restored].
Future<void> _changeGoal(
  BuildContext context,
  HomeController controller,
  AmountPrivacy privacy,
  String done,
  Future<void> Function() op, {
  required String restored,
  Future<void> Function()? undo,
}) async {
  Money? allowanceOf() => switch (controller.state) {
    HomeReady(:final snapshot) => snapshot.day.allowance,
    _ => null,
  };
  final before = allowanceOf();
  try {
    await op();
    await controller.refresh();
    final after = allowanceOf();
    if (!context.mounted) return;
    final text = limitMovedText(
      done: done,
      before: before,
      after: after,
      plan: switch (controller.state) {
        HomeReady(:final snapshot) => snapshot.plan,
        _ => null,
      },
      hidden: privacy.hidden,
    );
    showPopMessage(
      context,
      text,
      actionLabel: undo == null ? null : 'Undo',
      onAction: undo == null
          ? null
          : () => _changeGoal(
              context,
              controller,
              privacy,
              restored,
              undo,
              restored: restored,
            ),
    );
  } on Object catch (e) {
    debugPrint('Goal change failed: ${e.runtimeType}');
    if (context.mounted) {
      showPopMessage(context, 'Couldn’t save that. Try again.');
    }
  }
}

/// Bills & subscriptions (v4 §4–§5): this month's unpaid bills, every
/// monthly bill with "Add a monthly bill" (CEO 2026-12-18), then the
/// monthly pots set aside for quarterly and yearly bills, with progress
/// and renewal. Pots are never shown as goals.
Widget billsPage({
  required HomeController controller,
  required AmountPrivacy privacy,
}) => MenuPage(
  key: const Key('bills-page'),
  title: 'Bills & subscriptions',
  controller: controller,
  privacy: privacy,
  content: (context, s) {
    void openBill(BillDue b) => showKashoSheet<void>(
      context: context,
      builder: (_) => BillDetailSheet(bill: b, hidden: privacy.hidden),
    );
    final editor = _editorOf(controller);
    Future<void> change(
      String done,
      Future<void> Function() op, {
      Future<void> Function()? undo,
    }) => _changeGoal(
      context,
      controller,
      privacy,
      done,
      op,
      undo: undo,
      restored: 'Yearly bill restored',
    );
    Future<void> editYearly([Goal? pot]) async {
      final form = await showKashoSheet<YearlyForm>(
        context: context,
        builder: (_) => YearlySheet(pot: pot, today: controller.today()),
      );
      if (form == null) return;
      await change(
        pot == null ? 'Yearly bill added' : 'Yearly bill updated',
        () => editor.saveYearlyBill(
          id: pot?.id,
          name: form.name,
          amount: form.amount,
          renewsOn: form.renewsOn,
        ),
      );
    }

    void openPot(GoalStanding g) => showKashoSheet<void>(
      context: context,
      builder: (sheet) => GoalDetailSheet(
        goal: g,
        hidden: privacy.hidden,
        onEdit: () {
          Navigator.pop(sheet);
          unawaited(editYearly(g.goal));
        },
        onDelete: () {
          Navigator.pop(sheet);
          unawaited(
            change(
              'Yearly bill deleted',
              () => editor.remove(g.goal),
              undo: () => editor.restore(g.goal),
            ),
          );
        },
      ),
    );
    return [
      if (s.billsDue.isEmpty)
        const _Empty('Nothing left to pay this month.', key: Key('bills-none'))
      else
        BillsCard(
          bills: s.billsDue,
          today: s.today,
          hidden: privacy.hidden,
          title: 'Still to pay this month',
          onOpen: openBill,
        ),
      MonthlyBillsCard(controller: controller, hidden: privacy.hidden),
      if (s.billPots.isEmpty)
        const HomeCard(
          key: Key('yearly-none'),
          title: 'Yearly bills',
          child: _Empty(
            'Prime, insurance, school fees: add one and Kasho sets a little '
            'aside every month.',
          ),
        )
      else
        GoalsCard(
          goals: s.billPots,
          hidden: privacy.hidden,
          title: 'Set aside for yearly bills',
          cardKey: const Key('pots-card'),
          onOpen: openPot,
        ),
      GlassButton(
        key: const Key('add-yearly'),
        icon: LucideIcons300.plus,
        label: 'Add a yearly bill',
        onPressed: editYearly,
      ),
    ];
  },
);

/// Goals (v4 §4): savings goals only, by their public name (D13), and
/// "Add a goal" (CEO 2026-12-16 item 7).
Widget goalsPage({
  required HomeController controller,
  required AmountPrivacy privacy,
}) => MenuPage(
  key: const Key('goals-page'),
  title: 'Goals',
  controller: controller,
  privacy: privacy,
  content: (context, s) {
    final editor = _editorOf(controller);
    Future<void> change(
      String done,
      Future<void> Function() op, {
      Future<void> Function()? undo,
    }) => _changeGoal(
      context,
      controller,
      privacy,
      done,
      op,
      undo: undo,
      restored: 'Goal restored',
    );

    // B-07 warn and allow: the sheet shows what the goal does to today.
    Future<GoalCapacity> capacityFor({Goal? editing}) async => GoalCapacity.of(
      s.budget,
      today: controller.today(),
      limitNow: s.day.allowance,
      preview: await controller.goalLimitPreview(),
      editing: editing,
    );

    Future<void> add() async {
      final capacity = await capacityFor();
      if (!context.mounted) return;
      final form = await showKashoSheet<GoalForm>(
        context: context,
        builder: (_) =>
            GoalSheet(today: controller.today(), capacity: capacity),
      );
      if (form == null) return;
      await change(
        'Goal added',
        () => editor.addGoal(
          name: form.name,
          amount: form.amount,
          deadline: form.deadline,
          surprise: form.surprise,
        ),
      );
    }

    Future<void> edit(Goal goal) async {
      final amount = goal.deadline == null
          ? goal.recurringAmount
          : (goal.targetMax ?? goal.targetMin);
      // B-07: the room it has leaves its own need out.
      final capacity = await capacityFor(editing: goal);
      if (!context.mounted) return;
      final form = await showKashoSheet<GoalForm>(
        context: context,
        builder: (_) => GoalSheet(
          today: controller.today(),
          capacity: capacity,
          initial: GoalForm(
            name: goal.name,
            amount: amount ?? Money.zero,
            deadline: goal.deadline,
            surprise: goal.isSurprise,
          ),
        ),
      );
      if (form == null) return;
      await change(
        'Goal updated',
        () => editor.updateGoal(
          goal,
          name: form.name,
          amount: form.amount,
          deadline: form.deadline,
          surprise: form.surprise,
        ),
      );
    }

    Future<void> delete(Goal goal) => change(
      'Goal deleted',
      () => editor.remove(goal),
      undo: () => editor.restore(goal),
    );

    return [
      if (s.savingsGoals.isEmpty)
        const _Empty('No savings goals yet.', key: Key('goals-none'))
      else
        GoalsCard(
          goals: s.savingsGoals,
          hidden: privacy.hidden,
          title: 'Saving towards',
          onOpen: (g) => showKashoSheet<void>(
            context: context,
            builder: (sheet) => GoalDetailSheet(
              goal: g,
              hidden: privacy.hidden,
              onEdit: () {
                Navigator.pop(sheet);
                unawaited(edit(g.goal));
              },
              onDelete: () {
                Navigator.pop(sheet);
                unawaited(delete(g.goal));
              },
            ),
          ),
        ),
      GlassButton(
        key: const Key('add-goal'),
        icon: LucideIcons300.plus,
        label: 'Add a goal',
        onPressed: add,
      ),
    ];
  },
);

/// Accounts (v4 §4): tracked balances; a tap opens that account's
/// activity.
Widget accountsPage({
  required HomeController controller,
  required AmountPrivacy privacy,
  required ValueChanged<String> onOpenAccount,
}) => MenuPage(
  key: const Key('accounts-page'),
  title: 'Accounts',
  controller: controller,
  privacy: privacy,
  content: (context, s) => [
    if (s.accounts.isEmpty)
      const _Empty('No accounts yet.', key: Key('accounts-none'))
    else
      AccountsCard(
        accounts: s.accounts,
        hidden: privacy.hidden,
        onOpen: (a) => onOpenAccount(a.account.id),
        onEdit: (a) => _editAccount(context, controller, privacy, a),
      ),
    const _Empty(
      'Tap an account for its payments, or the pencil to fix its balance.',
    ),
  ],
);

/// Edits [a] and records what the user says happened.
Future<void> _editAccount(
  BuildContext context,
  HomeController controller,
  AmountPrivacy privacy,
  AccountBalance a,
) async {
  // Only accounts added after setup are asked (review of WP 1e-01).
  final firstMonth =
      controller.inFirstMonth &&
      asksMovedIn(a.account, controller.profile.trackingStart);
  final movedIn = firstMonth
      ? (await controller.firstMonthMovedIn())[a.account.id] ?? Money.zero
      : Money.zero;
  if (!context.mounted) return;
  final edit = await showKashoSheet<AccountEdit>(
    context: context,
    builder: (_) => EditAccountSheet(
      account: a,
      hidden: privacy.hidden,
      firstMonth: firstMonth,
      movedIn: movedIn,
    ),
  );
  if (edit == null) return;
  final id = a.account.id;
  var done = '';
  Future<void> Function()? undo;
  // Setup changes re-price today at once (ADR-0005 amendment): say how.
  Money? limit() => switch (controller.state) {
    HomeReady(:final snapshot) => snapshot.day.allowance,
    _ => null,
  };
  final before = limit();
  var setup = false;
  try {
    if (edit.forSpending case final on?) {
      await controller.setForSpending(id, on: on);
      setup = true;
      done = on
          ? '${a.account.name} is used for daily spending'
          : '${a.account.name} is kept out of daily spending';
    }
    final target = edit.target;
    if (target != null) {
      final change = target - a.balance;
      if (edit.reason == BalanceReason.correct) {
        undo = await controller.correctBalance(id, target);
        // Less money re-prices today; more is offered through Refresh by
        // home's "Money came in" pop-up (ADR-0005 amendment).
        final card = a.account.kind == AccountKind.creditCard;
        if (card ? target > a.balance : target < a.balance) setup = true;
        done = 'Balance corrected';
      } else if (change.isNegative ||
          a.account.kind == AccountKind.creditCard) {
        await controller.addSpend(
          amount: change.isNegative ? -change : change,
          accountId: id,
          merchant: missedPaymentName,
        );
        done = 'Payment added to today';
      } else {
        await controller.addIncome(
          amount: change,
          accountId: id,
          isSalary: false,
        );
        done = 'Added to this month’s money';
      }
    }
    if (edit.movedIn case final moved?) {
      await controller.setFirstMonthMovedIn(id, moved);
      setup = true;
      if (done.isEmpty) done = 'Saved';
    }
    if (setup) {
      done = limitMovedText(
        done: done,
        before: before,
        after: limit(),
        plan: switch (controller.state) {
          HomeReady(:final snapshot) => snapshot.plan,
          _ => null,
        },
        hidden: privacy.hidden,
      );
    }
  } on Object catch (e) {
    debugPrint('Account edit failed: ${e.runtimeType}');
    done = 'Couldn’t save that. Try again.';
  }
  if (done.isEmpty || !context.mounted) return;
  showPopMessage(
    context,
    done,
    actionLabel: undo == null ? null : 'Undo',
    onAction: undo == null
        ? null
        : () async {
            // Undo re-prices today back; say so.
            final from = limit();
            await undo!();
            if (!context.mounted) return;
            showPopMessage(
              context,
              limitMovedText(
                done: 'Balance put back',
                before: from,
                after: limit(),
                plan: switch (controller.state) {
                  HomeReady(:final snapshot) => snapshot.plan,
                  _ => null,
                },
                hidden: privacy.hidden,
              ),
            );
          },
  );
}
