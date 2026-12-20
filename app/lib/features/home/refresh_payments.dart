import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../common/components/components.dart';

/// Home's Refresh button (CEO 2026-12-16): the icon turns while missed
/// payments are being read. Still when Remove animations is on.
class RefreshPaymentsButton extends StatefulWidget {
  /// Creates the button.
  const RefreshPaymentsButton({
    required this.busy,
    required this.onPressed,
    super.key,
  });

  /// True while a refresh runs.
  final bool busy;

  /// Starts a refresh.
  final VoidCallback onPressed;

  @override
  State<RefreshPaymentsButton> createState() => _RefreshPaymentsButtonState();
}

class _RefreshPaymentsButtonState extends State<RefreshPaymentsButton>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didUpdateWidget(RefreshPaymentsButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    final animate = widget.busy && !KashoMotion.of(context).reduced;
    if (animate && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!animate && _spin.isAnimating) {
      // Finish the turn so the icon comes to rest upright.
      _spin.forward(from: _spin.value).then((_) {
        if (mounted) _spin.value = 0;
      });
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return RotationTransition(
      turns: CurvedAnimation(parent: _spin, curve: Curves.easeInOut),
      child: KashoIconButton(
        key: const Key('refresh-payments'),
        icon: LucideIcons300.refreshCw,
        tooltip: 'Find missed payments',
        color: widget.busy ? t.accent : t.textSecondary,
        onPressed: widget.busy
            ? null
            : () {
                KashoHaptics.play(KashoHaptic.light);
                widget.onPressed();
              },
      ),
    );
  }
}

/// The Refresh result, hopping in beside the buttons (CEO 2026-12-16: near
/// the button, not at the bottom). Give it a new [key] per message.
class HopNote extends StatelessWidget {
  /// Creates the note.
  const HopNote({required this.text, super.key});

  /// What the refresh found.
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(KashoTokens.rPill),
        border: Border.all(color: t.hairlineStrong),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: KashoTokens.s4,
          vertical: KashoTokens.s2,
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KashoType.caption.copyWith(color: t.textPrimary),
        ),
      ),
    );
  }
}

/// One Refresh result; a new one replays the hop even for the same text.
final class RefreshNote {
  /// Creates a note.
  RefreshNote(this.text);

  /// What the refresh found.
  final String text;
}
