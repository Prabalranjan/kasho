// The fuel moves like a liquid (CEO 2026-12-18): it leans after the phone
// with a little overshoot, sloshes on a quick turn or a shake, ripples when
// the level drops, and always comes to rest.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/features/home/fuel_physics.dart';

void run(FuelPhysics p, double seconds, double roll) {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    p.step(1 / 60, roll);
  }
}

void main() {
  test('a tilt overshoots a little, then settles on the roll', () {
    final p = FuelPhysics();
    var peak = 0.0;
    for (var t = 0.0; t < 3; t += 1 / 60) {
      p.step(1 / 60, 0.3);
      if (p.lean > peak) peak = p.lean;
    }
    expect(peak, greaterThan(0.3), reason: 'liquid overshoots');
    expect(peak, lessThan(0.45), reason: 'but only a little');
    expect(p.lean, closeTo(0.3, 0.01));
  });

  test('a quick turn sloshes the fuel, and the slosh dies away', () {
    final p = FuelPhysics();
    run(p, 0.2, 0.3);
    expect(p.slosh.abs(), greaterThan(0.1));
    run(p, 8, 0.3);
    expect(p.atRest, isTrue);
  });

  test('a gentle movement does nothing; a shake sloshes and ripples', () {
    final p = FuelPhysics()..shake(0.8);
    expect(p.sloshVelocity, 0);
    p.shake(6);
    run(p, 0.1, 0);
    expect(p.slosh.abs(), greaterThan(0.1));
    expect(p.ripple.abs(), greaterThan(0.01));
    run(p, 10, 0);
    expect(p.atRest, isTrue);
  });

  test('a level drop ripples the surface', () {
    final p = FuelPhysics()..levelChanged(-0.2);
    run(p, 0.05, 0);
    expect(p.ripple.abs(), greaterThan(0.05));
  });

  test('waves stay within bounds and vanish at full or empty', () {
    final p = FuelPhysics();
    for (var i = 0; i < 50; i++) {
      p
        ..shake(20)
        ..step(1 / 60, 0.35);
    }
    expect(p.slosh.abs(), lessThanOrEqualTo(FuelPhysics.maxSlosh));
    expect(p.ripple.abs(), lessThanOrEqualTo(FuelPhysics.maxRipple));
    expect(p.waveAt(0.3, 0), 0);
  });

  test('a long pause never makes the fuel jump', () {
    final p = FuelPhysics()..step(5, 0.3);
    expect(p.lean.isFinite, isTrue);
    expect(p.lean.abs(), lessThan(1));
  });

  test('reset stops everything', () {
    final p = FuelPhysics()..shake(6);
    run(p, 0.2, 0.3);
    p.reset();
    expect(p.lean, 0);
    expect(p.atRest, isTrue);
  });
}
