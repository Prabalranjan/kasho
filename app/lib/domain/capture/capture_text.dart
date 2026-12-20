/// Shared text helpers for notification parsers (BLUEPRINT §7.4).
///
/// Amounts become integer paise without ever passing through a `double`
/// (ADR-0004).
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import 'parsed_transaction.dart';
import 'raw_notification.dart';

/// Regex source for an amount after a currency marker: `Rs.1,234.50`,
/// `INR 9420.00`, `₹250`. Group 1 is the number. `rs`/`inr` must start a
/// word, so a chat's "2 hours 30" or "others 5" is not an amount.
const String amountSource = '$currency\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)';

/// Regex source for a currency marker that starts a word: `Rs.`, `Rs:`
/// (Union Bank, REAL R11), `INR`,
/// `₹` (`₹` is not a word character, so it needs no boundary).
const String currency = r'(?:\brs[.:]?|\binr|₹)';

/// Regex source for a written date: `15/12/26`, `15-12-2026`, `05-DEC-26`,
/// `05 Dec 2026`, `03/DEC/2026`, `05Dec26`, `2026-12-15` (a trailing `:10:22:11` time
/// is read separately by [timeAfterDate]).
const String dateSource = '($_date)';

const String _date =
    r'\d{4}-\d{2}-\d{2}|\d{1,2}[/-]\d{1,2}[/-]\d{2,4}|'
    r'\d{1,2}[- /]?(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)'
    r'[- /,]*\d{2,4}';

/// Builds a case-insensitive pattern.
RegExp pattern(String source) => RegExp(source, caseSensitive: false);

/// [n]'s title and text with every whitespace run collapsed to one space,
/// case kept (payee names are shown to the user as written).
String flatText(RawNotification n) =>
    foldStyledLetters(n.fullText).replaceAll(RegExp(r'\s+'), ' ').trim();

/// Parses `1,02,345.67` into paise. Null for anything else or for zero.
Money? parseAmount(String? digits) {
  if (digits == null) return null;
  final clean = digits.replaceAll(',', '');
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(clean);
  if (m == null) return null;
  final rupees = int.parse(m[1]!);
  final fraction = (m[2] ?? '').padRight(2, '0');
  final paise = rupees * 100 + int.parse(fraction);
  return paise > 0 ? Money.paise(paise) : null;
}

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// Parses a date matched by [dateSource]; Indian order (day first). Null if
/// it is not a real date.
CalendarDate? parseDate(String? text) {
  if (text == null) return null;
  final t = text.trim().toLowerCase();
  int year, month, day;
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(t);
  final numeric = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})$')
      .firstMatch(t);
  final named = RegExp(r'^(\d{1,2})[- /]?([a-z]{3})[- /,]*(\d{2,4})$')
      .firstMatch(t);
  if (iso != null) {
    year = int.parse(iso[1]!);
    month = int.parse(iso[2]!);
    day = int.parse(iso[3]!);
  } else if (numeric != null) {
    day = int.parse(numeric[1]!);
    month = int.parse(numeric[2]!);
    year = int.parse(numeric[3]!);
  } else if (named != null) {
    final m = _months[named[2]!];
    if (m == null) return null;
    day = int.parse(named[1]!);
    month = m;
    year = int.parse(named[3]!);
  } else {
    return null;
  }
  if (year < 100) year += 2000;
  if (year < 2000 || year > 2100 || month < 1 || month > 12) return null;
  if (day < 1 || day > CalendarDate.daysInMonth(year, month)) return null;
  return CalendarDate(year, month, day);
}

/// The last 4 digits of a masked number such as `*1234`, `XX1234`,
/// `XXXXXX1234` or `1234`.
String? lastDigits(String? masked) {
  if (masked == null) return null;
  final digits = masked.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  return digits.length <= 4 ? digits : digits.substring(digits.length - 4);
}

/// Institution named anywhere in [text], if exactly one is.
Institution? institutionIn(String text) {
  final t = text.toLowerCase();
  final found = <Institution>{
    if (t.contains('hdfc')) Institution.hdfc,
    if (RegExp(r'\btmb\b').hasMatch(t) || t.contains('tamilnad mercantile'))
      Institution.tmb,
    if (t.contains('paytm payments bank') || t.contains('paytm wallet'))
      Institution.paytm,
  };
  return found.length == 1 ? found.single : null;
}

/// A UPI / bank reference number in [text] (`Ref 600000000001`,
/// `UPI Ref No 123456789012`, `RRN 123...`), at least 6 digits.
/// Also `(UPI 600000000004)` as in HDFC's UPI credit alert (R6),
/// `IMPS: 123...`, `UPI/P2M/123...` (Axis) and `by MB 123...` (Union Bank).
String? referenceIn(String text) =>
    pattern(
      r'\b(?:upi\s*)?(?:ref(?:erence)?|rrn|txn\s*id|utr)\.?\s*(?:no\.?|number|id|#)?\s*[:.\-]?\s*(\d{6,})',
    ).firstMatch(text)?[1] ??
    pattern(r'\b(?:upi|imps)\s*[:\-/]?\s*(?:p2[am]/)?(\d{9,})')
        .firstMatch(text)?[1] ??
    pattern(r'\bby mb (\d{9,})').firstMatch(text)?[1];

/// The bank-reported available balance (`Avl bal INR 90,000.00`,
/// `AvlBal:Rs5.00`, `Aval Bal Rs.5`, `Bal INR 5`), if any.
Money? availableBalanceIn(String text) => parseAmount(
  pattern(
    r'\b(?:av[a-z]*\.?\s*)?bal(?:ance)?\.?\s*(?:is\s*)?[:\-]?\s*'
    '$currency'
    r'\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  ).firstMatch(text)?[1],
);

/// Wall-clock time written right after [date] in HDFC card alerts
/// (`2026-12-12:13:40:38`), as a local [DateTime]. Null when absent.
DateTime? timeAfterDate(String text, CalendarDate? date) {
  if (date == null) return null;
  final m = RegExp(r'\d{4}-\d{2}-\d{2}[: T](\d{2}):(\d{2})(?::(\d{2}))?')
      .firstMatch(text);
  if (m == null) return null;
  final h = int.parse(m[1]!), min = int.parse(m[2]!);
  final sec = int.parse(m[3] ?? '0');
  if (h > 23 || min > 59 || sec > 59) return null;
  return DateTime(date.year, date.month, date.day, h, min, sec);
}

/// Trims a payee/merchant name and drops trailing punctuation; null if empty.
String? cleanPayee(String? s) {
  if (s == null) return null;
  final t = s.trim().replaceAll(RegExp(r'[\s.,;:\-]+$'), '').trim();
  return t.isEmpty ? null : t;
}

/// Lower-cased, space-collapsed, dot-free form of a name for comparisons
/// ("ARUN KUMAR  S" and "Arun Kumar S." compare equal).
String comparableName(String s) =>
    s.toLowerCase().replaceAll('.', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

/// SHA-256 hex of [s]. Used for text and reference hashes so that the
/// text itself is never stored (ADR-0012 §3).
String sha256Hex(String s) => sha256.convert(utf8.encode(s)).toString();

/// [amountSource] with the number in a group named `amt`.
const String amt = '$currency\\s*(?<amt>[0-9][0-9,]*(?:\\.[0-9]{1,2})?)';

/// [dateSource] in a group named `date`.
const String dt = '(?<date>$_date)';

/// A named group of [m], or null when it did not take part.
String? groupOf(RegExpMatch m, String name) =>
    m.groupNames.contains(name) ? m.namedGroup(name) : null;
