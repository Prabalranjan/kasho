/// Kasho's component kit (docs/design/ui-direction.md v2 §3): buttons,
/// choice rows, chips, text fields, grouped lists, sheets, the hero amount
/// and the purse's voice line. Tokens only ([KashoTokens], [KashoType]);
/// motion via [KashoMotion]; haptics via [KashoHaptics]. No Material ink:
/// a pressed control dims slightly instead of rippling.
library;

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/kasho_motion.dart';
import '../../../app/theme/kasho_tokens.dart';
import '../../../core/money.dart';
import '../../../domain/persona/persona.dart';
import '../../../domain/persona/rupee_format.dart';
import '../voice.dart';
import 'pop_message.dart';
import 'refill.dart';

export '../voice.dart';
export 'refill.dart';

/// Press feedback without ripples (v2 §3.1): while pressed the child scales
/// to 0.98 and dims to [KashoTokens.pressedOpacity] (`tap` motion).
class Pressable extends StatefulWidget {
  /// Creates the wrapper.
  const Pressable({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.haptic,
    this.scale = 0.98,
    super.key,
  });

  /// Content.
  final Widget child;

  /// Tap action; null disables.
  final VoidCallback? onTap;

  /// Long-press action.
  final VoidCallback? onLongPress;

  /// Haptic on tap.
  final KashoHaptic? haptic;

