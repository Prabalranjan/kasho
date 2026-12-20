/// Decides and posts spend alerts after a capture run (ADR-0013 §3–4).
///
/// Only payments Kasho read from alerts set an alert off (the user knows
/// what they typed); every counted spend fills the day. At most one
/// notification per run: the last payment that called for one. Nothing is
/// logged except error types.
library;

import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/alerts/alert_policy.dart';
import '../../domain/ledger/ledger.dart';
import '../../platform/notification_bridge.dart';
import '../capture/capture_service.dart';
import '../kasho_services.dart';
import '../plan/plan_controller.dart';

/// Spend alerts over one database.
final class AlertService {
  /// Creates the service.
  AlertService({
    required this.services,
    required this.bridge,
    CalendarDate Function()? today,
  }) : today = today ?? (() => CalendarDate.fromDateTime(DateTime.now()));

  /// App services.
  final KashoServices services;

  /// Posts the notification.
  final NotificationBridge bridge;

  /// Today's date.
  final CalendarDate Function() today;

  /// Looks at what [run] saved and posts at most one alert. Returns the
  /// alert posted, or null (none due, or Android refused to post it).
  Future<SpendAlert?> afterRun(CaptureRunResult run) async {
    try {
      return await _afterRun(run);
    } on Object catch (e) {
      debugPrint('Spend alert failed: ${e.runtimeType}');
      return null;
    }
  }

  Future<SpendAlert?> _afterRun(CaptureRunResult run) async {
    final day = today();
    final payments = [
      for (final t in run.savedTransactions)
        if (t.date == day &&
            t.type == TxnType.spend &&
            t.isCounted &&
            t.amount.isPositive)
          t.amount,
    ];
    if (payments.isEmpty) return null;
    final settings = services.settings;
    final choice = await settings.alertSettings();
    if (!choice.enabled) return null;
    final plan = await PlanController(services, today: () => day).load();
    if (plan == null) return null;
    final spentNow = services.engine
        .dayStatus(plan.input, day, persistedAllowance: plan.allowance)
        .spentToday;
    var spent = spentNow - Money.sum(payments);
    if (spent.isNegative) spent = Money.zero;
    var fired = await settings.alertsFired(day);
    SpendAlert? last;
    for (final payment in payments) {
      final d = decideAlert(
        settings: choice,
        limit: plan.dailyLimit,
        spentBefore: spent,
        payment: payment,
        fired: fired,
      );
      spent += payment;
      fired = d.fired;
      last = d.alert ?? last;
    }
    await settings.setAlertsFired(day, fired);
    if (last == null) return null;
    final m = alertMessage(last, plan.language);
    final posted = await bridge.notify(
      title: m.title,
      text: m.text,
      publicText: m.publicText,
    );
    return posted ? last : null;
  }
}
