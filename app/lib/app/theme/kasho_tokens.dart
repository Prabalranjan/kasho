/// Kasho design tokens, v4 "calm" (docs/design/ui-direction.md v4 §1):
/// colours, spacing, radius and type, as a [ThemeExtension] so widgets
/// never hard-code hex values.
///
/// Neutral and restrained in both modes: graphite layers with soft white
/// text in dark, off-white layers with ink text in light, quiet greys, and
/// one cool slate accent used only for selected and interactive states.
/// Money in and over-spending keep muted semantic colours. No gold.
library;

import 'package:material_ui/material_ui.dart';

/// Colour tokens (ui-direction v4 §1).
@immutable
final class KashoTokens extends ThemeExtension<KashoTokens> {
  /// Creates tokens.
  const KashoTokens({
    required this.bg,
    required this.surface,
    required this.raised,
    required this.hairline,
    required this.hairlineStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.inverse,
    required this.onInverse,
    required this.positive,
    required this.attention,
    required this.attentionSoft,
    required this.caution,
    required this.scrim,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassEdge,
    required this.glow,
    required this.glowCool,
  });

  /// Dark palette: graphite, soft white, slate accent.
  static const dark = KashoTokens(
    bg: Color(0xFF0B0B0C),
    surface: Color(0xFF141416),
    raised: Color(0xFF1C1C1F),
    hairline: Color(0x17FFFFFF),
    hairlineStrong: Color(0x2EFFFFFF),
    textPrimary: Color(0xFFF2F2F3),
    textSecondary: Color(0xFF9D9DA3),
    textTertiary: Color(0xFF77777D),
    accent: Color(0xFFAEBBCC),
    onAccent: Color(0xFF0E1117),
    accentSoft: Color(0xFF1F242C),
    inverse: Color(0xFFF2F2F3),
    onInverse: Color(0xFF0B0B0C),
    positive: Color(0xFF8CC2A2),
    attention: Color(0xFFE39C8B),
    attentionSoft: Color(0xFF2A1B18),
    caution: Color(0xFFD9B79C),
    scrim: Color(0xB3000000),
    glassFill: Color(0x9E18181B),
    glassFillStrong: Color(0xE6141416),
    glassEdge: Color(0x24FFFFFF),
    glow: Color(0x14FFFFFF),
    glowCool: Color(0x24A9B6C8),
  );

