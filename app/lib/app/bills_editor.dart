/// Adding, changing and switching off monthly bills (BLUEPRINT §4.2), from
/// Settings and from Menu → Bills & subscriptions (CEO 2026-12-18).
///
/// Nothing is ever deleted: removed bills are switched off, so history that
/// points at them stays intact (foreign keys, ADR-0010 summaries).
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/budget/cycle.dart';
import '../domain/repositories.dart';

/// Monthly bills.
final class BillsEditor {
  /// Creates the editor.
  BillsEditor({
    required this.fixedCosts,
    required this.today,
    required this.now,
    this.snapshots,
  });

  /// Today's fixed limit, dropped after every bill change so today is
  /// worked out again with the new bills (CEO 2026-12-18, as goals do since
  /// 2026-12-16; spending still never re-prices the day, ADR-0005).
  final DailySnapshotRepository? snapshots;

  /// Where bills are kept.
  final FixedCostRepository fixedCosts;

  /// Today's date.
  final CalendarDate Function() today;

  /// Current instant (ids).
  final DateTime Function() now;

  int _seq = 0;

  String _newId(String prefix) =>
      '$prefix-${now().microsecondsSinceEpoch}-${_seq++}';

  /// Active bills, in due-day order.
  Future<List<FixedCost>> bills() async =>
      (await fixedCosts.active())
        ..sort((a, b) => a.dueDayOfMonth.compareTo(b.dueDayOfMonth));

  /// Adds a bill (when [id] is null) or changes one (BLUEPRINT §4.2).
  ///
  /// A new bill counts from today: if its due date this month has already
  /// passed, it starts next month (B-18). Throws [ArgumentError] for an
  /// empty name, a non-positive highest amount, a lowest amount above the
  /// highest, or a due day outside 1–31.
  Future<void> saveBill({
    required String name,
    required Money maxAmount,
    required int dueDay,
    Money? minAmount,
    String? id,
  }) async {
    final min = minAmount ?? maxAmount;
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (!maxAmount.isPositive || min.isNegative || min > maxAmount) {
      throw ArgumentError('lowest must be 0…highest, highest above 0');
    }
    if (dueDay < 1 || dueDay > 31) throw ArgumentError.value(dueDay, 'dueDay');
    FixedCost? existing;
    if (id != null) {
      for (final b in await fixedCosts.active()) {
        if (b.id == id) existing = b;
      }
    }
    await fixedCosts.upsert(
      FixedCost(
        id: id ?? _newId('bill'),
        name: name.trim(),
        minAmount: min,
        maxAmount: maxAmount,
        dueDayOfMonth: dueDay,
        accountId: existing?.accountId,
        activeFrom: existing == null ? today() : existing.activeFrom,
      ),
    );
    await snapshots?.forget(today());
  }

  /// Switches a bill off, kept for history (BLUEPRINT §4.2; foreign keys).
  Future<void> removeBill(FixedCost bill) async {
    await fixedCosts.upsert(
      FixedCost(
        id: bill.id,
        name: bill.name,
        minAmount: bill.minAmount,
        maxAmount: bill.maxAmount,
        dueDayOfMonth: bill.dueDayOfMonth,
        accountId: bill.accountId,
        activeFrom: bill.activeFrom,
        isActive: false,
      ),
    );
    await snapshots?.forget(today());
  }
}
