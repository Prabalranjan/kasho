/// `AmountKeypad`: Kasho's own amount entry (docs/design/ui-direction.md
/// §7.3), with an optional "Varies" range mode for bills (§8.1).
///
/// Amounts are [Money] (integer paise, ADR-0004); the typed text is kept as
/// a string and parsed digit by digit, never through `double`.
library;

import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import 'kasho_segmented.dart';

/// What has been typed on an [AmountKeypad]: up to [maxDigits] whole-rupee
/// digits and up to [maxDecimals] paise digits.
///
/// Each key method returns the new entry, or null when the key is not
/// allowed (a 10th digit, a 3rd decimal, a second point, a leading zero,
/// backspace on nothing). The keypad shakes on null.
@immutable
final class AmountEntry {
  const AmountEntry._(this.text);

  /// Nothing typed yet (shows as `0`).
  static const empty = AmountEntry._('');

  /// The entry that would type [amount] (paise kept, e.g. "499.50").
  /// Zero, negative or over-long amounts start empty.
  factory AmountEntry.fromMoney(Money amount) {
    if (!amount.isPositive || amount.rupees >= _limit) return empty;
    final paise = amount.paise % 100;
    if (paise == 0) return AmountEntry._('${amount.rupees}');
    final fraction = paise % 10 == 0
        ? '${paise ~/ 10}'
        : paise.toString().padLeft(2, '0');
    return AmountEntry._('${amount.rupees}.$fraction');
  }

  /// Most whole-rupee digits (₹99,99,99,999).
  static const maxDigits = 9;

  /// Most digits after the point.
  static const maxDecimals = 2;

  static const _limit = 1000000000;

  /// The raw keys typed, such as `150000` or `499.5`.
  final String text;

  /// True when nothing has been typed.
  bool get isEmpty => text.isEmpty;

  bool get _hasPoint => text.contains('.');

  String get _whole => _hasPoint ? text.substring(0, text.indexOf('.')) : text;

  String get _fraction =>
      _hasPoint ? text.substring(text.indexOf('.') + 1) : '';

  /// Appends digit [d] (0–9), or null when it is not allowed.
  AmountEntry? digit(int d) {
    RangeError.checkValueInInterval(d, 0, 9, 'd');
    if (_hasPoint) {
      return _fraction.length >= maxDecimals ? null : AmountEntry._('$text$d');
    }
    if (text == '0') return d == 0 ? null : AmountEntry._('$d');
    if (text.length >= maxDigits) return null;
    return AmountEntry._('$text$d');
  }

  /// Adds the decimal point, or null when there already is one.
  AmountEntry? point() {
    if (_hasPoint) return null;
    return AmountEntry._(isEmpty ? '0.' : '$text.');
  }

  /// Removes the last key, or null when nothing is typed.
  AmountEntry? backspace() =>
      isEmpty ? null : AmountEntry._(text.substring(0, text.length - 1));

  /// The amount typed, in paise.
  Money get money {
    if (isEmpty) return Money.zero;
    final whole = _whole.isEmpty ? 0 : int.parse(_whole);
    final fraction = int.parse(_fraction.padRight(maxDecimals, '0'));
    return Money.paise(whole * 100 + fraction);
  }

  /// Display digits grouped the Indian way as typed: `1,50,000`, `499.5`.
  String get display {
    final whole = groupIndianDigits(_whole.isEmpty ? 0 : int.parse(_whole));
    return _hasPoint ? '$whole.$_fraction' : whole;
  }

  @override
  bool operator ==(Object other) => other is AmountEntry && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'AmountEntry($text)';
}

/// A "varies" amount: a bill between [lowest] and [highest] (§7.3).
@immutable
final class AmountRange {
  /// Creates a range.
  const AmountRange({required this.lowest, required this.highest});

  /// The smallest the bill usually is.
  final Money lowest;

  /// The largest the bill usually is.
  final Money highest;

  /// True when [highest] is at least [lowest].
  bool get isValid => highest >= lowest;

  @override
  bool operator ==(Object other) =>
      other is AmountRange &&
      other.lowest == lowest &&
      other.highest == highest;

