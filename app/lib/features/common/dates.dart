/// Dates as people read them (BLUEPRINT §6), e.g. "7 Jan".
library;

import '../../core/calendar_date.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "7 Jan" for 2027-01-07.
String formatDay(CalendarDate date) => '${date.day} ${_months[date.month - 1]}';

/// "Mar 2027" for any day in March 2027.
String formatMonth(CalendarDate date) =>
    '${_months[date.month - 1]} ${date.year}';

/// "7 Jan 2027".
String formatDayYear(CalendarDate date) => '${formatDay(date)} ${date.year}';

/// "2:09 pm".
String formatTime(DateTime at) {
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${at.hour < 12 ? 'am' : 'pm'}';
}

/// "17 Dec, 2:09 pm".
String formatMoment(DateTime at) =>
    '${formatDay(CalendarDate.fromDateTime(at))}, ${formatTime(at)}';
