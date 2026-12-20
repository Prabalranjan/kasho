/// Parsing what people type into a rupee field (ADR-0004: integer paise).
library;

import '../../core/money.dart';

/// [amount] as people type it back into a field: "499", "499.50"
/// (never loses paise; ADR-0004).
String rupeesForInput(Money amount) {
  final whole = amount.paise ~/ 100;
  final paise = amount.paise % 100;
  return paise == 0 ? '$whole' : '$whole.${paise.toString().padLeft(2, '0')}';
}

/// Parses "1500", "1,500", "₹1,500.50" or "1500.5" into [Money]
/// (ADR-0004: integer paise).
///
/// Returns null for anything else: empty text, letters, more than two
/// decimals, or a negative sign (amounts entered by hand are always
/// positive; the transaction type carries the direction).
Money? parseRupees(String text) {
  final cleaned = text.replaceAll(RegExp(r'[\s,₹]'), '');
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!);
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return Money.paise(rupees * 100 + int.parse(fraction));
}