  @override
  int get hashCode => Object.hash(lowest, highest);

  @override
  String toString() => 'AmountRange($lowest–$highest)';
}

/// The inline validation shown when a range is upside down.
const amountRangeError = 'Highest should be more than lowest';

/// An Apple-Cash-style amount keypad (ui-direction v2 §7.3).
///
/// Given a bounded height (a setup step, a sheet page) the amount sits
/// centred in the free space and the keys shrink to fit (42–64 dp); given
/// an unbounded height it takes its natural size.
///
/// A 3×4 grid (1–9, `.`, 0, delete) drives a live amount display in
/// [KashoType.amountInput], grouped as you type (`₹1,50,000`). Each accepted
/// key plays [KashoHaptic.light]; a key that is not allowed shakes the
/// display (3 cycles, 4 dp, 300 ms; none with reduced motion) and plays no
/// haptic. Long-press delete clears.
///
/// With [allowRange], a `Fixed | Varies` switch appears; "Varies" shows
/// "From" / "Up to" displays and reports through [onRangeChanged], with
/// [amountRangeError] shown while "Up to" is below "From".
class AmountKeypad extends StatefulWidget {
  /// Creates a keypad starting at [initial] (or [initialRange] in
  /// "Varies" mode when [allowRange] is true).
  const AmountKeypad({
    super.key,
    this.initial = Money.zero,
    this.onChanged,
    this.allowRange = false,
    this.initialRange,
    this.onRangeChanged,
    this.semanticLabel = 'Amount',
  });

  /// The starting fixed amount.
  final Money initial;

  /// Called with the fixed amount after every accepted key.
  final ValueChanged<Money>? onChanged;

  /// Shows the `Fixed | Varies` switch.
  final bool allowRange;

  /// Starts in "Varies" mode with this range (needs [allowRange]).
  final AmountRange? initialRange;

  /// Called with the range after every accepted key in "Varies" mode.
  final ValueChanged<AmountRange>? onRangeChanged;

  /// What the amount is, read by TalkBack before the value.
  final String semanticLabel;

  @override
  State<AmountKeypad> createState() => _AmountKeypadState();
}

