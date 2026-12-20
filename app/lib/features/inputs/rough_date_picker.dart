/// `RoughDatePicker`: "Exact | Roughly" day-of-month and renewal dates
/// (docs/design/ui-direction.md §7.2, §8.1).
///
/// People often know a bill comes "around the middle of the month" but not
/// the day. Rough answers are stored as a representative day plus a
/// [DayPrecision], so the engine can treat them carefully (§7.2 Architect
/// note: reserve on the last day of the window, remind on the first).
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_motion.dart';
import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import 'kasho_segmented.dart';
import 'kasho_wheel.dart';

/// How precisely a day is known (ui-direction §7.2).
enum DayPrecision {
  /// The exact day of the month.
  exact,

  /// Some time on days 1–10; stored as day 5.
  early,

  /// Some time on days 11–20; stored as day 15.
  mid,

  /// Some time from day 21 to the month's end; stored as day 25.
  late,
}

/// A day of the month (and, for yearly dates, a month) that may be rough.
///
/// [day] is always 1–31. For rough precisions it is the representative day
/// from [dayForPart] (5 / 15 / 25). Day 29–31 means "that day, or the
/// month's last day in shorter months": resolve with [dayIn].
@immutable
final class RoughDate {
  /// Creates a date from its parts.
  const RoughDate({this.month, required this.day, required this.precision})
    : assert(day >= 1 && day <= 31, 'day must be 1–31'),
      assert(month == null || (month >= 1 && month <= 12), 'month is 1–12');

  /// An exact [day] (and [month] for yearly dates).
  const RoughDate.exact(int day, {int? month})
    : this(day: day, month: month, precision: DayPrecision.exact);

  /// A rough part of the month ([DayPrecision.early], `mid` or `late`).
  RoughDate.rough(DayPrecision part, {int? month})
    : this(day: dayForPart(part), month: month, precision: part);

  /// Month 1–12 for yearly dates; null for "every month".
  final int? month;

  /// Day of month 1–31 (representative day when rough).
  final int day;

  /// How precisely [day] is known.
  final DayPrecision precision;

  /// True for early / mid / late.
  bool get isRough => precision != DayPrecision.exact;

  /// The representative day for a rough [part]: early 5, mid 15, late 25.
  /// Throws [ArgumentError] for [DayPrecision.exact].
  static int dayForPart(DayPrecision part) => switch (part) {
    DayPrecision.early => 5,
    DayPrecision.mid => 15,
    DayPrecision.late => 25,
    DayPrecision.exact => throw ArgumentError.value(
      part,
      'part',
      'exact has no representative day',
    ),
  };

  /// [day] clamped to the last day of [month] in [year]: 31 → 30 in April,
  /// 31 → 28 in February 2027, 31 → 29 in February 2028.
  static int clampDay(int day, {required int year, required int month}) {
    final last = CalendarDate.daysInMonth(year, month);
    return day < 1 ? 1 : (day > last ? last : day);
  }

  /// The most days [month] ever has (29 for February), used by the picker so
  /// a yearly "29 Feb" stays possible; resolve per year with [dayIn].
  static int maxDaysIn(int month) => CalendarDate.daysInMonth(2000, month);

  /// This date's day in [month] of [year], clamped to the month's end.
  int dayIn(int year, int month) => clampDay(day, year: year, month: month);

  /// Short display text (ui-direction §7.2): "5th", "5 Mar", "~early month",
  /// "~mid-March". The tilde always signals a rough date.
  String get label {
    final m = month;
    return switch (precision) {
      DayPrecision.exact => m == null ? ordinal(day) : '$day ${_short[m - 1]}',
      DayPrecision.mid => m == null ? '~mid-month' : '~mid-${_long[m - 1]}',
      DayPrecision.early || DayPrecision.late =>
        '~${precision.name} ${m == null ? 'month' : _long[m - 1]}',
    };
  }

