// Shared setup for the interactive home tests (WP 1b-UI-07): a capture
// harness with two captured items, and home over the same database.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/amount_privacy.dart';
import 'package:kasho/app/budget_input_assembler.dart';
import 'package:kasho/app/capture/capture_review_controller.dart';
import 'package:kasho/app/capture/capture_settings.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/theme/kasho_motion.dart';
import 'package:kasho/app/theme/kasho_theme.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle_close_service.dart';
import 'package:kasho/domain/budget/salary_cycle_calendar.dart';
import 'package:kasho/domain/capture/capture_packages.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/repositories.dart';
import 'package:kasho/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../capture/support.dart';

/// Dec 15 2026, the harness's "today".
final homeToday = CalendarDate(2026, 12, 15);

/// No animations (the reveal would otherwise run), a tall surface so the
/// whole home fits, haptics off.
Future<void> calmHome(WidgetTester tester) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  await tester.binding.setSurfaceSize(const Size(420, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  KashoHaptics.enabled = false;
  addTearDown(() => KashoHaptics.enabled = true);
}

/// Lets real database futures finish and frames run.
Future<void> settleHome(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens the selected day's stats (View) and then its entries (Show
/// payments): home keeps the day collapsed (ui-direction v4 §3).
Future<void> openDayList(
  WidgetTester tester, {
  bool alreadyViewing = false,
}) async {
  if (!alreadyViewing) {
    await tester.tap(find.byKey(const Key('day-view')));
    await settleHome(tester);
  }
  await tester.tap(find.byKey(const Key('day-show-entries')));
  await settleHome(tester);
}

/// A harness with an HDFC SMS spend to SAMPLE RESTAURANT (unknown account,
/// waiting for review) and a PhonePe ₹300 from Priya (money in, waiting).
Future<CaptureHarness> seedCaptures(WidgetTester tester) async {
  final h = await tester.runAsync(CaptureHarness.create) as CaptureHarness;
  h
    ..post(
      CapturePackages.googleMessages,
      'Sent Rs.480.00\nFrom HDFC Bank A/C *1234\nTo SAMPLE RESTAURANT\n'
      'On 15/12/26\nRef 600000000003\nNot You?',
    )
    ..post(
      CapturePackages.phonePe,
      'Received ₹300 from Priya',
      at: DateTime(2026, 12, 15, 11),
    );
  await tester.runAsync(h.service.run);
  return h;
}

/// A ledger whose writes wait for [release] while [hold] is set, so a test
/// can look at the screen between the optimistic change and the write.
final class GatedLedger implements TransactionRepository {
  /// Wraps [inner].
  GatedLedger(this.inner);

  /// The real ledger.
  final TransactionRepository inner;

  /// Writes wait while true.
  bool hold = false;

  Completer<void> _gate = Completer<void>();

  /// Lets held writes through.
  void release() {
    hold = false;
    _gate.complete();
    _gate = Completer<void>();
  }

  Future<void> _wait() async {
    if (hold) await _gate.future;
  }

  @override
  Future<List<LedgerTransaction>> between(CalendarDate s, CalendarDate e) =>
      inner.between(s, e);

  @override
  Stream<List<LedgerTransaction>> watchBetween(
    CalendarDate s,
    CalendarDate e,
  ) => inner.watchBetween(s, e);

  @override
  Future<List<LedgerTransaction>> salaries() => inner.salaries();

  @override
  Future<List<LedgerTransaction>> needingReview() => inner.needingReview();

  @override
  Future<void> upsert(LedgerTransaction txn) async {
    await _wait();
    await inner.upsert(txn);
  }

  @override
  Future<void> upsertTransferPair(
    LedgerTransaction a,
    LedgerTransaction b,
  ) async {
    await _wait();
    await inner.upsertTransferPair(a, b);
  }

  @override
  Future<void> delete(String id) async {
    await _wait();
    await inner.delete(id);
  }
}

/// [KashoServices.home] over [ledger] instead of the services' own.
HomeController homeOver(CaptureHarness h, TransactionRepository ledger) {
  final s = h.services;
  final profile = captureProfile();
  final calendar = SalaryCycleCalendar(salaryDay: profile.salaryDay);
  final assembler = BudgetInputAssembler(
    profile: profile,
    calendar: calendar,
    accounts: s.accounts,
    transactions: s.transactions,
    fixedCosts: s.fixedCosts,
    goals: s.goals,
    closes: s.closes,
  );
  return HomeController(
    profile: profile,
    calendar: calendar,
    engine: s.engine,
    persona: s.persona,
    assembler: assembler,
    closeService: CycleCloseService(
      engine: s.engine,
      calendar: calendar,
      closes: s.closes,
      goals: s.goals,
      loadInput: assembler.load,
      trackingStart: profile.trackingStart,
    ),
    transactions: ledger,
    snapshots: s.snapshots,
    closes: s.closes,
    goals: s.goals,
    accounts: s.accounts,
    fixedCosts: s.fixedCosts,
    review: CaptureReviewController(
      transactions: ledger,
      capture: DriftCaptureRepository(h.db),
      accounts: s.accounts,
      settings: CaptureSettings(DriftSettingsRepository(h.db)),
    ),
    today: () => homeToday,
    now: () => DateTime(2026, 12, 15, 18),
  );
}

/// Home over [h]'s database, amounts shown.
Future<HomeController> pumpHome(
  WidgetTester tester,
  CaptureHarness h, {
  bool hidden = false,
  AmountPrivacy? privacy,
  HomeController? controller,
  VoidCallback? onOpenSettings,
  Future<void> Function()? onEditPlan,
}) async {
  final home =
      controller ??
      h.services.home(
        captureProfile(),
        today: () => homeToday,
        now: () => DateTime(2026, 12, 15, 18),
      );
  final accounts = await tester.runAsync(h.services.accounts.all);
  await tester.pumpWidget(
    MaterialApp(
      theme: KashoTheme.dark,
      home: HomeScreen(
        controller: home,
        accounts: accounts!,
        privacy: privacy ?? AmountPrivacy(hidden: hidden),
        onOpenSettings: onOpenSettings,
        onEditPlan: onEditPlan,
      ),
    ),
  );
  await settleHome(tester);
  return home;
}
