/// Sheets opened from the interactive home (ui-direction v3 §4–7): the
/// review choices for a captured item, an entry's line-item details, and
/// how today's number was worked out. Every amount honours the privacy
/// mask.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/capture/capture_review_controller.dart';
import '../../app/home_controller.dart';
import '../../app/home_view.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/dates.dart';

/// The user's answer in [ReviewChoiceSheet].
final class ReviewAnswer {
  /// Creates an answer.
  const ReviewAnswer(this.choice, this.accountId, this.fixedCostId);

  /// What the item is.
  final ReviewChoice choice;

  /// Which account it belongs to.
  final String accountId;

  /// Which bill (for [ReviewChoice.bill]).
  final String? fixedCostId;
}

/// What a captured item is, and which account (and bill) it belongs to
/// (v3 §5): the review choices as chips, saved with one button.
class ReviewChoiceSheet extends StatefulWidget {
  /// Creates the sheet.
  const ReviewChoiceSheet({
    required this.item,
    required this.accounts,
    required this.bills,
    super.key,
  });

  /// The item being answered.
  final ReviewItem item;

  /// Accounts to pick from.
  final List<Account> accounts;

  /// Bills a debit can be for.
  final List<FixedCost> bills;

  @override
  State<ReviewChoiceSheet> createState() => _ReviewChoiceSheetState();
}

class _ReviewChoiceSheetState extends State<ReviewChoiceSheet> {
  late ReviewChoice _choice =
      widget.item.choices.contains(widget.item.suggested)
      ? widget.item.suggested!
      : widget.item.choices.first;
  late String _account = widget.item.transaction.accountId;
  // The bill already on the entry, else the only one there is.
  late String? _bill =
      widget.item.transaction.fixedCostId ??
      (widget.bills.length == 1 ? widget.bills.single.id : null);

