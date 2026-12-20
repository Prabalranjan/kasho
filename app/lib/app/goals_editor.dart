/// Adds and changes savings goals and the yearly-bill pots (ADR-0011,
/// BLUEPRINT D6/D13; CEO 2026-12-16 items 4 and 7).
///
/// Yearly and quarterly bills are not fixed costs: each is a `billfund-*`
/// goal that fills monthly until its renewal date, ahead of the user's own
/// goals (priority 0). Removing either kind cancels it, kept for history.
library;

import '../core/calendar_date.dart';
import '../core/money.dart';
import '../domain/goals/goal.dart';
import '../domain/repositories.dart';
import 'onboarding.dart';

/// Reads and edits goals and yearly-bill pots.
final class GoalsEditor {
  /// Creates the editor over [goals].
  GoalsEditor({
    required this.goals,
    required this.today,
    required this.now,
    this.snapshots,
  });

  /// Today's frozen allowance, dropped after any goal change so home shows
  /// the new plan at once (CEO 2026-12-16). Null in tests that don't care.
  final DailySnapshotRepository? snapshots;

  Future<void> _save(Goal goal) async {
    await goals.upsert(goal);
    await snapshots?.forget(today());
  }

  /// Goal storage.
  final GoalRepository goals;

  /// Today's date.
  final CalendarDate Function() today;

  /// Current instant (ids).
  final DateTime Function() now;

  int _seq = 0;

  String _newId(String prefix) =>
      '$prefix${now().microsecondsSinceEpoch}-${_seq++}';

  static bool _isPot(Goal g) => g.id.startsWith(OnboardingIds.billFundPrefix);

  /// Active yearly/quarterly bill pots, soonest renewal first.
  Future<List<Goal>> yearlyBills() async => [
    for (final g in await goals.all())
      if (_isPot(g) && g.status == GoalStatus.active) g,
  ]..sort(_byDeadline);

  /// Active savings goals (not pots), by priority.
  Future<List<Goal>> savingsGoals() async => [
    for (final g in await goals.all())
      if (!_isPot(g) && g.status == GoalStatus.active) g,
  ]..sort((a, b) => a.priority.compareTo(b.priority));

  static int _byDeadline(Goal a, Goal b) {
    final x = a.deadline, y = b.deadline;
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
    return x.compareTo(y);
  }

  /// Adds a yearly bill (when [id] is null) or changes one: [amount] is due
  /// on [renewsOn], which must be today or later. Throws [ArgumentError]
  /// for an empty name, a non-positive amount or a past renewal.
  Future<Goal> saveYearlyBill({
    required String name,
    required Money amount,
    required CalendarDate renewsOn,
    String? id,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (!amount.isPositive) throw ArgumentError.value(amount, 'amount');
    if (renewsOn.isBefore(today())) {
      throw ArgumentError.value(renewsOn, 'renewsOn', 'is in the past');
    }
    final existing = id == null ? null : await _find(id);
    final pot = Goal(
      id: id ?? _newId(OnboardingIds.billFundPrefix),
      name: name.trim(),
      kind: GoalKind.byDate,
      priority: 0,
      createdOn: existing?.createdOn ?? today(),
      targetMin: amount,
      targetMax: amount,
      deadline: renewsOn,
      emoji: existing?.emoji,
    );
    await _save(pot);
    return pot;
  }

  /// Adds a savings goal after the existing ones (lowest priority).
  ///
  /// With [deadline], it is a target ([amount]) by that date; without, it
  /// sets [amount] aside every month. A [surprise] goal is shown only as
  /// "Surprise" on public surfaces (D13). Throws [ArgumentError] for an
  /// empty name, a non-positive amount or a deadline before today.
  Future<Goal> addGoal({
    required String name,
    required Money amount,
    CalendarDate? deadline,
    bool surprise = false,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (!amount.isPositive) throw ArgumentError.value(amount, 'amount');
    if (deadline != null && !deadline.isAfter(today())) {
      throw ArgumentError.value(deadline, 'deadline', 'must be after today');
    }
    var priority = 1;
    for (final g in await savingsGoals()) {
      if (g.priority >= priority) priority = g.priority + 1;
    }
    final goal = Goal(
      id: _newId('goal-'),
      name: name.trim(),
      kind: deadline == null ? GoalKind.recurring : GoalKind.byDate,
      priority: priority,
      createdOn: today(),
      targetMin: deadline == null ? null : amount,
      targetMax: deadline == null ? null : amount,
      recurringAmount: deadline == null ? amount : null,
      deadline: deadline,
      isSurprise: surprise,
    );
    await _save(goal);
    return goal;
  }

  /// The amount the edit sheet shows for [goal]: the top of a target, the
  /// monthly amount, or zero for a leftovers-only goal.
  static Money shownAmount(Goal goal) =>
      (goal.deadline != null
          ? goal.targetMax ?? goal.targetMin
          : goal.recurringAmount) ??
      Money.zero;

  /// Changes a savings goal's name, amount, date or surprise flag, keeping
  /// its id, priority and what was set aside (CEO 2026-12-16). When the
  /// amount and date are as [shownAmount] showed them, the plan is kept as
  /// it was (a ₹40–50k range, a leftovers-only goal): only the name and
  /// surprise flag change.
  Future<Goal> updateGoal(
    Goal goal, {
    required String name,
    required Money amount,
    CalendarDate? deadline,
    bool surprise = false,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (amount == shownAmount(goal) && deadline == goal.deadline) {
      final renamed = Goal(
        id: goal.id,
        name: name.trim(),
        kind: goal.kind,
        priority: goal.priority,
        createdOn: goal.createdOn,
        targetMin: goal.targetMin,
        targetMax: goal.targetMax,
        recurringAmount: goal.recurringAmount,
        deadline: goal.deadline,
        savingStyle: goal.savingStyle,
        isSurprise: surprise,
        status: goal.status,
        emoji: goal.emoji,
      );
      await _save(renamed);
      return renamed;
    }
    if (!amount.isPositive) throw ArgumentError.value(amount, 'amount');
    if (deadline != null && !deadline.isAfter(today())) {
      throw ArgumentError.value(deadline, 'deadline', 'must be after today');
    }
    final updated = Goal(
      id: goal.id,
      name: name.trim(),
      kind: deadline == null ? GoalKind.recurring : GoalKind.byDate,
      priority: goal.priority,
      createdOn: goal.createdOn,
      targetMin: deadline == null ? null : amount,
      targetMax: deadline == null ? null : amount,
      recurringAmount: deadline == null ? amount : null,
      deadline: deadline,
      savingStyle: goal.savingStyle,
      isSurprise: surprise,
      status: goal.status,
      emoji: goal.emoji,
    );
    await _save(updated);
    return updated;
  }

  /// Puts [goal] back exactly as it was (Undo after a delete).
  Future<void> restore(Goal goal) => _save(goal);

  /// Cancels [goal] (a pot or a savings goal), kept for history.
  Future<void> remove(Goal goal) => _save(
    Goal(
      id: goal.id,
      name: goal.name,
      kind: goal.kind,
      priority: goal.priority,
      createdOn: goal.createdOn,
      targetMin: goal.targetMin,
      targetMax: goal.targetMax,
      recurringAmount: goal.recurringAmount,
      deadline: goal.deadline,
      savingStyle: goal.savingStyle,
      isSurprise: goal.isSurprise,
      status: GoalStatus.cancelled,
      emoji: goal.emoji,
    ),
  );

  Future<Goal?> _find(String id) async {
    for (final g in await goals.all()) {
      if (g.id == id) return g;
    }
    return null;
  }
}
