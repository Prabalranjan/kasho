/// One page transition for the whole app (CEO 2026-12-20: "consistent,
/// clean, seamless, a little modern"). A fade-through: the old page fades
/// out into the page colour, then the new one fades in while settling
/// from 96% to full size. Used by every pushed page (through the theme's
/// [PageTransitionsTheme]) and by pages that switch in place, such as the
/// Settings categories, so every tap feels the same.
///
/// "Remove animations" (Android accessibility) shows the page at once
/// (docs/design/ui-direction.md v2 §2.4).
library;

import 'package:material_ui/material_ui.dart';

import 'kasho_motion.dart';

/// How long an in-place page switch takes; pushed pages use their route's.
const Duration kashoPageDuration = Duration(milliseconds: 320);

/// The new page waits until the old one has half gone: no overlapping text.
const _fadeIn = Interval(0.35, 1, curve: Curves.easeOut);

/// The page underneath fades out in the first part of the push.
const _fadeOut = Interval(0, 0.35, curve: Curves.easeIn);

/// The fade-through for a page entering on [animation] (0 → 1) and, when
/// another page is pushed on top of it, leaving on [secondary].
Widget kashoPageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) {
  if (KashoMotion.of(context).reduced) return child;
  final enter = CurvedAnimation(
    parent: animation,
    curve: KashoMotion.emphasized,
    reverseCurve: KashoMotion.emphasized.flipped,
  );
  // The page underneath stays still (no scale: home is full of frosted
  // glass, and re-blurring a moving page every frame stutters, CEO
  // 2026-12-20) and fades into the page colour, never to the black window
  // behind the first page (light theme).
  return Stack(
    fit: StackFit.passthrough,
    children: [
      RepaintBoundary(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: _fadeIn),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(enter),
            child: child,
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: secondary, curve: _fadeOut),
            child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
          ),
        ),
      ),
    ],
  );
}

/// The app's [PageTransitionsBuilder]: [kashoPageTransition] for every
/// pushed page.
final class KashoPageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the builder.
  const KashoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => kashoPageTransition(context, animation, secondaryAnimation, child);
}

/// The same fade-through for a page that switches in place: give each page
/// its own key; the old one fades out before the new one fades in.
class KashoPageSwitcher extends StatelessWidget {
  /// Creates the switcher.
  const KashoPageSwitcher({required this.child, super.key});

  /// The current page; a new key starts the transition.
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: KashoMotion.of(context).reduced
        ? Duration.zero
        : kashoPageDuration,
    // Each page fades on its own interval, so in and out never overlap.
    switchInCurve: Curves.linear,
    switchOutCurve: Curves.linear,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topCenter,
      children: [...previous, ?current],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: _fadeIn),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(
          CurvedAnimation(parent: animation, curve: KashoMotion.emphasized),
        ),
        child: child,
      ),
    ),
    child: child,
  );
}
