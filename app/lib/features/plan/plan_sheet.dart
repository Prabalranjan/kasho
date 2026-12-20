/// "Your plan": what the user plans to spend, for today or every day until
/// salary, with live advice from the engine (ADR-0013; CEO 2026-12-15).
///
/// **Home hook** (UI-08 reserved a chip under "left today"):
/// ```dart
/// onEditPlan: () async {
///   final change = await openPlanSheet(context, services, maskAmounts: hidden);
///   if (change != null) await home.refresh();
/// }
/// ```
library;

import 'package:material_ui/material_ui.dart';

import '../../app/kasho_services.dart';
import '../../app/plan/plan_controller.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../../domain/plan/spending_plan.dart';
import '../common/components/components.dart';
import '../inputs/amount_keypad.dart';

/// What the plan sheet changed.
sealed class PlanChange {
  const PlanChange();
}

/// A plan was saved.
final class PlanSaved extends PlanChange {
  /// Creates the change.
  const PlanSaved(this.plan);

  /// The saved plan.
  final SpendingPlan plan;
}

/// The plan was removed; the limit is Kasho's number again.
final class PlanCleared extends PlanChange {
  /// Creates the change.
  const PlanCleared();
}

/// Opens the plan sheet. Returns what changed, or null if nothing did
/// (closed, or setup not finished). [maskAmounts] hides ₹ amounts (privacy
/// mask, WP 1b-UI-06).
Future<PlanChange?> openPlanSheet(
  BuildContext context,
  KashoServices services, {
  CalendarDate Function()? today,
  bool maskAmounts = false,
}) async {
  final controller = PlanController(services, today: today);
  final day = await controller.load();
  if (day == null || !context.mounted) return null;
  return showKashoSheet<PlanChange>(
    context: context,
    builder: (_) =>
        PlanSheet(controller: controller, day: day, maskAmounts: maskAmounts),
  );
}

/// The sheet body: scope, keypad and the advice line.
class PlanSheet extends StatefulWidget {
  /// Creates the sheet.
  const PlanSheet({
    required this.controller,
    required this.day,
    this.maskAmounts = false,
    super.key,
  });

  /// Saves and advises.
  final PlanController controller;

  /// Today's numbers.
  final PlanDay day;

  /// Hide ₹ amounts.
  final bool maskAmounts;

  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  late PlanScope _scope = widget.day.plan?.scope ?? PlanScope.today;
  late Money _amount = widget.day.plan?.daily ?? widget.day.allowance;
  bool _busy = false;

  String _mask(String s) => widget.maskAmounts ? maskRupees(s) : s;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final plan = await widget.controller.save(_amount, _scope);
      if (mounted) Navigator.pop(context, PlanSaved(plan));
    } on Object catch (e) {
      debugPrint('Saving the plan failed: ${e.runtimeType}');
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    setState(() => _busy = true);
    try {
      await widget.controller.clear();
      if (mounted) Navigator.pop(context, const PlanCleared());
    } on Object catch (e) {
      debugPrint('Clearing the plan failed: ${e.runtimeType}');
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final (_, advice) = widget.controller.advise(widget.day, _amount, _scope);
    return KashoSheet(
      title: 'Your plan',
      expand: true,
      header: KashoChoiceChips<PlanScope>(
        key: const Key('plan-scope'),
        options: const {
          PlanScope.today: 'Today',
          PlanScope.untilSalary: 'Every day until salary',
        },
        selected: _scope,
        onChanged: (s) => setState(() => _scope = s),
      ),
      action: PrimaryButton(
        key: const Key('plan-save'),
        label: 'Save plan',
        busy: _busy,
        onPressed: _busy ? null : _save,
      ),
      secondary: widget.day.plan == null
          ? null
          : QuietButton(
              key: const Key('plan-clear'),
              label: 'Use Kasho’s number',
              onPressed: _busy ? null : _clear,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _mask(
              'Kasho’s number today: ${formatRupees(widget.day.allowance)}',
            ),
            key: const Key('plan-kasho-number'),
            style: KashoType.body.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: KashoTokens.s2),
          Text(
            _mask(advice),
            key: const Key('plan-advice'),
            style: KashoType.body.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: KashoTokens.s3),
          Expanded(
            child: AmountKeypad(
              key: const Key('plan-keypad'),
              initial: _amount,
              semanticLabel: 'Planned spending per day',
              onChanged: (m) => setState(() => _amount = m),
            ),
          ),
        ],
      ),
    );
  }
}
