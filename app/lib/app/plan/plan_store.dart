/// Stores the user's spending plan (ADR-0013 §1) in the settings table.
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../data/database/converters.dart' show parseIsoCalendarDate;
import '../../domain/budget/cycle.dart';
import '../../domain/plan/spending_plan.dart';
import '../../domain/repositories.dart';

/// Reads and writes the one [SpendingPlan] (keys are a storage detail).
final class PlanStore {
  /// Creates the store over [store].
  const PlanStore(this.store);

  /// Backing key/value store.
  final SettingsRepository store;

  /// One value, "scope|paise|yyyy-mm-dd", so a save is never half done
  /// (review of WP 1d-04; this is the first release with a plan).
  static const _plan = 'plan';

  /// Every key this store writes ("Erase all data" wipes the table anyway).
  static const keys = [_plan];

  /// The saved plan, or null if none (or if the value is unreadable).
  Future<SpendingPlan?> load() async {
    final parts = (await store.read(_plan) ?? '').split('|');
    if (parts.length != 3) return null;
    final scope = PlanScope.values.where((s) => s.name == parts[0]).firstOrNull;
    final paise = int.tryParse(parts[1]);
    if (scope == null || paise == null || paise < 0) return null;
    try {
      return SpendingPlan(
        daily: Money.paise(paise),
        scope: scope,
        setOn: parseIsoCalendarDate(parts[2]),
      );
    } on FormatException {
      return null;
    }
  }

  /// The plan if it applies on [day] (in [cycle]), else null.
  Future<SpendingPlan?> activeOn(CalendarDate day, Cycle cycle) async {
    final plan = await load();
    return plan != null && plan.isActiveOn(day, cycle) ? plan : null;
  }

  /// Saves [plan], replacing any earlier one, in one write.
  Future<void> save(SpendingPlan plan) => store.write(
    _plan,
    '${plan.scope.name}|${plan.daily.paise}|${plan.setOn}',
  );

  /// Removes the plan (the store has no delete, so the value is blanked).
  Future<void> clear() => store.write(_plan, '');
}
