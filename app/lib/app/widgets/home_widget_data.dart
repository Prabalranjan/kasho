/// What the three home-screen widgets show (CEO 2026-12-21): Kasho Today
/// (2×2), Kasho Day & Week (4×2) and Kasho Overview (4×4). Built from the
/// home snapshot as plain display text, so the native widget does no money
/// arithmetic and never sees an entry.
///
/// Amounts are masked unless the user turned on "Show amounts on widgets"
/// (off by default): anyone can see a home screen. The tank's level and
/// colour always show; they say how much of today is used, not how much.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/persona/rupee_format.dart';
import '../home_controller.dart';

/// Masked amount, as in the app.
const widgetMask = '₹ ••••';

/// Short weekday letters, Monday first.
const _weekLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

int _weekday(CalendarDate d) => DateTime.utc(d.year, d.month, d.day).weekday;

/// The widgets' data for [s]. [showAmounts] is the user's widget choice.
Map<String, Object?> homeWidgetData(
  HomeSnapshot s, {
  required bool showAmounts,
}) {
  String money(Money m) => showAmounts ? formatRupees(m) : widgetMask;
  final day = s.day;
  final today = s.today;
  final limit = day.allowance;
  // Share of today's limit used: 0 = full tank, 1 = empty.
  final used = limit.isPositive
      ? (day.spentToday.paise / limit.paise).clamp(0.0, 1.0)
      : 1.0;

  // This week, Monday to today.
  final monday = today.addDays(1 - _weekday(today));
  final byDay = {for (final d in s.week) d.date: d.spent};
  final week = <Money?>[
    for (var i = 0; i < 7; i++)
      monday.addDays(i).isAfter(today)
          ? null
          : (monday.addDays(i) == today
                ? day.spentToday
                : byDay[monday.addDays(i)] ?? Money.zero),
  ];
  final weekTotal = Money.sum(week.whereType<Money>());
  final top = [
    limit,
    ...week.whereType<Money>(),
  ].fold(Money.zero, (a, b) => b > a ? b : a);

  final bill = s.billsDue.firstOrNull;
  return {
    'day': today.toString(),
    'shown': showAmounts,
    'spentToday': money(day.spentToday),
    'leftToday': money(day.leftToday.isNegative ? Money.zero : day.leftToday),
    'overToday': day.leftToday.isNegative,
    'limit': money(limit),
    'used': used,
    'weekTotal': money(weekTotal),
    // Each day against the week's biggest day (or today's limit): 0 … 1;
    // -1 for days still to come. Heights only, so they show when masked.
    'weekBars': [
      for (final m in week)
        m == null
            ? -1.0
            : (top.isPositive ? (m.paise / top.paise).clamp(0.0, 1.0) : 0.0),
    ],
    'weekLetters': _weekLetters,
    'todayIndex': _weekday(today) - 1,
    // Salary day starts the next cycle.
    'daysToSalary': today.daysUntil(s.cycle.end.addDays(1)),
    'monthLeft': money(s.budget.remaining),
    'nextBill': bill == null
        ? null
        : '${bill.cost.name} · ${bill.dueOn.day} ${_months[bill.dueOn.month - 1]}',
  };
}
