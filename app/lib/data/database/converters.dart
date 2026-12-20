/// Column converters between SQLite storage types and domain value types.
///
/// Storage rules (ADR-0003, ADR-0004, WP 1a-02):
/// - money is INTEGER paise, never REAL;
/// - budget dates are ISO `YYYY-MM-DD` TEXT (`CalendarDate.toString`), which
///   also sorts correctly as text, so range queries work on the raw column;
/// - instants are INTEGER microseconds since the Unix epoch, UTC.
library;

import 'package:drift/drift.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';

/// Stores [Money] as INTEGER paise.
final class MoneyConverter extends TypeConverter<Money, int> {
  /// Creates the converter.
  const MoneyConverter();

  @override
  Money fromSql(int fromDb) => Money.paise(fromDb);

  @override
  int toSql(Money value) => value.paise;
}

/// Stores [CalendarDate] as ISO-8601 TEXT, e.g. `2026-12-05`.
final class CalendarDateConverter extends TypeConverter<CalendarDate, String> {
  /// Creates the converter.
  const CalendarDateConverter();

  @override
  CalendarDate fromSql(String fromDb) => parseIsoCalendarDate(fromDb);

  @override
  String toSql(CalendarDate value) => value.toString();
}

/// Stores a [DateTime] as INTEGER microseconds since the epoch (UTC).
///
/// Drift's built-in `dateTime()` column stores whole seconds by default, which
/// would lose the sub-second precision used for ordering and dedup
/// (BLUEPRINT §7.4). Values are read back as UTC instants: compare them with
/// `isAtSameMomentAs`, not `==`, against local [DateTime]s.
final class UtcMicrosConverter extends TypeConverter<DateTime, int> {
  /// Creates the converter.
  const UtcMicrosConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMicrosecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.microsecondsSinceEpoch;
}

final RegExp _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Parses the exact output of `CalendarDate.toString` (`YYYY-MM-DD`).
///
/// Throws [FormatException] for anything else, including dates that do not
/// exist (e.g. `2026-02-30`), so a corrupt row never silently normalises into
/// a different budget day.
CalendarDate parseIsoCalendarDate(String text) {
  final match = _isoDate.firstMatch(text);
  if (match == null) {
    throw FormatException('Not an ISO calendar date', text);
  }
  final date = CalendarDate(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  if (date.toString() != text) {
    throw FormatException('Calendar date out of range', text);
  }
  return date;
}
