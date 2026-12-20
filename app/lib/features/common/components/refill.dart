/// The refill (CEO 2026-12-18): on Refresh, home's numbers count up from ₹0
/// and the fuel rises from empty to its level, with a rising vibration
/// ([KashoHaptics.rise]). Under Remove animations the numbers just show.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/kasho_motion.dart';

/// Starts refills; a [RefillScope] plays them.
final class RefillController extends ChangeNotifier {
  /// Plays one refill.
  void play() => notifyListeners();
}

/// How far a refill has got below it: 0 is empty, 1 is the real value.
class Refill extends InheritedWidget {
  /// Creates the value.
  const Refill({required this.progress, required super.child, super.key});

  /// 0…1; 1 when no refill is playing.
  final double progress;

  /// The progress above [context], 1 when there is none.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Refill>()?.progress ?? 1;

  @override
  bool updateShouldNotify(Refill old) => old.progress != progress;
}

/// Plays [controller]'s refills over [child].
class RefillScope extends StatefulWidget {
  /// Creates the scope.
  const RefillScope({required this.controller, required this.child, super.key});

  /// Says when to play.
  final RefillController controller;

  /// What fills (the tank and its numbers).
  final Widget child;

  /// How long one refill takes.
  static const duration = Duration(milliseconds: 1400);

  @override
  State<RefillScope> createState() => _RefillScopeState();
}

class _RefillScopeState extends State<RefillScope>
    with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
    vsync: this,
    duration: RefillScope.duration,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_play);
  }

  @override
  void didUpdateWidget(RefillScope old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_play);
      widget.controller.addListener(_play);
    }
  }

  void _play() {
    if (!mounted) return;
    if (KashoMotion.of(context).reduced) {
      KashoHaptics.play(KashoHaptic.light);
      return;
    }
    KashoHaptics.rise(RefillScope.duration);
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_play);
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    child: widget.child,
    builder: (context, child) => Refill(
      progress: Curves.easeOutCubic.transform(_run.value),
      child: child!,
    ),
  );
}
