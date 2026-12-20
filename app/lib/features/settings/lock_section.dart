/// Settings → Security → "Secure app" (phase-1e WP 1e-02).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/security/app_lock.dart';
import '../../app/theme/kasho_tokens.dart';
import '../common/components/components.dart';

/// The "Lock Kasho" row: turning it on asks the phone's unlock once first.
class LockSection extends StatefulWidget {
  /// Creates the row.
  const LockSection({required this.lock, super.key});

  /// The app lock.
  final AppLock lock;

  @override
  State<LockSection> createState() => _LockSectionState();
}

class _LockSectionState extends State<LockSection> {
  String? _note;

  Future<void> _switch(bool on) async {
    if (!on) {
      setState(() => _note = null);
      await widget.lock.turnOff();
      return;
    }
    final ok = await widget.lock.turnOn();
    if (!mounted) return;
    setState(
      () => _note = ok
          ? null
          : 'Your phone didn’t confirm it’s you. Check that it has a screen '
                'lock, then try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final note = _note;
    return Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Secure app'),
          const SizedBox(height: KashoTokens.s3),
          GroupedList(
            children: [
              ListenableBuilder(
                listenable: widget.lock,
                builder: (context, _) => DetailRow(
                  key: const Key('lock-kasho'),
                  label: 'Secure app',
                  caption:
                      'Ask for your fingerprint, face or PIN to open Kasho',
                  trailing: Switch(
                    value: widget.lock.enabled,
                    onChanged: _switch,
                  ),
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: KashoTokens.s2),
            Text(
              note,
              key: const Key('lock-note'),
              style: KashoType.caption.copyWith(color: t.attention),
            ),
          ],
        ],
      ),
    );
  }
}
