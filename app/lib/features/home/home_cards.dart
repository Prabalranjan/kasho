/// Working cards (ui-direction v3 §9, v4 §3–§4): This week and Planned to
/// save on home; Bills, Goals and Accounts on their side-menu pages. Each
/// sits on glass and every row opens what it summarises.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import 'day_entries.dart';
import 'fuel_tank.dart';

/// A titled glass card.
class HomeCard extends StatelessWidget {
  /// Creates the card.
  const HomeCard({
    required this.title,
    required this.child,
    this.trailing,
    super.key,
  });

  /// Card title.
  final String title;

  /// Right of the title.
  final Widget? trailing;

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title, trailing: trailing),
      const SizedBox(height: KashoTokens.s3),
      child,
    ],
  );
}

/// Seven days of spending as bars; a tap on a bar selects that day.
class WeekCard extends StatelessWidget {
  /// Creates the card.
  const WeekCard({
    required this.week,
    required this.selected,
    required this.hidden,
    required this.onSelectDay,
    super.key,
  });

  /// Oldest first, today last.
  final List<DaySpend> week;

  /// The day selected below.
  final CalendarDate selected;

  /// Amounts masked (bars go flat, so heights never hint at amounts).
  final bool hidden;

  /// Selects a day in the strip.
  final ValueChanged<CalendarDate> onSelectDay;

  static const _barHeight = 64.0;

