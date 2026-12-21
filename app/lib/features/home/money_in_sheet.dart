/// Where an extra money in goes (CEO ruling B-90, 2026-12-20/21): asked
/// once when goals are behind this cycle, and changed later from the
/// entry's details.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/home_controller.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';
import '../inputs/amount_keypad.dart';
import '../inputs/kasho_segmented.dart';

/// The three answers.
enum MoneyInUse {
  /// Goals first: they catch up, the rest is for spending.
  goals,

  /// All of it for spending; goals stay behind.
  spending,

  /// The user picks how much goes to goals.
  choose,
}

/// Asks where [question]'s money goes; pops the part kept for spending, or
/// null when closed without an answer.
class MoneyInSheet extends StatefulWidget {
  /// Creates the sheet.
  const MoneyInSheet({required this.question, required this.hidden, super.key});

  /// The money in and what goals would take.
  final MoneyInQuestion question;

  /// Amounts masked ("Hide amounts").
  final bool hidden;

  @override
  State<MoneyInSheet> createState() => _MoneyInSheetState();
}

class _MoneyInSheetState extends State<MoneyInSheet> {
  late MoneyInUse _use;
  late Money _toGoals;

  Money get _amount => widget.question.entry.amount;

  @override
  void initState() {
    super.initState();
    final kept = widget.question.forSpending;
    _use = switch (kept) {
      null || Money(isZero: true) => MoneyInUse.goals,
      final k when k >= _amount => MoneyInUse.spending,
      _ => MoneyInUse.choose,
    };
    _toGoals = kept == null || kept >= _amount || kept.isZero
        ? _min(widget.question.goalsTake, _amount)
        : _amount - kept;
  }

  static Money _min(Money a, Money b) => a < b ? a : b;

  Money get _forSpending => switch (_use) {
    MoneyInUse.goals => Money.zero,
    MoneyInUse.spending => _amount,
    MoneyInUse.choose => _amount - _min(_toGoals, _amount),
  };

  String _rupees(Money m) => widget.hidden ? '₹ ••••' : formatRupees(m);

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final behind = widget.question.goalsTake;
    return KashoSheet(
      title: 'Where should this money go?',
      action: PrimaryButton(
        key: const Key('money-in-done'),
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(_forSpending),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              behind.isPositive
                  ? '${_rupees(_amount)} came in. Your goals are '
                        '${_rupees(behind)} behind this month.'
                  : '${_rupees(_amount)} came in. Your goals are on track, '
                        'so it is all for spending either way.',
              key: const Key('money-in-text'),
              style: KashoType.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s5),
            KashoSegmented<MoneyInUse>(
              key: const Key('money-in-choice'),
              segments: const {
                MoneyInUse.goals: 'Catch up goals',
                MoneyInUse.spending: 'All to spending',
                MoneyInUse.choose: 'Choose',
              },
              selected: _use,
              onChanged: (u) => setState(() => _use = u),
            ),
            const SizedBox(height: KashoTokens.s4),
            Text(
              switch (_use) {
                MoneyInUse.goals =>
                  'Goals catch up first; anything left is for spending.',
                MoneyInUse.spending =>
                  'All of it adds to what you can spend. Goals stay behind.',
                MoneyInUse.choose => 'How much goes to goals?',
              },
              key: const Key('money-in-hint'),
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
            if (_use == MoneyInUse.choose) ...[
              const SizedBox(height: KashoTokens.s3),
              AmountKeypad(
                key: const Key('money-in-keypad'),
                initial: _toGoals,
                semanticLabel: 'Amount to goals',
                onChanged: (m) => setState(() => _toGoals = m),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
