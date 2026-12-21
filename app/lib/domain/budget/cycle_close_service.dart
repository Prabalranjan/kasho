/// Runs cycle closes and leftover decisions (ADR-0010 §3, §6).
///
/// Pure Dart over the repository interfaces; the app calls [catchUp] on the
/// first open of a day, the same lazy approach as the daily rollover
/// (ADR-0005), so a phone that was off for weeks never loses a cycle.
library;

import '../../core/calendar_date.dart';
import '../repositories.dart';
import 'budget_engine.dart';
import 'cycle.dart';
import 'cycle_close.dart';

/// Builds the engine input for a cycle (goals, transactions, accounts, goal
/// balances and carried-over money as stored now).
typedef BudgetInputLoader = Future<BudgetInput> Function(Cycle cycle);

/// Closes finished cycles in order and applies default leftover decisions.
final class CycleCloseService {
  /// Creates the service.
  CycleCloseService({
    required this.engine,
    required this.calendar,
    required this.closes,
    required this.goals,
    required this.loadInput,
    required this.trackingStart,
  });

  /// Budget engine.
  final BudgetEngine engine;

  /// Cycle calendar.
  final CycleCalendar calendar;

  /// Closed-cycle store.
  final CycleCloseRepository closes;

  /// Goals (for the default leftover decision).
  final GoalRepository goals;

  /// Loads the input for a cycle. Called after earlier cycles are closed and
  /// decided, so goal balances and carry-over are up to date.
  final BudgetInputLoader loadInput;

  /// First tracked day; the first cycle to close is the one containing it.
  final CalendarDate trackingStart;

  /// Re-closed cycles whose leftover changed since the last call, oldest
  /// first, each as it was before and as it is now; then forgotten, so the
  /// purse says so once (ADR-0016 §6). Works across a background run: the
  /// "before" side is stored by [CycleCloseRepository.reopenFrom].
  Future<List<({ClosedCycle before, ClosedCycle after})>> takeChanged() async {
    final result = <({ClosedCycle before, ClosedCycle after})>[];
    for (final before in await closes.takeReopened()) {
      final after = await closes.forCycle(before.cycle.start);
      if (after == null || after.leftover == before.leftover) continue;
      result.add((before: before, after: after));
    }
    return result;
  }

  /// Tail of the running [catchUp] chain: calls run one after another, so
  /// two triggers on the same morning never close the same cycle twice.
  Future<void> _running = Future<void>.value();

  /// Brings everything up to date for [today]: applies due leftover
  /// defaults, then closes every cycle that ended before [today], oldest
  /// first. Returns the cycles closed by this call.
  ///
  /// Before a cycle is closed, any still-pending leftover of an earlier
  /// cycle is settled with the default (the user missed that whole cycle,
  /// and the next one's goal balances and carry-over depend on it). So only
  /// the most recent close can be waiting for the user.
  Future<List<ClosedCycle>> catchUp(CalendarDate today) {
    final result = _running.then((_) => _catchUp(today));
    _running = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<ClosedCycle>> _catchUp(CalendarDate today) async {
    final closed = <ClosedCycle>[];
    // ADR-0016: a late edit dated in a closed cycle re-closes it and every
    // later one, replaying the user's decisions on the new leftovers.
    final stale = await closes.staleFrom();
    final previous = <CalendarDate, ClosedCycle>{
      if (stale != null)
        for (final c in await closes.reopenFrom(stale)) c.cycle.start: c,
    };
    await applyDueDefaults(today);
    final last = await closes.latest();
    var cycle = last == null
        ? calendar.cycleContaining(trackingStart)
        : calendar.nextCycle(last.cycle);
    while (cycle.end.isBefore(today)) {
      await _applyDefaults(today, force: true);
      final close = engine.closeCycle(await loadInput(cycle));
      final before = previous[cycle.start];
      final outcome = before == null
          ? null
          : replayLeftover(close.leftover, before);
      final saved = await closes.save(
        close,
        // A re-close keeps the first close's day, so a pending leftover's
        // grace period is not restarted.
        closedOn: before?.closedOn ?? today,
        outcome: outcome,
        decidedOn: outcome == null ? null : before?.decidedOn ?? today,
      );
      closed.add(saved);
      cycle = calendar.nextCycle(cycle);
    }
    return closed;
  }

  /// Applies the default to every pending leftover whose
  /// [ClosedCycle.defaultDecisionDay] is on or before [today]
  /// (BLUEPRINT D4: "default after ~2 days → top-priority goal").
  Future<void> applyDueDefaults(CalendarDate today) =>
      _applyDefaults(today, force: false);

  Future<void> _applyDefaults(CalendarDate today, {required bool force}) async {
    for (final pending in await closes.pending()) {
      if (!force && today.isBefore(pending.defaultDecisionDay)) continue;
      final decision = defaultLeftoverDecision(today, await goals.all());
      await closes.decide(
        pending.cycle.start,
        resolveLeftover(pending.leftover, decision),
        decidedOn: today,
      );
    }
  }

  /// Records the user's choice for [pending]'s leftover (the purse's
  /// leftover sheet, BLUEPRINT D4).
  ///
  /// Throws [ArgumentError] if the decision names a goal that does not exist
  /// or cannot take money on [today] (cancelled, completed, past its
  /// deadline): that money would be locked away for good.
  Future<ClosedCycle> decide(
    ClosedCycle pending,
    LeftoverDecision decision, {
    required CalendarDate today,
  }) async {
    final goalId = switch (decision) {
      LeftoverToGoal(:final goalId) => goalId,
      LeftoverSplit(:final goalId) => goalId,
      LeftoverCarryOver() => null,
    };
    if (goalId != null) {
      final goal = (await goals.all()).where((g) => g.id == goalId).firstOrNull;
      if (goal == null || !canTakeLeftover(goal, today)) {
        throw ArgumentError.value(goalId, 'goalId', 'cannot take leftover');
      }
    }
    return closes.decide(
      pending.cycle.start,
      resolveLeftover(pending.leftover, decision),
      decidedOn: today,
    );
  }
}
