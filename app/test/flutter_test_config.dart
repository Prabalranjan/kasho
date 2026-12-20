// Runs before every test file. The tank's tilt sensor (sensors_plus) has
// no plugin under `flutter test`: tests see a phone held still unless they
// set `tankTiltSource` / `tankShakeSource` themselves (v5 §6).

import 'dart:async';

import 'package:kasho/features/home/fuel_tank.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tankTiltSource = Stream<double>.empty;
  tankShakeSource = Stream<double>.empty;
  await testMain();
}
