/// All activity by category (CEO 2026-12-18): a hundred payments a day read
/// as a few lines. Payments to a payee the user gave a category go under it;
/// the rest are "Other payments"; money in and moves between the user's own
/// accounts get a line each. The full list stays one switch away.
library;

import '../../app/home_view.dart';
import '../../core/money.dart';
import '../../domain/categories/spend_categories.dart';
import '../../domain/ledger/ledger.dart';

/// Key of the "Other payments" group.
const otherPaymentsKey = 'other';

/// Key of the "Money in" group.
const moneyInKey = 'in';

/// Key of the "Between your accounts" group.
const ownMovesKey = 'own';

/// One line of the by-category view.
final class ActivityGroup {
  /// Creates the line.
  const ActivityGroup({
    required this.key,
    required this.label,
    required this.entries,
    required this.total,
  });

  /// Stable key: the category name, or one of the fixed keys above.
  final String key;

  /// What the line says.
  final String label;

  /// The entries, newest first as given.
  final List<DayEntry> entries;

  /// Their amounts added up.
  final Money total;

  /// The category name when this is a category, else null.
  String? get category => switch (key) {
    otherPaymentsKey || moneyInKey || ownMovesKey => null,
    _ => key,
  };
}

/// Groups [entries] by category, using [answers] (payee key → category).
/// Categories first, biggest first; then other payments, money in and
/// moves between the user's own accounts.
List<ActivityGroup> groupActivity(
  List<DayEntry> entries,
  Map<String, String> answers,
) {
  final byKey = <String, List<DayEntry>>{};
  for (final e in entries) {
    final t = e.transaction;
    final key = t.type == TxnType.transfer
        ? ownMovesKey
        : e.isCredit
        ? moneyInKey
        : answers[payeeKeyOf(t.merchant) ?? ''] ?? otherPaymentsKey;
    (byKey[key] ??= []).add(e);
  }
  ActivityGroup group(String key, String label) => ActivityGroup(
    key: key,
    label: label,
    entries: byKey[key]!,
    total: Money.sum(byKey[key]!.map((e) => e.transaction.amount)),
  );
  final categories =
      [
        for (final key in byKey.keys)
          if (key != otherPaymentsKey &&
              key != moneyInKey &&
              key != ownMovesKey)
            group(key, key),
      ]..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
  return [
    ...categories,
    if (byKey.containsKey(otherPaymentsKey))
      group(otherPaymentsKey, 'Other payments'),
    if (byKey.containsKey(moneyInKey)) group(moneyInKey, 'Money in'),
    if (byKey.containsKey(ownMovesKey))
      group(ownMovesKey, 'Between your accounts'),
  ];
}