  /// Scale while pressed.
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final motion = KashoMotion.of(context);
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapCancel: () => _set(false),
      onTapUp: enabled ? (_) => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              final h = widget.haptic;
              if (h != null) unawaited(KashoHaptics.play(h));
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              widget.onLongPress!();
            },
      child: AnimatedOpacity(
        opacity: _down ? KashoTokens.pressedOpacity : 1,
        duration: motion.tap,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: motion.tap,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// The primary action (v2 §3.2): a full-width 56 dp pill in the inverse
/// colour (off-white on dark, ink on light).
class PrimaryButton extends StatelessWidget {
  /// Creates the button; [onPressed] null shows it disabled.
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    super.key,
  });

  /// Label.
  final String label;

  /// Action.
  final VoidCallback? onPressed;

  /// Shows a spinner instead of the label.
  final bool busy;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final enabled = onPressed != null && !busy;
    final fg = enabled ? t.textPrimary : t.textTertiary;
    const radius = BorderRadius.all(Radius.circular(KashoTokens.rPill));
    // CEO 2026-12-16: every Save is transparent glass, like Add an entry.
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: enabled ? onPressed : null,
        haptic: KashoHaptic.confirm,
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: KashoTokens.glassBlur,
              sigmaY: KashoTokens.glassBlur,
            ),
            child: AnimatedContainer(
              key: const Key('primary-glass'),
              duration: KashoMotion.of(context).quick,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: enabled ? t.glassFillStrong : t.glassFill,
                borderRadius: radius,
                border: Border.all(
                  color: enabled ? t.hairlineStrong : t.hairline,
                ),
              ),
              child: busy
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: t.textPrimary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 18, color: fg),
                          const SizedBox(width: KashoTokens.s2),
                        ],
                        Text(
                          label,
                          style: KashoType.button.copyWith(color: fg),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pinned action on glass (ui-direction v4 §2): a 56 dp pill of blurred,
/// translucent glass with a hairline edge, the label and icon in the
/// primary text colour. Content scrolls under it and stays faintly
/// visible, so the button reads as part of the page, not a slab over it.
class GlassButton extends StatelessWidget {
  /// Creates the button.
  const GlassButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.collapsed = false,
    super.key,
  });

  /// Label (also what TalkBack reads when collapsed).
  final String label;

  /// Action.
  final VoidCallback onPressed;

  /// Optional leading icon; the only content while [collapsed].
  final IconData? icon;

  /// Shrinks to a 56 dp circle at the right, showing just [icon], so it
  /// stops covering the page while it scrolls (CEO 2026-12-16).
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    const radius = BorderRadius.all(Radius.circular(KashoTokens.rPill));
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) => Align(
          alignment: Alignment.centerRight,
          child: Pressable(
            onTap: onPressed,
            haptic: KashoHaptic.confirm,
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: KashoTokens.glassBlur,
                  sigmaY: KashoTokens.glassBlur,
                ),
                child: AnimatedContainer(
                  key: const Key('glass-button'),
                  duration: motion.standard,
                  curve: Curves.easeOutCubic,
                  width: collapsed || !box.hasBoundedWidth ? 56 : box.maxWidth,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.glassFill,
                    borderRadius: radius,
                    border: Border.all(color: t.hairlineStrong),
                  ),
                  child: ClipRect(
                    child: OverflowBox(
                      maxWidth: double.infinity,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null)
                            Icon(
                              icon,
                              size: collapsed ? 24 : 18,
                              color: t.textPrimary,
                            ),
                          if (!collapsed) ...[
                            if (icon != null)
                              const SizedBox(width: KashoTokens.s2),
                            Text(
                              label,
                              style: KashoType.button.copyWith(
                                color: t.textPrimary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet secondary action (v2 §3.2): text only, secondary colour.
class QuietButton extends StatelessWidget {
  /// Creates the button; [onPressed] null shows it disabled.
  const QuietButton({
    required this.label,
    required this.onPressed,
    this.color,
    super.key,
  });

  /// Label.
  final String label;

  /// Action.
  final VoidCallback? onPressed;

  /// Overrides the text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onPressed,
        haptic: KashoHaptic.light,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s2),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: KashoType.label.copyWith(
              fontSize: 15,
              color: onPressed == null
                  ? t.textTertiary
                  : (color ?? t.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A 44 dp icon button with a thin-stroke icon and no ripple.
class KashoIconButton extends StatelessWidget {
  /// Creates the button.
  const KashoIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.color,
    super.key,
  });

  /// Icon (use the 300-weight Lucide set).
  final IconData icon;

  /// Spoken label.
  final String tooltip;

  /// Action.
  final VoidCallback? onPressed;

  /// Press-and-hold started (e.g. peek at hidden amounts).
  final VoidCallback? onLongPressStart;

  /// Press-and-hold ended.
  final VoidCallback? onLongPressEnd;

  /// Icon colour; defaults to the primary text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: GestureDetector(
        onLongPressStart: onLongPressStart == null
            ? null
            : (_) => onLongPressStart!(),
        onLongPressEnd: onLongPressEnd == null
            ? null
            : (_) => onLongPressEnd!(),
        child: Pressable(
          onTap: onPressed,
          haptic: KashoHaptic.light,
          scale: 0.92,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(
              icon,
              size: KashoTokens.iconSize,
              color: onPressed == null
                  ? t.textTertiary
                  : (color ?? t.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A selectable row (v2 §3.3): a tonal surface, a hairline that turns into
/// the accent when selected, and a thin radio ring on the right.
class ChoiceCard extends StatelessWidget {
  /// Creates the card.
  const ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
    super.key,
  });

  /// Main label.
  final String label;

  /// Secondary line.
  final String? caption;

  /// Selected state.
  final bool selected;

  /// Select action.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Pressable(
        onTap: onTap,
        haptic: KashoHaptic.selection,
        child: AnimatedContainer(
          duration: motion.quick,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s4,
            vertical: KashoTokens.s3,
          ),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(KashoTokens.rControl),
            border: Border.all(
              color: selected ? t.accent : t.hairline,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: KashoType.headline.copyWith(color: t.textPrimary),
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        caption!,
                        style: KashoType.callout.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: KashoTokens.s3),
              _Radio(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return AnimatedContainer(
      duration: KashoMotion.of(context).quick,
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? t.accent : t.textTertiary,
          width: selected ? 6 : 1.2,
        ),
      ),
    );
  }
}

/// A small pill chip (v2 §3.3): hairline outline, accent outline and text
/// when [selected].
class KashoChip extends StatelessWidget {
  /// Creates the chip.
  const KashoChip({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    super.key,
  });

  /// Label.
  final String label;

  /// Tap action.
  final VoidCallback? onTap;

  /// Selected state.
  final bool selected;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final fg = selected ? t.accent : t.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        haptic: KashoHaptic.selection,
        child: AnimatedContainer(
          duration: KashoMotion.of(context).quick,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s4),
          decoration: BoxDecoration(
            color: selected ? t.accentSoft : t.surface,
            borderRadius: BorderRadius.circular(KashoTokens.rPill),
            border: Border.all(color: selected ? t.accent : t.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: KashoTokens.s1),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KashoType.label.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One-of-many chips over [options] (value → label). With [scroll] they sit
/// on one line that scrolls sideways; otherwise they wrap.
class KashoChoiceChips<T> extends StatelessWidget {
  /// Creates the chips.
  const KashoChoiceChips({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.scroll = false,
    super.key,
  });

  /// Choices in order, mapped to labels.
  final Map<T, String> options;

  /// The selected value (null: none).
  final T? selected;

  /// Called with the picked value.
  final ValueChanged<T> onChanged;

  /// One scrolling line instead of wrapping.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final MapEntry(:key, :value) in options.entries)
        KashoChip(
          label: value,
          selected: key == selected,
          onTap: () => onChanged(key),
        ),
    ];
    if (!scroll) {
      return Wrap(
        spacing: KashoTokens.s2,
        runSpacing: KashoTokens.s2,
        children: chips,
      );
    }
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: KashoTokens.s2),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }
}

/// A small uppercase label above a group (v2 §2.2 overline).
class SectionLabel extends StatelessWidget {
  /// Creates the label.
  const SectionLabel(this.text, {this.trailing, super.key});

  /// Text (shown in capitals).
  final String text;

  /// Optional trailing widget (e.g. a quiet action).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final label = Text(
      text.toUpperCase(),
      style: KashoType.overline.copyWith(color: t.textTertiary),
    );
    if (trailing == null) return label;
    return Row(
      children: [
        Expanded(child: label),
        trailing!,
      ],
    );
  }
}

/// Kasho's text field (v2 §3.4): a tonal fill, a hairline that turns
/// accent on focus, no floating label.
class KashoTextField extends StatelessWidget {
  /// Creates the field.
  const KashoTextField({
    required this.controller,
    this.hint,
    this.label,
    this.autofocus = false,
    this.maxLength,
    this.large = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.prefix,
    this.error,
    this.helper,
    this.onChanged,
    this.onSubmitted,
    this.textAlign = TextAlign.start,
    this.obscureText = false,
    super.key,
  });

  /// Text.
  final TextEditingController controller;

  /// Placeholder.
  final String? hint;

  /// Small label above the field.
  final String? label;

  /// Focus on first build.
  final bool autofocus;

  /// Character limit (no counter shown).
  final int? maxLength;

  /// Title-size text (name entry).
  final bool large;

  /// Keyboard.
  final TextInputType? keyboardType;

  /// Capitalisation.
  final TextCapitalization textCapitalization;

  /// Prefix text, e.g. `₹`.
  final String? prefix;

  /// Validation message under the field.
  final String? error;

  /// Helper under the field.
  final String? helper;

  /// Text changed.
  final ValueChanged<String>? onChanged;

  /// Keyboard action.
  final ValueChanged<String>? onSubmitted;

  /// Alignment.
  final TextAlign textAlign;

  /// Hides what is typed (backup passphrases, WP 1e-02); no suggestions.
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final style = (large ? KashoType.title : KashoType.body).copyWith(
      color: t.textPrimary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: KashoType.label.copyWith(color: t.textSecondary)),
          const SizedBox(height: KashoTokens.s2),
        ],
        TextField(
          controller: controller,
          autofocus: autofocus,
          maxLength: maxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textAlign: textAlign,
          obscureText: obscureText,
          enableSuggestions: !obscureText,
          autocorrect: !obscureText,
          style: style,
          cursorColor: t.accent,
          cursorWidth: 1.5,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            prefixText: prefix,
            prefixStyle: style.copyWith(color: t.textSecondary),
            errorText: error,
            helperText: helper,
            helperMaxLines: 2,
            contentPadding: EdgeInsets.symmetric(
              horizontal: KashoTokens.s4,
              vertical: large ? KashoTokens.s4 : 14,
            ),
          ),
        ),
      ],
    );
  }
}

