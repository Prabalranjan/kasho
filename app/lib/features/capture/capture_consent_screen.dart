/// Prominent disclosure before notification access (Play User Data policy,
/// BLUEPRINT §7.5, ADR-0002 follow-up "prominent-disclosure consent
/// screen"). Plain and token-driven so the premium restyle carries over.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';

/// Explains what Kasho reads and asks for consent.
class CaptureConsentScreen extends StatelessWidget {
  /// Creates the screen. [onAgree] records consent and opens the system
  /// notification-access page.
  const CaptureConsentScreen({required this.onAgree, super.key});

  /// Called when the user agrees.
  final Future<void> Function() onAgree;

  static const _points = [
    (
      'What Kasho reads',
      'Notifications from your SMS app (for bank SMS), HDFC Bank, TMB, '
          'Google Pay, PhonePe, Paytm, BHIM and CRED. Only ones that mention '
          'money. Other apps, your SMS inbox, chats and OTPs are skipped and '
          'never saved.',
    ),
    (
      'Why',
      'To add your spends, salary and bill payments automatically, so your '
          'safe-to-spend stays right without typing.',
    ),
    (
      'It stays on this phone',
      'Alerts are read on your phone and kept encrypted until Kasho reads '
          'them. Only the amount, date, account, payee and which bank or app '
          'sent it are saved; the message text is not. Nothing is sent '
          'anywhere.',
    ),
    (
      'You stay in control',
      'Anything Kasho is unsure about waits for you in the review list. '
          'Turn it off any time: Settings > Automatic tracking > turn off '
          'notification access.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Automatic tracking')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: KashoTokens.s4),
                    Text(
                      'Kasho can read your payment alerts',
                      style: KashoType.title.copyWith(color: t.textPrimary),
                    ),
                    const SizedBox(height: KashoTokens.s4),
                    for (final (title, body) in _points) ...[
                      Text(
                        title,
                        style: KashoType.headline.copyWith(
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: KashoTokens.s1),
                      Text(
                        body,
                        style: KashoType.callout.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                      const SizedBox(height: KashoTokens.s4),
                    ],
                  ],
                ),
              ),
              FilledButton(
                key: const Key('capture-agree'),
                onPressed: () async {
                  await onAgree();
                  if (context.mounted) Navigator.of(context).pop(true);
                },
                child: const Text('Agree and turn on'),
              ),
              TextButton(
                key: const Key('capture-not-now'),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Not now'),
              ),
              const SizedBox(height: KashoTokens.s2),
            ],
          ),
        ),
      ),
    );
  }
}
