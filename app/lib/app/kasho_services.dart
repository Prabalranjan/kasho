/// Wires repositories, engines and controllers together (composition root).
///
/// The only place that knows concrete classes; everything else depends on
/// the domain interfaces (ADR-0003).
library;

import '../core/calendar_date.dart';
import '../data/data.dart';
import '../domain/budget/budget_engine.dart';
import '../domain/budget/cycle_close_service.dart';
import '../domain/budget/default_budget_engine.dart';
import '../domain/budget/salary_cycle_calendar.dart';
import '../domain/persona/default_persona_engine.dart';
import '../domain/persona/persona.dart';
import '../domain/repositories.dart';
import 'budget_input_assembler.dart';
import 'capture/capture_review_controller.dart';
import 'capture/capture_settings.dart';
import 'home_controller.dart';
import 'kasho_settings.dart';

/// Repositories and engines over one open database.
final class KashoServices {
  /// Creates the services over [db].
  KashoServices(this.db)
    : accounts = DriftAccountRepository(db),
      transactions = DriftTransactionRepository(db),
      fixedCosts = DriftFixedCostRepository(db),
      goals = DriftGoalRepository(db),
      closes = DriftCycleCloseRepository(db),
      snapshots = DriftDailySnapshotRepository(db),
      settings = KashoSettings(DriftSettingsRepository(db));

  /// The open database.
  final KashoDatabase db;

  /// Accounts.
  final DriftAccountRepository accounts;

  /// Ledger.
  final DriftTransactionRepository transactions;

  /// Fixed costs.
  final DriftFixedCostRepository fixedCosts;

  /// Goals.
  final DriftGoalRepository goals;

  /// Closed cycles.
  final DriftCycleCloseRepository closes;

  /// Daily allowances.
  final DriftDailySnapshotRepository snapshots;

  /// Onboarding answers.
  final KashoSettings settings;

  /// Budget engine.
  final BudgetEngine engine = const DefaultBudgetEngine();

  /// Purse.
  final PersonaEngine persona = const DefaultPersonaEngine();

  /// Erases everything Kasho stores in [db]: accounts, entries, bills,
  /// goals, closed cycles, daily allowances and every setting (the profile,
  /// voice, `hideAmounts`). Used by "Erase all data and start again"
  /// (WP 1b-UI-06) before the file itself is deleted, so nothing survives
  /// even if the delete fails. Covers new tables automatically.
  Future<void> eraseAll() async {
    await db.transaction(() async {
      await db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final table in db.allTables) {
        await db.delete(table).go();
      }
    });
    // Drop the freed pages too.
    await db.customStatement('VACUUM');
  }

  /// A home controller for [profile]. [today] and [now] default to the
  /// device clock; [snapshots] replaces the stored daily limits (tests).
  HomeController home(
    KashoProfile profile, {
    CalendarDate Function()? today,
    DateTime Function()? now,
    DailySnapshotRepository? snapshots,
  }) {
    final calendar = SalaryCycleCalendar(salaryDay: profile.salaryDay);
    final assembler = BudgetInputAssembler(
      profile: profile,
      calendar: calendar,
      accounts: accounts,
      transactions: transactions,
      fixedCosts: fixedCosts,
      goals: goals,
      closes: closes,
      spendingAccounts: settings.spendingAccounts,
      firstMonthMovedIn: settings.firstMonthMovedIn,
      moneyInUse: settings.moneyInUse,
    );
    return HomeController(
      profile: profile,
      calendar: calendar,
      engine: engine,
      persona: persona,
      assembler: assembler,
      closeService: CycleCloseService(
        engine: engine,
        calendar: calendar,
        closes: closes,
        goals: goals,
        loadInput: assembler.load,
        trackingStart: profile.trackingStart,
      ),
      transactions: transactions,
      snapshots: snapshots ?? this.snapshots,
      closes: closes,
      goals: goals,
      accounts: accounts,
      fixedCosts: fixedCosts,
      settings: settings,
      review: CaptureReviewController(
        transactions: transactions,
        capture: DriftCaptureRepository(db),
        accounts: accounts,
        settings: CaptureSettings(DriftSettingsRepository(db)),
        holds: settings,
      ),
      today: today ?? () => CalendarDate.fromDateTime(DateTime.now()),
      now: now ?? DateTime.now,
    );
  }
}
