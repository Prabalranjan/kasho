/// A month and a day of it, on two wheels side by side (CEO 2026-12-16:
/// yearly-bill renewals and goal dates). The month wheel runs from the
/// month of [from] for [months] months; the day clamps to short months.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/calendar_date.dart';
import '../common/dates.dart';
import 'kasho_wheel.dart';

/// Picks a date from [from]'s month onwards, reported through [onChanged].
class MonthDayPicker extends StatefulWidget {
  /// Creates the picker starting at [initial].
  const MonthDayPicker({
    required this.from,
    required this.initial,
    required this.onChanged,
    this.months = 24,
    this.semanticLabel = 'Date',
    super.key,
  });

  /// The first month offered.
  final CalendarDate from;

  /// The starting date (clamped into range).
  final CalendarDate initial;

  /// How many months the wheel offers.
  final int months;

  /// Read by TalkBack before the value.
  final String semanticLabel;

  /// Called with the picked date.
  final ValueChanged<CalendarDate> onChanged;

  @override
  State<MonthDayPicker> createState() => _MonthDayPickerState();
}

class _MonthDayPickerState extends State<MonthDayPicker> {
  /// The offered months, widened to include [MonthDayPicker.initial]'s
  /// month (an overdue date, a goal years away), so the wheel always shows
  /// the date being edited and a nudge never moves it to another year.
  late final List<CalendarDate> _monthList = _months();

  List<CalendarDate> _months() {
    final from = CalendarDate(widget.from.year, widget.from.month, 1);
    final initial = CalendarDate(widget.initial.year, widget.initial.month, 1);
    final start = initial.isBefore(from) ? initial : from;
    var last = from.addMonths(widget.months - 1);
    if (initial.isAfter(last)) last = initial;
    return [for (var m = start; !m.isAfter(last); m = m.addMonths(1)) m];
  }

  late int _month = _initialMonth();
  late int _day = widget.initial.day;

  int _initialMonth() {
    final i = _monthList.indexWhere(
      (m) => m.year == widget.initial.year && m.month == widget.initial.month,
    );
    return i < 0 ? 0 : i;
  }

  CalendarDate get _value {
    final m = _monthList[_month];
    final last = CalendarDate.daysInMonth(m.year, m.month);
    return CalendarDate(m.year, m.month, _day > last ? last : _day);
  }

  void _emit() => widget.onChanged(_value);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: KashoWheel.itemExtent * 3,
    child: Row(
      children: [
        Expanded(
          child: KashoWheel<int>(
            key: const Key('pick-day'),
            items: [for (var d = 1; d <= 31; d++) d],
            labelOf: (d) => '$d',
            semanticLabel: '${widget.semanticLabel}, day',
            initialIndex: _day - 1,
            looping: true,
            visibleItems: 3,
            onChanged: (d) {
              _day = d;
              _emit();
            },
          ),
        ),
        Expanded(
          flex: 2,
          child: KashoWheel<int>(
            key: const Key('pick-month'),
            items: [for (var i = 0; i < _monthList.length; i++) i],
            labelOf: (i) => formatMonth(_monthList[i]),
            semanticLabel: '${widget.semanticLabel}, month',
            initialIndex: _month,
            visibleItems: 3,
            onChanged: (i) {
              _month = i;
              _emit();
            },
          ),
        ),
      ],
    ),
  );
}