  /// A bill payment must name its bill, or the Bills card can never see it
  /// paid.
  bool get _canSave =>
      _choice != ReviewChoice.bill ||
      (_bill != null && widget.bills.any((b) => b.id == _bill));

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final choices = widget.item.choices;
    return KashoSheet(
      title: widget.item.question,
      action: PrimaryButton(
        key: const Key('review-save'),
        label: 'Save',
        onPressed: _canSave
            ? () => Navigator.of(context).pop(
                ReviewAnswer(
                  _choice,
                  _account,
                  _choice == ReviewChoice.bill ? _bill : null,
                ),
              )
            : null,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'What is it?',
              style: KashoType.label.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s2),
            KashoChoiceChips<ReviewChoice>(
              options: {for (final c in choices) c: c.label},
              selected: _choice,
              onChanged: (c) => setState(() => _choice = c),
            ),
            if (_choice != ReviewChoice.ignore &&
                _choice != ReviewChoice.samePayment &&
                widget.accounts.isNotEmpty) ...[
              const SizedBox(height: KashoTokens.s5),
              Text(
                'Which account?',
                style: KashoType.label.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s2),
              KashoChoiceChips<String>(
                options: {for (final a in widget.accounts) a.id: a.name},
                selected: _account,
                onChanged: (a) => setState(() => _account = a),
              ),
            ],
            if (_choice == ReviewChoice.bill && widget.bills.isEmpty) ...[
              const SizedBox(height: KashoTokens.s5),
              Text(
                'No bills yet. Add the bill in Settings first, then answer '
                'this.',
                key: const Key('review-no-bills'),
                style: KashoType.callout.copyWith(color: t.textSecondary),
              ),
            ],
            if (_choice == ReviewChoice.bill && widget.bills.isNotEmpty) ...[
              const SizedBox(height: KashoTokens.s5),
              Text(
                'Which bill?',
                style: KashoType.label.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s2),
              KashoChoiceChips<String>(
                options: {for (final b in widget.bills) b.id: b.name},
                selected: _bill,
                onChanged: (b) => setState(() => _bill = b),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What the detail sheet asks home to do.
enum EntryAction {
  /// Open the review choices (captured entries).
  change,

  /// Delete (typed) or ignore (captured).
  remove,

  /// Change a typed spend or money in with the add sheet (B-36).
  edit,

  /// Where an extra money in goes (B-90).
  moneyIn,
}

/// One entry's line-item details (v3 §7): amount, when, who, what, which
/// account, where it came from and its status. Captured entries can be
/// changed (the review choices) or ignored; typed ones deleted.
class EntryDetailSheet extends StatelessWidget {
  /// Creates the sheet.
  const EntryDetailSheet({
    required this.entry,
    required this.hidden,
    super.key,
  });

  /// The entry.
  final DayEntry entry;

  /// Amounts masked.
  final bool hidden;

  static String _time(DateTime at) {
    final local = at.toLocal();
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final txn = entry.transaction;
    final sign = entry.isCredit ? '+' : '−';
    final partner = entry.partner;
    final who = txn.merchant ?? txn.counterpartyName;
    return KashoSheet(
      title: entry.title,
      action: entry.isCaptured
          ? PrimaryButton(
              key: const Key('entry-change'),
              label: entry.waitsForReview ? 'Answer' : 'Change',
              onPressed: () => Navigator.of(context).pop(EntryAction.change),
            )
          : HomeController.canEdit(entry)
          ? PrimaryButton(
              key: const Key('entry-edit'),
              label: 'Change',
              onPressed: () => Navigator.of(context).pop(EntryAction.edit),
            )
          : null,
      secondary: QuietButton(
        key: const Key('entry-remove'),
        label: entry.isCaptured ? 'Not a real payment: ignore it' : 'Delete',
        onPressed: () => Navigator.of(context).pop(EntryAction.remove),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: MoneyText(
                '$sign${formatRupees(txn.amount)}',
                key: const Key('entry-amount'),
                hidden: hidden,
                textAlign: TextAlign.center,
                style: KashoType.amountInput.copyWith(
                  fontSize: 44,
                  color: entry.isCredit ? t.positive : t.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: KashoTokens.s2),
            Center(child: _StatusPill(entry: entry)),
            const SizedBox(height: KashoTokens.s5),
            GroupedList(
              children: [
                // The time only on its own day: an alert dated earlier in
                // its text arrived on another day (shown apart).
                DetailRow(
                  dense: true,
                  label: 'When',
                  value: entry.timeIsOnDate
                      ? '${formatDay(txn.date)}, ${_time(txn.timestamp)}'
                      : formatDay(txn.date),
                ),
                if (!entry.timeIsOnDate)
                  DetailRow(
                    dense: true,
                    label: 'Alert arrived',
                    value:
                        '${formatDay(CalendarDate.fromDateTime(txn.timestamp))}'
                        ', ${_time(txn.timestamp)}',
                  ),
                if (who != null)
                  DetailRow(
                    dense: true,
                    label: entry.counterpartyLabel,
                    value: who,
                  ),
                DetailRow(
                  dense: true,
                  label: 'Type',
                  value: typeLabel(txn.type),
                ),
                DetailRow(
                  dense: true,
                  label: partner == null
                      ? 'Account'
                      : (entry.isCredit ? 'Into' : 'From'),
                  value: entry.accountName,
                ),
                if (partner != null)
                  DetailRow(
                    dense: true,
                    label: entry.isCredit ? 'From' : 'To',
                    value: entry.partnerAccountName ?? 'Account',
                  ),
                DetailRow(
                  key: const Key('entry-source'),
                  dense: true,
                  label: 'Source',
                  value: entry.isCaptured
                      ? 'From ${entry.sourceLabel}'
                      : entry.sourceLabel,
                ),
                if (!entry.hint.isEmpty)
                  DetailRow(
                    dense: true,
                    label: 'Alert named',
                    value: entry.hint.label,
                  ),
                if (txn.note case final note? when note.trim().isNotEmpty)
                  DetailRow(dense: true, label: 'Note', value: note),
              ],
            ),
            // B-90: extra money in can be moved between goals and spending.
            if (txn.type == TxnType.income && !entry.waitsForReview) ...[
              const SizedBox(height: KashoTokens.s3),
              QuietButton(
                key: const Key('entry-money-in'),
                label: 'Where this money goes',
                onPressed: () => Navigator.of(context).pop(EntryAction.moneyIn),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.entry});

  final DayEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final waiting = entry.waitsForReview;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KashoTokens.s3,
        vertical: KashoTokens.s1,
      ),
      decoration: BoxDecoration(
        color: waiting ? t.accentSoft : t.raised,
        borderRadius: BorderRadius.circular(KashoTokens.rPill),
      ),
      child: Text(
        waiting ? 'Waiting for your review' : 'Confirmed',
        key: const Key('entry-status'),
        style: KashoType.caption.copyWith(
          color: waiting ? t.accent : t.textSecondary,
        ),
      ),
    );
  }
}

/// "How today's number works" (v3 §4): the engine's own figures for this
/// month and today, top to bottom. Nothing is recomputed here.
class AllowanceBreakdownSheet extends StatelessWidget {
  /// Creates the sheet.
  const AllowanceBreakdownSheet({
    required this.snapshot,
    required this.hidden,
    super.key,
  });

  /// Today's snapshot.
  final HomeSnapshot snapshot;

  /// Amounts masked.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final b = snapshot.budget;
    final d = snapshot.day;
    Widget row(String label, Money amount, {String sign = '', Key? key}) =>
        DetailRow(
          key: key,
          dense: true,
          label: label,
          trailing: MoneyText(
            '$sign${formatRupees(amount)}',
            hidden: hidden,
            textAlign: TextAlign.end,
            style: KashoType.amount.copyWith(color: t.textPrimary),
          ),
        );
    return KashoSheet(
      title: 'How today’s number works',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('This month'),
            const SizedBox(height: KashoTokens.s2),
            GroupedList(
              children: [
                row('Salary and money in', b.income),
                if (!b.carriedOver.isZero)
                  row(
                    'Carried from last month',
                    b.carriedOver.isNegative ? -b.carriedOver : b.carriedOver,
                    sign: b.carriedOver.isNegative ? '−' : '+',
                  ),
                row('Bills set aside', b.fixedCostReserve, sign: '−'),
                if (b.openingLiabilities.isPositive)
                  row('Card dues set aside', b.openingLiabilities, sign: '−'),
                if (b.goalPlan.totalAllocated.isPositive)
                  row('Goals set aside', b.goalPlan.totalAllocated, sign: '−'),
                row(
                  'Free to spend this month',
                  b.freePool,
                  key: const Key('breakdown-free'),
                ),
              ],
            ),
            const SizedBox(height: KashoTokens.s5),
            const SectionLabel('Today'),
            const SizedBox(height: KashoTokens.s2),
            GroupedList(
              children: [
                // The free money there is now; the limit below was fixed
                // from this morning's, so say so when they differ
                // (CEO 2026-12-18).
                row(
                  'Free money now',
                  snapshot.freeNow ?? d.remainingAtDayStart,
                ),
                DetailRow(
                  dense: true,
                  label: 'Days left, today included',
                  value: '${d.daysLeft}',
                ),
                row(
                  'Safe to spend today',
                  d.allowance,
                  key: const Key('breakdown-allowance'),
                ),
                row('Spent today', d.spentToday, sign: '−'),
                row(
                  d.leftToday.isNegative ? 'Over today' : 'Left today',
                  d.leftToday.isNegative ? -d.leftToday : d.leftToday,
                ),
              ],
            ),
            const SizedBox(height: KashoTokens.s3),
            if (snapshot.raiseTo case final r?)
              Text(
                voiceText(
                  'Money came in after this morning. Refresh on home and '
                  'today’s limit goes up to ${formatRupees(r)}.',
                  maskAmounts: hidden,
                ),
                key: const Key('breakdown-raise'),
                style: KashoType.callout.copyWith(color: t.accent),
              )
            else
              Text(
                'Today’s number is fixed this morning, so spending never '
                'makes it jump. What you spend today comes out of “left '
                'today”. Money that comes in raises it when you Refresh.',
                style: KashoType.caption.copyWith(color: t.textTertiary),
              ),
          ],
        ),
      ),
    );
  }
}

/// A bill's details (the Bills due soon card).
class BillDetailSheet extends StatelessWidget {
  /// Creates the sheet.
  const BillDetailSheet({required this.bill, required this.hidden, super.key});