/// How a [FieldMessage] reads.
enum FieldTone {
  /// A quiet hint (secondary text); stays where it is.
  caption,

  /// Allowed, but worth knowing ([KashoTokens.caution]); shown into view.
  warning,

  /// Blocks Save ([KashoTokens.attention]); shown into view.
  error,
}

/// A message that belongs to one field in a sheet (CEO 2026-12-22): a
/// caption, a warning or a validation error ([FieldTone]), placed directly
/// under its field, with optional one-tap [actions] (chips) beside it. One
/// slot per field: the error or warning takes the caption's place.
///
/// When a warning or error first appears or its wording changes, the message (and
/// its actions) scrolls itself into view with the least movement
/// ([RenderObject.showOnScreen], `standard` motion), so it is never left
/// below the fold or behind the keyboard: [KashoSheet] already keeps its
/// scrolling child above the keyboard. Screen readers hear it once (live
/// region).
class FieldMessage extends StatefulWidget {
  /// Creates the message.
  const FieldMessage(
    this.text, {
    this.tone = FieldTone.error,
    this.actions = const [],
    this.textKey,
    super.key,
  });

  /// The words.
  final String text;

  /// Caption, warning or error.
  final FieldTone tone;

  /// One-tap fixes shown right under the words.
  final List<Widget> actions;

