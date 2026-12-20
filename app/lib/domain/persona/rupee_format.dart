/// Small pure-Dart rupee formatter for purse messages (BLUEPRINT §5).
///
/// The UI layer owns full locale-aware formatting; the persona only needs a
/// short, friendly amount such as `₹1,00,000` inside a sentence.
library;

import '../../core/money.dart';

/// Formats [amount] as whole rupees with Indian digit grouping.
///
/// Examples: `₹0`, `₹870`, `₹1,669`, `₹1,00,000`, `₹12,34,56,789`.
///
/// Paise are **truncated toward zero** (₹870.99 shows as `₹870`): the purse
/// never tells the user they have more money than they do (ADR-0004). Use
/// this for money the user *has*: left, saved, cash, amounts, leftovers.
/// For money the user is short by or still needs, use [formatRupeesUp].
///
/// Negative amounts are shown with a leading minus (`-₹500`); messages
/// normally pass absolute values (e.g. "over by ₹500") instead.
String formatRupees(Money amount) {
  final negative = amount.isNegative;
  final rupees = amount.paise.abs() ~/ 100;
  final grouped = groupIndianDigits(rupees);
  return negative ? '-₹$grouped' : '₹$grouped';
}

/// Formats a shortfall [amount] (money over the allowance, or still needed
/// for a goal) as whole rupees, **rounding any paise up** via
/// [Money.ceilToRupee].
///
/// Allowances are floor-divided to the paisa (ADR-0004, ADR-0005), so
/// shortfalls under a rupee are real; truncating them would print "₹0 over"
/// beside a dizzy face. Rounding up never understates what is owed:
/// 58 paise over shows as `₹1`, ₹1,072.01 as `₹1,073`.
///
/// [amount] must not be negative (callers clamp first); throws
/// [ArgumentError] otherwise.
String formatRupeesUp(Money amount) {
  if (amount.isNegative) {
    throw ArgumentError.value(amount.paise, 'amount', 'must not be negative');
  }
  return formatRupees(amount.ceilToRupee());
}

/// Groups a non-negative integer the Indian way: the last three digits,
/// then pairs (`1,00,000` for one lakh, `1,00,00,000` for one crore).
///
/// Throws [ArgumentError] when [value] is negative.
String groupIndianDigits(int value) {
  if (value < 0) {
    throw ArgumentError.value(value, 'value', 'must not be negative');
  }
  final digits = value.toString();
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var head = digits.substring(0, digits.length - 3);
  final pairs = <String>[];
  while (head.length > 2) {
    pairs.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  pairs.insert(0, head);
  return '${pairs.join(',')},$last3';
}
