/// `KashoWheel`: Kasho's own wheel picker (docs/design/ui-direction.md §7.1).
///
/// Built on [ListWheelScrollView.useDelegate] rather than `CupertinoPicker`,
/// so Android gets our haptics (one `selectionClick` per item passed,
/// throttled by [KashoHaptics]) and our styling.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';

/// A snapping wheel over [items] with a `accentSoft` selection band, edge
/// fade, magnified centre row and TalkBack-adjustable semantics.
///
/// - Rows are [itemExtent] (48 dp) tall; [visibleItems] rows show at once.
/// - Each item change plays [KashoHaptic.selection] and calls [onChanged].
/// - Tapping a non-centre row animates to it (`standard` motion, or a jump
///   when animations are off).
/// - [looping] wheels (day, month) wrap around; finite wheels (year) stop.
/// - For side-by-side wheels sharing one band, pass
///   `showSelectionBand: false` and draw the band behind the row (see
///   [KashoWheelBand]).
///
/// Use a [GlobalKey] of [KashoWheelState] to move the wheel from code (for
/// example to clamp day 31 when February settles).
class KashoWheel<T> extends StatefulWidget {
  /// Creates a wheel over [items], starting at [initialIndex].
  const KashoWheel({
    super.key,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    this.initialIndex = 0,
    this.looping = false,
    this.semanticLabel,
    this.semanticValueOf,
    this.showSelectionBand = true,
    this.visibleItems = 5,
  }) : assert(items.length > 0, 'a wheel needs at least one item'),
       assert(visibleItems > 0 && visibleItems % 2 == 1, 'use an odd count');

  /// Row height (dp): a 48 dp touch target per row.
  static const itemExtent = 48.0;

  /// The choices, in wheel order.
  final List<T> items;

  /// The text shown for an item (digits render with tabular figures).
  final String Function(T item) labelOf;

  /// Called with the item now under the selection band.
  final ValueChanged<T> onChanged;

  /// The index of the item selected at first.
  final int initialIndex;

  /// Whether the wheel wraps around after the last item.
  final bool looping;

  /// What the wheel picks, read by TalkBack (for example "Day of month").
  final String? semanticLabel;

  /// The spoken value of an item (for example "5th"); defaults to [labelOf].
  final String Function(T item)? semanticValueOf;

  /// Whether this wheel paints its own selection band.
  final bool showSelectionBand;

  /// How many rows are visible (odd, so one sits in the centre).
  final int visibleItems;

  @override
  State<KashoWheel<T>> createState() => KashoWheelState<T>();
}

/// State of a [KashoWheel]; exposes [selectedIndex] and [animateToIndex].
class KashoWheelState<T> extends State<KashoWheel<T>> {
  late final FixedExtentScrollController _controller;

  /// The raw wheel position (unbounded when looping).
  late int _raw;

  int get _length => widget.items.length;

  /// The index into [KashoWheel.items] under the selection band.
  int get selectedIndex => _raw % _length;

  @override
  void initState() {
    super.initState();
    _raw = widget.initialIndex.clamp(0, _length - 1);
    _controller = FixedExtentScrollController(initialItem: _raw);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Moves the wheel to [index] by the shortest way round, animating with
  /// `standard` motion (a jump when animations are off).
  Future<void> animateToIndex(int index) {
    final target = index.clamp(0, _length - 1);
    var delta = target - selectedIndex;
    if (widget.looping) {
      if (delta > _length / 2) delta -= _length;
      if (delta < -_length / 2) delta += _length;
    }
    return _animateToRaw(_raw + delta);
  }

  Future<void> _animateToRaw(int raw) async {
    if (!mounted) return;
    final duration = KashoMotion.of(context).standard;
    if (duration == Duration.zero) {
      _controller.jumpToItem(raw);
      return;
    }
    await _controller.animateToItem(
      raw,
      duration: duration,
      curve: KashoMotion.emphasized,
    );
  }

  void _handleSelected(int raw) {
    setState(() => _raw = raw);
    KashoHaptics.play(KashoHaptic.selection);
    widget.onChanged(widget.items[selectedIndex]);
  }

  bool get _canIncrease => widget.looping || selectedIndex < _length - 1;

  bool get _canDecrease => widget.looping || selectedIndex > 0;

  String _spoken(int index) {
    final item = widget.items[index % _length];
    return (widget.semanticValueOf ?? widget.labelOf)(item);
  }

  Widget? _buildRow(BuildContext context, int raw) {
    if (!widget.looping && (raw < 0 || raw >= _length)) return null;
    final t = KashoTokens.of(context);
    final selected = raw == _raw;
    final style = KashoType.wheel.copyWith(
      color: selected ? t.textPrimary : t.textSecondary,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: selected ? null : () => _animateToRaw(raw),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KashoTokens.s4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.labelOf(widget.items[raw % _length]),
              maxLines: 1,
              style: style,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = KashoWheel.itemExtent * widget.visibleItems;
    final wheel = ListWheelScrollView.useDelegate(
      controller: _controller,
      itemExtent: KashoWheel.itemExtent,
      diameterRatio: 1.15,
      perspective: 0.004,
      squeeze: 1.05,
      useMagnifier: true,
      magnification: 1.08,
      overAndUnderCenterOpacity: 0.55,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: _handleSelected,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: widget.looping ? null : _length,
        builder: _buildRow,
      ),
    );
    return Semantics(
      label: widget.semanticLabel,
      value: _spoken(_raw),
      increasedValue: _canIncrease ? _spoken(_raw + 1) : null,
      decreasedValue: _canDecrease ? _spoken(_raw - 1) : null,
      onIncrease: _canIncrease ? () => _animateToRaw(_raw + 1) : null,
      onDecrease: _canDecrease ? () => _animateToRaw(_raw - 1) : null,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            if (widget.showSelectionBand) const KashoWheelBand(),
            ExcludeSemantics(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black,
                    Colors.black,
                    Colors.transparent,
                  ],
                  stops: [0, 0.38, 0.62, 1],
                ).createShader(bounds),
                child: wheel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The wheel's selection band: a `accentSoft` rounded rect behind the centre
/// row, full width minus 16 dp (ui-direction §7.1). Place it as the first
/// child of a [Stack] the height of the wheel(s).
class KashoWheelBand extends StatelessWidget {
  /// Creates the band.
  const KashoWheelBand({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Center(
        child: Container(
          height: KashoWheel.itemExtent,
          margin: const EdgeInsets.symmetric(horizontal: KashoTokens.s1),
          decoration: BoxDecoration(
            color: KashoTokens.of(context).raised,
            borderRadius: BorderRadius.circular(KashoTokens.rControl),
          ),
        ),
      ),
    );
  }
}
