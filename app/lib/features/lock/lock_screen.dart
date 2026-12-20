/// The lock screen (phase-1e WP 1e-02): shown instead of the app, never
/// over it, while "Lock Kasho" is on and Kasho is locked.
library;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/security/app_lock.dart';
import '../../app/theme/kasho_tokens.dart';
import '../common/components/components.dart';

/// Kasho's name, a lock and "Unlock". Asks the phone at once when shown.
class LockScreen extends StatefulWidget {
  /// Creates the screen.
  const LockScreen({required this.lock, super.key});

  /// The app lock.
  final AppLock lock;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    final ok = await widget.lock.unlock();
    if (mounted && !ok) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(KashoTokens.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(LucideIcons300.lockKeyhole, size: 56, color: t.accent),
              const SizedBox(height: KashoTokens.s5),
              Text(
                'Kasho is locked',
                textAlign: TextAlign.center,
                style: KashoType.title.copyWith(color: t.textPrimary),
              ),
              const SizedBox(height: KashoTokens.s3),
              Text(
                _failed
                    ? 'Not unlocked. Try again when you’re ready.'
                    : 'Use your fingerprint, face or phone PIN.',
                key: const Key('lock-message'),
                textAlign: TextAlign.center,
                style: KashoType.body.copyWith(color: t.textSecondary),
              ),
              const Spacer(),
              PrimaryButton(
                key: const Key('lock-unlock'),
                label: 'Unlock',
                onPressed: _unlock,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