  /// [n] with its English ordinal suffix: 1st, 2nd, 3rd, 4th, 11th, 22nd.
  static String ordinal(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  static const _short = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _long = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// Short month name for [month] 1–12 ("Mar").
  static String shortMonth(int month) => _short[month - 1];

  /// Full month name for [month] 1–12 ("March").
  static String longMonth(int month) => _long[month - 1];

  @override
  bool operator ==(Object other) =>
      other is RoughDate &&
      other.month == month &&
      other.day == day &&
      other.precision == precision;

  @override
  int get hashCode => Object.hash(month, day, precision);

  @override
  String toString() => 'RoughDate($label)';
}

/// What a [RoughDatePicker] asks for (ui-direction §7.2).
enum RoughDateKind {
  /// A day every month: bill due, salary day, card due.
  monthly,

  /// A month and day every year: subscription renewal.
  yearly,
}

/// Picks a [RoughDate] with an `Exact | Roughly` switch (ui-direction §7.2).
///
/// | kind | Exact | Roughly |
/// |---|---|---|
/// | [RoughDateKind.monthly] | day wheel 1–31 | Early / Mid / Late chips |
/// | [RoughDateKind.yearly] | month + day wheels | month wheel + chips |
///
/// In yearly-exact mode the day wheel clamps (animated) to the month's last
/// day once the month wheel settles, so "31 Feb" becomes "29 Feb"; the value
/// reported through [onChanged] is always valid immediately.
class RoughDatePicker extends StatefulWidget {
  /// Creates a picker for [kind], starting from [initial].
  const RoughDatePicker({
    super.key,
    required this.onChanged,
    this.kind = RoughDateKind.monthly,
    this.initial,
  });

  /// Called with the new date after every change.
  final ValueChanged<RoughDate> onChanged;

  /// Monthly day or yearly month + day.
  final RoughDateKind kind;

  /// Starting value; defaults to the 1st (of January, when yearly).
  final RoughDate? initial;

  @override
  State<RoughDatePicker> createState() => _RoughDatePickerState();
}

class _RoughDatePickerState extends State<RoughDatePicker> {
  final _dayWheel = GlobalKey<KashoWheelState<int>>();

  late bool _rough;
  late int _month;
  late int _day;
  late DayPrecision _part;

  bool get _yearly => widget.kind == RoughDateKind.yearly;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _rough = initial?.isRough ?? false;
    _month = initial?.month ?? 1;
    _part = _rough ? initial!.precision : DayPrecision.mid;
    _day = initial == null || _rough ? 1 : initial.day;
  }

  RoughDate get _value {
    final month = _yearly ? _month : null;
    if (_rough) return RoughDate.rough(_part, month: month);
    final day = _yearly && _day > RoughDate.maxDaysIn(_month)
        ? RoughDate.maxDaysIn(_month)
        : _day;
    return RoughDate.exact(day, month: month);
  }

  void _update(VoidCallback change) {
    setState(change);
    widget.onChanged(_value);
  }

