/// "To review" on home (ui-direction v3 §5): captured items waiting for
/// the user's answer, on one glass card with a count badge. Swipe right
/// confirms, swipe left ignores, a tap opens the review choices.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/capture/capture_review_controller.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../domain/capture/unread_alert.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/dates.dart';

/// The review list on home.
class ReviewSection extends StatelessWidget {
  /// Creates the section.
  const ReviewSection({
    required this.items,
    required this.accountNames,
    required this.hidden,
    required this.onConfirm,
    required this.onIgnore,
    required this.onOpen,
    this.unread = const [],
    this.onAddUnread,
    this.onDismissUnread,
    super.key,
  });

  /// Items waiting, newest first.
  final List<ReviewItem> items;

  /// Account names by id.
  final Map<String, String> accountNames;

  /// Amounts masked.
  final bool hidden;

  /// Swipe right: confirm as shown.
  final ValueChanged<ReviewItem> onConfirm;

  /// Swipe left: not a real payment.
  final ValueChanged<ReviewItem> onIgnore;

  /// Tap: the review choices.
  final ValueChanged<ReviewItem> onOpen;

  /// Alerts Kasho could not read, newest first (backlog B-60).
  final List<UnreadAlert> unread;

  /// Tap on an unread alert: type it in.
  final ValueChanged<UnreadAlert>? onAddUnread;

  /// Swipe left on an unread alert: not a payment.
  final ValueChanged<UnreadAlert>? onDismissUnread;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Column(
      key: const Key('review-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'To review',
          trailing: Container(
            key: const Key('review-count'),
            padding: const EdgeInsets.symmetric(
              horizontal: KashoTokens.s2,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: t.accentSoft,
              borderRadius: BorderRadius.circular(KashoTokens.rPill),
            ),
            child: Text(
              '${items.length + unread.length}',
              style: KashoType.label.copyWith(color: t.accent),
            ),
          ),
        ),
        const SizedBox(height: KashoTokens.s3),
        GroupedList(
          glass: true,
          children: [
            for (final item in items)
              Dismissible(
                key: ValueKey('review-${item.transaction.id}'),
                background: _SwipeHint(
                  label: 'Confirm',
                  icon: LucideIcons300.check,
                  alignment: Alignment.centerLeft,
                  color: t.positive,
                ),
                secondaryBackground: _SwipeHint(
                  label: 'Ignore',
                  icon: LucideIcons300.x,
                  alignment: Alignment.centerRight,
                  color: t.attention,
                ),
                onDismissed: (direction) {
                  KashoHaptics.play(KashoHaptic.confirm);
                  if (direction == DismissDirection.startToEnd) {
                    onConfirm(item);
                  } else {
                    onIgnore(item);
                  }
                },
                child: _ReviewRow(
                  item: item,
                  account: accountNames[item.transaction.accountId],
                  hidden: hidden,
                  onTap: () => onOpen(item),
                ),
              ),
            for (final alert in unread)
              Dismissible(
                key: ValueKey('unread-${alert.key}'),
                direction: DismissDirection.endToStart,
                background: _SwipeHint(
                  label: 'Ignore',
                  icon: LucideIcons300.x,
                  alignment: Alignment.centerRight,
                  color: t.attention,
                ),
                onDismissed: (_) {
                  KashoHaptics.play(KashoHaptic.confirm);
                  onDismissUnread?.call(alert);
                },
                child: _UnreadRow(
                  alert: alert,
                  hidden: hidden,
                  onTap: () => onAddUnread?.call(alert),
                ),
              ),
          ],
        ),
        const SizedBox(height: KashoTokens.s2),
        Text(
          items.isEmpty
              ? 'Tap to add it, or swipe left to ignore.'
              : 'Swipe right if it’s right, left to ignore, or tap to '
                    'change it.',
          style: KashoType.caption.copyWith(color: t.textTertiary),
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.item,
    required this.account,
    required this.hidden,
    required this.onTap,
  });

  final ReviewItem item;
  final String? account;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final txn = item.transaction;
    final credit = txn.direction == TxnDirection.credit;
    final where = [
      formatDay(txn.date),
      ?account,
      if (item.sourceLabel.isNotEmpty) item.sourceLabel,
    ].join(' · ');
    return Semantics(
      button: true,
      child: Pressable(
        key: Key('review-${txn.id}'),
        onTap: onTap,
        haptic: KashoHaptic.light,
        scale: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s4,
            vertical: KashoTokens.s3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DirectionMark(credit: credit),
              const SizedBox(width: KashoTokens.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      txn.merchant ?? 'Unknown payee',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KashoType.body.copyWith(color: t.textPrimary),
                    ),
                    Text(
                      item.question,
                      style: KashoType.caption.copyWith(color: t.accent),
                    ),
                    Text(
                      where,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KashoType.caption.copyWith(color: t.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KashoTokens.s2),
              MoneyText(
                '${credit ? '+' : '−'}${formatRupees(txn.amount)}',
                hidden: hidden,
                textAlign: TextAlign.end,
                style: KashoType.amount.copyWith(
                  color: credit ? t.positive : t.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An alert Kasho could not read: who sent it and when, so the user can
/// look it up and type it in.
class _UnreadRow extends StatelessWidget {
  const _UnreadRow({
    required this.alert,
    required this.hidden,
    required this.onTap,
  });

  final UnreadAlert alert;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final amount = alert.amount;
    return Semantics(
      button: true,
      child: Pressable(
        key: Key('unread-${alert.key}'),
        onTap: onTap,
        haptic: KashoHaptic.light,
        scale: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s4,
            vertical: KashoTokens.s3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: t.hairlineStrong),
                ),
                child: Icon(
                  LucideIcons300.messageSquare,
                  size: 16,
                  color: t.textSecondary,
                ),
              ),
              const SizedBox(width: KashoTokens.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bank alert',
                      style: KashoType.body.copyWith(color: t.textPrimary),
                    ),
                    Text(
                      'Kasho couldn’t read this one. Tap to add it.',
                      style: KashoType.caption.copyWith(color: t.accent),
                    ),
                    Text(
                      '${formatMoment(alert.postedAt)} · ${alert.sourceLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KashoType.caption.copyWith(color: t.textTertiary),
                    ),
                  ],
                ),
              ),
              if (amount != null) ...[
                const SizedBox(width: KashoTokens.s2),
                MoneyText(
                  '${formatRupees(amount)}?',
                  hidden: hidden,
                  textAlign: TextAlign.end,
                  style: KashoType.amount.copyWith(color: t.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small ring with an arrow: up-right for money out, down-left for in.
class _DirectionMark extends StatelessWidget {
  const _DirectionMark({required this.credit});

  final bool credit;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: t.hairlineStrong),
      ),
      child: Icon(
        credit ? LucideIcons300.arrowDownLeft : LucideIcons300.arrowUpRight,
        size: 16,
        color: credit ? t.positive : t.textSecondary,
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.label,
    required this.icon,
    required this.alignment,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Container(
      alignment: alignment,
      color: t.raised,
      padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: KashoTokens.s1),
          Text(label, style: KashoType.label.copyWith(color: color)),
        ],
      ),
    );
  }
}