class _AmountKeypadState extends State<AmountKeypad>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late AmountEntry _fixed;
  late AmountEntry _low;
  late AmountEntry _high;
  late bool _varies;
  bool _editingHigh = false;

  /// Whether the last change appended a key (drives the slide-in).
  bool _appended = false;

  @override
  void initState() {
    super.initState();
    final range = widget.allowRange ? widget.initialRange : null;
    _varies = range != null;
    _fixed = AmountEntry.fromMoney(widget.initial);
    _low = AmountEntry.fromMoney(range?.lowest ?? Money.zero);
    _high = AmountEntry.fromMoney(range?.highest ?? Money.zero);
  }

  @override
  void didUpdateWidget(AmountKeypad old) {
    super.didUpdateWidget(old);
    // Range mode switched off by the parent (e.g. a bill turned yearly):
    // fall back to one amount, keeping the highest typed value.
    if (!widget.allowRange && _varies) {
      final keep = _high.isEmpty ? _low : _high;
      _varies = false;
      if (_fixed.isEmpty) _fixed = keep;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _emit();
      });
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  AmountEntry get _active => !_varies ? _fixed : (_editingHigh ? _high : _low);

  AmountRange get _range =>
      AmountRange(lowest: _low.money, highest: _high.money);

  bool get _showRangeError => _varies && !_high.isEmpty && !_range.isValid;

  void _apply(AmountEntry? next, {required bool appended}) {
    if (next == null) {
      if (!KashoMotion.of(context).reduced) _shake.forward(from: 0);
      return;
    }
    KashoHaptics.play(KashoHaptic.light);
    setState(() {
      _appended = appended;
      if (!_varies) {
        _fixed = next;
      } else if (_editingHigh) {
        _high = next;
      } else {
        _low = next;
      }
    });
    _emit();
  }

  void _emit() {
    if (_varies) {
      widget.onRangeChanged?.call(_range);
    } else {
      widget.onChanged?.call(_fixed.money);
    }
  }

  void _setVaries(bool varies) {
    setState(() {
      _varies = varies;
      _appended = false;
      if (varies && _low.isEmpty) _low = _fixed;
      if (!varies && _fixed.isEmpty) _fixed = _low;
    });
    _emit();
  }

  void _setEditingHigh(bool high) {
    if (high == _editingHigh) return;
    KashoHaptics.play(KashoHaptic.selection);
    setState(() {
      _editingHigh = high;
      _appended = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final keys = box.hasBoundedHeight
            ? _keyHeightFor(box.maxHeight)
            : _Key.maxHeight;
        final display = AnimatedBuilder(
          animation: _shake,
          builder: (context, child) => Transform.translate(
            offset: Offset(math.sin(_shake.value * 3 * 2 * math.pi) * 4, 0),
            child: child,
          ),
          child: _varies ? _rangeDisplays(t) : _fixedDisplay(t),
        );
        final pad = _Keys(
          keyHeight: keys,
          onDigit: (d) => _apply(_active.digit(d), appended: true),
          onPoint: () => _apply(_active.point(), appended: true),
          onBackspace: () => _apply(_active.backspace(), appended: false),
          onClear: () => _apply(
            _active.isEmpty ? null : AmountEntry.empty,
            appended: false,
          ),
        );
        final children = [
          if (widget.allowRange) ...[
            KashoSegmented<bool>(
              segments: const {false: 'Fixed', true: 'Varies'},
              selected: _varies,
              onChanged: _setVaries,
            ),
            const SizedBox(height: KashoTokens.s3),
          ],
          // Bounded (a setup step, a sheet page): the amount sits centred
          // in the free space and the keys rest at the bottom, sized to
          // fit (v2 §2.4). Unbounded: natural height.
          if (box.hasBoundedHeight)
            Expanded(child: Center(child: display))
          else
            display,
          const SizedBox(height: KashoTokens.s3),
          pad,
        ];
        return Column(
          mainAxisSize: box.hasBoundedHeight
              ? MainAxisSize.max
              : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }

  /// Key height that leaves room for the display (and the range switch)
  /// within [height]: between [_Key.minHeight] and [_Key.maxHeight].
  double _keyHeightFor(double height) {
    final switchH = widget.allowRange ? 44 + KashoTokens.s3 : 0.0;
    final displayH = _varies ? 172.0 : 64.0;
    final free = height - switchH - displayH - KashoTokens.s3 - 3 * _Keys.gap;
    return (free / 4).clamp(_Key.minHeight, _Key.maxHeight);
  }

  Widget _fixedDisplay(KashoTokens t) => Semantics(
    liveRegion: true,
    label: '${widget.semanticLabel}, ₹${_fixed.display}',
    excludeSemantics: true,
    child: SizedBox(
      height: 64,
      child: _AmountText(
        entry: _fixed,
        animate: _appended,
        style: KashoType.amountInput,
      ),
    ),
  );

  Widget _rangeDisplays(KashoTokens t) {
    Widget display(String label, AmountEntry entry, {required bool high}) {
      final active = _editingHigh == high;
      return Semantics(
        button: true,
        selected: active,
        liveRegion: active,
        label: '$label ₹${entry.display}',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setEditingHigh(high),
          child: AnimatedContainer(
            duration: KashoMotion.of(context).quick,
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: KashoTokens.s5),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: active ? t.accent : t.hairline,
                  width: active ? 1.2 : 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: KashoType.body.copyWith(color: t.textSecondary),
                ),
                const SizedBox(width: KashoTokens.s3),
                Expanded(
                  child: _AmountText(
                    entry: entry,
                    animate: active && _appended,
                    alignment: Alignment.centerRight,
                    style: KashoType.amountInput.copyWith(
                      fontSize: 36,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        display('From', _low, high: false),
        const SizedBox(height: KashoTokens.s2),
        display('Up to', _high, high: true),
        const SizedBox(height: KashoTokens.s2),
        AnimatedOpacity(
          opacity: _showRangeError ? 1 : 0,
          duration: KashoMotion.of(context).quick,
          child: Semantics(
            liveRegion: _showRangeError,
            child: Text(
              _showRangeError ? amountRangeError : '',
              textAlign: TextAlign.center,
              style: KashoType.callout.copyWith(color: t.attention),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small raised `₹` in `textSecondary` + the grouped digits; the newest key slides up
/// 8 dp and fades in (`quick`). Long amounts scale down, never wrap.
class _AmountText extends StatelessWidget {
  const _AmountText({
    required this.entry,
    required this.animate,
    required this.style,
    this.alignment = Alignment.center,
  });

  final AmountEntry entry;
  final bool animate;
  final TextStyle style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final text = entry.display;
    final color = entry.isEmpty ? t.textTertiary : t.textPrimary;
    final digits = style.copyWith(color: color);
    final head = animate ? text.substring(0, text.length - 1) : text;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: style.fontSize! * 0.14,
              right: style.fontSize! * 0.06,
            ),
            child: Text(
              '₹',
              style: style.copyWith(
                fontSize: style.fontSize! * 0.45,
                letterSpacing: 0,
                color: t.textSecondary,
              ),
            ),
          ),
          Text(head, style: digits),
          if (animate)
            TweenAnimationBuilder<double>(
              key: ValueKey(entry.text),
              tween: Tween(begin: 0, end: 1),
              duration: KashoMotion.of(context).quick,
              curve: Curves.easeOutCubic,
              builder: (context, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - v)),
                  child: child,
                ),
              ),
              child: Text(text.substring(text.length - 1), style: digits),
            ),
        ],
      ),
    );
  }
}

/// The 3×4 key grid.
class _Keys extends StatelessWidget {
  const _Keys({
    required this.keyHeight,
    required this.onDigit,
    required this.onPoint,
    required this.onBackspace,
    required this.onClear,
  });

  /// Gap between rows and keys.
  static const gap = 6.0;

  final double keyHeight;
  final ValueChanged<int> onDigit;
  final VoidCallback onPoint;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  Widget _digit(int d) => _Key(
    key: ValueKey('kasho-key-$d'),
    height: keyHeight,
    semanticLabel: '$d',
    onTap: () => onDigit(d),
    child: Text('$d'),
  );

  @override
  Widget build(BuildContext context) {
    final rows = <List<Widget>>[
      [_digit(1), _digit(2), _digit(3)],
      [_digit(4), _digit(5), _digit(6)],
      [_digit(7), _digit(8), _digit(9)],
      [
        _Key(
          key: const ValueKey('kasho-key-point'),
          height: keyHeight,
          semanticLabel: 'Decimal point',
          onTap: onPoint,
          child: const Text('.'),
        ),
        _digit(0),
        _Key(
          key: const ValueKey('kasho-key-delete'),
          height: keyHeight,
          semanticLabel: 'Delete',
          semanticHint: 'Long press to clear',
          onTap: onBackspace,
          onLongPress: onClear,
          child: const Icon(LucideIcons300.delete, size: 26),
        ),
      ],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: gap),
          Row(
            children: [
              for (final (j, key) in row.indexed) ...[
                if (j > 0) const SizedBox(width: gap),
                Expanded(child: key),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// One key (42–64 dp tall): no fill at rest, a `raised` rounded fill
/// while pressed (`tap`), like a calculator on glass.
class _Key extends StatefulWidget {
  const _Key({
    super.key,
    required this.height,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
    this.semanticHint,
    this.onLongPress,
  });

  /// Smallest and largest key heights.
  static const minHeight = 42.0, maxHeight = 64.0;

  final double height;
  final String semanticLabel;
  final String? semanticHint;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      excludeSemantics: true,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                _press(false);
                widget.onLongPress!();
              },
        child: AnimatedContainer(
          duration: KashoMotion.of(context).tap,
          height: widget.height,
          decoration: BoxDecoration(
            color: _pressed ? t.raised : t.raised.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(KashoTokens.rControl),
          ),
          alignment: Alignment.center,
          child: IconTheme.merge(
            data: IconThemeData(color: t.textPrimary),
            child: DefaultTextStyle.merge(
              style: KashoType.keypad.copyWith(color: t.textPrimary),
              child: FittedBox(fit: BoxFit.scaleDown, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
