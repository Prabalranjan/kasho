// WP 1e-03 Month in review over the real database: a closed cycle's left
// is its stored CycleClose leftover exactly; the running cycle's spent is
// what Activity lists.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/app/summary/month_review_controller.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/ledger/ledger.dart';

import '../data/support/fixtures.dart' show openTestDatabase;
import '../fixtures/persona_a.dart';

void main() {
  late KashoDatabase db;
  late KashoServices services;
  late CalendarDate today;
  late HomeController home;
  const dec = PersonaA.dec;
  const jan = PersonaA.jan;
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
    for (final c in PersonaA.fixedCosts()) {
      await services.fixedCosts.upsert(c);
    }
    await services.goals.upsert(PersonaA.savingsGoal());
    await services.settings.save(profile);
    today = dec(5);
    home = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
    );
  });
  tearDown(() => db.close());

  Future<void> record(PersonaALedger ledger) async {
    for (final t in ledger.transactions) {
      await services.transactions.upsert(t);
    }
  }

  test('closed December: left equals the stored close leftover', () async {
    await record(
      PersonaALedger()
        ..salary(dec(5))
        ..spendDaily(rs(1600), from: dec(5), through: jan(3))
        ..spend(rs(554), on: jan(4), merchant: 'Swiggy'),
    );
    await services.settings.setPayeeCategory('swiggy', 'Food');
    // Limits fixed on three days (the app was opened those mornings).
    await services.snapshots.saveIfAbsent(dec(5), rs(1669));
    await services.snapshots.saveIfAbsent(dec(6), rs(1500));
    await services.snapshots.saveIfAbsent(dec(7), rs(1800));
    today = jan(5);
    await home.refresh();

    final review = MonthReviewController.fromHome(home);
    final cycles = await review.cycles();
    expect(cycles, [PersonaA.janCycle, PersonaA.decCycle]);

    final stored = await services.closes.latest();
    expect(stored!.cycle, PersonaA.decCycle);
    final r = await review.load(PersonaA.decCycle);
    expect(r.isClosed, isTrue);
    expect(r.left, stored.leftover, reason: 'the frozen CycleClose leftover');
    expect(r.left, rs(3200));
    expect(r.laterChanges, Money.zero);
    expect(r.balances, isTrue);
    expect(r.spent, rs(48554));
    expect(r.spentByCategory, [
      (name: 'Food', total: rs(554)),
      (name: null, total: rs(48000)),
    ]);
    expect(Money.sum(r.spentByCategory.map((c) => c.total)), r.spent);
    expect([for (final d in r.days) d.day], [dec(5), dec(6), dec(7)]);
    expect(r.daysWithinLimit, 2, reason: '₹1,600 is over the ₹1,500 day');
    expect(r.bestDay!.day, dec(7));
    expect(r.toughestDay!.day, dec(6));
  });

  // ADR-0016 (B-16): a change after the close re-closes the month on the
  // next load, so its leftover moves and nothing is left as "later".
  test(
    'a change after the close re-closes the month: ₹600 more left',
    () async {
      final ledger = PersonaALedger()
        ..salary(dec(5))
        ..spend(rs(1000), on: dec(8));
      await record(ledger);
      today = jan(5);
      await home.refresh();
      final before = (await services.closes.latest())!.leftover;
      // The Dec 8 spend is changed in January.
      final old = ledger.transactions.last;
      await home.editEntry(
        old,
        LedgerTransaction(
          id: old.id,
          accountId: old.accountId,
          amount: rs(400),
          direction: old.direction,
          type: old.type,
          date: old.date,
          timestamp: old.timestamp,
          source: old.source,
        ),
      );
      final r = await MonthReviewController.fromHome(home)
          .load(PersonaA.decCycle);
      expect(r.left, before + rs(600), reason: '₹1,000 spend is now ₹400');
      expect(r.laterChanges, Money.zero);
      expect(r.balances, isTrue);
    },
  );

  test('the running cycle: spent is what Activity lists', () async {
    await record(
      PersonaALedger()
        ..salary(dec(5))
        ..spend(rs(450), on: dec(5), merchant: 'Swiggy')
        ..spend(const Money.paise(12075), on: dec(6), merchant: 'Auto')
        ..cardSwipe(rs(2300), on: dec(7))
        ..transfer(
          rs(2000),
          from: PersonaA.hdfcId,
          to: PersonaA.cashId,
          on: dec(7),
        ),
    );
    today = dec(8);
    await home.refresh();
    final review = MonthReviewController.fromHome(home);
    expect(await review.cycles(), [PersonaA.decCycle]);
    final r = await review.load(PersonaA.decCycle);
    expect(r.isClosed, isFalse);
    expect(r.asOf, dec(8));

    final activity = await home.activity();
    final listed = Money.sum([
      for (final e in activity)
        if (e.transaction.type == TxnType.spend &&
            PersonaA.decCycle.contains(e.transaction.date))
          e.transaction.amount,
    ]);
    expect(r.spent, listed);
    expect(r.spent, rs(450) + const Money.paise(12075) + rs(2300));
    final s = switch (home.state) {
      HomeReady(:final snapshot) => snapshot,
      _ => fail('not ready'),
    };
    expect(r.left, s.budget.remaining, reason: 'home\'s "Free this month"');
    expect(r.balances, isTrue);
  });

  test('cycles lists every closed one, newest first', () async {
    await record(PersonaALedger()..salary(dec(5)));
    today = PersonaA.feb(10);
    await home.refresh();
    final cycles = await MonthReviewController.fromHome(home).cycles();
    expect(cycles, <Cycle>[
      PersonaA.febCycle,
      PersonaA.janCycle,
      PersonaA.decCycle,
    ]);
    final jan = await MonthReviewController.fromHome(home)
        .load(PersonaA.janCycle);
    expect(jan.isClosed, isTrue);
    expect(jan.balances, isTrue);
  });

  test('an older closed month is re-closed, and the months after it', () async {
    final ledger = PersonaALedger()
      ..salary(dec(5))
      ..salary(jan(5))
      ..spend(rs(1000), on: dec(8));
    await record(ledger);
    today = PersonaA.feb(10);
    await home.refresh();
    final first = (await services.closes.forCycle(dec(5)))!.leftover;
    expect((await services.closes.latest())!.cycle, PersonaA.janCycle);
    // October's spend (here December's) is changed after January closed.
    final old = ledger.transactions.last;
    await home.editEntry(
      old,
      LedgerTransaction(
        id: old.id,
        accountId: old.accountId,
        amount: rs(400),
        direction: old.direction,
        type: old.type,
        date: old.date,
        timestamp: old.timestamp,
        source: old.source,
      ),
    );
    final r = await MonthReviewController.fromHome(home)
        .load(PersonaA.decCycle);
    expect(r.left, first + rs(600), reason: 're-closed');
    expect(r.laterChanges, Money.zero);
    expect((await services.closes.latest())!.cycle, PersonaA.janCycle);
    expect(await services.closes.forCycle(dec(6)), isNull);
  });
}
