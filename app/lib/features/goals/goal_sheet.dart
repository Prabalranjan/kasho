/// "Add a goal" (CEO 2026-12-16 item 7): a target by a date, or an amount
/// every month; a surprise goal is shown as "Surprise" everywhere public
/// (D13). Saved through [GoalsEditor] after the sheet closes.
///
/// With a [GoalCapacity] the sheet keeps goals inside the spending floor
/// (CEO ruling 2026-12-21, B-07): it shows how much can be saved a month
/// and refuses more, offering the largest amount or earliest date that fits.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/goal_capacity.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../common/dates.dart';
import '../common/rupee_input.dart';
import '../inputs/inputs.dart';

/// What the goal sheet asks for.
final class GoalForm {
  /// Creates the answers.
  const GoalForm({
    required this.name,
    required this.amount,
    required this.deadline,
    required this.surprise,
  });

  /// What it is for.
  final String name;

  /// The target (by a date) or the monthly amount (every month).
  final Money amount;

  /// The date, or null for "every month".
  final CalendarDate? deadline;

  /// Hidden behind "Surprise" (D13).
  final bool surprise;
}

enum _Shape { byDate, monthly }

/// The field an error belongs to; it is shown directly under that field
/// (CEO 2026-12-22), never at the bottom of the sheet.
enum _Field { name, amount, date }

/// The sheet; pops a [GoalForm] on Save.
class GoalSheet extends StatefulWidget {
  /// Creates the sheet as of [today].
  const GoalSheet({
    required this.today,
    this.initial,
    this.capacity,
    super.key,
  });

  /// Today (the date wheel starts next month).
  final CalendarDate today;

  /// The goal being edited, or null to add one (CEO 2026-12-16).
  final GoalForm? initial;

  /// Room left for this goal under the spending floor (B-07); null: no cap
  /// is checked.
  final GoalCapacity? capacity;

  @override
  State<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<GoalSheet> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _amount = TextEditingController(
    text: widget.initial?.amount.rupees.toString(),
  );
  late _Shape _shape =
      widget.initial == null || widget.initial!.deadline != null
      ? _Shape.byDate
      : _Shape.monthly;
  late CalendarDate _by =
      widget.initial?.deadline ?? _endOfMonth(widget.today.addMonths(3));
  late bool _surprise = widget.initial?.surprise ?? false;
  String? _error;

  /// Where [_error] is shown.
  _Field _errorAt = _Field.amount;

  /// How [_error] reads: an error blocks Save; a warning (allowed, worth
  /// knowing) uses the same slot under its field.
  FieldTone _errorTone = FieldTone.error;

  /// Bumped on every failed Save, so a repeated error scrolls into view
  /// again ([FieldMessage]).
  int _errorGen = 0;

  /// One-tap fixes shown under [_error] (B-07): label and action.
  List<(String, VoidCallback)> _fixes = const [];

  /// Bumped to rebuild the date wheel at a date chosen by a fix.
  int _pickerGen = 0;

  static CalendarDate _endOfMonth(CalendarDate d) =>
      CalendarDate(d.year, d.month, CalendarDate.daysInMonth(d.year, d.month));

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// The over-the-cap message for [amount], with its fixes; null when it
  /// fits (B-07 ruling).
  (String, List<(String, VoidCallback)>)? _overCap(Money amount) {
    final cap = widget.capacity;
    if (cap == null) return null;
    final byDate = _shape == _Shape.byDate;
    if (byDate ? cap.fitsByDate(amount, _by) : cap.fitsMonthly(amount)) {
      return null;
    }
    if (cap.isFull) {
      return (
        'Bills and your current goals already use the savings share of '
            'this month. Lower another goal first, so your days stay funded.',
        const [],
      );
    }
    final max = cap.monthlyMax.floorToRupee();
    final maxText = formatRupees(max);
    if (!byDate) {
      return (
        'Up to $maxText a month keeps your days funded',
        [('Use $maxText', () => _useAmount(max))],
      );
    }
    final need = formatRupeesUp(cap.monthlyNeed(amount, _by));
    final fixes = <(String, VoidCallback)>[];
    final earliest = cap.earliestDateFor(amount);
    if (earliest != null) {
      final date = earliest.isAfter(widget.today)
          ? earliest
          : widget.today.addDays(1);
      fixes.add(('Move to ${formatDayYear(date)}', () => _useDate(date)));
    }
    final target = cap.maxTargetBy(_by).floorToRupee();
    if (target.isPositive) {
      fixes.add(('Use ${formatRupees(target)}', () => _useAmount(target)));
    }
    return (
      'That needs $need a month. Up to $maxText a month keeps your days '
          'funded',
      fixes,
    );
  }

  void _useAmount(Money amount) => setState(() {
    _amount.text = amount.rupees.toString();
    _error = null;
    _fixes = const [];
  });

