/// The selected day on home, collapsed (ui-direction v4 §3): one glass
/// card with the count, money out and money in. "View" opens the day's
/// stats first (by account, by source, biggest payees, when); "Show
/// payments" then opens the entries inline, and each entry its details.
/// Built so a hundred small payments never make home a long list.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';

/// "12 payments", "1 payment".
String paymentsLabel(int n) => n == 1 ? '1 payment' : '$n payments';

/// The collapsed day with its stats and, on demand, its entries.
class DaySummaryCard extends StatelessWidget {
  /// Creates the card.
  const DaySummaryCard({
    required this.entries,
    required this.hidden,
    required this.statsOpen,
    required this.listOpen,
    required this.onToggleStats,
    required this.onToggleList,
    required this.list,
    this.emptyText = 'Nothing recorded this day.',
    super.key,
  });

  /// The day's entries; null while loading.
  final List<DayEntry>? entries;

  /// Amounts masked.
  final bool hidden;

  /// The stats are open.
  final bool statsOpen;

  /// The entry list is open (inside the stats).
  final bool listOpen;

  /// View / Hide.
  final VoidCallback onToggleStats;

  /// Show payments / Hide payments.
  final VoidCallback onToggleList;

  /// The entry list, shown when [listOpen].
  final Widget list;