  /// Key for the [Text] (tests read the words through it).
  final Key? textKey;

  @override
  State<FieldMessage> createState() => _FieldMessageState();
}

class _FieldMessageState extends State<FieldMessage> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(FieldMessage old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.tone != widget.tone) _reveal();
  }

  void _reveal() {
    if (widget.tone == FieldTone.caption) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.showOnScreen(
        duration: KashoMotion.of(context).standard,
        curve: KashoMotion.emphasized,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: KashoTokens.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: widget.tone != FieldTone.caption,
            child: Text(
              widget.text,
              key: widget.textKey,
              style: switch (widget.tone) {
                FieldTone.caption => KashoType.caption.copyWith(
                  color: t.textSecondary,
                ),
                FieldTone.warning => KashoType.callout.copyWith(
                  color: t.caution,
                ),
                FieldTone.error => KashoType.callout.copyWith(
                  color: t.attention,
                ),
              },
            ),
          ),
          if (widget.actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: KashoTokens.s2),
              child: Wrap(
                spacing: KashoTokens.s2,
                runSpacing: KashoTokens.s2,
                children: widget.actions,
              ),
            ),
        ],
      ),
    );
  }
}

/// Frosted glass (ui-direction v3 §3): one backdrop blur, a translucent
/// tonal fill and a 1 dp edge. Use one per card or sheet, never inside a
/// scrolling row (each blur is a full-screen read of what is behind).
///
/// With [onTap] the whole surface is a button (light haptic, press dim).
class GlassSurface extends StatelessWidget {
  /// Creates the surface.
  const GlassSurface({
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(KashoTokens.rCard),
    ),
    this.padding = EdgeInsets.zero,
    this.strong = false,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  /// Content.
  final Widget child;

  /// Corner shape.
  final BorderRadius borderRadius;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// The more opaque fill (sheets, anything with inputs).
  final bool strong;

  /// Makes the surface a button.
  final VoidCallback? onTap;

  /// Screen-reader label when [onTap] is set.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final glass = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: KashoTokens.glassBlur,
          sigmaY: KashoTokens.glassBlur,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: strong ? t.glassFillStrong : t.glassFill,
            borderRadius: borderRadius,
            border: Border.all(color: t.glassEdge),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return glass;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Pressable(onTap: onTap, haptic: KashoHaptic.light, child: glass),
    );
  }
}

/// The page behind glass (v3 §3): the background colour with two soft
/// glows (a neutral one top right, a faint cool one lower left), so blurred surfaces read as
/// glass rather than grey boxes. Static: it never animates.
class GlassBackdrop extends StatelessWidget {
  /// Creates the backdrop.
  const GlassBackdrop({required this.child, this.warmth = 0, super.key});

  /// The page.
  final Widget child;

  /// 0…1: how far the glow has turned soft red (home's fuel tank from 90%
  /// used, ADR-0013 §3). Changes ease over [KashoMotion.theme].
  final double warmth;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: t.bg),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: warmth.clamp(0.0, 1.0)),
                duration: KashoMotion.of(context).theme,
                builder: (context, w, _) {
                  final glow = Color.lerp(
                    t.glow,
                    t.attention.withValues(alpha: 0.22),
                    w,
                  )!;
                  return DecoratedBox(
                    key: const Key('backdrop-glow'),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.9, -0.85),
                        radius: 0.95 + 0.25 * w,
                        colors: [glow, glow.withValues(alpha: 0)],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-1, 0.35),
                    radius: 0.9,
                    colors: [t.glowCool, t.glowCool.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Rows on one surface separated by hairlines (v2 §3.5): the grouped-list
/// look, instead of a stack of cards. With [glass] the surface is a
/// [GlassSurface] (home, v3 §3); otherwise a solid tonal surface.
class GroupedList extends StatelessWidget {
  /// Creates the group.
  const GroupedList({required this.children, this.glass = false, super.key});

  /// Rows.
  final List<Widget> children;

  /// Frosted instead of solid.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.only(left: KashoTokens.s4),
              child: Divider(height: 1, thickness: 1, color: t.hairline),
            ),
          c,
        ],
      ],
    );
    if (glass) return GlassSurface(child: rows);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(KashoTokens.rCard),
      ),
      // The hairline sits on top, so rows with their own fill keep it.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(KashoTokens.rCard),
        border: Border.all(color: t.hairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(KashoTokens.rCard),
        child: rows,
      ),
    );
  }
}

