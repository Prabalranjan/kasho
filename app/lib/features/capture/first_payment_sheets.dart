/// The first-payment guide's sheets (CEO 2026-12-21): how to turn on
/// notification access, step by step, then "make one small payment".
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';
import '../common/components/components.dart';

/// Numbered steps, one per line.
class _Steps extends StatelessWidget {
  const _Steps(this.steps);

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: KashoTokens.s3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.accentSoft,
                    borderRadius: BorderRadius.circular(KashoTokens.rPill),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: KashoType.caption.copyWith(color: t.accent),
                  ),
                ),
                const SizedBox(width: KashoTokens.s3),
                Expanded(
                  child: Text(
                    step,
                    style: KashoType.body.copyWith(color: t.textPrimary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// How to turn on notification access. Pops true for "Turn on", false or
/// null for "Later".
class TurnOnTrackingSheet extends StatelessWidget {
  /// Creates the sheet.
  const TurnOnTrackingSheet({super.key});

  /// The steps, in order (also read by tests).
  static const steps = [
    'Tap Turn on. Kasho shows what it reads and why; tap I agree.',
    'Android opens Notification access. Find Kasho in the list and tap it.',
    'Switch on Allow notification access, then tap Allow.',
    'Come back to Kasho with the back button. That’s it.',
  ];

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return KashoSheet(
      title: 'Let Kasho add your payments',
      action: PrimaryButton(
        key: const Key('guide-turn-on'),
        label: 'Turn on',
        onPressed: () => Navigator.of(context).pop(true),
      ),
      secondary: QuietButton(
        key: const Key('guide-later'),
        label: 'Later',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Kasho reads your bank and UPI payment alerts on this phone, so '
              'you don’t have to type every spend. Nothing leaves your phone.',
              style: KashoType.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s5),
            const _Steps(steps),
            const SizedBox(height: KashoTokens.s2),
            Text(
              'If Android says “Restricted setting”: open Settings > Apps > '
              'Kasho, tap ⋮ at the top right, choose Allow restricted '
              'settings, then try again.',
              key: const Key('guide-restricted'),
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Access is on: asks for one small payment, Kasho's first food.
class FirstPaymentSheet extends StatelessWidget {
  /// Creates the sheet.
  const FirstPaymentSheet({super.key});

  /// The steps, in order.
  static const steps = [
    'Pay something small with the UPI app you always use: ₹1 to a friend, '
        'or your next tea.',
    'When your bank’s alert comes, Kasho opens it in To review.',
    'Check the amount and tap Confirm.',
  ];

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return KashoSheet(
      title: 'Now give Kasho its first payment',
      action: PrimaryButton(
        key: const Key('guide-pay-ok'),
        label: 'Okay',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Kasho doesn’t know yet how your bank’s messages look on this '
              'phone. One payment teaches it.',
              style: KashoType.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: KashoTokens.s5),
            const _Steps(steps),
            const SizedBox(height: KashoTokens.s2),
            Text(
              'After that, alerts like it are added by themselves. A new kind '
              'of alert waits in To review once, the same way.',
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