  /// The day's tank colour (CEO 2026-12-21, as on the widgets): green when
  /// the day was easy, yellow and orange as it filled, red when it went
  /// over; the selected day full strength, the others softer. Neutral while
  /// amounts are hidden (like the tank) or when the day had no limit.
  Color _barColour(KashoTokens t, DaySpend d) {
    final used = d.used;
    final selectedDay = d.date == selected;
    if (hidden || used == null) {
      return selectedDay ? t.accent : t.textSecondary.withValues(alpha: 0.45);
    }
    final shade = fuelShade(used);
    return selectedDay ? shade : shade.withValues(alpha: 0.8);
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    final total = Money.sum(week.map((d) => d.spent));
    final top = week.fold<int>(
      1,
      (m, d) => d.spent.paise > m ? d.spent.paise : m,
    );
    return HomeCard(
      key: const Key('week-card'),
      title: 'This week',
      trailing: RollingMoney(
        amount: total,
        format: (m) => '${formatRupees(m)} spent',
        hidden: hidden,
        textAlign: TextAlign.end,
        style: KashoType.caption.copyWith(color: t.textSecondary),
      ),
      child: GlassSurface(
        padding: const EdgeInsets.fromLTRB(
          KashoTokens.s3,
          KashoTokens.s4,
          KashoTokens.s3,
          KashoTokens.s3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in week)
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${weekdayOf(d.date)} ${d.date.day}',
                  excludeSemantics: true,
                  child: Pressable(
                    key: Key('week-bar-${d.date.day}'),
                    haptic: KashoHaptic.selection,
                    onTap: () => onSelectDay(d.date),
                    child: Column(
                      children: [
                        SizedBox(
                          height: _barHeight,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: hidden ? Duration.zero : motion.reveal,
                              curve: KashoMotion.emphasized,
                              width: 14,
                              height: hidden
                                  ? 6
                                  : 4 + (_barHeight - 4) * d.spent.paise / top,
                              decoration: BoxDecoration(
                                color: _barColour(t, d),
                                borderRadius: BorderRadius.circular(
                                  KashoTokens.rPill,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: KashoTokens.s2),
                        Text(
                          weekdayOf(d.date).substring(0, 1),
                          style: KashoType.caption.copyWith(
                            color: d.date == selected
                                ? t.accent
                                : t.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The next unpaid bills of this month.
class BillsCard extends StatelessWidget {
  /// Creates the card.
  const BillsCard({
    required this.bills,
    required this.today,
    required this.hidden,
    required this.onOpen,
    this.title = 'Bills due soon',
    super.key,
  });

  /// Unpaid bills, by due date.
  final List<BillDue> bills;

  /// Card title.
  final String title;

  /// Today, for "Due today" / "Overdue".
  final CalendarDate today;

  /// Amounts masked.
  final bool hidden;

  /// Opens a bill.
  final ValueChanged<BillDue> onOpen;

  String _when(BillDue b) {
    final days = today.daysUntil(b.dueOn);
    if (days < 0) return 'Was due ${formatDay(b.dueOn)}';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due ${formatDay(b.dueOn)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return HomeCard(
      key: const Key('bills-card'),
      title: title,
      child: GroupedList(
        glass: true,
        children: [
          for (final b in bills)
            DetailRow(
              key: Key('bill-${b.cost.id}-${b.dueOn}'),
              leading: LucideIcons300.calendarClock,
              label: b.cost.name,
              caption: _when(b),
              onTap: () => onOpen(b),
              trailing: MoneyText(
                formatRupees(b.cost.maxAmount),
                hidden: hidden,
                textAlign: TextAlign.end,
                style: KashoType.amount.copyWith(color: t.textPrimary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Goals with what is set aside.
class GoalsCard extends StatelessWidget {
  /// Creates the card.
  const GoalsCard({
    required this.goals,
    required this.hidden,
    required this.onOpen,
    this.title = 'Goals',
    this.cardKey = const Key('goals-card'),
    super.key,
  });

  /// Active goals, or yearly-bill pots (v4 §5).
  final List<GoalStanding> goals;

  /// Card title.
  final String title;

  /// Key of the card (one page shows goals and pots apart).
  final Key cardKey;

  /// Amounts masked.
  final bool hidden;

  /// Opens a goal.
  final ValueChanged<GoalStanding> onOpen;

  /// A pot's renewal, or what a goal gets this month.
  static String? _caption(GoalStanding g) {
    if (g.isBillPot) {
      final on = g.goal.deadline;
      return on == null ? null : 'Renews ${formatDay(on)}';
    }
    if (!g.plannedThisMonth.isPositive) return null;
    return '+${formatRupees(g.plannedThisMonth)} this month';
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    return HomeCard(
      key: cardKey,
      title: title,
      child: GroupedList(
        glass: true,
        children: [
          for (final g in goals)
            Semantics(
              button: true,
              child: Pressable(
                key: Key('goal-${g.goal.id}'),
                haptic: KashoHaptic.light,
                scale: 1,
                onTap: () => onOpen(g),
                child: Padding(
                  padding: const EdgeInsets.all(KashoTokens.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              g.label,
                              style: KashoType.body.copyWith(
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                          MoneyText(
                            formatRupees(g.setAside),
                            hidden: hidden,
                            textAlign: TextAlign.end,
                            style: KashoType.amount.copyWith(
                              color: t.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      if (_caption(g) case final c?) ...[
                        const SizedBox(height: KashoTokens.s1),
                        MoneyText(
                          c,
                          hidden: hidden,
                          style: KashoType.caption.copyWith(
                            color: t.textSecondary,
                          ),
                        ),
                      ],
                      if (g.fraction case final f?) ...[
                        const SizedBox(height: KashoTokens.s2),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            KashoTokens.rPill,
                          ),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: hidden ? 0 : f),
                            duration: hidden ? Duration.zero : motion.reveal,
                            curve: KashoMotion.emphasized,
                            builder: (context, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 3,
                              color: t.textPrimary,
                              backgroundColor: t.hairline,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tracked balance per account.
class AccountsCard extends StatelessWidget {
  /// Creates the card.
  const AccountsCard({
    required this.accounts,
    required this.hidden,
    required this.onOpen,
    this.onEdit,
    super.key,
  });

  /// Edits an account's balance (the pencil).
  final ValueChanged<AccountBalance>? onEdit;

  /// Open accounts.
  final List<AccountBalance> accounts;

  /// Amounts masked.
  final bool hidden;

  /// Opens an account's entries.
  final ValueChanged<AccountBalance> onOpen;

  static IconData _icon(AccountKind kind) => switch (kind) {
    AccountKind.bank => LucideIcons300.landmark,
    AccountKind.creditCard => LucideIcons300.creditCard,
    AccountKind.cash => LucideIcons300.banknote,
    AccountKind.wallet => LucideIcons300.wallet,
  };

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return HomeCard(
      key: const Key('accounts-card'),
      title: 'Accounts',
      child: GroupedList(
        glass: true,
        children: [
          for (final a in accounts)
            DetailRow(
              key: Key('account-${a.account.id}'),
              leading: _icon(a.account.kind),
              label: a.account.name,
              caption: a.account.kind == AccountKind.creditCard
                  ? 'Owed'
                  : a.forSpending
                  ? 'For daily spending'
                  : 'Not for daily spending',
              onTap: () => onOpen(a),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RollingMoney(
                    amount: a.balance,
                    format: formatRupees,
                    hidden: hidden,
                    textAlign: TextAlign.end,
                    style: KashoType.amount.copyWith(color: t.textPrimary),
                  ),
                  if (onEdit case final edit?)
                    KashoIconButton(
                      key: Key('edit-account-${a.account.id}'),
                      icon: LucideIcons300.pencil,
                      tooltip: 'Edit ${a.account.name}',
                      color: t.textSecondary,
                      onPressed: () => edit(a),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Planned to save (ui-direction v4 §3): this month's reserve for savings
/// goals from the goal plan, and what is saved so far against their
/// targets. Yearly-bill pots are not included (v4 §5). Tap: Goals.
class PlannedToSaveCard extends StatelessWidget {
  /// Creates the card.
  const PlannedToSaveCard({
    required this.goals,
    required this.hidden,
    this.onOpen,
    super.key,
  });

  /// Savings goals only.
  final List<GoalStanding> goals;

  /// Amounts masked.
  final bool hidden;

  /// Opens the goals.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    var planned = Money.zero, saved = Money.zero, target = Money.zero;
    for (final g in goals) {
      planned += g.plannedThisMonth;
      saved += g.setAside;
      if (g.target case final m?) target += m;
    }
    final fraction = target.isPositive
        ? (saved.paise / target.paise).clamp(0.0, 1.0)
        : null;
    final top = [...goals]
      ..sort((a, b) => b.plannedThisMonth.compareTo(a.plannedThisMonth));
    return HomeCard(
      key: const Key('planned-card'),
      title: 'Planned to save',
      child: GlassSurface(
        onTap: onOpen,
        semanticLabel: 'Goals',
        padding: const EdgeInsets.all(KashoTokens.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: MoneyText(
                    formatRupees(planned),
                    key: const Key('planned-total'),
                    hidden: hidden,
                    style: KashoType.title.copyWith(
                      color: t.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  'this month',
                  style: KashoType.caption.copyWith(color: t.textTertiary),
                ),
              ],
            ),
            const SizedBox(height: KashoTokens.s2),
            MoneyText(
              fraction == null
                  ? 'Saved so far ${formatRupees(saved)}'
                  : 'Saved so far ${formatRupees(saved)} of '
                        '${formatRupees(target)}',
              key: const Key('planned-saved'),
              hidden: hidden,
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
            if (fraction != null) ...[
              const SizedBox(height: KashoTokens.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(KashoTokens.rPill),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: hidden ? 0 : fraction),
                  duration: hidden ? Duration.zero : motion.reveal,
                  curve: KashoMotion.emphasized,
                  builder: (context, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 3,
                    color: t.textPrimary,
                    backgroundColor: t.hairline,
                  ),
                ),
              ),
            ],
            const SizedBox(height: KashoTokens.s3),
            for (final g in top.take(3))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        g.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KashoType.callout.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                    ),
                    MoneyText(
                      '+${formatRupees(g.plannedThisMonth)}',
                      hidden: hidden,
                      textAlign: TextAlign.end,
                      style: KashoType.amount.copyWith(color: t.textPrimary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
