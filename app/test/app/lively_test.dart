// Lively (CEO 2026-12-18): the whole app takes a light tint of the day's
// colour, saved as an Appearance choice.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/appearance.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/features/home/fuel_tank.dart';
import 'package:kasho/features/home/lively_wash.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

Widget _app(Appearance appearance) => MaterialApp(
  theme: KashoTheme.light,
  builder: (context, child) =>
      LivelyWash(appearance: appearance, child: child!),
  home: const Scaffold(body: Text('page')),
);

void main() {
  test('Lively is saved, and off when never set', () async {
    final db = openTestDatabase();
    final settings = KashoServices(db).settings;
    expect(await settings.lively(), isFalse);
    await settings.setLively(true);
    expect(await settings.lively(), isTrue);
    await db.close();
  });

  testWidgets('the tint shows only with Lively on and a number to show', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final appearance = Appearance();
    addTearDown(appearance.dispose);
    await tester.pumpWidget(_app(appearance));
    final wash = find.byKey(const Key('lively-wash'));

    appearance.used.value = 0.95;
    await tester.pumpAndSettle();
    expect(wash, findsNothing, reason: 'Lively is off');

    await appearance.setLively(true);
    await tester.pumpAndSettle();
    expect(wash, findsOneWidget);
    final gradient =
        (tester
                        .widget<DecoratedBox>(
                          find.descendant(
                            of: wash,
                            matching: find.byType(DecoratedBox),
                          ),
                        )
                        .decoration
                    as BoxDecoration)
                .gradient!
            as LinearGradient;
    expect(gradient.colors.first.withValues(alpha: 1), fuelShade(0.95));
    expect(gradient.colors.last.a, 0, reason: 'the lower part is untinted');

    appearance.used.value = null;
    await tester.pumpAndSettle();
    expect(wash, findsNothing, reason: 'amounts hidden or no number yet');
    expect(find.text('page'), findsOneWidget);
  });
}
