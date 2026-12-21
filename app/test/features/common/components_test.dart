import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:kasho/domain/persona/persona.dart';
import 'package:kasho/features/common/components/components.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {bool reduce = false}) => MaterialApp(
  theme: KashoTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  setUp(() {
    KashoHaptics.reset();
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  testWidgets('glass surface: one blur, glass edge, tappable (v3 §3)', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        GlassBackdrop(
          child: GlassSurface(
            key: const Key('glass'),
            onTap: () => taps++,
            semanticLabel: 'Open',
            padding: const EdgeInsets.all(16),
            child: const Text('Bills due soon'),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('glass')),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Bills due soon'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
  });

  testWidgets('glass button: translucent, blurred, taps once (v4 §2)', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        GlassButton(
          label: 'Add an entry',
          icon: Icons.add,
          onPressed: () => taps++,
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    final box = tester.widget<AnimatedContainer>(
      find.byKey(const Key('glass-button')),
    );
    final fill = (box.decoration! as BoxDecoration).color!;
    expect(fill.a, lessThan(1), reason: 'see-through, not an opaque slab');
    expect(fill.a, greaterThan(0.5), reason: 'the label stays readable');
    await tester.tap(find.text('Add an entry'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
  });

  testWidgets('a glass grouped list has no nested blur per row', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const GroupedList(
          glass: true,
          children: [Text('one'), Text('two'), Text('three')],
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('primary button: 56 dp, taps once, disabled when null', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(PrimaryButton(label: 'Continue', onPressed: () => taps++)),
    );
    expect(tester.getSize(find.byType(PrimaryButton)).height, 56);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    await tester.pumpWidget(
      host(const PrimaryButton(label: 'Continue', onPressed: null)),
    );
    await tester.tap(find.text('Continue'));
    expect(taps, 1);
    await tester.pumpWidget(
      host(PrimaryButton(label: 'Saving', onPressed: () {}, busy: true)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('primary button is transparent glass (CEO 2026-12-16)', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(PrimaryButton(label: 'Save', onPressed: () {})),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    final box = tester.widget<AnimatedContainer>(
      find.byKey(const Key('primary-glass')),
    );
    final fill = (box.decoration! as BoxDecoration).color!;
    expect(fill.a, lessThan(1), reason: 'see-through');
  });

  testWidgets('glass button collapses to a round + (CEO 2026-12-16)', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    Future<void> pump({required bool collapsed}) => tester.pumpWidget(
      host(
        GlassButton(
          label: 'Add an entry',
          icon: Icons.add,
          collapsed: collapsed,
          onPressed: () {},
        ),
      ),
    );
    await pump(collapsed: true);
    expect(
      tester.getSize(find.byKey(const Key('glass-button'))),
      const Size(56, 56),
    );
    expect(find.text('Add an entry'), findsNothing);
    expect(find.bySemanticsLabel('Add an entry'), findsOneWidget);
    await pump(collapsed: false);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('glass-button'))).width,
      greaterThan(56),
    );
  });

  testWidgets('choice card reports selection and shows a check', (
    tester,
  ) async {
    var selected = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, set) => ChoiceCard(
            label: "Yes, it's in",
            caption: 'Payday',
            selected: selected,
            onTap: () => set(() => selected = true),
          ),
        ),
      ),
    );
    await tester.tap(find.text("Yes, it's in"));
    await tester.pumpAndSettle();
    expect(selected, isTrue);
    expect(
      tester.getSize(find.byType(ChoiceCard)).height,
      greaterThanOrEqualTo(60),
    );
  });

  testWidgets('voice line: no emoji, masks amounts, swaps lines', (
    tester,
  ) async {
    await tester.pumpWidget(host(const VoiceLine('Hi there! 👋')));
    expect(find.text('Hi there!'), findsOneWidget);
    await tester.pumpWidget(
      host(const VoiceLine('₹1,669 left, nice 🎉', maskAmounts: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('$amountMask left, nice'), findsOneWidget);
    expect(find.textContaining('1,669'), findsNothing);
  });

  test('voiceText and maskRupees', () {
    expect(voiceText('Payday energy! 💸'), 'Payday energy!');
    expect(voiceText('Spent ₹250 at Swiggy, ₹1,00,000 left'), contains('₹250'));
    expect(
      maskRupees('Spent ₹250, -₹1,00,000.50 over'),
      'Spent $amountMask, $amountMask over',
    );
  });

  test('a surprise goal keeps its place in the sentence (D13)', () {
    expect(
      voiceText('Saved ₹500 for 🎁.', maskAmounts: true),
      'Saved $amountMask for your surprise.',
    );
    expect(voiceText('🎁 done! Safe 🥰'), 'Your surprise done! Safe');
    expect(
      voiceText('Your 🎁 is fully funded!'),
      'Your surprise is fully funded!',
    );
    expect(
      voiceText('Psst... your secret 🎁 goal is complete!'),
      'Psst... your secret surprise goal is complete!',
    );
    expect(
      voiceText("Secret mission accomplished 🎁 I won't say a word 😏"),
      "Secret mission accomplished I won't say a word",
      reason: 'decoration only',
    );
    expect(
      voiceText('🎁 ka 40% fund ho gaya.', language: PurseLanguage.hinglish),
      'Aapka surprise ka 40% fund ho gaya.',
    );
    expect(
      voiceText('Goal smash: 🎁!', language: PurseLanguage.tamlish),
      'Goal smash: unga surprise!',
    );
  });

  testWidgets('field message: caption, warning and error tones; a warning '
      'or error scrolls itself into view (CEO 2026-12-22)', (tester) async {
    const t = KashoTokens.light;
    Future<Color?> colourOf(FieldTone tone) async {
      await tester.pumpWidget(
        host(
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 2000),
                FieldMessage('Note', tone: tone, textKey: const Key('m')),
              ],
            ),
          ),
          reduce: true,
        ),
      );
      await tester.pumpAndSettle();
      return tester.widget<Text>(find.byKey(const Key('m'))).style?.color;
    }

    expect(await colourOf(FieldTone.caption), t.textSecondary);
    expect(find.byKey(const Key('m')).hitTestable(), findsNothing);
    expect(await colourOf(FieldTone.warning), t.caution);
    expect(find.byKey(const Key('m')).hitTestable(), findsOneWidget);
    expect(await colourOf(FieldTone.error), t.attention);
    expect(find.byKey(const Key('m')).hitTestable(), findsOneWidget);
  });
}