/// A list row (v2 §3.5): optional leading icon, label and caption on the
/// left, a value (tabular figures) and an optional chevron on the right.
class DetailRow extends StatelessWidget {
  /// Creates the row.
  const DetailRow({
    required this.label,
    this.value,
    this.caption,
    this.leading,
    this.trailing,
    this.onTap,
    this.dense = false,
    this.valueColor,
    super.key,
  });

  /// Left text.
  final String label;

  /// Right text.
  final String? value;

  /// Second line under [label].
  final String? caption;

  /// Leading icon.
  final IconData? leading;

  /// Replaces the chevron.
  final Widget? trailing;

  /// Tap action (shows a chevron when no [trailing]).
  final VoidCallback? onTap;

  /// 48 dp instead of 56 dp.
  final bool dense;

  /// Overrides the value colour (secondary by default).
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final row = Container(
      constraints: BoxConstraints(minHeight: dense ? 48 : 56),
      padding: const EdgeInsets.symmetric(
        horizontal: KashoTokens.s4,
        vertical: KashoTokens.s2,
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            Icon(leading, size: KashoTokens.iconSize, color: t.textSecondary),
            const SizedBox(width: KashoTokens.s3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: KashoType.body.copyWith(color: t.textPrimary),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    style: KashoType.caption.copyWith(color: t.textTertiary),
                  ),
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: KashoTokens.s3),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                value!,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KashoType.amount.copyWith(
                  fontWeight: FontWeight.w400,
                  color: valueColor ?? t.textSecondary,
                ),
              ),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: KashoTokens.s2),
            trailing!,
          ] else if (onTap != null) ...[
            const SizedBox(width: KashoTokens.s2),
            Icon(LucideIcons300.chevronRight, size: 18, color: t.textTertiary),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        haptic: KashoHaptic.light,
        scale: 1,
        child: row,
      ),
    );
  }
}

/// What shows behind a row being swiped away to delete.
class SwipeDeleteBackground extends StatelessWidget {
  /// Creates the background.
  const SwipeDeleteBackground({this.label = 'Delete', super.key});

  /// What the swipe does ("Delete", "Ignore").
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: KashoTokens.s5),
      color: t.attentionSoft,
      child: Text(label, style: KashoType.label.copyWith(color: t.attention)),
    );
  }
}

/// A thin indeterminate line (v2 §3.6) instead of a spinner.
class QuietProgress extends StatelessWidget {
  /// Creates the line.
  const QuietProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final reduced = KashoMotion.of(context).reduced;
    return ClipRRect(
      borderRadius: BorderRadius.circular(KashoTokens.rPill),
      child: LinearProgressIndicator(
        minHeight: 2,
        value: reduced ? 0.6 : null,
        color: t.textSecondary,
        backgroundColor: t.hairline,
      ),
    );
  }
}

/// The large amount (v2 §2.2 hero): light display digits with tabular
/// figures and Indian grouping, the `₹` smaller and raised. Counts up from
/// zero each time it is revealed and rolls from the previous value on
/// change (`reveal`, v3 §8), and shows [amountMask]-style dots
/// when [hidden] (fixed width, so the length never leaks), cross-fading
/// with a short blur (`quick`).
class HeroAmount extends StatelessWidget {
  /// Creates the amount.
  const HeroAmount({
    required this.amount,
    this.hidden = false,
    this.size = KashoType.heroSize,
    this.color,
    super.key,
  });

  /// Value (whole rupees shown, paise truncated like [formatRupees]).
  final Money amount;

  /// Masks the digits.
  final bool hidden;

  /// Digit size.
  final double size;

