// UI-01: tokens, contrast and reduced motion (ui-direction §2).

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/app/theme/kasho_tokens.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, t) in [
    ('light', KashoTokens.light),
    ('dark', KashoTokens.dark),
  ]) {
    test('$name: body text and key pairs pass WCAG AA (4.5:1)', () {
      expect(contrast(t.textPrimary, t.bg), greaterThan(4.5));
      expect(contrast(t.textSecondary, t.bg), greaterThan(4.5));
      expect(contrast(t.textSecondary, t.surface), greaterThan(4.5));
      expect(contrast(t.onInverse, t.inverse), greaterThan(4.5));
      expect(contrast(t.onAccent, t.accent), greaterThan(4.5));
      expect(contrast(t.attention, t.surface), greaterThan(4.5));
      expect(contrast(t.positive, t.surface), greaterThan(4.5));
      expect(contrast(t.accent, t.surface), greaterThan(4.5));
      expect(contrast(t.textTertiary, t.bg), greaterThan(3));
    });

    test('$name: text on glass stays AA over the glow (v3 §3, §11)', () {
      // Worst cases: the glass over plain bg, over the warm glow and over
      // the cool glow at full strength.
      for (final under in [
        t.bg,
        Color.alphaBlend(t.glow, t.bg),
        Color.alphaBlend(t.glowCool, t.bg),
      ]) {
        for (final fill in [t.glassFill, t.glassFillStrong]) {
          final glass = Color.alphaBlend(fill, under);
          expect(contrast(t.textPrimary, glass), greaterThan(4.5));
          expect(contrast(t.textSecondary, glass), greaterThan(4.5));
          expect(contrast(t.accent, glass), greaterThan(4.5));
          expect(contrast(t.positive, glass), greaterThan(4.5));
          expect(contrast(t.attention, glass), greaterThan(4.5));
          expect(contrast(t.textTertiary, glass), greaterThan(3));
        }
      }
    });

    test('$name: calm palette, no gold (v4 §1)', () {
      // The accent is a cool slate and the glow is neutral: no warm,
      // saturated hue (gold/champagne/bronze sits around 30–60°).
      for (final c in [t.accent, t.accentSoft, t.glow, t.glowCool]) {
        final hsv = HSVColor.fromColor(c);
        final warm = hsv.hue >= 20 && hsv.hue <= 65;
        expect(warm && hsv.saturation > 0.15, isFalse, reason: '$c');
      }
      for (final c in [t.bg, t.surface, t.raised, t.textPrimary]) {
        // Chroma (max − min channel): near zero for a neutral grey.
        final channels = [c.r, c.g, c.b];
        expect(
          channels.reduce(math.max) - channels.reduce(math.min),
          lessThan(0.03),
          reason: 'neutral surfaces and text: $c',
        );
      }
    });

    test('$name: glass tokens lerp with the rest', () {
      final other = name == 'light' ? KashoTokens.dark : KashoTokens.light;
      final mid = t.lerp(other, 0.5);
      expect(mid.glassFill, Color.lerp(t.glassFill, other.glassFill, 0.5));
      expect(mid.glassEdge, Color.lerp(t.glassEdge, other.glassEdge, 0.5));
      expect(mid.glow, Color.lerp(t.glow, other.glow, 0.5));
      expect(mid.accent, Color.lerp(t.accent, other.accent, 0.5));
      expect(
        mid.textPrimary,
        Color.lerp(t.textPrimary, other.textPrimary, 0.5),
      );
    });
  }

  test('themes carry the tokens, Inter and the display serif', () {
    expect(KashoTheme.light.extension<KashoTokens>(), KashoTokens.light);
    expect(KashoTheme.dark.extension<KashoTokens>(), KashoTokens.dark);
    expect(KashoTheme.light.textTheme.bodyLarge!.fontFamily, 'Inter');
    expect(
      KashoTheme.light.textTheme.displayLarge!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(KashoType.voice.fontFamily, 'InterDisplay');
    // No italics anywhere (CEO ruling, ui-direction v3).
    for (final s in [
      KashoType.display,
      KashoType.title,
      KashoType.voice,
      KashoType.hero,
      KashoType.body,
    ]) {
      expect(s.fontStyle, isNot(FontStyle.italic));
    }
    expect(KashoType.hero.fontWeight, FontWeight.w300);
  });

  test('tokens lerp smoothly between themes', () {
    final mid = KashoTokens.light.lerp(KashoTokens.dark, 0.5);
    expect(mid.bg, Color.lerp(KashoTokens.light.bg, KashoTokens.dark.bg, 0.5));
    expect(
      identical(KashoTokens.light.lerp(null, 0.5), KashoTokens.light),
      isTrue,
    );
  });

  testWidgets('reduce motion collapses durations', (tester) async {
    late KashoMotion normal, reduced;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Builder(
          builder: (c) {
            normal = KashoMotion.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (c) {
            reduced = KashoMotion.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(normal.standard, const Duration(milliseconds: 280));
    expect(normal.sheet, const Duration(milliseconds: 340));
    expect(normal.staggerFor(9), const Duration(milliseconds: 200));
    expect(reduced.standard, Duration.zero);
    expect(reduced.reveal, Duration.zero);
    expect(reduced.sheet, Duration.zero);
    expect(reduced.step, const Duration(milliseconds: 150));
    expect(reduced.tap, Duration.zero);
    expect(reduced.quick, Duration.zero);
    expect(reduced.staggerFor(3), Duration.zero);
  });

  testWidgets('haptics are throttled and can be switched off', (tester) async {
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
    KashoHaptics.reset();
    final t0 = DateTime(2026, 12, 15, 1);
    await KashoHaptics.play(KashoHaptic.selection, now: t0);
    await KashoHaptics.play(
      KashoHaptic.selection,
      now: t0.add(const Duration(milliseconds: 10)),
    );
    await KashoHaptics.play(
      KashoHaptic.light,
      now: t0.add(const Duration(milliseconds: 50)),
    );
    await KashoHaptics.play(
      KashoHaptic.confirm,
      now: t0.add(const Duration(milliseconds: 100)),
    );
    await KashoHaptics.play(
      KashoHaptic.success,
      now: t0.add(const Duration(milliseconds: 150)),
    );
    expect(calls, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
    KashoHaptics.enabled = false;
    await KashoHaptics.play(
      KashoHaptic.success,
      now: t0.add(const Duration(seconds: 1)),
    );
    expect(calls, hasLength(4));
    KashoHaptics.enabled = true;
  });
}
