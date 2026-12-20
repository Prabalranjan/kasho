/// "Already added from your bank alert?" (backlog B-26): asked before a
/// typed spend is saved when a counted alert for the same amount, the same
/// day and within ±3 h is already there (`HomeController.capturedLike`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/home_controller.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../common/components/components.dart';

/// The answer to "Already added from your bank alert?".
typedef DuplicateAnswer = ({bool add, String? alertId});

/// Whether the spend of [amount] (at [paidAt], or now) should be saved:
/// `add` true when there is no matching alert or the user tapped "Add
/// anyway" (then `alertId` is that alert, kept apart from the new spend);
/// false for "Don't add". Null: the question was dismissed (stay on the
/// add sheet). If the check itself fails the spend is saved.
Future<DuplicateAnswer?> addDespiteAlert(
  BuildContext context,
  HomeController controller, {
  required Money amount,
  DateTime? paidAt,
}) async {
  try {
    final match = await controller.capturedLike(amount: amount, paidAt: paidAt);
    if (match == null || !context.mounted) return (add: true, alertId: null);
    final add = await showKashoSheet<bool>(
      context: context,
      builder: (sheet) => KashoSheet(
        title: 'Already added from your bank alert?',
        action: PrimaryButton(
          key: const Key('duplicate-dont-add'),
          label: 'Don’t add',
          onPressed: () => Navigator.of(sheet).pop(false),
        ),
        secondary: QuietButton(
          key: const Key('duplicate-add-anyway'),
          label: 'Add anyway',
          onPressed: () => Navigator.of(sheet).pop(true),
        ),
        child: Text(
          'Kasho already counted ${formatRupees(amount)}'
          '${match.merchant == null ? '' : ' to ${match.merchant}'} '
          'from a bank alert around then.',
          style: KashoType.body.copyWith(
            color: KashoTokens.of(context).textSecondary,
          ),
        ),
      ),
    );
    return add == null ? null : (add: add, alertId: match.id);
  } on Object catch (e) {
    debugPrint('Duplicate check failed: ${e.runtimeType}');
    return (add: true, alertId: null);
  }
}