  /// Light palette: off-white, ink, slate accent.
  static const light = KashoTokens(
    bg: Color(0xFFF3F3F5),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFE9E9EC),
    hairline: Color(0x1A18181B),
    hairlineStrong: Color(0x3318181B),
    textPrimary: Color(0xFF18181B),
    textSecondary: Color(0xFF5E5E66),
    textTertiary: Color(0xFF7E7E86),
    accent: Color(0xFF4C5F78),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE4E9F0),
    inverse: Color(0xFF18181B),
    onInverse: Color(0xFFF3F3F5),
    positive: Color(0xFF2F6E4C),
    attention: Color(0xFFA9503B),
    attentionSoft: Color(0xFFF6E3DD),
    caution: Color(0xFF8A5A2B),
    scrim: Color(0x6618181B),
    glassFill: Color(0xA6FFFFFF),
    glassFillStrong: Color(0xEBFFFFFF),
    glassEdge: Color(0x2618181B),
    glow: Color(0x14FFFFFF),
    glowCool: Color(0x1F8FA0B8),
  );

  /// Scaffold background.
  final Color bg;

  /// Sheets, grouped lists, cards (one step up from [bg]).
  final Color surface;

  /// Input fills, keypad keys, disabled buttons (one more step up).
  final Color raised;

  /// Hairlines and outlines (1 dp).
  final Color hairline;

  /// Focus outlines, the sheet grabber.
  final Color hairlineStrong;

  /// Titles, amounts, body.
  final Color textPrimary;

  /// Supporting text, the purse's voice.
  final Color textSecondary;

  /// Placeholders, overlines, icons only (not body text).
  final Color textTertiary;

  /// The one accent: selected and interactive states only (v4 §1).
  final Color accent;

  /// Text and icons on [accent].
  final Color onAccent;

  /// Selected chip fill, wheel selection band.
  final Color accentSoft;

  /// The primary button fill (off-white on dark, ink on light).
  final Color inverse;

  /// Text on [inverse].
  final Color onInverse;

  /// Money in, "on track" (muted green).
  final Color positive;

  /// Over today's allowance, validation (soft coral; never alarm red).
  final Color attention;

  /// Fill behind [attention] text (swipe-to-delete).
  final Color attentionSoft;

  /// "Nearly used" hints.
  final Color caution;

  /// Behind sheets.
  final Color scrim;

  /// Translucent fill of a glass card (v3 §3); at least 55% opaque so text
  /// on it keeps AA contrast whatever is behind.
  final Color glassFill;

  /// Fill of glass sheets (more opaque: they carry inputs and keyboards).
  final Color glassFillStrong;

  /// The 1 dp edge of a glass surface.
  final Color glassEdge;

  /// Neutral glow behind glass, so the blur has something to read.
  final Color glow;

  /// Faint cool counter-glow behind glass.
  final Color glowCool;

  /// Backdrop blur of glass surfaces (v3 §3).
  static const glassBlur = 24.0;

  /// Spacing on a 4-pt grid (ui-direction v2 §2.3).
  static const s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0;

  /// Larger spacing steps.
  static const s6 = 24.0, s8 = 32.0, s10 = 40.0, s14 = 56.0;

  /// Screen side gutter.
  static const gutter = 24.0;

  /// Radii: small marks, controls (fields, keys, choice rows), grouped
  /// lists, sheets.
  /// The tank's fuel shades as the day's limit is used (CEO 2026-12-18):
  /// pale green, yellow, orange, soft red. Dark mode uses the same shades,
  /// fainter.
  static const tankPlenty = Color(0xFF9ED9B4),
      tankHalf = Color(0xFFF3E08F),
      tankWarm = Color(0xFFF4BE85),
      tankLow = Color(0xFFF0A3A3);

  static const rXs = 8.0, rControl = 14.0, rCard = 18.0, rSheet = 28.0;

  /// Pill radius (buttons, chips).
  static const rPill = 999.0;

  /// Icon size for the thin-stroke Lucide set (weight 300).
  static const iconSize = 22.0;

  /// Opacity of a pressed control (instead of an ink ripple).
  static const pressedOpacity = 0.72;

  /// The tokens of [context]'s theme.
  static KashoTokens of(BuildContext context) =>
      Theme.of(context).extension<KashoTokens>() ?? dark;

  @override
  KashoTokens copyWith() => this;

  @override
  KashoTokens lerp(KashoTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return KashoTokens(
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      raised: c(raised, other.raised),
      hairline: c(hairline, other.hairline),
      hairlineStrong: c(hairlineStrong, other.hairlineStrong),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      accentSoft: c(accentSoft, other.accentSoft),
      inverse: c(inverse, other.inverse),
      onInverse: c(onInverse, other.onInverse),
      positive: c(positive, other.positive),
      attention: c(attention, other.attention),
      attentionSoft: c(attentionSoft, other.attentionSoft),
      caution: c(caution, other.caution),
      scrim: c(scrim, other.scrim),
      glassFill: c(glassFill, other.glassFill),
      glassFillStrong: c(glassFillStrong, other.glassFillStrong),
      glassEdge: c(glassEdge, other.glassEdge),
      glow: c(glow, other.glow),
      glowCool: c(glowCool, other.glowCool),
    );
  }
}

/// Type scale (ui-direction v3 §2.2): one upright family. Inter for the
/// interface, Inter Display (Light/Regular) for big numbers, questions,
/// titles and the purse's voice. No italics anywhere (CEO, 2026-12-15).
/// Amount styles use tabular figures so digits never jitter while rolling.
abstract final class KashoType {
  static const _tabular = [FontFeature.tabularFigures()];

  /// Default hero digit size.
  static const heroSize = 76.0;

  /// Safe-to-spend number (digits only; the ₹ is drawn smaller).
  static const hero = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: heroSize,
    height: 1,
    fontWeight: FontWeight.w300,
    letterSpacing: -3,
    fontFeatures: _tabular,
  );

  /// Setup questions, big titles.
  static const display = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 32,
    height: 1.12,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.8,
  );

  /// Sheet titles, the shrunk question while typing.
  static const title = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
  );

  /// The purse's voice line: calm, upright, secondary colour.
  static const voice = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 17,
    height: 1.4,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.1,
  );

  /// Row titles, choice labels.
  static const headline = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
  );

  /// Button labels.
  static const button = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  /// Default text.
  static const body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
  );

  /// Amounts in rows (tabular).
  static const amount = TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    fontFeatures: _tabular,
  );

  /// Secondary lines, helper text.
  static const callout = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );

  /// Chips, small buttons.
  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
  );

  /// Timestamps, footnotes.
  static const caption = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.1,
  );

  /// Small capitals above groups ("SAFE TO SPEND TODAY").
  static const overline = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.4,
  );

  /// Keypad digits.
  static const keypad = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 28,
    height: 32 / 28,
    fontWeight: FontWeight.w300,
    fontFeatures: _tabular,
  );

  /// Amount being typed.
  static const amountInput = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 56,
    height: 1,
    fontWeight: FontWeight.w300,
    letterSpacing: -2,
    fontFeatures: _tabular,
  );

  /// Wheel rows (tabular).
  static const wheel = TextStyle(
    fontFamily: 'InterDisplay',
    fontSize: 22,
    height: 1,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.3,
    fontFeatures: _tabular,
  );
}
