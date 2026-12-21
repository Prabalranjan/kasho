/// Add or change a yearly bill, from Settings and from the Bills page
/// (CEO 2026-12-18).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/goals/goal.dart';
import '../inputs/inputs.dart';
import 'components/components.dart';
import 'rupee_input.dart';

/// The answer of [YearlySheet].
final class YearlyForm {
  /// Creates the answer.
  const YearlyForm(this.name, this.amount, this.renewsOn);

  /// What the bill is for.
  final String name;

  /// Paid at each renewal.
  final Money amount;

  /// Next renewal.
  final CalendarDate renewsOn;
}

/// Add or edit a yearly / quarterly bill: name, amount and next renewal.
class YearlySheet extends StatefulWidget {
  /// Creates the sheet; [pot] null adds a bill.
  const YearlySheet({required this.today, this.pot, super.key});

  /// The bill being changed.
  final Goal? pot;

  /// The earliest renewal.
  final CalendarDate today;

  @override
  State<YearlySheet> createState() => _YearlySheetState();
}

class _YearlySheetState extends State<YearlySheet> {
  late final _name = TextEditingController(text: widget.pot?.name ?? '');
  late final _amount = TextEditingController(
    text: widget.pot?.targetMax == null
        ? ''
        : rupeesForInput(widget.pot!.targetMax!),
  );
  late CalendarDate _renews = widget.pot?.deadline ?? widget.today.addMonths(1);
  String? _error;

  /// The field [_error] is shown under (0 name, 1 amount, 2 date): next to
  /// its field, never at the bottom (CEO 2026-12-22).
  int _errorAt = 0;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseRupees(_amount.text);
    void fail(int at, String message) => setState(() {
      _error = message;
      _errorAt = at;
    });
    if (_name.text.trim().isEmpty) {
      fail(0, 'Name this bill, e.g. Prime');
    } else if (amount == null || !amount.isPositive) {
      fail(1, 'Enter the amount, e.g. 1499');
    } else if (_renews.isBefore(widget.today)) {
      fail(2, 'Pick a renewal date from today on');
    } else {
      Navigator.pop(context, YearlyForm(_name.text, amount, _renews));
    }
  }

  Widget? _errorFor(int field) => switch (_error) {
    final e? when _errorAt == field => FieldMessage(e),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return KashoSheet(
      title: widget.pot == null ? 'Add a yearly bill' : 'Edit yearly bill',
      action: PrimaryButton(
        key: const Key('save-yearly'),
        label: 'Save',
        onPressed: _save,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KashoTextField(
              key: const Key('yearly-name'),
              controller: _name,
              hint: 'Prime, insurance, school fees…',
              textCapitalization: TextCapitalization.sentences,
            ),
            ?_errorFor(0),
            const SizedBox(height: KashoTokens.s3),
            KashoTextField(
              key: const Key('yearly-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              prefix: '₹ ',
              hint: 'Amount each renewal',
            ),
            ?_errorFor(1),
            const SizedBox(height: KashoTokens.s4),
            Text(
              'Renews next on',
              style: KashoType.caption.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s2),
            MonthDayPicker(
              key: const Key('yearly-renews'),
              from: widget.today,
              initial: _renews,
              months: 13,
              semanticLabel: 'Renews on',
              onChanged: (d) => _renews = d,
            ),
            ?_errorFor(2),
          ],
        ),
      ),
    );
  }
}