  /// Shown when the day has nothing.
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final all = entries;
    if (all == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: KashoTokens.s6),
        child: Center(child: SizedBox(width: 96, child: QuietProgress())),
      );
    }
    if (all.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: KashoTokens.s3),
        child: Text(
          emptyText,
          key: const Key('day-empty'),
          style: KashoType.callout.copyWith(color: t.textTertiary),
        ),
      );
    }
    final stats = DayStats.of(all);
    return GlassSurface(
      key: const Key('day-summary'),
      padding: const EdgeInsets.all(KashoTokens.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paymentsLabel(stats.count),
                      key: const Key('day-count'),
                      style: KashoType.headline.copyWith(color: t.textPrimary),
                    ),
                    const SizedBox(height: KashoTokens.s1),
                    MoneyText(
                      '${formatRupees(stats.paid)} spent · '
                      '${formatRupees(stats.received)} received',
                      key: const Key('day-totals'),
                      hidden: hidden,
                      style: KashoType.callout.copyWith(
                        color: t.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    // Spent from more than one account: which, at a glance.
                    if (stats.paidByAccount.length > 1) ...[
                      const SizedBox(height: KashoTokens.s1),
                      MoneyText(
                        [
                          for (final (name, amount) in stats.paidByAccount)
                            '$name ${formatRupees(amount)}',
                        ].join(' · '),
                        key: const Key('day-by-account'),
                        hidden: hidden,
                        style: KashoType.caption.copyWith(
                          color: t.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _Toggle(
                key: const Key('day-view'),
                open: statsOpen,
                closedLabel: 'View',
                openLabel: 'Hide',
                onTap: onToggleStats,
              ),
            ],
          ),
          Collapsible(
            collapsed: !statsOpen,
            child: Padding(
              padding: const EdgeInsets.only(top: KashoTokens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DayStatsView(stats: stats, hidden: hidden),
                  const SizedBox(height: KashoTokens.s4),
                  Divider(height: 1, color: t.hairline),
                  Semantics(
                    button: true,
                    label: listOpen ? 'Hide payments' : 'Show payments',
                    excludeSemantics: true,
                    child: Pressable(
                      key: const Key('day-show-entries'),
                      haptic: KashoHaptic.light,
                      onTap: onToggleList,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: KashoTokens.s3,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                listOpen
                                    ? 'Hide payments'
                                    : 'Show ${paymentsLabel(stats.count)}',
                                style: KashoType.label.copyWith(
                                  color: t.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              listOpen
                                  ? LucideIcons300.chevronUp
                                  : LucideIcons300.chevronDown,
                              size: 18,
                              color: t.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (listOpen) list,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.open,
    required this.closedLabel,
    required this.openLabel,
    required this.onTap,
    super.key,
  });

  final bool open;
  final String closedLabel;
  final String openLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final label = open ? openLabel : closedLabel;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        haptic: KashoHaptic.light,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s3,
            vertical: KashoTokens.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KashoTokens.rPill),
            border: Border.all(color: open ? t.accent : t.hairlineStrong),
            color: open ? t.accentSoft : null,
          ),
          child: Text(
            label,
            style: KashoType.label.copyWith(
              color: open ? t.accent : t.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The stats before the list: three figures, then by account, from where,
/// biggest payees and when.
class _DayStatsView extends StatelessWidget {
  const _DayStatsView({required this.stats, required this.hidden});

  final DayStats stats;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    Widget figure(String label, String value, {Color? color, Key? key}) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: KashoType.overline.copyWith(color: t.textTertiary),
              ),
              const SizedBox(height: KashoTokens.s1),
              MoneyText(
                value,
                key: key,
                hidden: hidden,
                style: KashoType.headline.copyWith(
                  color: color ?? t.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
    final sources = [
      if (stats.typed > 0) 'Typed ${stats.typed}',
      if (stats.sms > 0) 'SMS ${stats.sms}',
      if (stats.app > 0) 'Apps ${stats.app}',
    ];
    final maxPart = stats.paidByPart.fold(Money.zero, (m, v) => v > m ? v : m);
    return Column(
      key: const Key('day-stats'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            figure(
              'Spent',
              formatRupees(stats.paid),
              key: const Key('day-stat-spent'),
            ),
            figure(
              'Received',
              formatRupees(stats.received),
              color: t.positive,
              key: const Key('day-stat-received'),
            ),
            figure('Payments', '${stats.count}'),
          ],
        ),
        if (stats.paidByAccount.isNotEmpty) ...[
          const SizedBox(height: KashoTokens.s4),
          _StatGroup(
            title: 'By account',
            rows: [
              for (final (name, amount) in stats.paidByAccount)
                (name, formatRupees(amount)),
            ],
            hidden: hidden,
          ),
        ],
        if (stats.topPayees.isNotEmpty) ...[
          const SizedBox(height: KashoTokens.s4),
          _StatGroup(
            key: const Key('day-top-payees'),
            title: 'Biggest payments',
            rows: [
              for (final (name, amount) in stats.topPayees)
                (name, formatRupees(amount)),
            ],
            hidden: hidden,
          ),
        ],
        if (sources.isNotEmpty) ...[
          const SizedBox(height: KashoTokens.s4),
          Text(
            'FROM',
            style: KashoType.overline.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: KashoTokens.s1),
          Text(
            sources.join(' · '),
            key: const Key('day-sources'),
            style: KashoType.callout.copyWith(color: t.textSecondary),
          ),
        ],
        if (maxPart.isPositive) ...[
          const SizedBox(height: KashoTokens.s4),
          Text(
            'WHEN',
            style: KashoType.overline.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: KashoTokens.s2),
          Row(
            key: const Key('day-when'),
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final part in DayPart.values)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 40,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 14,
                            // Flat while hidden: a bar's height would hint
                            // at the amount.
                            height: hidden
                                ? 4
                                : 4 +
                                      36 *
                                          stats.paidByPart[part.index].paise /
                                          maxPart.paise,
                            decoration: BoxDecoration(
                              color: t.textSecondary.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(
                                KashoTokens.rPill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: KashoTokens.s1),
                      Text(
                        part.label,
                        style: KashoType.caption.copyWith(
                          color: t.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StatGroup extends StatelessWidget {
  const _StatGroup({
    required this.title,
    required this.rows,
    required this.hidden,
    super.key,
  });

  final String title;
  final List<(String, String)> rows;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: KashoType.overline.copyWith(color: t.textTertiary),
        ),
        const SizedBox(height: KashoTokens.s1),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KashoType.callout.copyWith(color: t.textSecondary),
                  ),
                ),
                MoneyText(
                  value,
                  hidden: hidden,
                  textAlign: TextAlign.end,
                  style: KashoType.amount.copyWith(color: t.textPrimary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
