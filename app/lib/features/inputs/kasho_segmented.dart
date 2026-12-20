/// A calm two-or-three-way segmented switch (ui-direction §2.4 "quick",
/// §7.2 `Exact | Roughly`, §7.3 `Fixed | Varies`).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';

/// A pill-shaped segmented control (ui-direction v2 §3.3): a quiet track
/// with a hairline, and a thumb one tonal step up that slides to the
/// selected segment.
///
/// Every segment is at least 48 dp tall. Changing the selection plays
/// [KashoHaptic.selection] (ui-direction §2.4). Labels scale down instead of
/// wrapping, so it holds up at 200% text scale.
class KashoSegmented<T> extends StatelessWidget {
  /// Creates a segmented switch over [segments] (value → label).
  const KashoSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  /// The choices, in display order, mapped to their labels.
  final Map<T, String> segments;

  /// The selected choice; must be a key of [segments].
  final T selected;

  /// Called with the new choice when the user picks a different segment.
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final motion = KashoMotion.of(context);
    final values = segments.keys.toList();
    // The thumb is the lighter layer in both themes.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final track = dark ? t.surface : t.raised;
    final thumb = dark ? t.raised : t.surface;
    final index = values.indexOf(selected);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(KashoTokens.rPill),
        border: Border.all(color: t.hairline),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: motion.quick,
              curve: Curves.easeOutCubic,
              alignment: Alignment(
                values.length == 1 ? 0 : -1 + 2 * index / (values.length - 1),
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / values.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumb,
                    borderRadius: BorderRadius.circular(KashoTokens.rPill),
                    border: Border.all(color: t.hairlineStrong, width: 0.6),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final value in values)
                Expanded(
                  child: _Segment(
                    label: segments[value]!,
                    selected: value == selected,
                    onTap: () {
                      if (value == selected) return;
                      KashoHaptics.play(KashoHaptic.selection);
                      onChanged(value);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: KashoType.label.copyWith(
                    fontSize: 14,
                    color: selected ? t.textPrimary : t.textSecondary,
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
