// WP 1b-UI-07 B: light, dark or system, remembered, with every colour
// token cross-fading together (ui-direction v3 §11).

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/appearance.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

/// A tiny app themed like KashoApp, showing [KashoTokens.bg].
Widget _app(Appearance appearance) => ListenableBuilder(
  listenable: appearance,
  builder: (context, _) => MaterialApp(
    theme: KashoTheme.light,
    darkTheme: KashoTheme.dark,
    themeMode: switch (appearance.mode) {
      AppearanceMode.system => ThemeMode.system,
      AppearanceMode.light => ThemeMode.light,
      AppearanceMode.dark => ThemeMode.dark,
    },
    themeAnimationDuration: KashoMotion.platform().theme,
    home: Builder(
      builder: (context) =>
          ColoredBox(key: const Key('bg'), color: KashoTokens.of(context).bg),
    ),
  ),
);

Color _bg(WidgetTester tester) =>
    tester.widget<ColoredBox>(find.byKey(const Key('bg'))).color;

void main() {
  test('the choice is saved, and system when never set', () async {
    final db = openTestDatabase();
    final settings = KashoServices(db).settings;
    expect(await settings.appearance(), AppearanceMode.system);
    await settings.setAppearance(AppearanceMode.light);
    expect(await settings.appearance(), AppearanceMode.light);
    await settings.setAppearance(AppearanceMode.dark);
    expect(await settings.appearance(), AppearanceMode.dark);
    await db.close();
  });

  test('a failed save goes back to the previous choice', () async {
    final a = Appearance()
      ..attach(AppearanceMode.dark, (_) async => throw StateError('disk'));
    await a.set(AppearanceMode.light);
    expect(a.mode, AppearanceMode.dark);
    a.dispose();
  });

  testWidgets('switching cross-fades the colours, no jump', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final saved = <AppearanceMode>[];
    final a = Appearance()
      ..attach(AppearanceMode.system, (m) async {
        saved.add(m);
      });
    await tester.pumpWidget(_app(a));
    expect(_bg(tester), KashoTokens.dark.bg, reason: 'system: dark phone');

    await a.set(AppearanceMode.light);
    expect(saved, [AppearanceMode.light]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final mid = _bg(tester);
    expect(mid, isNot(KashoTokens.dark.bg));
    expect(mid, isNot(KashoTokens.light.bg), reason: 'still blending');
    await tester.pumpAndSettle();
    expect(_bg(tester), KashoTokens.light.bg);
    a.dispose();
  });

  testWidgets('with Remove animations the switch is instant', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final a = Appearance(mode: AppearanceMode.dark);
    await tester.pumpWidget(_app(a));
    expect(_bg(tester), KashoTokens.dark.bg);
    await a.set(AppearanceMode.light);
    await tester.pump();
    await tester.pump();
    expect(_bg(tester), KashoTokens.light.bg);
    a.dispose();
  });
}