  /// Digit colour; defaults to the primary text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    // Counts up from ₹0 while a refill plays (CEO 2026-12-18).
    final refill = Refill.of(context);
    final digits = KashoType.hero.copyWith(
      fontSize: size,
      color: color ?? t.textPrimary,
    );
    final rupee = digits.copyWith(
      fontSize: size * 0.42,
      color: t.textSecondary,
      letterSpacing: 0,
    );
    Widget figure(String text, Key key) => Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: size * 0.16, right: size * 0.06),
          child: Text('₹', style: rupee),
        ),
        Text(text, style: digits),
      ],
    );
    // Four quiet dots at mid-digit height: the same width whatever the
    // amount, so nothing leaks.
    final dot = size * 0.13;
    final dots = SizedBox(
      key: const ValueKey('hidden'),
      height: size,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.only(right: size * 0.1),
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: size * 0.16),
                child: Text('₹', style: rupee),
              ),
            ),
          ),
          for (var i = 0; i < 4; i++)
            Container(
              width: dot,
              height: dot,
              margin: EdgeInsets.only(
                left: i == 0 ? 0 : dot * 0.8,
                top: size * 0.2,
              ),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color ?? t.textPrimary,
              ),
            ),
        ],
      ),
    );
    // One full-size line, whatever the amount: a long number scaled down to
    // fit never makes the hero shorter (CEO 2026-12-16: nothing moves when
    // the date changes).
    final line = (TextPainter(
      text: TextSpan(text: '0', style: digits),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout()).height;
    return Semantics(
      label: hidden ? 'Amount hidden' : formatRupees(amount),
      excludeSemantics: true,
      child: SizedBox(
        height: line,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AmountBlurSwitcher(
            hidden: hidden,
            child: hidden
                ? dots
                : TweenAnimationBuilder<double>(
                    key: const ValueKey('shown'),
                    // From zero on every reveal (the shown form is rebuilt).
                    tween: Tween(begin: 0, end: amount.paise.toDouble()),
                    duration: motion.reveal,
                    curve: Curves.easeOutQuart,
                    builder: (context, v, _) => figure(
                      _grouped(Money.paise((v * refill).round())),
                      const ValueKey('figure'),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static String _grouped(Money m) {
    final s = formatRupees(m);
    return s.startsWith('-') ? '-${s.substring(2)}' : s.substring(1);
  }
}

/// Cross-fades between the shown and hidden forms of an amount with a short
/// blur (`quick`, a plain swap when animations are off).
class AmountBlurSwitcher extends StatelessWidget {
  /// Creates the switcher; [child] must be keyed by its hidden state.
  const AmountBlurSwitcher({
    required this.hidden,
    required this.child,
    this.alignment = Alignment.center,
    super.key,
  });

  /// Current state (used only to key the swap).
  final bool hidden;

  /// The current form.
  final Widget child;

  /// Alignment while both forms overlap.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: KashoMotion.of(context).quick,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final sigma = (1 - animation.value) * 6;
          return Opacity(
            opacity: animation.value,
            child: sigma < 0.01
                ? child
                : ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: child,
                  ),
          );
        },
        child: child,
      ),
      child: KeyedSubtree(key: ValueKey(hidden), child: child),
    );
  }
}

/// An amount in running text that counts up from zero when revealed and
/// rolls to a new value (v3 §8, `reveal`; instant under Remove
/// animations). [format] turns the amount into the text ("₹2,500 left
/// today"); hidden, every amount in it shows as [amountMask].
class RollingMoney extends StatelessWidget {
  /// Creates the text.
  const RollingMoney({
    required this.amount,
    required this.format,
    required this.hidden,
    this.style,
    this.textAlign,
    super.key,
  });

  /// The value.
  final Money amount;

  /// The text for a value.
  final String Function(Money) format;

  /// Masks the amount.
  final bool hidden;

  /// Style.
  final TextStyle? style;

  /// Alignment.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => AmountBlurSwitcher(
    hidden: hidden,
    alignment: switch (textAlign) {
      TextAlign.end || TextAlign.right => Alignment.centerRight,
      TextAlign.center => Alignment.center,
      _ => Alignment.centerLeft,
    },
    child: hidden
        ? Text(maskRupees(format(amount)), textAlign: textAlign, style: style)
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: amount.paise.toDouble()),
            duration: KashoMotion.of(context).reveal,
            curve: Curves.easeOutQuart,
            builder: (context, v, _) => Text(
              format(Money.paise(v.round())),
              textAlign: textAlign,
              style: style,
            ),
          ),
  );
}

/// A rupee amount in running text, masked as [amountMask] when [hidden].
class MoneyText extends StatelessWidget {
  /// Creates the text.
  const MoneyText(
    this.text, {
    required this.hidden,
    this.style,
    this.textAlign,
    super.key,
  });

  /// The text, with amounts in it (e.g. "₹2,500 left today").
  final String text;

  /// Masks every amount in [text].
  final bool hidden;

  /// Style.
  final TextStyle? style;

