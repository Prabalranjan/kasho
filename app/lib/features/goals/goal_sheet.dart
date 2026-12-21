/// "Add a goal" (CEO 2026-12-16 item 7): a target by a date, or an amount
/// every month; a surprise goal is shown as "Surprise" everywhere public
/// (D13). Saved through [GoalsEditor] after the sheet closes.
///
/// With a [GoalCapacity] the sheet shows how much fits in the goal half and
/// warns, with the exact new limit, when a goal would push today below the
/// safe level (B-07; CEO ruling 2026-12-22 "warn and allow": never blocks).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/goal_capacity.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../common/components/components.dart';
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

  /// What this goal does to the days (B-07, warn and allow); null: no note.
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

  static CalendarDate _endOfMonth(CalendarDate d) =>
      CalendarDate(d.year, d.month, CalendarDate.daysInMonth(d.year, d.month));

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _fail(String message) => setState(() => _error = message);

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
      _fail('What is it for? e.g. Goa trip');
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
        _shape == _Shape.byDate
            ? 'Enter the target, e.g. 20000'
            : 'Enter the amount a month, e.g. 2000',
      );
    } else if (_shape == _Shape.byDate && !_by.isAfter(widget.today)) {
      _fail('Pick a date after today');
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

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final byDate = _shape == _Shape.byDate;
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
            if (widget.capacity case final cap?)
              ListenableBuilder(
                listenable: _amount,
                builder: (context, _) {
                  final note = cap.noteFor(
                    parseRupees(_amount.text),
                    byDate ? _by : null,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(top: KashoTokens.s2),
                    child: Text(
                      note.text,
                      key: const Key('goal-cap'),
                      style: KashoType.caption.copyWith(
                        color: note.warn ? t.attention : t.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            if (byDate) ...[
              const SizedBox(height: KashoTokens.s4),
              Text(
                'By',
                style: KashoType.caption.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: KashoTokens.s2),
              MonthDayPicker(
                key: const Key('goal-by'),
                from: widget.today,
                initial: _by,
                months: 36,
                semanticLabel: 'By',
                onChanged: (d) => setState(() => _by = d),
              ),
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
            if (_error case final e?)
              Padding(
                padding: const EdgeInsets.only(top: KashoTokens.s3),
                child: Text(
                  e,
                  key: const Key('goal-error'),
                  style: KashoType.callout.copyWith(color: t.attention),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
