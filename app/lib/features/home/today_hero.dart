/// Today's hero (CEO 2026-12-18): before any spending, the day's limit;
/// after the first payment, what was spent is the big number, with the
/// share of the limit used and what is left of the limit below it (second
/// ruling of the day: the spend must not look small next to the budget).
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/amount_privacy.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';

/// "45% spent", "under 1% spent", "115% spent", or words when there is no
/// limit to compare with.
String spentShareLabel(Money spent, Money limit) {
  if (!spent.isPositive) return 'Nothing spent';
  if (!limit.isPositive) return 'Over the limit';
  final percent = spent.paise * 100 ~/ limit.paise;
  return percent == 0 ? 'Under 1% spent' : '$percent% spent';
}

/// [m] rounded up to a whole rupee, so spent and left (rounded down) add
/// up to the limit on screen.
Money _wholeUp(Money m) => Money.paise((m.paise + 99) ~/ 100 * 100);

/// The hero for today.
class TodayHero extends StatelessWidget {
  /// Creates the hero.
  const TodayHero({
    required this.day,
    required this.hidden,
    required this.privacy,
    required this.onOpenBreakdown,
    required this.onShowToday,
    this.balance,
    this.onPickBalance,
    super.key,
  });

  /// The balance line; null hides it.
  final BalanceView? balance;

  /// Tap on the balance line: open the Accounts page.
  final VoidCallback? onPickBalance;

  /// Today's numbers.
  final DayStatus day;

  /// Amounts masked.
  final bool hidden;

  /// Press and hold to peek.
  final AmountPrivacy privacy;

  /// Tap on the amounts: where the limit comes from.
  final VoidCallback onOpenBreakdown;

  /// Tap on the share: today's payments.
  final VoidCallback onShowToday;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final left = day.leftToday;
    final over = left.isNegative;
    final spending = day.spentToday.isPositive;
    final ofLimit = over
        ? ' over ${formatRupees(day.allowance)}'
        : ' left of ${formatRupees(day.allowance)}';
    return Column(
      children: [
        Text(
          spending ? 'SPENT TODAY' : 'SAFE TO SPEND TODAY',
          style: KashoType.overline.copyWith(color: t.textTertiary),
        ),
        const SizedBox(height: KashoTokens.s4),
        GestureDetector(
          key: const Key('allowance'),
          // Opaque: the hidden dots have gaps between them.
          behavior: HitTestBehavior.opaque,
          onTap: () {
            KashoHaptics.play(KashoHaptic.light);
            onOpenBreakdown();
          },
          onLongPressStart: (_) {
            KashoHaptics.play(KashoHaptic.light);
            privacy.peek(true);
          },
          onLongPressEnd: (_) => privacy.peek(false),
          onLongPressCancel: () => privacy.peek(false),
          child: spending
              ? HeroAmount(
                  key: const Key('spent-today'),
                  amount: _wholeUp(day.spentToday),
                  hidden: hidden,
                  color: over && !hidden ? t.attention : null,
                )
              : HeroAmount(
                  key: const Key('left-today'),
                  amount: left,
                  hidden: hidden,
                ),
        ),
        const SizedBox(height: KashoTokens.s5),
        SpentShare(
          label: hidden
              ? 'Today’s payments'
              : spending
              ? spentShareLabel(day.spentToday, day.allowance)
              : 'Nothing spent yet',
          semanticLabel: 'Today’s payments',
          over: over && !hidden,
          onTap: onShowToday,
        ),
        const SizedBox(height: KashoTokens.s3),
        // One callout line in both states (and on a past day), so the hero
        // keeps its height; the left amount is scaled into it.
        HeroLines(
          lines: 1,
          style: KashoType.callout,
          child: !spending
              ? Text(
                  'Your limit for today',
                  key: const Key('today-limit'),
                  maxLines: 1,
                  style: KashoType.callout.copyWith(color: t.textSecondary),
                )
              : SizedBox(
                  height:
                      KashoType.callout.fontSize! * KashoType.callout.height!,
                  child: FittedBox(
                    key: const Key('today-limit'),
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        HeroAmount(
                          key: const Key('left-today'),
                          amount: over ? _wholeUp(-left) : left,
                          hidden: hidden,
                          size: KashoType.title.fontSize!,
                          color: over && !hidden ? t.attention : null,
                        ),
                        Text(
                          // "Over" would give away a hidden amount.
                          hidden ? ' left of $amountMask' : ofLimit,
                          style: KashoType.callout.copyWith(
                            color: t.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: KashoTokens.s2),
        // Same two-line slot as a past day's effect line, so the hero keeps
        // its height when the date changes.
        HeroLines(
          style: KashoType.callout,
          child: switch (balance) {
            final b? => _BalanceLine(
              balance: b,
              hidden: hidden,
              onTap: onPickBalance,
            ),
            null => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

/// "In your spending accounts ₹24,500 ›": money in the accounts, apart
/// from the day's limit; a tap opens the Accounts page with each one.
class _BalanceLine extends StatelessWidget {
  const _BalanceLine({required this.balance, required this.hidden, this.onTap});

  final BalanceView balance;
  final bool hidden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final amount = formatRupees(balance.amount);
    return Semantics(
      button: true,
      hint: 'Open your accounts',
      child: Pressable(
        key: const Key('balance-line'),
        haptic: KashoHaptic.light,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: KashoTokens.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '${balance.label}  ${hidden ? maskRupees(amount) : amount}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KashoType.callout.copyWith(
                    color: t.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: KashoTokens.s1),
              Icon(
                LucideIcons300.chevronRight,
                size: 16,
                color: t.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The share of the limit used, as a small pill that opens the payments.
class SpentShare extends StatelessWidget {
  /// Creates the pill.
  const SpentShare({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.over = false,
    super.key,
  });

  /// "45% spent".
  final String label;

  /// What a tap does, for screen readers.
  final String semanticLabel;

  /// Past the limit.
  final bool over;

  /// Opens the payments (today) or goes back to today (a past day).
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      hint: semanticLabel,
      child: Pressable(
        key: const Key('spend-bar-tap'),
        haptic: KashoHaptic.light,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s4,
            vertical: KashoTokens.s1,
          ),
          decoration: BoxDecoration(
            color: t.surface.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(KashoTokens.rPill),
            border: Border.all(color: t.hairlineStrong),
          ),
          child: Text(
            label,
            key: const Key('spent-share'),
            style: KashoType.label.copyWith(
              color: over ? t.attention : t.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reserves two lines of [style] for [child] (at least), so a line that
/// wraps on one day and not on another never moves what is below it.
class HeroLines extends StatelessWidget {
  /// Creates the slot.
  const HeroLines({
    required this.style,
    required this.child,
    this.lines = 2,
    super.key,
  });

  /// Text style of the reserved lines.
  final TextStyle style;

  /// The text.
  final Widget child;

  /// How many lines to reserve.
  final int lines;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      ExcludeSemantics(
        child: Opacity(
          opacity: 0,
          child: Text('\n' * (lines - 1), style: style),
        ),
      ),
      child,
    ],
  );
}
