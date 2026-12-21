/// What the three home-screen widgets show (CEO 2026-12-21): Kasho Today
/// (2×2), Kasho Day & Week (4×2) and Kasho Overview (4×4). Built from the
/// home snapshot as plain display text, so the native widget does no money
/// arithmetic and never sees an entry.
///
/// Each amount comes plain and masked, so the widget's eye switches between
/// them without opening Kasho. They start masked unless the user turned on
/// "Show amounts on widgets" (off by default): anyone can see a home screen.
/// The tank's level and colour always show; they say how much of today is
/// used, not how much.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/persona/persona.dart';
import '../../domain/persona/rupee_format.dart';
import '../../features/common/voice.dart';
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

/// The widgets' data for [s]. [showAmounts] is the user's widget choice;
/// [pastUsed] is the share of its limit each of the six days before today
/// used, oldest first (null: no limit that day). [line] replaces home's
/// purse line (the widgets keep one line a day, see [HomeWidgetPublisher]).
Map<String, Object?> homeWidgetData(
  HomeSnapshot s, {
  required bool showAmounts,
  PurseLanguage language = PurseLanguage.english,
  List<double?> pastUsed = const [],
  String? line,
}) {
  final day = s.day;
  final today = s.today;
  final limit = day.allowance;
  // Share of today's limit used: 0 = full tank, 1 = empty.
  final used = limit.isPositive
      ? (day.spentToday.paise / limit.paise).clamp(0.0, 1.0)
      : 1.0;

  // The last seven days, today last (CEO 2026-12-21: past days, not the
  // days still to come). Today uses home's own figure.
  final days = [for (var i = 6; i >= 0; i--) today.addDays(-i)];
  final byDay = {for (final d in s.week) d.date: d.spent};
  final week = [
    for (final d in days) d == today ? day.spentToday : byDay[d] ?? Money.zero,
  ];
  final weekTotal = Money.sum(week);
  final top = week.fold(Money.zero, (a, b) => b > a ? b : a);

  final bill = s.billsDue.firstOrNull;
  // The amounts as [money] writes them: once plain, once masked.
  Map<String, Object?> amounts(String Function(Money) money, bool mask) => {
    'spentToday': money(day.spentToday),
    'leftToday': money(day.leftToday.isNegative ? Money.zero : day.leftToday),
    'limit': money(limit),
    'weekTotal': money(weekTotal),
    'monthLeft': money(s.budget.remaining),
    // The purse's line from home, as the app shows it.
    'message': voiceText(
      line ?? s.greeting.text,
      maskAmounts: mask,
      language: language,
    ),
  };
  return {
    'day': today.toString(),
    'shown': showAmounts,
    'plain': amounts(formatRupees, false),
    // Whole rupees for the count-up when the eye opens (CEO 2026-12-21).
    'rupees': {
      'leftToday':
          (day.leftToday.isNegative ? Money.zero : day.leftToday).paise ~/ 100,
      'spentToday': day.spentToday.paise ~/ 100,
      'limit': limit.paise ~/ 100,
      'weekTotal': weekTotal.paise ~/ 100,
      'monthLeft': s.budget.remaining.paise ~/ 100,
    },
    'masked': amounts((_) => widgetMask, true),
    'overToday': day.leftToday.isNegative,
    'used': used,
    // Each day against the biggest of the seven: 0 … 1. Heights only, so
    // they show when masked.
    'weekBars': [
      for (final m in week)
        top.isPositive ? (m.paise / top.paise).clamp(0.0, 1.0) : 0.0,
    ],
    // How much of each day's own limit was used (1 = all, more = over),
    // so each bar takes the tank's colour for its day (CEO 2026-12-21);
    // -1 when the day had no limit. [pastUsed] is the six days before today.
    'weekUsed': [
      for (var i = 0; i < 6; i++)
        i < pastUsed.length ? (pastUsed[i] ?? -1.0) : -1.0,
      used,
    ],
    'weekLetters': [for (final d in days) _weekLetters[_weekday(d) - 1]],
    'todayIndex': 6,
    // Salary day starts the next cycle.
    'daysToSalary': today.daysUntil(s.cycle.end.addDays(1)),
    'nextBill': bill == null
        ? null
        : '${bill.cost.name} · ${bill.dueOn.day} ${_months[bill.dueOn.month - 1]}',
  };
}
