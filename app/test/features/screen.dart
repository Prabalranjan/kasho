// Test helpers: phone sizes, a simulated keyboard, and "on screen without
// scrolling" checks (UI-06 item 2).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A phone screen in logical pixels, with its keyboard height.
final class Screen {
  const Screen(this.name, this.size, this.keyboard);

  /// A small Android phone.
  static const small = Screen('360x740', Size(360, 740), 290);

  /// Samsung S26 Ultra.
  static const s26 = Screen('412x915', Size(412, 915), 330);

  static const all = [small, s26];

  final String name;
  final Size size;
  final double keyboard;

  static const _dpr = 3.0;

  /// Sizes the test view, with animations off and a status bar.
  void apply(WidgetTester tester) {
    tester.view.devicePixelRatio = _dpr;
    tester.view.physicalSize = size * _dpr;
    tester.view.padding = const FakeViewPadding(top: 24 * _dpr);
    tester.view.viewPadding = const FakeViewPadding(top: 24 * _dpr);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
  }

  /// Simulates the soft keyboard.
  void openKeyboard(WidgetTester tester) =>
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * _dpr);

  /// Hides the soft keyboard.
  void closeKeyboard(WidgetTester tester) =>
      tester.view.viewInsets = FakeViewPadding.zero;

  /// Bottom of the visible area (above the keyboard when open).
  double visibleBottom(WidgetTester tester) =>
      size.height - tester.view.viewInsets.bottom / _dpr;
}

/// Asserts [finder] is fully on screen above the keyboard, and hit-testable
/// (nothing covers it), without any scrolling.
void expectOnScreen(
  WidgetTester tester,
  Finder finder,
  Screen screen, {
  String? reason,
}) {
  expect(finder, findsOneWidget, reason: reason);
  final rect = tester.getRect(finder);
  expect(rect.top, greaterThanOrEqualTo(0), reason: reason);
  expect(
    rect.bottom,
    lessThanOrEqualTo(screen.visibleBottom(tester) + 0.5),
    reason:
        '${reason ?? ''} ${finder.describeMatch(Plurality.one)} '
        'ends at ${rect.bottom}',
  );
  expect(finder.hitTestable(), findsOneWidget, reason: reason);
}

/// Loads Kasho's bundled fonts (and the thin Lucide icons) so text in
/// widget tests is measured with the real faces, not the test font.
Future<void> loadKashoFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  const families = {
    'Inter': ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold', 'Inter-Bold'],
    'InterDisplay': [
      'InterDisplay-Light',
      'InterDisplay-Regular',
      'InterDisplay-Medium',
      'InterDisplay-SemiBold',
    ],
  };
  for (final MapEntry(:key, :value) in families.entries) {
    final loader = FontLoader(key);
    for (final f in value) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
  await (FontLoader('packages/lucide_icons_flutter/Lucide300')..addFont(
        rootBundle.load(
          'packages/lucide_icons_flutter/assets/build_font/'
          'LucideVariable-w300.ttf',
        ),
      ))
      .load();
}

bool _fontsLoaded = false;
