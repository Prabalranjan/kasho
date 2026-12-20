/// Under-budget and zero-spend streaks (BLUEPRINT §5 "Touchpoints: Streaks").
///
/// Pure functions over a list of finished days; no clock, no storage.
library;

import '../../core/money.dart';

/// One finished day: the allowance it had and what was spent.
final class DayRecord {
  /// Creates a record.
  const DayRecord({required this.allowance, required this.spent});

  /// The day's stable allowance (ADR-0005).
  final Money allowance;

  /// Total discretionary spend on that day.
  final Money spent;

  /// True when spending stayed within the allowance (equal counts as under).
  bool get isUnderBudget => spent <= allowance;

  /// True when nothing was spent.
  bool get isZeroSpend => spent.isZero;
}

/// Result of [StreakTracker.evaluate].
final class StreakSummary {
  /// Creates a summary.
  const StreakSummary({
    required this.underBudget,
    required this.zeroSpend,
    required this.longestUnderBudget,
    required this.longestZeroSpend,
    this.underBudgetMilestone,
    this.zeroSpendMilestone,
  });

  /// Current under-budget streak: consecutive days ending with the latest.
  final int underBudget;

  /// Current zero-spend streak: consecutive days ending with the latest.
  final int zeroSpend;

  /// Longest under-budget run anywhere in the history.
  final int longestUnderBudget;

  /// Longest zero-spend run anywhere in the history.
  final int longestZeroSpend;

  /// Milestone the under-budget streak hit **on the latest day**, if any.
  final int? underBudgetMilestone;

  /// Milestone the zero-spend streak hit **on the latest day**, if any.
  final int? zeroSpendMilestone;
}

/// Computes streaks and milestones from daily history.
abstract final class StreakTracker {
  /// Streak lengths (days) worth celebrating, ascending.
  static const List<int> milestones = [3, 7, 14, 30];

  /// Evaluates [history], ordered **oldest first**, containing only days
  /// that are finished (the caller excludes today while it is in progress,
  /// so a morning with no spend yet never counts as a zero-spend day).
  static StreakSummary evaluate(List<DayRecord> history) {
    final under = _currentRun(history, (d) => d.isUnderBudget);
    final zero = _currentRun(history, (d) => d.isZeroSpend);
    return StreakSummary(
      underBudget: under,
      zeroSpend: zero,
      longestUnderBudget: _longestRun(history, (d) => d.isUnderBudget),
      longestZeroSpend: _longestRun(history, (d) => d.isZeroSpend),
      underBudgetMilestone: milestoneAt(under),
      zeroSpendMilestone: milestoneAt(zero),
    );
  }

  /// [streak] if it is exactly one of [milestones], else null. A streak is
  /// celebrated only on the day it reaches the milestone, not every day after.
  static int? milestoneAt(int streak) =>
      milestones.contains(streak) ? streak : null;

  /// The next milestone strictly above [streak], or null after the last one.
  static int? nextMilestone(int streak) {
    for (final m in milestones) {
      if (m > streak) return m;
    }
    return null;
  }

  static int _currentRun(List<DayRecord> days, bool Function(DayRecord) ok) {
    var run = 0;
    for (var i = days.length - 1; i >= 0 && ok(days[i]); i--) {
      run++;
    }
    return run;
  }

  static int _longestRun(List<DayRecord> days, bool Function(DayRecord) ok) {
    var best = 0;
    var run = 0;
    for (final d in days) {
      run = ok(d) ? run + 1 : 0;
      if (run > best) best = run;
    }
    return best;
  }
}