  /// Alignment.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => AmountBlurSwitcher(
    hidden: hidden,
    alignment: switch (textAlign) {
      TextAlign.end || TextAlign.right => Alignment.centerRight,
      TextAlign.center => Alignment.center,
      _ => Alignment.centerLeft,
    },
    child: Text(
      hidden ? maskRupees(text) : text,
      textAlign: textAlign,
      style: style,
    ),
  );
}

/// Opens a Kasho sheet (v2 §3.7): tonal surface, 28 dp top radius, a grabber
/// and a spring without overshoot. Content is usually a [KashoSheet].
Future<T?> showKashoSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool enableDrag = true,
}) {
  hidePopMessage(context);
  final t = KashoTokens.of(context);
  const radius = BorderRadius.vertical(
    top: Radius.circular(KashoTokens.rSheet),
  );
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: enableDrag,
    showDragHandle: false,
    // Glass (v3 §3): the page shows through, blurred, behind the sheet.
    backgroundColor: const Color(0x00000000),
    barrierColor: t.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(borderRadius: radius),
    sheetAnimationStyle: AnimationStyle(
      duration: KashoMotion.of(context).sheet,
      curve: KashoMotion.emphasized,
      reverseDuration: KashoMotion.of(context).quick,
    ),
    builder: (context) => GlassSurface(
      strong: true,
      borderRadius: radius,
      child: builder(context),
    ),
  );
}

/// The inside of a Kasho sheet (v2 §2.4, §3.7): grabber, title, optional
/// [header], then [child], with [action] pinned at the bottom just above
/// the keyboard. [child] gets the space that is left (bounded), so it can
/// size itself (keypads) or scroll as a fallback.
///
/// With [expand] the sheet takes most of the screen height (stable while
/// paging); otherwise it is as tall as its content.
class KashoSheet extends StatelessWidget {
  /// Creates the sheet body.
  const KashoSheet({
    required this.title,
    required this.child,
    this.action,
    this.header,
    this.expand = false,
    this.secondary,
    super.key,
  });

  /// Title (display face).
  final String title;

  /// Content.
  final Widget child;

  /// Optional pinned primary action.
  final Widget? action;

  /// Optional quiet action under [action].
  final Widget? secondary;

  /// Optional widget under the title (tabs, a switch).
  final Widget? header;

  /// Fill most of the screen.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final maxHeight = mq.size.height - mq.padding.top - keyboard;
    final kbOpen = keyboard > 0;
    final body = Column(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: KashoTokens.s2),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: t.hairlineStrong,
              borderRadius: BorderRadius.circular(KashoTokens.rPill),
            ),
          ),
        ),
        SizedBox(height: kbOpen ? KashoTokens.s3 : KashoTokens.s5),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KashoType.title.copyWith(color: t.textPrimary),
        ),
        if (header != null) ...[
          SizedBox(height: kbOpen ? KashoTokens.s3 : KashoTokens.s4),
          header!,
        ],
        SizedBox(height: kbOpen ? KashoTokens.s3 : KashoTokens.s5),
        if (expand) Expanded(child: child) else Flexible(child: child),
        if (action != null) ...[
          const SizedBox(height: KashoTokens.s4),
          action!,
        ],
        ?secondary,
        SizedBox(height: KashoTokens.s3 + (kbOpen ? 0 : mq.viewPadding.bottom)),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: expand ? maxHeight * 0.92 : maxHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.gutter),
          child: expand
              ? SizedBox(height: maxHeight * 0.92, child: body)
              : body,
        ),
      ),
    );
  }
}

/// The purse's voice as typography (ui-direction v2 §1.3): one short line
/// in the display face, upright, secondary colour; no bubble and no
/// character. Emoji are dropped ([voiceText]); a new line fades in over the
/// old one (`standard`, a plain swap when animations are off). Screen
/// readers hear each new line once (live region).
class VoiceLine extends StatelessWidget {
  /// Creates the line.
  const VoiceLine(
    this.text, {
    this.maskAmounts = false,
    this.language = PurseLanguage.english,
    this.textAlign = TextAlign.start,
    this.style,
    super.key,
  });

  /// What the purse says (may contain emoji and amounts).
  final String text;

  /// The purse's language, for a surprise goal's words ([voiceText]).
  final PurseLanguage language;

  /// Replaces every rupee amount in [text] with [amountMask].
  final bool maskAmounts;

  /// Alignment of the line.
  final TextAlign textAlign;

