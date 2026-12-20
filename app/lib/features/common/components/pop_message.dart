/// Short messages that pop out of the app and back into it (CEO
/// 2026-12-18): saved, undo, refresh. They replace Material snack bars,
/// which slide away and vanish.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/kasho_motion.dart';
import '../../../app/theme/kasho_tokens.dart';

/// Grows and fades a child in, and back out in reverse.
Widget popTransition(
  Widget child,
  Animation<double> animation, {
  Alignment alignment = Alignment.bottomCenter,
}) => FadeTransition(
  opacity: CurvedAnimation(parent: animation, curve: const Interval(0, 0.6)),
  child: ScaleTransition(
    alignment: alignment,
    scale: Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    ),
    child: child,
  ),
);

final _showing = Expando<OverlayEntry>('pop message');

/// Shows [text] above the bottom of the screen for a few seconds, replacing
/// the message already there. [actionLabel] and [onAction] add a button
/// (Undo), and the message then stays a little longer.
void showPopMessage(
  BuildContext context,
  String text, {
  String? actionLabel,
  VoidCallback? onAction,
  Key? key,
  Key? actionKey,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _showing[overlay]?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _PopMessage(
      key: key,
      text: text,
      actionLabel: actionLabel,
      onAction: onAction,
      actionKey: actionKey,
      onGone: () {
        if (!identical(_showing[overlay], entry)) return;
        _showing[overlay] = null;
        entry.remove();
      },
    ),
  );
  _showing[overlay] = entry;
  overlay.insert(entry);
}

/// Removes the message on screen at once. A sheet does this as it opens, so
/// a message never lies over its buttons.
void hidePopMessage(BuildContext context) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _showing[overlay]?.remove();
  _showing[overlay] = null;
}

class _PopMessage extends StatefulWidget {
  const _PopMessage({
    required this.text,
    required this.onGone,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    super.key,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final VoidCallback onGone;

  @override
  State<_PopMessage> createState() => _PopMessageState();
}

class _PopMessageState extends State<_PopMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this);
  Timer? _timer;
  bool _started = false, _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = KashoMotion.of(context);
    _pop
      ..duration = motion.pop
      ..reverseDuration = motion.quick;
    if (_started) return;
    _started = true;
    _pop.forward();
    // With a screen reader an action must not run away: it stays until
    // used or tapped.
    final reading = MediaQuery.accessibleNavigationOf(context);
    if (reading && widget.onAction != null) return;
    final seconds = widget.onAction != null ? 6 : 4;
    _timer = Timer(Duration(seconds: reading ? seconds * 2 : seconds), _leave);
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _timer?.cancel();
    await _pop.reverse();
    if (mounted) widget.onGone();
  }

  void _act() {
    if (_leaving) return;
    widget.onAction?.call();
    _leave();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final media = MediaQuery.of(context);
    final label = widget.actionLabel;
    return Positioned(
      left: KashoTokens.gutter,
      right: KashoTokens.gutter,
      // Just above the Add button, which it seems to come out of.
      bottom:
          media.viewPadding.bottom +
          media.viewInsets.bottom +
          KashoTokens.s14 +
          KashoTokens.s4 +
          KashoTokens.s3,
      child: Center(
        child: popTransition(
          Material(
            color: t.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KashoTokens.rControl),
              side: BorderSide(color: t.hairlineStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: GestureDetector(
              onTap: _leave,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  KashoTokens.s5,
                  KashoTokens.s1,
                  label == null ? KashoTokens.s5 : KashoTokens.s2,
                  KashoTokens.s1,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Semantics(
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: KashoTokens.s2,
                            ),
                            child: Text(
                              widget.text,
                              style: KashoType.callout.copyWith(
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (label != null)
                        TextButton(
                          key: widget.actionKey,
                          onPressed: _act,
                          child: Text(label),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _pop,
        ),
      ),
    );
  }
}
