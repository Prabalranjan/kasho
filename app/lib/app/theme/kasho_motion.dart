/// Motion and haptics (docs/design/ui-direction.md v2 §2.4): calm and
/// precise, no bounce.
///
/// One place decides durations, so "Remove animations" (Android
/// accessibility) is honoured everywhere: every duration collapses to zero
/// (or a short cross-fade) and no widget checks it by hand.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Motion tokens for a [BuildContext].
final class KashoMotion {
  const KashoMotion._(this.reduced);

  /// Motion for [context]: reduced when the system asks for no animations.
  factory KashoMotion.of(BuildContext context) =>
      KashoMotion._(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// Motion for widgets above any [MediaQuery] (the app's theme), read
  /// from the platform's accessibility settings.
  factory KashoMotion.platform() => KashoMotion._(
    WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations,
  );

  /// True when animations are switched off system-wide.
  final bool reduced;

  /// Emphasized decelerate curve.
  static const emphasized = Cubic(0.2, 0, 0, 1);

  /// Press-down feedback (100 ms).
  Duration get tap =>
      reduced ? Duration.zero : const Duration(milliseconds: 100);

  /// Chip select, toggles, colour changes (180 ms).
  Duration get quick =>
      reduced ? Duration.zero : const Duration(milliseconds: 180);

  /// Sheet content, list entrances, voice line swaps (280 ms).
  Duration get standard =>
      reduced ? Duration.zero : const Duration(milliseconds: 280);

  /// Onboarding step transition (420 ms), a 150 ms cross-fade when reduced.
  Duration get step => reduced
      ? const Duration(milliseconds: 150)
      : const Duration(milliseconds: 420);

  /// A message popping out of the app (320 ms, a small overshoot; CEO
  /// 2026-12-18); it goes back in over [quick].
  Duration get pop =>
      reduced ? Duration.zero : const Duration(milliseconds: 320);

  /// Light ↔ dark: every colour token cross-fades together (400 ms,
  /// ui-direction v3 §11); instant when reduced.
  Duration get theme =>
      reduced ? Duration.zero : const Duration(milliseconds: 400);

  /// Number count-up/down (900 ms); zero shows the final value at once.
  Duration get reveal =>
      reduced ? Duration.zero : const Duration(milliseconds: 900);

  /// Sheet open: a spring without overshoot (340 ms, [emphasized]).
  Duration get sheet =>
      reduced ? Duration.zero : const Duration(milliseconds: 340);

  /// How long the purse's reaction line shows before the next setup step
  /// (ui-direction §4.1).
  Duration get reaction =>
      reduced ? Duration.zero : const Duration(milliseconds: 900);

  /// Minimum "doing the maths" time, so it reads as an event (§4.2 S13).
  Duration get thinking =>
      reduced ? Duration.zero : const Duration(milliseconds: 1200);

  /// How long a destructive action must be held (1.6 s). The same with
  /// reduced motion: it is a safety delay, not an animation.
  Duration get hold => const Duration(milliseconds: 1600);

  /// Stagger between home sections fading up (40 ms, at most 6 items).
  Duration staggerFor(int index) =>
      reduced ? Duration.zero : Duration(milliseconds: 40 * index.clamp(0, 5));
}

/// Haptic events (ui-direction §2.4). Never used for overspending or errors.
enum KashoHaptic {
  /// Wheel item passes, chip/segment selection.
  selection,

  /// Keypad key, toggle, sheet snap.
  light,

  /// Primary confirm (Save, Next with a new value).
  confirm,

  /// Setup done, scan result, goal reached, payday.
  success,
}

/// Plays haptics, throttled to one per 35 ms, with an in-app off switch.
abstract final class KashoHaptics {
  /// In-app switch ("You → Sounds & haptics → Vibration").
  static bool enabled = true;

  static DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  /// Minimum gap between two haptics (fast wheel flings).
  static const throttle = Duration(milliseconds: 35);

  /// Plays [event] unless haptics are off or one just played.
  static Future<void> play(KashoHaptic event, {DateTime? now}) async {
    if (!enabled) return;
    final t = now ?? DateTime.now();
    if (t.difference(_last) < throttle) return;
    _last = t;
    switch (event) {
      case KashoHaptic.selection:
        await HapticFeedback.selectionClick();
      case KashoHaptic.light:
        await HapticFeedback.lightImpact();
      case KashoHaptic.confirm:
        await HapticFeedback.mediumImpact();
      case KashoHaptic.success:
        await HapticFeedback.heavyImpact();
    }
  }

  static const _motor = MethodChannel('com.kashoapp.kasho/haptics');

  /// A soft vibration that rises over [length], with fine ticks, for the
  /// refill (CEO 2026-12-18). Uses the phone's vibration motor directly
  /// (composed effects on Android 11+, an amplitude ramp before); a light
  /// tap where neither is there.
  static Future<void> rise(Duration length) async {
    if (!enabled) return;
    try {
      final done = await _motor.invokeMethod<bool>(
        'rise',
        length.inMilliseconds,
      );
      if (done ?? false) return;
    } on MissingPluginException {
      // Tests and platforms without the channel.
    } on PlatformException {
      // No vibrator access: fall back below.
    }
    await HapticFeedback.lightImpact();
  }

  /// Resets the throttle (tests).
  @visibleForTesting
  static void reset() => _last = DateTime.fromMillisecondsSinceEpoch(0);
}
