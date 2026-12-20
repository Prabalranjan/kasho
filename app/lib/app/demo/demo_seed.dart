/// Kasho Demo (WP 1f-01): fills an empty demo install with a synthetic
/// persona so the launch video (backlog L-01) never films real money.
///
/// Only the demo build runs it: `--dart-define=KASHO_DEMO=true` with the
/// Gradle property `kashoDemo`, which installs as `com.kashoapp.kasho.demo`
/// beside the real app. Every name and amount here is invented.
library;

import 'package:flutter/foundation.dart';

import '../../core/calendar_date.dart';
import '../../core/money.dart';
import '../../domain/categories/spend_categories.dart';
import '../../domain/goals/goal.dart';
import '../../domain/persona/persona.dart';
import '../capture/capture_module.dart';
import '../kasho_services.dart';
import '../onboarding.dart';

/// Whether this is the Kasho Demo build (`--dart-define=KASHO_DEMO=true`).
const bool kashoDemo = bool.fromEnvironment('KASHO_DEMO');

/// Days of history the demo persona has before today.
const int demoHistoryDays = 14;

/// Learned-account key of the filmed alerts' "HDFC Bank A/C *1234".
const String demoAlertAccountKey = 'hdfc:acct:1234';

/// The demo persona's savings goal id.
const String demoTripGoalId = 'goal-demo-trip';

/// How much of each past day's limit the persona spent, in percent, oldest
/// first. One day over (index 1) so the streak is believable, not perfect.
const List<int> _spentPercent = [
  72, 118, 64, 81, 58, 90, 76, 67, 85, 61, 79, 70, 88, 66, //
];

/// Everyday payees for a day's bigger spend (all invented or generic).
const List<String> _bigPayees = [
  'Swiggy',
  'Big Basket',
  'Zepto',
  'Uber',
  'Book store',
  'Pharmacy',
  'Lunch with team',
];

/// Everyday payees for a day's smaller spends.
const List<String> _smallPayees = [
  'Chai Point',
  'Auto',
  'Metro card',
  'Bakery',
  'Fruit stall',
];

/// The persona's answers for the activity-by-category view.
const Map<String, String> _categories = {
  'Swiggy': 'Food',
  'Lunch with team': 'Food',
  'Chai Point': 'Food',
  'Bakery': 'Food',
  'Uber': 'Travel',
  'Auto': 'Travel',
  'Metro card': 'Travel',
  'Big Basket': 'Groceries',
  'Zepto': 'Groceries',
  'Fruit stall': 'Groceries',
  'Book store': 'Shopping',
  'Pharmacy': 'Health',
};

/// Sets up the synthetic persona "Riya" as of [today] (default: the device
/// clock): setup answered [demoHistoryDays] days ago on salary day, a trip
/// goal, and that many days of everyday spending replayed day by day, so
/// every past day has its own start-of-day limit (ADR-0005) and the streak
/// and month views read like real use.
///
/// Does nothing if a profile already exists.
Future<void> seedDemo(KashoServices services, {CalendarDate? today}) async {
  if (await services.settings.load() != null) return;
  final now = DateTime.now();
  final end = today ?? CalendarDate.fromDateTime(now);
  final start = end.addDays(-demoHistoryDays);
  // Salary day = the day setup happened, so the whole history sits in one
  // cycle and no leftover question interrupts filming.
  final salaryDay = start.day > 28 ? 28 : start.day;
  final setupDay = CalendarDate(start.year, start.month, salaryDay);

  int dueIn(int days) => setupDay.addDays(days).day.clamp(1, 28);

  final profile = await completeOnboarding(
    services,
    OnboardingAnswers(
      salaryDay: salaryDay,
      expectedSalary: const Money.rupees(65000),
      bankName: 'HDFC',
      bankBalance: const Money.rupees(71200),
      salaryAlreadyArrived: true,
      cashInHand: const Money.rupees(1500),
      monthlySavings: const Money.rupees(8000),
      displayName: 'Riya',
      persona: const PersonaSettings(),
      card: CardAnswer(
        name: 'HDFC Card',
        owed: const Money.rupees(3400),
        dueDay: dueIn(18),
      ),
      bills: [
        BillAnswer(
          name: 'Rent',
          maxAmount: const Money.rupees(15000),
          dueDay: dueIn(2),
        ),
        BillAnswer(
          name: 'Electricity',
          minAmount: const Money.rupees(900),
          maxAmount: const Money.rupees(1600),
          dueDay: dueIn(9),
        ),
        BillAnswer(
          name: 'Netflix',
          maxAmount: const Money.rupees(499),
          dueDay: dueIn(5),
        ),
        BillAnswer(
          name: 'Mobile recharge',
          maxAmount: const Money.rupees(349),
          dueDay: dueIn(12),
        ),
      ],
    ),
    today: setupDay,
  );
  final setupAt = DateTime(setupDay.year, setupDay.month, setupDay.day, 9);
  await services.settings.setSetupFinishedAt(setupAt);
  final capture = CaptureModule.of(services).settings;
  await capture.setSince(setupAt);
  // Alerts sent by `tool/demo_alert.sh` say "HDFC Bank A/C *1234": known,
  // so they land at once instead of asking which account.
  await capture.learnAccount(demoAlertAccountKey, OnboardingIds.bank);

  await services.goals.upsert(
    Goal(
      id: demoTripGoalId,
      name: 'Goa trip',
      kind: GoalKind.byDate,
      priority: 2,
      createdOn: setupDay,
      targetMin: const Money.rupees(18000),
      targetMax: const Money.rupees(18000),
      deadline: setupDay.addDays(120),
      emoji: '🏖️',
    ),
  );

  for (final MapEntry(:key, :value) in _categories.entries) {
    final payeeKey = payeeKeyOf(key);
    if (payeeKey != null) {
      await services.settings.setPayeeCategory(payeeKey, value);
    }
  }

  var big = 0;
  var small = 0;
  for (var d = setupDay, i = 0; !d.isAfter(end); d = d.addDays(1), i++) {
    var clock = DateTime(d.year, d.month, d.day, 8, 30);
    final day = d;
    final home = services.home(profile, today: () => day, now: () => clock);
    try {
      // The day's first look fixes its limit (ADR-0005).
      await home.refresh();
      final limit = await services.snapshots.allowanceFor(day);
      if (limit == null || !limit.isPositive) continue;
      final isToday = day == end;
      // Today: one small morning coffee, so there is something to see and
      // most of the day is still free for the filmed alerts.
      final target = isToday
          ? const Money.rupees(120).paise
          : limit.paise * _spentPercent[i % _spentPercent.length] ~/ 100;
      final parts = isToday
          ? const [100]
          : (i.isEven ? [62, 23, 15] : [75, 25]);
      var hour = 9;
      for (final (n, share) in parts.indexed) {
        final rupees = (target * share ~/ 100) ~/ 100;
        if (rupees < 10) continue;
        clock = DateTime(day.year, day.month, day.day, hour, 10 + i % 40);
        if (isToday && clock.isAfter(now)) break;
        hour += 4;
        final first = n == 0 && !isToday;
        await home.addSpend(
          amount: Money.rupees(rupees - rupees % 10),
          // Small spends now and then from the wallet.
          accountId: !first && small.isOdd
              ? OnboardingIds.cash
              : OnboardingIds.bank,
          merchant: first
              ? _bigPayees[big++ % _bigPayees.length]
              : _smallPayees[small++ % _smallPayees.length],
        );
      }
    } on Object catch (e) {
      debugPrint('Demo seed failed on a day: ${e.runtimeType}');
    } finally {
      home.dispose();
    }
  }
}
