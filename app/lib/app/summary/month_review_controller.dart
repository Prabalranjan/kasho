/// Loads Month in review (WP 1e-03) for the running cycle and each closed
/// one, from the same input and engine as home (BLUEPRINT §4.2, ADR-0010).
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/cycle_close_service.dart';
import '../../domain/repositories.dart';
import '../../domain/summary/month_review.dart';
import '../budget_input_assembler.dart';
import '../home_controller.dart';
import '../kasho_settings.dart';
import 'day_history.dart';

/// Builds [MonthReview]s.
final class MonthReviewController {
  /// Creates the controller.
  MonthReviewController({
    required this.engine,
    required this.calendar,
    required this.assembler,
    required this.closeService,
    required this.closes,
    required this.snapshots,
    required this.trackingStart,
    required this.today,
    this.settings,
  });

  /// Over the same pieces as [home], so both read the same numbers.
  factory MonthReviewController.fromHome(HomeController home) =>
      MonthReviewController(
        engine: home.engine,
        calendar: home.calendar,
        assembler: home.assembler,
        closeService: home.closeService,
        closes: home.closes,
        snapshots: home.snapshots,
        trackingStart: home.profile.trackingStart,
        today: home.today,
        settings: home.settings,
      );

  /// Budget engine.
  final BudgetEngine engine;

  /// Salary-day calendar.
  final CycleCalendar calendar;

  /// Engine input loader (the one home uses).
  final BudgetInputAssembler assembler;

  /// Closes finished cycles first, as home does.
  final CycleCloseService closeService;

  /// Closed cycles.
  final CycleCloseRepository closes;

  /// Saved daily limits.
  final DailySnapshotRepository snapshots;

  /// First tracked day.
  final CalendarDate trackingStart;

  /// Today.
  final CalendarDate Function() today;

  /// Payee categories and the plan; null: none.
  final KashoSettings? settings;

  /// The running cycle, then every closed one, newest first.
  ///
  /// Cycles close in order with no gaps (ADR-0010 §3), so the closed ones
  /// are every cycle from the first tracked one up to the latest close.
  Future<List<Cycle>> cycles() async {
    final day = today();
    await closeService.catchUp(day);
    final current = calendar.cycleContaining(day);
    final latest = (await closes.latest())?.cycle;
    final closed = <Cycle>[];
    if (latest != null) {
      for (
        var c = calendar.cycleContaining(trackingStart);
        !c.start.isAfter(latest.start);
        c = calendar.nextCycle(c)
      ) {
        closed.add(c);
      }
    }
    return [current, ...closed.reversed];
  }

  /// The review of [cycle]: up to today while it runs, the whole cycle once
  /// it has closed.
  Future<MonthReview> load(Cycle cycle) async {
    final day = today();
    await closeService.catchUp(day);
    final input = await assembler.load(cycle);
    final closed = cycle.end.isBefore(day);
    final history = DayHistory(
      engine: engine,
      calendar: calendar,
      loadInput: assembler.load,
      snapshots: snapshots,
      trackingStart: trackingStart,
      dayLimit: settings?.dayLimit,
    );
    final answers = await settings?.payeeCategories() ?? const {};
    if (!closed) {
      return MonthReview.build(
        input: input,
        budget: engine.cycleBudget(input, day),
        answers: answers,
        days: await history.between(cycle.start, day.addDays(-1), input: input),
      );
    }
    final frozen = await closes.forCycle(cycle.start);
    final Money leftover = frozen != null
        ? frozen.leftover
        : engine.closeCycle(input).leftover;
    return MonthReview.build(
      input: input,
      budget: closingBudget(engine, input),
      answers: answers,
      days: await history.between(cycle.start, cycle.end, input: input),
      closedLeftover: leftover,
    );
  }
}

/// The breakdown of a finished cycle exactly as `BudgetEngine.closeCycle`
/// counts it (ADR-0010 §1, §5): only goals and accounts that existed by the
/// end, every transaction of the cycle, and by-date goals whose deadline
/// fell in the cycle (even on its last day) released. Its `remaining` is
/// the close's leftover.
CycleBudget closingBudget(BudgetEngine engine, BudgetInput input) {
  final end = input.cycle.end;
  final scoped = BudgetInput(
    cycle: input.cycle,
    calendar: input.calendar,
    expectedIncome: input.expectedIncome,
    accounts: [
      for (final a in input.accounts)
        if (!a.openedOn.isAfter(end)) a,
    ],
    fixedCosts: input.fixedCosts,
    goals: [
      for (final g in input.goals)
        if (!g.createdOn.isAfter(end)) g,
    ],
    goalSavedBeforeCycle: input.goalSavedBeforeCycle,
    transactions: input.transactions,
    salaries: [
      for (final s in input.salaries)
        if (!s.date.isAfter(end)) s,
    ],
    carriedOver: input.carriedOver,
    accountBalancesAtCycleStart: input.accountBalancesAtCycleStart,
    openingFunds: input.openingFunds,
  );
  // The day after the end: the close judges releases as of then.
  return engine.cycleBudget(scoped, end.addDays(1));
}
