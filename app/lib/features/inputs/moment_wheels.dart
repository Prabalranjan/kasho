/// Time and day-and-time wheels (ui-direction §7.1, WP 1e-03): the reminder
/// times and when a typed entry happened, on side-by-side [KashoWheel]s
/// sharing one selection band.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/kasho_tokens.dart';
import '../../core/calendar_date.dart';
import 'kasho_wheel.dart';

/// Hour (12-hour with AM/PM) and minute wheels for a time of day in
/// minutes after midnight; with [days], a day wheel first.
class MomentWheels extends StatefulWidget {
  /// Creates the wheels.
  const MomentWheels({
    required this.minutes,
    required this.onChanged,
    this.minuteStep = 1,
    this.days,
    this.day,
    this.dayLabel,
    super.key,
  }) : assert(60 % minuteStep == 0, 'a step that divides an hour');

  /// Starting time, minutes after midnight.
  final int minutes;

  /// Minutes between minute-wheel rows.
  final int minuteStep;

  /// Days to choose from, in wheel order; null: no day wheel.
  final List<CalendarDate>? days;

  /// Starting day (one of [days]).
  final CalendarDate? day;

  /// A day's label ("Today", "Mon 14 Dec").
  final String Function(CalendarDate day)? dayLabel;

  /// Called with the day (null without [days]) and minutes after midnight.
  final void Function(CalendarDate? day, int minutes) onChanged;

  @override
  State<MomentWheels> createState() => _MomentWheelsState();
}

class _MomentWheelsState extends State<MomentWheels> {
  late int _hour = widget.minutes ~/ 60;
  late int _minute =
      (widget.minutes % 60) ~/ widget.minuteStep * widget.minuteStep;
  late CalendarDate? _day = widget.day ?? widget.days?.firstOrNull;

  static String _hourLabel(int h) {
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12 ${h < 12 ? 'AM' : 'PM'}';
  }

  void _changed() => widget.onChanged(_day, _hour * 60 + _minute);

  @override
  Widget build(BuildContext context) {
    final minutes = [for (var m = 0; m < 60; m += widget.minuteStep) m];
    final days = widget.days;
    return SizedBox(
      height: KashoWheel.itemExtent * 5,
      child: Stack(
        children: [
          const KashoWheelBand(),
          Row(
            children: [
              if (days != null) ...[
                Expanded(
                  flex: 3,
                  child: KashoWheel<CalendarDate>(
                    key: const Key('wheel-day'),
                    items: days,
                    initialIndex: _day == null
                        ? 0
                        : days.indexOf(_day!).clamp(0, days.length - 1),
                    showSelectionBand: false,
                    semanticLabel: 'Day',
                    labelOf: widget.dayLabel ?? (d) => '$d',
                    onChanged: (d) {
                      _day = d;
                      _changed();
                    },
                  ),
                ),
                const SizedBox(width: KashoTokens.s2),
              ],
              Expanded(
                flex: 2,
                child: KashoWheel<int>(
                  key: const Key('wheel-hour'),
                  items: [for (var h = 0; h < 24; h++) h],
                  initialIndex: _hour,
                  looping: true,
                  showSelectionBand: false,
                  semanticLabel: 'Hour',
                  labelOf: _hourLabel,
                  onChanged: (h) {
                    _hour = h;
                    _changed();
                  },
                ),
              ),
              const SizedBox(width: KashoTokens.s2),
              Expanded(
                flex: 2,
                child: KashoWheel<int>(
                  key: const Key('wheel-minute'),
                  items: minutes,
                  initialIndex: minutes.indexOf(_minute),
                  looping: true,
                  showSelectionBand: false,
                  semanticLabel: 'Minute',
                  labelOf: (m) => m.toString().padLeft(2, '0'),
                  onChanged: (m) {
                    _minute = m;
                    _changed();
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
