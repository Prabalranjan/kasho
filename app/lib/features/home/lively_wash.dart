/// Lively (CEO 2026-12-18): with the Appearance option on, the whole app
/// takes a light tint of the day's colour, the same shades as home's fuel
/// tank ([fuelShade]): green, yellow from 50%, orange from 75%, soft red
/// from 90% of today's limit used.
///
/// The wash lies over the top of every screen, sheet and dialog, fading out
/// before the middle (CEO 2026-12-18: the lower part keeps its usual look),
/// and never takes touches. Colour changes ease over
/// [KashoMotion.theme] (instant under Remove animations). While amounts are
/// hidden or home has no number yet it shows nothing.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';
import '../../app/theme/kasho_motion.dart';
import 'fuel_tank.dart';

/// Lays the day's tint over [child] while [appearance] is Lively.
class LivelyWash extends StatelessWidget {
  /// Creates the wash.
  const LivelyWash({required this.appearance, required this.child, super.key});

  /// Holds the Lively switch and today's use.
  final Appearance appearance;

  /// The app.
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: ListenableBuilder(
            listenable: Listenable.merge([appearance, appearance.used]),
            builder: (context, _) {
              final used = appearance.used.value;
              final light = Theme.of(context).brightness == Brightness.light;
              final shade = appearance.lively && used != null
                  ? fuelShade(used)
                  : null;
              return TweenAnimationBuilder<double>(
                tween: Tween(end: shade == null ? 0 : 1),
                duration: KashoMotion.of(context).theme,
                builder: (context, strength, _) =>
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: shade ?? fuelShade(0)),
                      duration: KashoMotion.of(context).theme,
                      builder: (context, color, _) => strength == 0
                          ? const SizedBox.shrink()
                          : _Tint(
                              key: const Key('lively-wash'),
                              color: color!,
                              strength: strength,
                              light: light,
                            ),
                    ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _Tint extends StatelessWidget {
  const _Tint({
    required this.color,
    required this.strength,
    required this.light,
    super.key,
  });

  final Color color;
  final double strength;
  final bool light;

  @override
  Widget build(BuildContext context) {
    // Only the top of the screen takes the colour; it fades out before the
    // middle so the lower part keeps its usual look (CEO 2026-12-18).
    // Light pages need a little more colour to show; dark pages less.
    final top = (light ? 0.22 : 0.15) * strength;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: top),
            color.withValues(alpha: top * 0.35),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.22, 0.45],
        ),
      ),
    );
  }
}
