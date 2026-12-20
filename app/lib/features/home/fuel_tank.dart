/// The living hero (ADR-0013 §3; CEO 2026-12-15 and 2026-12-16): the day's
/// limit as a fuel tank, full in the morning, draining as it is used. A
/// slow, shallow wave on the surface keeps it alive, and its colour warms
/// from green to soft red ([fuelShade]). Still under Remove animations.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../common/components/refill.dart';
import 'fuel_physics.dart';

/// Share of the limit used from which the tank (and home's glow) turns
/// soft red.
const tankLowAt = 0.9;

/// How far [used] (0…1) is into the low zone, 0 below [tankLowAt] and 1 at
/// the limit: drives the red tint of the tank and the glow.
double tankWarmth(double used) =>
    ((used - tankLowAt) / (1 - tankLowAt)).clamp(0.0, 1.0);

/// The phone's roll in radians from the accelerometer (gravity included):
/// positive when the left edge is lower. Replaceable in tests.
Stream<double> Function() tankTiltSource = () =>
    accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .map((e) => math.atan2(e.x, e.y));

/// How hard the phone is being moved, beyond gravity (m/s²): shakes and
/// bumps slosh the fuel. Replaceable in tests.
Stream<double> Function() tankShakeSource = () =>
    userAccelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .map((e) => math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z));

/// The fuel shade for [used] (CEO 2026-12-18): pale green up to half,
/// yellow from 50%, orange from 75%, soft red from [tankLowAt]. Each shade
/// blends into the next over the last 5% before its mark.
Color fuelShade(double used) {
  const marks = [
    (0.5, KashoTokens.tankHalf),
    (0.75, KashoTokens.tankWarm),
    (tankLowAt, KashoTokens.tankLow),
  ];
  var shade = KashoTokens.tankPlenty;
  for (final (at, next) in marks) {
    final blend = ((used - (at - 0.05)) / 0.05).clamp(0.0, 1.0);
    if (blend <= 0) break;
    shade = used >= at ? next : Color.lerp(shade, next, blend)!;
  }
  return shade;
}

/// A tank behind [child] holding `1 − used` of its height in fuel. The
/// surface stays level as the phone tilts (CEO 2026-12-16), unless
/// animations are removed.
///
/// While [hidden] the tank shows full and neutral, so its level never
/// hints at a masked amount (v3 §9).
class FuelTank extends StatefulWidget {
  /// Creates the tank.
  const FuelTank({
    required this.used,
    required this.child,
    this.hidden = false,
    super.key,
  });

  /// Share of the limit used, 0…1.
  final double used;

  /// Hide the level.
  final bool hidden;

  /// What sits in the tank (the hero).
  final Widget child;

  @override
  State<FuelTank> createState() => _FuelTankState();
}

