// Shared test helper: records HapticFeedback.vibrate calls (UI-04 tests).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Starts recording haptics for [tester]; returns the live list of
/// `HapticFeedbackType.*` names. Also resets the [KashoHaptics] throttle.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  KashoHaptics.reset();
  return calls;
}

/// Pumps [child] in the Kasho light theme on a phone-sized screen.
Future<void> pumpInApp(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  bool reduceMotion = false,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? KashoTheme.light,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}