  /// Once the month wheel settles, rolls an impossible day back.
  bool _clampAfterMonthSettles(ScrollEndNotification _) {
    final max = RoughDate.maxDaysIn(_month);
    if (!_rough && _day > max) {
      setState(() => _day = max);
      _dayWheel.currentState?.animateToIndex(max - 1);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    final value = _value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KashoSegmented<bool>(
          segments: const {false: 'Exact', true: 'Roughly'},
          selected: _rough,
          onChanged: (rough) => _update(() => _rough = rough),
        ),
        const SizedBox(height: KashoTokens.s5),
        Semantics(
          liveRegion: true,
          child: Text(
            value.label,
            textAlign: TextAlign.center,
            style: KashoType.title.copyWith(color: t.textPrimary),
          ),
        ),
        const SizedBox(height: KashoTokens.s3),
        if (_rough) ..._roughBody() else ..._exactBody(t),
      ],
    );
  }

  Widget _monthWheel({required bool band}) => KashoWheel<int>(
    key: const ValueKey('month'),
    items: const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    initialIndex: _month - 1,
    looping: true,
    showSelectionBand: band,
    semanticLabel: 'Month',
    labelOf: RoughDate.shortMonth,
    semanticValueOf: RoughDate.longMonth,
    onChanged: (m) => _update(() => _month = m),
  );

  Widget _dayWheelWidget({required bool band}) => KashoWheel<int>(
    key: _dayWheel,
    items: [for (var d = 1; d <= 31; d++) d],
    initialIndex: _day - 1,
    looping: true,
    showSelectionBand: band,
    semanticLabel: 'Day of month',
    labelOf: (d) => '$d',
    semanticValueOf: RoughDate.ordinal,
    onChanged: (d) => _update(() => _day = d),
  );

  List<Widget> _exactBody(KashoTokens t) {
    if (!_yearly) {
      return [
        _dayWheelWidget(band: true),
        AnimatedOpacity(
          opacity: _day >= 29 ? 1 : 0,
          duration: KashoMotion.of(context).quick,
          child: Padding(
            padding: const EdgeInsets.only(top: KashoTokens.s2),
            child: Text(
              'In shorter months, this is the last day.',
              textAlign: TextAlign.center,
              style: KashoType.callout.copyWith(color: t.textSecondary),
            ),
          ),
        ),
      ];
    }
    return [
      SizedBox(
        height: KashoWheel.itemExtent * 5,
        child: Stack(
          children: [
            const KashoWheelBand(),
            Row(
              children: [
                Expanded(
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: _clampAfterMonthSettles,
                    child: _monthWheel(band: false),
                  ),
                ),
                const SizedBox(width: KashoTokens.s2),
                Expanded(child: _dayWheelWidget(band: false)),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _roughBody() => [
    if (_yearly) ...[
      _monthWheel(band: true),
      const SizedBox(height: KashoTokens.s4),
    ],
    _PartChips(
      selected: _part,
      onChanged: (part) => _update(() => _part = part),
    ),
  ];
}

/// The three big Early / Mid / Late chips; they stack at 150%+ text scale.
class _PartChips extends StatelessWidget {
  const _PartChips({required this.selected, required this.onChanged});

  final DayPrecision selected;
  final ValueChanged<DayPrecision> onChanged;

  static const _parts = [
    (DayPrecision.early, 'Early', '1–10'),
    (DayPrecision.mid, 'Mid', '11–20'),
    (DayPrecision.late, 'Late', '21–end'),
  ];

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(10) >= 15;
    final chips = [
      for (final (part, label, range) in _parts)
        _Chip(
          label: label,
          range: range,
          selected: part == selected,
          onTap: () {
            if (part == selected) return;
            KashoHaptics.play(KashoHaptic.selection);
            onChanged(part);
          },
        ),
    ];
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, chip) in chips.indexed) ...[
            if (i > 0) const SizedBox(height: KashoTokens.s2),
            chip,
          ],
        ],
      );
    }
    return Row(
      children: [
        for (final (i, chip) in chips.indexed) ...[
          if (i > 0) const SizedBox(width: KashoTokens.s2),
          Expanded(child: chip),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.range,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String range;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = KashoTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '$label, days $range',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: KashoMotion.of(context).quick,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: KashoTokens.s3,
            vertical: KashoTokens.s3,
          ),
          decoration: BoxDecoration(
            color: selected ? t.accentSoft : t.surface,
            borderRadius: BorderRadius.circular(KashoTokens.rControl),
            border: Border.all(
              color: selected ? t.accent : t.hairline,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: KashoType.headline.copyWith(
                  color: selected ? t.accent : t.textPrimary,
                ),
              ),
              const SizedBox(height: KashoTokens.s1),
              Text(
                range,
                textAlign: TextAlign.center,
                style: KashoType.label.copyWith(
                  color: t.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