  void _useDate(CalendarDate date) => setState(() {
    _by = date;
    _pickerGen++;
    _error = null;
    _fixes = const [];
  });

  void _fail(
    _Field at,
    String message, [
    List<(String, VoidCallback)> fixes = const [],
  ]) => setState(() {
    _error = message;
    _errorAt = at;
    _errorTone = FieldTone.error;
    _errorGen++;
    _fixes = fixes;
  });

  void _save() {
    final amount = parseRupees(_amount.text);
    final initial = widget.initial;
    final deadline = _shape == _Shape.byDate ? _by : null;
    // An edit that leaves amount and date as shown keeps the goal's plan
    // (GoalsEditor.updateGoal): a leftovers-only goal (₹0) or an overdue
    // date can still be renamed.
    final planKept =
        initial != null &&
        amount == initial.amount &&
        deadline == initial.deadline;
    if (_name.text.trim().isEmpty) {
      _fail(_Field.name, 'What is it for? e.g. Goa trip');
    } else if (planKept) {
      Navigator.pop(
        context,
        GoalForm(
          name: _name.text.trim(),
          amount: initial.amount,
          deadline: deadline,
          surprise: _surprise,
        ),
      );
    } else if (amount == null || !amount.isPositive) {
      _fail(
        _Field.amount,
        _shape == _Shape.byDate
            ? 'Enter the target, e.g. 20000'
            : 'Enter the amount a month, e.g. 2000',
      );
    } else if (_shape == _Shape.byDate && !_by.isAfter(widget.today)) {
      _fail(_Field.date, 'Pick a date after today');
    } else if (_overCap(amount) case (final message, final fixes)) {
      _fail(_Field.amount, message, fixes);
    } else {
      Navigator.pop(
        context,
        GoalForm(
          name: _name.text.trim(),
          amount: amount,
          deadline: _shape == _Shape.byDate ? _by : null,
          surprise: _surprise,
        ),
      );
    }
  }

  /// The error or warning for [field], if it has one, with its fixes
  /// (B-07).
  Widget? _errorFor(_Field field) {
    final error = _error;
    if (error == null || _errorAt != field) return null;
    return FieldMessage(
      error,
      key: ValueKey(('goal-error', _errorGen)),
      tone: _errorTone,
      textKey: const Key('goal-error'),
      actions: [
        for (final (i, (label, fix)) in _fixes.indexed)
          KashoChip(key: Key('goal-fix-$i'), label: label, onTap: fix),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final byDate = _shape == _Shape.byDate;
    // One slot under the amount: the cap caption, or a warning or error
    // in its place, so the message is next to the field it is about.
    final amountMessage =
        _errorFor(_Field.amount) ??
        switch (widget.capacity) {
          final cap? => FieldMessage(
            cap.isFull
                ? 'Bills and your current goals already use the savings '
                      'share of this month'
                : 'You can save up to '
                      '${formatRupees(cap.monthlyMax)} a month — keeps '
                      'about ${formatRupees(cap.dailyKept)} a day for '
                      'spending',
            tone: FieldTone.caption,
            textKey: const Key('goal-cap'),
          ),
          null => null,
        };
    return KashoSheet(
      title: widget.initial == null ? 'Add a goal' : 'Edit goal',
      header: KashoSegmented<_Shape>(
        key: const Key('goal-shape'),
        segments: const {
          _Shape.byDate: 'By a date',
          _Shape.monthly: 'Every month',
        },
        selected: _shape,
        onChanged: (s) => setState(() {
          _shape = s;
          _error = null;
          _fixes = const [];
        }),
      ),
      action: PrimaryButton(
        key: const Key('save-goal'),
        label: 'Save',
        onPressed: _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KashoTextField(
              key: const Key('goal-name'),
              controller: _name,
              hint: 'Goa trip, new phone, emergency fund…',
              textCapitalization: TextCapitalization.sentences,
            ),
            ?_errorFor(_Field.name),
            const SizedBox(height: KashoTokens.s3),
            KashoTextField(
              key: const Key('goal-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              prefix: '₹ ',
              hint: byDate ? 'How much in all' : 'How much each month',
            ),
            ?amountMessage,
            if (byDate) ...[
              const SizedBox(height: KashoTokens.s4),
              Text(
                'By',
                style: KashoType.caption.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s2),
              KeyedSubtree(
                key: ValueKey(_pickerGen),
                child: MonthDayPicker(
                  key: const Key('goal-by'),
                  from: widget.today,
                  initial: _by,
                  months: 36,
                  semanticLabel: 'By',
                  onChanged: (d) => _by = d,
                ),
              ),
              ?_errorFor(_Field.date),
            ],
            const SizedBox(height: KashoTokens.s3),
            DetailRow(
              key: const Key('goal-surprise'),
              label: 'Keep it a surprise',
              caption: 'Shown only as “Surprise”',
              trailing: Switch(
                value: _surprise,
                onChanged: (v) => setState(() => _surprise = v),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
