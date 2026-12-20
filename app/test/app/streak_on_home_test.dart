// WP 1e-03 streak on home: a day counts when its fixed limit exists and
// its spending is within it; days without a saved limit are skipped; a
// broken streak says nothing.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/plan/plan_store.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/persona/persona.dart';
import 'package:kasho/domain/persona/reminder_lines.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late CalendarDate today;
  late HomeController home;
  const dec = PersonaA.dec;
  Money rs(int r) => Money.rupees(r);

  final profile = KashoProfile(
    salaryDay: 5,
    expectedSalary: rs(78000),
    trackingStart: dec(5),
    firstCycleAlreadyPaid: false,
  );

  setUp(() async {
    db = openTestDatabase();
    services = KashoServices(db);
    for (final a in PersonaA.accounts()) {
      await services.accounts.upsert(a);
    }
    await services.goals.upsert(PersonaA.savingsGoal());
    await services.settings.save(profile);
    home = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
    );
  });
  tearDown(() => db.close());

  Future<int> streakOn(CalendarDate day) async {
    today = day;
    await home.refresh();
    return switch (home.state) {
      HomeReady(:final snapshot) => snapshot.streak,
      final other => fail('not ready: $other'),
    };
  }

  /// Days from Dec 5: (limit or null, spent).
  Future<void> days(List<(int?, int)> history) async {
    final ledger = PersonaALedger()..salary(dec(5));
    for (final (i, (limit, spent)) in history.indexed) {
      final day = dec(5 + i);
      if (limit != null) await services.snapshots.saveIfAbsent(day, rs(limit));
      if (spent > 0) ledger.spend(rs(spent), on: day);
    }
    for (final t in ledger.transactions) {
      await services.transactions.upsert(t);
    }
  }

  test('₹900, ₹1,000 (at the limit), no snapshot, ₹999 → 3 days', () async {
    await days([(1000, 900), (1000, 1000), (null, 5000), (1000, 999)]);
    expect(await streakOn(dec(9)), 3);
    expect(streakLine(3, PurseLanguage.english), '3 days within your limit');
  });

  test('a day at ₹1,001 breaks it: no line', () async {
    await days([(1000, 900), (1000, 1000), (null, 5000), (1000, 1001)]);
    expect(await streakOn(dec(9)), 0);
    expect(streakLine(0, PurseLanguage.english), isNull);
  });

  test('one day is not a streak yet; today never counts', () async {
    await days([(1000, 2000), (1000, 100), (1000, 0)]);
    expect(await streakOn(dec(7)), 1, reason: 'Dec 7 is still going');
    expect(streakLine(1, PurseLanguage.english), isNull);
    expect(await streakOn(dec(8)), 2);
    expect(streakLine(2, PurseLanguage.hinglish), '2 din se limit ke andar');
  });

  test('the limit recorded for a day is the one it is judged by', () async {
    await days([(1000, 600), (1000, 600)]);
    // Dec 5 and 6 ran under a ₹500 plan, recorded when they were fixed.
    await services.settings.setDayLimit(dec(5), rs(500));
    await services.settings.setDayLimit(dec(6), rs(500));
    expect(await streakOn(dec(7)), 0, reason: '₹600 is over the ₹500 plan');
  });

  test('a plan set later does not re-judge past days', () async {
    await days([(1000, 600), (1000, 600)]);
    await PlanStore(services.settings.store).save(
      SpendingPlan(daily: rs(500), scope: PlanScope.untilSalary, setOn: dec(7)),
    );
    expect(await streakOn(dec(7)), 2, reason: 'no record: snapshot ₹1,000');
  });

  test('a day records its limit once, the first time it is fixed', () async {
    await streakOn(dec(5));
    final first = await services.settings.dayLimit(dec(5));
    expect(first, await services.snapshots.allowanceFor(dec(5)));
    await services.snapshots.replace(dec(5), first! + rs(100));
    await home.refresh();
    expect(await services.settings.dayLimit(dec(5)), first);
  });

  test('the streak is kept for the day until a past entry changes', () async {
    await days([(1000, 900), (1000, 900)]);
    expect(await streakOn(dec(7)), 2);
    // Written behind the controller's back: the cached streak stands.
    await services.transactions.upsert(
      (PersonaALedger()..spend(rs(5000), on: dec(5))).transactions.single,
    );
    await home.refresh();
    expect(switch (home.state) {
      HomeReady(:final snapshot) => snapshot.streak,
      _ => -1,
    }, 2);
    // An entry dated before today through the controller works it out again.
    await home.addSpend(
      amount: rs(500),
      accountId: PersonaA.hdfcId,
      paidAt: DateTime(2026, 12, 6, 12),
    );
    expect(switch (home.state) {
      HomeReady(:final snapshot) => snapshot.streak,
      _ => -1,
    }, 0);
  });

  test('nothing before tracking started', () async {
    expect(await streakOn(dec(5)), 0);
  });
}
