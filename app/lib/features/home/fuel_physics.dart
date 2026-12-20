/// How the fuel in home's tank moves (CEO 2026-12-18: "add some physics
/// so it looks real", on top of the tilt).
///
/// Three parts, each a damped spring stepped once a frame:
/// - **Lean:** the surface follows the phone's roll with a little lag and
///   overshoot, then settles, the way water does when a glass tilts.
/// - **Slosh:** the tank's first standing wave (ends up, middle down, and
///   back). A quick turn of the phone, a shake or a bump starts it; it
///   rings a few times and dies away.
/// - **Ripple:** a faster, shallower wave, started by shakes and by the
///   level dropping when a payment comes in.
///
/// Pure arithmetic: the widget feeds it the sensors and paints the result.
library;

import 'dart:math' as math;

/// The fuel's motion state.
final class FuelPhysics {
  /// Spring of the lean (1/s²) and its damping (1/s): under-damped, so a
  /// tilt overshoots a little and settles in about a second and a half.
  static const leanSpring = 26.0, leanDamping = 3.2;

  /// Spring and damping of the slosh wave: rings 3–4 times.
  static const sloshSpring = 90.0, sloshDamping = 1.6;

  /// Spring and damping of the ripple: quicker, dies sooner.
  static const rippleSpring = 260.0, rippleDamping = 3.5;

  /// Largest slosh and ripple, in logical pixels at mid level.
  static const maxSlosh = 9.0, maxRipple = 4.0;

  /// Largest step taken at once, so a dropped frame never explodes.
  static const maxStep = 1 / 30;

  /// The surface's roll now (radians) and how fast it turns.
  double lean = 0, leanVelocity = 0;

  /// Slosh height at the ends (px) and its speed.
  double slosh = 0, sloshVelocity = 0;

  /// Ripple height (px) and its speed.
  double ripple = 0, rippleVelocity = 0;

  /// Travelling phase of the ripple (radians).
  double ripplePhase = 0;

  /// Whether everything has come to rest.
  bool get atRest =>
      leanVelocity.abs() < 1e-3 &&
      slosh.abs() < 0.05 &&
      sloshVelocity.abs() < 0.05 &&
      ripple.abs() < 0.05 &&
      rippleVelocity.abs() < 0.05;

  /// Moves time on by [dt] seconds towards the phone's [roll].
  void step(double dt, double roll) {
    var left = dt.clamp(0.0, 0.25);
    while (left > 0) {
      final h = math.min(left, maxStep);
      left -= h;
      final leanAcc = leanSpring * (roll - lean) - leanDamping * leanVelocity;
      leanVelocity += leanAcc * h;
      lean += leanVelocity * h;
      // The lean's swing feeds the slosh: a quick turn throws the fuel
      // to one side and it sloshes back.
      final sloshAcc =
          -sloshSpring * slosh - sloshDamping * sloshVelocity - leanAcc * 6.0;
      sloshVelocity += sloshAcc * h;
      slosh = (slosh + sloshVelocity * h).clamp(-maxSlosh, maxSlosh);
      final rippleAcc = -rippleSpring * ripple - rippleDamping * rippleVelocity;
      rippleVelocity += rippleAcc * h;
      ripple = (ripple + rippleVelocity * h).clamp(-maxRipple, maxRipple);
      ripplePhase = (ripplePhase + h * 7) % (2 * math.pi);
    }
  }

  /// A shake or bump of [strength] (m/s² of movement beyond gravity):
  /// small ones are ignored, a firm one sloshes and ripples the fuel.
  void shake(double strength) {
    final over = strength - 1.2;
    if (over <= 0) return;
    final push = math.min(over, 8.0);
    sloshVelocity += push * 9 * (sloshVelocity >= 0 ? 1 : -1);
    rippleVelocity += push * 6;
  }

  /// The level just moved by [delta] (0…1 of the tank): a drop ripples and
  /// rocks the surface a little.
  void levelChanged(double delta) {
    final d = delta.abs().clamp(0.0, 0.5);
    if (d == 0) return;
    rippleVelocity += 40 * d + 8;
    sloshVelocity += 30 * d;
  }

  /// Stops all motion (Remove animations).
  void reset() {
    lean = leanVelocity = 0;
    slosh = sloshVelocity = 0;
    ripple = rippleVelocity = 0;
  }

  /// Surface offset (px, down positive) at [u], 0 at the left edge and 1
  /// at the right, before the lean: the slosh's standing wave plus the
  /// ripple, scaled by [scale] (0 at full or empty, so the edges stay
  /// clean).
  double waveAt(double u, double scale) =>
      scale *
      (slosh * math.cos(2 * math.pi * u) +
          ripple * math.sin(4 * math.pi * u - ripplePhase));
}
