/// Loads what the plan sheet needs and saves the user's plan (ADR-0013).
library;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../data/data.dart';
import '../../domain/budget/budget_engine.dart';
import '../../domain/budget/cycle.dart';
import '../../domain/budget/cycle_close_service.dart';
import '../../domain/budget/salary_cycle_calendar.dart';
import '../../domain/persona/persona.dart';
import '../../domain/plan/plan_lines.dart';
import '../../domain/plan/plan_projection.dart';
import '../../domain/plan/spending_plan.dart';
import '../budget_input_assembler.dart';
import '../kasho_services.dart';
import '../onboarding.dart';
import '../today_limit.dart';
import 'plan_store.dart';

/// Today's numbers the plan is judged against.
final class PlanDay {
  /// Creates the day.
  const PlanDay({
    required this.today,
    required this.cycle,
    required this.input,
    required this.allowance,
    required this.language,
    required this.plan,
  });

  /// The day.
  final CalendarDate today;

  /// Its salary cycle.
  final Cycle cycle;

  /// Today's engine input.
  final BudgetInput input;

  /// Today's fixed allowance (ADR-0005).
  final Money allowance;

  /// Purse language for the advice.
  final PurseLanguage language;

  /// The plan active today, if any.
  final SpendingPlan? plan;

  /// Plan if active, else the allowance (ADR-0013 §1).
  Money get dailyLimit => plan?.daily ?? allowance;
}

/// Provider-free controller behind the plan sheet.
final class PlanController {
  /// Creates the controller over [services].
  PlanController(this.services, {CalendarDate Function()? today})
    : _today = today ?? (() => CalendarDate.fromDateTime(DateTime.now()));

  /// App services.
  final KashoServices services;
  final CalendarDate Function() _today;

  PlanStore get _store => PlanStore(DriftSettingsRepository(services.db));

  PlanProjection get _projection => PlanProjection(services.engine);

  /// The plan active today, if any (null before setup).
  Future<SpendingPlan?> currentPlan() async {
    final profile = await services.settings.load();
    if (profile == null) return null;
    final today = _today();
    final cycle = SalaryCycleCalendar(salaryDay: profile.salaryDay)
        .cycleContaining(today);
    return _store.activeOn(today, cycle);
  }

  /// Today's numbers, or null before setup.
  Future<PlanDay?> load() async {
    final profile = await services.settings.load();
    if (profile == null) return null;
    final today = _today();
    final calendar = SalaryCycleCalendar(salaryDay: profile.salaryDay);
    final cycle = calendar.cycleContaining(today);
    final assembler = BudgetInputAssembler(
      profile: profile,
      calendar: calendar,
      accounts: services.accounts,
      transactions: services.transactions,
      fixedCosts: services.fixedCosts,
      goals: services.goals,
      closes: services.closes,
      // Same input as home (first month: only daily-spending accounts).
      spendingAccounts: services.settings.spendingAccounts,
      firstMonthMovedIn: services.settings.firstMonthMovedIn,
      moneyInUse: services.settings.moneyInUse,
    );
    // As home does before fixing the day's allowance (ADR-0005, 0010): close
    // finished cycles first, or a background alert run on salary day would
    // freeze an allowance without last month's carry-over.
    await CycleCloseService(
      engine: services.engine,
      calendar: calendar,
      closes: services.closes,
      goals: services.goals,
      loadInput: assembler.load,
      trackingStart: profile.trackingStart,
    ).catchUp(today);
    final input = await assembler.load(cycle);
    // ADR-0005: the first computation of the day fixes the allowance.
    var allowance = await services.snapshots.allowanceFor(today);
    if (allowance == null) {
      await services.snapshots.saveIfAbsent(
        today,
        todayLimit(services.engine, input, today).limit,
      );
      allowance = await services.snapshots.allowanceFor(today);
    }
    return PlanDay(
      today: today,
      cycle: cycle,
      input: input,
      allowance: allowance!,
      language: profile.persona.language,
      plan: await _store.activeOn(today, cycle),
    );
  }

  /// What [daily] a day ([scope]) would mean, as an outcome and a line.
  (PlanOutcome, String) advise(PlanDay day, Money daily, PlanScope scope) {
    final outcome = _projection.project(
      input: day.input,
      today: day.today,
      allowance: day.allowance,
      plan: SpendingPlan(daily: daily, scope: scope, setOn: day.today),
      savingsGoalId: OnboardingIds.savings,
    );
    return (outcome, planAdvice(outcome, scope: scope, language: day.language));
  }

  /// Saves [daily] a day for [scope], from today.
  Future<SpendingPlan> save(Money daily, PlanScope scope) async {
    final plan = SpendingPlan(daily: daily, scope: scope, setOn: _today());
    await _store.save(plan);
    return plan;
  }

  /// Removes the plan: the limit goes back to Kasho's number.
  Future<void> clear() => _store.clear();
}
