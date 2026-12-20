/// Exact money arithmetic for Kasho.
///
/// All amounts are Indian rupees stored as **integer paise** (₹1 = 100 paise).
/// `double` must never be used for money anywhere in the codebase (ADR-0004).
library;

/// An immutable amount of money in paise. May be negative (e.g. overspend).
final class Money implements Comparable<Money> {
  /// Creates an amount from raw paise.
  const Money.paise(this.paise);

  /// Creates an amount from whole rupees.
  const Money.rupees(int rupees) : paise = rupees * 100;

  /// Zero rupees.
  static const Money zero = Money.paise(0);

  /// The raw amount in paise.
  final int paise;

  /// Whole-rupee part, truncated toward zero.
  int get rupees => paise ~/ 100;

  /// True when the amount is below zero.
  bool get isNegative => paise < 0;

  /// True when the amount is above zero.
  bool get isPositive => paise > 0;

  /// True when the amount is exactly zero.
  bool get isZero => paise == 0;

  /// Sum of two amounts.
  Money operator +(Money other) => Money.paise(paise + other.paise);

  /// Difference of two amounts.
  Money operator -(Money other) => Money.paise(paise - other.paise);

  /// Negated amount.
  Money operator -() => Money.paise(-paise);

  /// Multiplies by an integer factor.
  Money times(int factor) => Money.paise(paise * factor);

  /// Splits into [parts] and returns one part, rounded **down** to the paisa.
  ///
  /// Used for allowances: we never tell users they can spend money they do
  /// not have.
  Money floorDiv(int parts) {
    _checkParts(parts);
    return Money.paise(_floorDiv(paise, parts));
  }

  /// Splits into [parts] and returns one part, rounded **up** to the paisa.
  ///
  /// Used for goal reserves: saving slightly more guarantees the target.
  Money ceilDiv(int parts) {
    _checkParts(parts);
    return Money.paise(-_floorDiv(-paise, parts));
  }

  /// Rounds down to a whole rupee (toward negative infinity).
  Money floorToRupee() => Money.paise(_floorDiv(paise, 100) * 100);

  /// Rounds up to a whole rupee (toward positive infinity).
  Money ceilToRupee() => Money.paise(-_floorDiv(-paise, 100) * 100);

  /// The larger of [a] and [b].
  static Money max(Money a, Money b) => a.paise >= b.paise ? a : b;

  /// The smaller of [a] and [b].
  static Money min(Money a, Money b) => a.paise <= b.paise ? a : b;

  /// Sum of [amounts]; zero when empty.
  static Money sum(Iterable<Money> amounts) =>
      amounts.fold(Money.zero, (total, m) => total + m);

  /// Comparison helpers.
  bool operator <(Money other) => paise < other.paise;

  /// Comparison helpers.
  bool operator <=(Money other) => paise <= other.paise;

  /// Comparison helpers.
  bool operator >(Money other) => paise > other.paise;

  /// Comparison helpers.
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  /// Debug representation such as `₹1669.00` or `-₹12.50`.
  /// User-facing formatting (lakh grouping, locale) belongs in the UI layer.
  @override
  String toString() {
    final sign = paise < 0 ? '-' : '';
    final abs = paise.abs();
    final p = (abs % 100).toString().padLeft(2, '0');
    return '$sign₹${abs ~/ 100}.$p';
  }

  static void _checkParts(int parts) {
    if (parts <= 0) {
      throw ArgumentError.value(parts, 'parts', 'must be positive');
    }
  }

  /// Floor division that is correct for negative numerators.
  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }
}