  /// Overrides the voice style (the secondary colour is still applied).
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final shown = voiceText(text, maskAmounts: maskAmounts, language: language);
    return Semantics(
      liveRegion: true,
      label: shown,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: KashoMotion.of(context).standard,
        switchInCurve: KashoMotion.emphasized,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          children: [...previous, ?current],
        ),
        child: SizedBox(
          key: ValueKey(shown),
          width: double.infinity,
          child: Text(
            shown,
            textAlign: textAlign,
            style: (style ?? KashoType.voice).copyWith(color: t.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Folds [child] away (height to zero, fading) when [collapsed], e.g. a
/// header while the keyboard is open (v2 §2.4). `standard` motion; an
/// instant swap when animations are off.
class Collapsible extends StatelessWidget {
  /// Creates the wrapper.
  const Collapsible({required this.collapsed, required this.child, super.key});

  /// Hidden state.
  final bool collapsed;

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = KashoMotion.of(context);
    final shown = collapsed ? const SizedBox(width: double.infinity) : child;
    // AnimatedSize cannot run with a zero duration.
    if (motion.reduced) return shown;
    return AnimatedSize(
      duration: motion.standard,
      curve: KashoMotion.emphasized,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: collapsed ? 0 : 1,
        duration: motion.quick,
        child: shown,
      ),
    );
  }
}

/// Fades [child] in while it rises 12 dp (v2 §2.4 staggered entrance):
/// `standard` motion after a `staggerFor(index)` delay; no motion when
/// animations are off.
class FadeUp extends StatefulWidget {
  /// Creates the entrance.
  const FadeUp({required this.index, required this.child, super.key});

  /// Position in the stagger.
  final int index;

  /// Content.
  final Widget child;

  @override
  State<FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<FadeUp> with SingleTickerProviderStateMixin {
  AnimationController? _c;
  late Animation<double> _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final motion = KashoMotion.of(context);
    final delay = motion.staggerFor(widget.index);
    final total = motion.standard + delay;
    final c = AnimationController(vsync: this, duration: total);
    _c = c;
    _t = CurvedAnimation(
      parent: c,
      curve: Interval(
        total == Duration.zero
            ? 0
            : delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: KashoMotion.emphasized,
      ),
    );
    if (total == Duration.zero) {
      c.value = 1;
    } else {
      c.forward();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (context, child) => Opacity(
      opacity: _t.value,
      child: Transform.translate(
        offset: Offset(0, 12 * (1 - _t.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// A pill that runs [onConfirmed] only after being pressed and held for
/// [KashoMotion.hold]; letting go early does nothing. A fill sweeps across
/// while held, so the wait is visible. For destructive actions such as
/// "Erase all data" (WP 1b-UI-06): deliberate, quiet, not alarming.
class HoldToConfirm extends StatefulWidget {
  /// Creates the control.
  const HoldToConfirm({
    required this.label,
    required this.holdingLabel,
    required this.onConfirmed,
    super.key,
  });

  /// Shown at rest, e.g. "Hold to erase".
  final String label;

  /// Shown while held, e.g. "Keep holding".
  final String holdingLabel;

  /// Called once, when the hold completes.
  final VoidCallback onConfirmed;

  @override
  State<HoldToConfirm> createState() => _HoldToConfirmState();
}

class _HoldToConfirmState extends State<HoldToConfirm>
    with SingleTickerProviderStateMixin {
  // `preserve`: Remove animations must not shorten the safety delay.
  late final AnimationController _c =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_done) {
          _done = true;
          unawaited(KashoHaptics.play(KashoHaptic.success));
          widget.onConfirmed();
        }
      });
  bool _done = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _start() {
    if (_done) return;
    unawaited(KashoHaptics.play(KashoHaptic.light));
    _c
      ..duration = KashoMotion.of(context).hold
      ..forward(from: 0);
  }

  void _cancel() {
    if (_done) return;
    _c.stop();
    _c.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      label: '${widget.label}. Press and hold.',
      onLongPress: () {
        if (_done) return;
        _done = true;
        widget.onConfirmed();
      },
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _start(),
        onPointerUp: (_) => _cancel(),
        onPointerCancel: (_) => _cancel(),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Container(
            height: 56,
            decoration: ShapeDecoration(
              color: t.surface,
              shape: StadiumBorder(side: BorderSide(color: t.hairlineStrong)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _c.value,
                  child: ColoredBox(color: t.attentionSoft),
                ),
                Center(
                  child: Text(
                    _c.value > 0 ? widget.holdingLabel : widget.label,
                    style: KashoType.button.copyWith(color: t.attention),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