class _FuelTankState extends State<FuelTank>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..addListener(_ease);

  StreamSubscription<double>? _tiltSub;
  StreamSubscription<double>? _shakeSub;

  /// Where the phone's roll is heading.
  double _target = 0;

  /// The fuel's lean, slosh and ripple (CEO 2026-12-18).
  final _physics = FuelPhysics();
  final _clock = Stopwatch();
  Duration _last = Duration.zero;

  static const _maxTilt = 0.35;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (KashoMotion.of(context).reduced) {
      _wave.stop();
      _stopTilt();
      _target = 0;
      _physics.reset();
    } else {
      if (!_wave.isAnimating) _wave.repeat();
      _startTilt();
    }
  }

  void _startTilt() {
    if (_tiltSub != null) return;
    try {
      _tiltSub = tankTiltSource().listen(
        (roll) => _target = roll.clamp(-_maxTilt, _maxTilt),
        onError: (Object _) => _stopTilt(),
        cancelOnError: true,
      );
    } on Object {
      _tiltSub = null;
    }
    try {
      _shakeSub = tankShakeSource().listen(
        _physics.shake,
        onError: (Object _) {
          _shakeSub?.cancel();
          _shakeSub = null;
        },
        cancelOnError: true,
      );
    } on Object {
      _shakeSub = null;
    }
    _clock.start();
  }

  void _stopTilt() {
    _tiltSub?.cancel();
    _tiltSub = null;
    _shakeSub?.cancel();
    _shakeSub = null;
    _clock.stop();
  }

  /// Each frame the physics moves on by the time since the last one: the
  /// surface leans after the phone's roll, overshoots a little and settles,
  /// and any slosh or ripple rings down.
  void _ease() {
    final now = _clock.elapsed;
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt > 0) _physics.step(dt, _target);
  }

  @override
  void didUpdateWidget(FuelTank old) {
    super.didUpdateWidget(old);
    if (!widget.hidden &&
        !old.hidden &&
        old.used != widget.used &&
        !KashoMotion.of(context).reduced) {
      _physics.levelChanged(widget.used - old.used);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted && !KashoMotion.of(context).reduced) _startTilt();
    } else {
      _stopTilt();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTilt();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    final used = widget.hidden ? 0.0 : widget.used.clamp(0.0, 1.0);
    // A refill (CEO 2026-12-18) raises the fuel from empty to its level.
    final refill = Refill.of(context);
    final light = Theme.of(context).brightness == Brightness.light;
    // Hidden amounts: neutral, so the colour gives nothing away.
    Color tint(double used, {required double neutral, required double alpha}) =>
        widget.hidden
        ? t.textPrimary.withValues(alpha: neutral)
        : fuelShade(used).withValues(alpha: alpha);
    return Semantics(
      label: widget.hidden
          ? null
          : '${((1 - used) * 100).round()} percent of today’s limit left',
      child: ClipRRect(
        key: const Key('fuel-tank'),
        borderRadius: BorderRadius.circular(KashoTokens.rSheet),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KashoTokens.rSheet),
            border: Border.all(color: t.hairline),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (1 - used) * refill),
            duration: refill < 1 ? Duration.zero : motion.reveal,
            curve: KashoMotion.emphasized,
            builder: (context, level, child) => AnimatedBuilder(
              animation: _wave,
              builder: (context, child) => CustomPaint(
                painter: _TankPainter(
                  level: level,
                  // The used part keeps a breath of the colour, so the
                  // red still shows once the tank is empty.
                  wash: tint(1 - level, neutral: 0, alpha: light ? 0.16 : 0.09),
                  tilt: _physics.lean,
                  phase: _wave.value * 2 * math.pi,
                  wave: _physics.waveAt,
                  fuel: tint(
                    1 - level,
                    neutral: 0.06,
                    alpha: light ? 0.45 : 0.2,
                  ),
                  surface: tint(
                    1 - level,
                    neutral: 0.14,
                    alpha: light ? 1 : 0.55,
                  ),
                ),
                child: child,
              ),
              child: child,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  /// How much of the phone's roll the surface shows: 40% of the first
  /// 0.6 (CEO 2026-12-16: "very sensitive", then "35 to 45%").
  static const _lean = 0.24;

  const _TankPainter({
    required this.level,
    required this.wash,
    required this.tilt,
    required this.phase,
    required this.wave,
    required this.fuel,
    required this.surface,
  });

  final double level;

  /// Behind the fuel, over the whole tank.
  final Color wash;

  /// The phone's roll (radians): the surface leans the other way so it
  /// stays level with the ground.
  final double tilt;
  final double phase;

  /// The physics' slosh and ripple at a point (FuelPhysics.waveAt).
  final double Function(double u, double scale) wave;
  final Color fuel;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = wash);
    if (level <= 0) return;
    // A shallow wave (3 dp), flat at full and empty so the edges stay clean.
    final calm = math.sin(level.clamp(0.0, 1.0) * math.pi);
    final amp = 3.0 * calm;
    final top = size.height * (1 - level);
    final path = Path()..moveTo(0, top);
    final edge = Path()..moveTo(0, top);
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final lean = (i / steps - 0.5) * size.width * math.tan(tilt) * _lean;
      final y =
          top +
          lean +
          amp * math.sin(phase + i / steps * 2 * math.pi) +
          wave(i / steps, calm);
      path.lineTo(x, y);
      edge.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = fuel)
      ..drawPath(
        edge,
        Paint()
          ..color = surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
  }

  @override
  bool shouldRepaint(_TankPainter old) =>
      old.level != level ||
      old.wash != wash ||
      old.tilt != tilt ||
      old.phase != phase ||
      old.fuel != fuel ||
      old.surface != surface;
}
