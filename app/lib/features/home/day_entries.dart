/// The day selector and the selected day's entries (ui-direction v3 §6):
/// a strip of the last 30 days (today first, no future days), then every
/// counted entry of that day, typed or captured, each opening its details.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/home_view.dart';
import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import 'home_sheets.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Short weekday name of [d] ("Tue").
String weekdayOf(CalendarDate d) =>
    _weekdays[(DateTime.utc(d.year, d.month, d.day).weekday - 1)];

/// "6:02 PM".
String timeOf(DateTime at) {
  final local = at.toLocal();
  final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m ${local.hour < 12 ? 'AM' : 'PM'}';
}

/// A horizontal strip of days ending [today] (shown first, on the left).
class DayStrip extends StatelessWidget {
  /// Creates the strip.
  const DayStrip({
    required this.today,
    required this.selected,
    required this.onSelect,
    this.days = 30,
    this.spentOn = const {},
    super.key,
  });

  /// The last selectable day.
  final CalendarDate today;

  /// The selected day.
  final CalendarDate selected;

  /// Picks a day.
  final ValueChanged<CalendarDate> onSelect;

  /// How many days back.
  final int days;

  /// Days known to have spending (a small dot under them).
  final Set<CalendarDate> spentOn;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    return SizedBox(
      height: 64,
      child: ListView.separated(
        key: const Key('day-strip'),
        scrollDirection: Axis.horizontal,
        itemCount: days,
        separatorBuilder: (_, _) => const SizedBox(width: KashoTokens.s2),
        itemBuilder: (context, i) {
          final d = today.addDays(-i);
          final on = d == selected;
          return Semantics(
            button: true,
            selected: on,
            label: i == 0 ? 'Today' : '${weekdayOf(d)} ${d.day}',
            excludeSemantics: true,
            child: Pressable(
              key: Key('day-${d.year}-${d.month}-${d.day}'),
              onTap: () => onSelect(d),
              haptic: KashoHaptic.selection,
              child: AnimatedContainer(
                duration: motion.quick,
                width: 48,
                decoration: BoxDecoration(
                  color: on ? t.accentSoft : t.glassFill,
                  borderRadius: BorderRadius.circular(KashoTokens.rControl),
                  border: Border.all(color: on ? t.accent : t.glassEdge),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      i == 0 ? 'Today' : weekdayOf(d),
                      style: KashoType.caption.copyWith(
                        fontSize: 10,
                        color: on ? t.accent : t.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.day}',
                      style: KashoType.headline.copyWith(
                        color: on ? t.accent : t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: spentOn.contains(d)
                            ? (on ? t.accent : t.textTertiary)
                            : const Color(0x00000000),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The entries of one day on a glass card.
class DayEntryList extends StatelessWidget {
  /// Creates the list.
  const DayEntryList({
    required this.entries,
    required this.hidden,
    required this.onOpen,
    required this.onRemove,
    this.loading = false,
    this.emptyText = 'Nothing recorded this day.',
    super.key,
  });

  /// Entries, newest first.
  final List<DayEntry> entries;

  /// Amounts masked.
  final bool hidden;

  /// Tap: the line-item details.
  final ValueChanged<DayEntry> onOpen;

  /// Swipe left: delete (typed) or ignore (captured).
  final ValueChanged<DayEntry> onRemove;

  /// Still loading the day.
  final bool loading;

  /// Shown when there is nothing.
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: KashoTokens.s6),
        child: Center(child: SizedBox(width: 96, child: QuietProgress())),
      );
    }
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: KashoTokens.s3),
        child: Text(
          emptyText,
          key: const Key('day-empty'),
          style: KashoType.callout.copyWith(color: t.textTertiary),
        ),
      );
    }
    return GroupedList(
      key: const Key('day-entries'),
      glass: true,
      children: [
        for (final e in entries)
          Dismissible(
            key: ValueKey('entry-${e.id}'),
            direction: DismissDirection.endToStart,
            background: SwipeDeleteBackground(
              label: e.isCaptured ? 'Ignore' : 'Delete',
            ),
            onDismissed: (_) {
              KashoHaptics.play(KashoHaptic.confirm);
              onRemove(e);
            },
            child: EntryRow(entry: e, hidden: hidden, onTap: () => onOpen(e)),
          ),
      ],
    );
  }
}

/// One entry: what kind, who, when, which account, where it came from, and
/// the amount. Captured entries carry a source mark (SMS or app).
class EntryRow extends StatelessWidget {
  /// Creates the row.
  const EntryRow({
    required this.entry,
    required this.hidden,
    required this.onTap,
    this.showDate = false,
    super.key,
  });

  /// The entry.
  final DayEntry entry;

  /// Amounts masked.
  final bool hidden;

  /// Opens the details.
  final VoidCallback onTap;

  /// Lead the caption with the date (activity list across days).
  final bool showDate;

  IconData get _icon => switch (entry.source) {
    EntrySource.sms => LucideIcons300.messageSquare,
    EntrySource.app => LucideIcons300.smartphone,
    EntrySource.typed =>
      entry.isCredit
          ? LucideIcons300.arrowDownLeft
          : LucideIcons300.arrowUpRight,
  };

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final txn = entry.transaction;
    final account = entry.partner == null
        ? entry.accountName
        : '${entry.accountName} → ${entry.partnerAccountName}';
    final caption = [
      // A time from another day (an alert that arrived later than the
      // date in its text) would read as this day's time.
      if (entry.timeIsOnDate)
        timeOf(txn.timestamp)
      else
        'alert ${formatDay(CalendarDate.fromDateTime(txn.timestamp))}',
      if (entry.title != typeLabel(txn.type)) typeLabel(txn.type),
      account,
      entry.sourceLabel,
    ].join(' · ');
    return Semantics(
      button: true,
      child: Pressable(
        key: Key('entry-row-${entry.id}'),
        onTap: onTap,
        haptic: KashoHaptic.light,
        scale: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s4,
            vertical: KashoTokens.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: entry.isCaptured ? t.raised : null,
                  border: Border.all(color: t.hairlineStrong),
                ),
                child: Icon(_icon, size: 16, color: t.textSecondary),
              ),
              const SizedBox(width: KashoTokens.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KashoType.body.copyWith(color: t.textPrimary),
                    ),
                    Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KashoType.caption.copyWith(color: t.textTertiary),
                    ),
                    if (entry.waitsForReview)
                      Text(
                        'Waiting for your review',
                        style: KashoType.caption.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: KashoTokens.s2),
              MoneyText(
                signedAmount(entry),
                hidden: hidden,
                textAlign: TextAlign.end,
                style: KashoType.amount.copyWith(
                  color: entry.isCredit ? t.positive : t.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Days of [week] with spending, for the strip's dots.
Set<CalendarDate> daysWithSpending(List<DaySpend> week) => {
  for (final d in week)
    if (d.spent != Money.zero) d.date,
};
