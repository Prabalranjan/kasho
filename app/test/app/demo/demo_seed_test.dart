// Kasho Demo seed (WP 1f-01): a synthetic persona for filming.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/demo/demo_seed.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../../data/support/fixtures.dart' show openTestDatabase;

void main() {
  late KashoDatabase db;
  late KashoServices services;
  final today = CalendarDate(2026, 12, 21);

  setUp(() {
    db = openTestDatabase();
    services = KashoServices(db);
  });
  tearDown(() => db.close());

  test('sets up Riya with two weeks of everyday spending', () async {
    await seedDemo(services, today: today);

    final profile = await services.settings.load();
    expect(profile, isNotNull);
    expect(profile!.displayName, 'Riya');
    expect(profile.trackingStart, today.addDays(-demoHistoryDays));

    final goals = await services.goals.all();
    expect(goals.map((g) => g.id), contains(demoTripGoalId));
    expect(await services.settings.payeeCategories(), isNotEmpty);

    final spends = [
      for (final t in await services.transactions.between(
        profile.trackingStart,
        today,
      ))
        if (t.type == TxnType.spend) t,
    ];
    final days = {for (final t in spends) t.date};
    expect(days.length, greaterThanOrEqualTo(demoHistoryDays));

    // Every past day has its own start-of-day limit (ADR-0005).
    for (var d = profile.trackingStart; d.isBefore(today); d = d.addDays(1)) {
      expect(await services.snapshots.allowanceFor(d), isNotNull, reason: '$d');
    }

    // Home opens on today with a positive limit.
    final home = services.home(profile, today: () => today);
    addTearDown(home.dispose);
    await home.refresh();
    expect(home.state, isA<HomeReady>());
  });

  test('does nothing once a profile exists', () async {
    await seedDemo(services, today: today);
    final before = await services.transactions.between(
      today.addDays(-30),
      today,
    );
    await seedDemo(services, today: today);
    final after = await services.transactions.between(
      today.addDays(-30),
      today,
    );
    expect(after.length, before.length);
  });

  test('the real app does not seed', () {
    expect(kashoDemo, isFalse);
  });
}