  /// The bill.
  final BillDue bill;

  /// Amounts masked.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final c = bill.cost;
    final amount = c.isVariable
        ? '${formatRupees(c.minAmount)}–${formatRupees(c.maxAmount)}'
        : formatRupees(c.maxAmount);
    return KashoSheet(
      title: c.name,
      child: GroupedList(
        children: [
          DetailRow(
            dense: true,
            label: 'Amount',
            trailing: MoneyText(
              amount,
              hidden: hidden,
              textAlign: TextAlign.end,
              style: KashoType.amount.copyWith(color: t.textPrimary),
            ),
          ),
          DetailRow(dense: true, label: 'Due', value: formatDay(bill.dueOn)),
          DetailRow(
            dense: true,
            label: 'Every month on',
            value: 'Day ${c.dueDayOfMonth}',
          ),
          const DetailRow(
            dense: true,
            label: 'Status',
            value: 'Set aside, not paid yet',
          ),
        ],
      ),
    );
  }
}

/// A goal's details (the Goals card). Surprise goals show no name (D13).
class GoalDetailSheet extends StatelessWidget {
  /// Creates the sheet.
  const GoalDetailSheet({
    required this.goal,
    required this.hidden,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  /// The goal.
  final GoalStanding goal;

  /// Edit and Delete (CEO 2026-12-16); no button when null.
  final VoidCallback? onEdit;

  /// Deletes the goal (with Undo); no button when null.
  final VoidCallback? onDelete;

  /// Amounts masked.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final target = goal.target;
    final deadline = goal.goal.deadline;
    Widget money(Money m) => MoneyText(
      formatRupees(m),
      hidden: hidden,
      textAlign: TextAlign.end,
      style: KashoType.amount.copyWith(color: t.textPrimary),
    );
    return KashoSheet(
      title: goal.label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GroupedList(
            children: [
              DetailRow(
                dense: true,
                label: 'Set aside so far',
                trailing: money(goal.setAside),
              ),
              if (target != null)
                DetailRow(
                  dense: true,
                  label: 'Target',
                  trailing: money(target),
                ),
              if (deadline != null)
                DetailRow(dense: true, label: 'By', value: formatDay(deadline)),
            ],
          ),
          if (onEdit != null || onDelete != null) ...[
            const SizedBox(height: KashoTokens.s4),
            Row(
              children: [
                if (onEdit != null)
                  Expanded(
                    child: GlassButton(
                      key: const Key('goal-edit'),
                      icon: LucideIcons300.pencil,
                      label: 'Edit',
                      onPressed: onEdit!,
                    ),
                  ),
                if (onEdit != null && onDelete != null)
                  const SizedBox(width: KashoTokens.s3),
                if (onDelete != null)
                  Expanded(
                    child: GlassButton(
                      key: const Key('goal-delete'),
                      icon: LucideIcons300.trash2,
                      label: 'Delete',
                      onPressed: onDelete!,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The amount string for an entry row: "−₹250" or "+₹500".
String signedAmount(DayEntry e) =>
    '${e.isCredit ? '+' : '−'}${formatRupees(e.transaction.amount)}';

/// Keeps the mask import used where amounts are spoken in labels.
String spokenAmount(String text, {required bool hidden}) =>
    hidden ? maskRupees(text) : text;
