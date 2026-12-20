// WP 1e-03 / B-36: changing a typed entry follows the spending rules: no
// re-price of today (ADR-0005), left today moves rupee for rupee, a past
// day's change flows into the days after it, and Undo puts it back.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/home_controller.dart';
import 'package:kasho/app/home_view.dart';
import 'package:kasho/app/kasho_services.dart';
import 'package:kasho/app/kasho_settings.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/ledger/ledger.dart';
import 'package:kasho/domain/repositories.dart';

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

  HomeSnapshot ready() => switch (home.state) {
    HomeReady(:final snapshot) => snapshot,
    final other => fail('expected ready, got $other'),
  };

  LedgerTransaction changed(
    LedgerTransaction old, {
    Money? amount,
    String? accountId,
    String? merchant,
    CalendarDate? date,
  }) => LedgerTransaction(
    id: old.id,
    accountId: accountId ?? old.accountId,
    amount: amount ?? old.amount,
    direction: old.direction,
    type: old.type,
    date: date ?? old.date,
    timestamp: old.timestamp,
    source: old.source,
    merchant: merchant ?? old.merchant,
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
    await services.transactions.upsert(
      (PersonaALedger()..salary(dec(5))).transactions.single,
    );
    today = dec(6);
    home = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
    );
  });
  tearDown(() => db.close());

  Future<LedgerTransaction> spendToday(int rupees) async {
    await home.addSpend(
      amount: rs(rupees),
      accountId: PersonaA.hdfcId,
      merchant: 'Swiggy',
    );
    return ready().todayEntries.single;
  }

  test('today ₹500 → ₹350: limit unchanged, left today +₹150; Undo', () async {
    await home.refresh();
    final limit = ready().day.allowance;
    final old = await spendToday(500);
    final leftBefore = ready().day.leftToday;
    expect(leftBefore, limit - rs(500));

    final undo = await home.editEntry(old, changed(old, amount: rs(350)));
    expect(undo, isNotNull);
    final s = ready();
    expect(s.day.allowance, limit, reason: 'ADR-0005: no re-price');
    expect(s.day.leftToday, leftBefore + rs(150));
    expect(s.todayEntries.single.amount, rs(350));
    expect(s.todayEntries.single.id, old.id);
    expect(s.todayEntries.single.source, TxnSource.manual);
    expect(await services.snapshots.allowanceFor(today), limit);

    expect(await undo!(), isTrue);
    final back = ready();
    expect(back.day.allowance, limit);
    expect(back.day.leftToday, leftBefore);
    expect(back.todayEntries.single.amount, rs(500));
    expect(back.todayEntries.single.merchant, 'Swiggy');
  });

  test(
    'yesterday ₹500 → ₹200: its limit stays, tomorrow gets ₹300 more',
    () async {
      {
        // Dec 6: ₹500 spent.
        await home.refresh();
        final dec6Limit = ready().day.allowance;
        final old = await spendToday(500);
        // Dec 7: today's limit fixed this morning.
        today = dec(7);
        await home.refresh();
        final dec7Limit = ready().day.allowance;
        final freeBefore = ready().budget.remaining;
        final dec8Before = services.engine
            .dayStatus(await home.assembler.load(PersonaA.decCycle), dec(8))
            .remainingAtDayStart;

        await home.editEntry(old, changed(old, amount: rs(200)));
        expect(
          await services.snapshots.allowanceFor(dec(6)),
          dec6Limit,
          reason: 'the past day keeps its fixed limit',
        );
        final past = await home.pastDay(dec(6));
        expect(past!.limit, dec6Limit);
        expect(past.spent, rs(200));
        expect(ready().day.allowance, dec7Limit, reason: 'today unchanged');
        expect(ready().budget.remaining, freeBefore + rs(300));
        final dec8After = services.engine
            .dayStatus(await home.assembler.load(PersonaA.decCycle), dec(8))
            .remainingAtDayStart;
        expect(dec8After - dec8Before, rs(300));

        // Dec 8: the limit worked out tomorrow has the ₹300.
        today = dec(8);
        await home.refresh();
        expect(ready().day.remainingAtDayStart, dec8Before + rs(300));
      }
    },
  );

  test('account, payee and day can change; the id and type stay', () async {
    await home.refresh();
    final old = await spendToday(500);
    await home.editEntry(
      old,
      changed(
        old,
        accountId: PersonaA.cashId,
        merchant: '  Chai Point ',
        date: dec(5),
      ),
    );
    expect(ready().todayEntries, isEmpty, reason: 'moved to Dec 5');
    final moved = (await home.entriesOn(dec(5)))
        .where((e) => e.id == old.id)
        .single
        .transaction;
    expect(moved.accountId, PersonaA.cashId);
    expect(moved.merchant, 'Chai Point');
    expect(moved.type, TxnType.spend);
  });

  test('only typed spends and money in can be changed', () async {
    await home.refresh();
    final old = await spendToday(500);
    expect(
      () => home.editEntry(old, changed(old, amount: Money.zero)),
      throwsArgumentError,
    );
    final salary = (await services.transactions.salaries()).single;
    expect(
      () => home.editEntry(salary, changed(salary, amount: rs(1))),
      throwsArgumentError,
    );
    final captured = LedgerTransaction(
      id: 'cap-1',
      accountId: PersonaA.hdfcId,
      amount: rs(10),
      direction: TxnDirection.debit,
      type: TxnType.spend,
      date: today,
      timestamp: DateTime.utc(2026, 12, 6, 10),
      source: TxnSource.notification,
    );
    expect(
      () => home.editEntry(captured, changed(captured, amount: rs(5))),
      throwsArgumentError,
    );
    final retyped = LedgerTransaction(
      id: 'other',
      accountId: old.accountId,
      amount: rs(5),
      direction: old.direction,
      type: TxnType.income,
      date: old.date,
      timestamp: old.timestamp,
      source: old.source,
    );
    expect(() => home.editEntry(old, retyped), throwsArgumentError);
    expect(
      HomeController.canEdit(DayEntry(transaction: old, accountName: 'HDFC')),
      isTrue,
    );
    expect(
      HomeController.canEdit(
        DayEntry(transaction: salary, accountName: 'HDFC'),
      ),
      isFalse,
    );
  });

  test('₹9,000 money in today, raise taken, edited to ₹1,000: today is '
      'worked out again, never left overstated; Undo puts it back', () async {
    await home.refresh();
    await home.addIncome(
      amount: rs(9000),
      accountId: PersonaA.hdfcId,
      isSalary: false,
      note: 'Bonus',
    );
    expect(await home.applyRaise(), isNotNull);
    final high = ready().day.allowance;
    final start = ready().day.remainingAtDayStart;
    expect(ready().day.daysLeft, 30, reason: 'Dec 6 – Jan 4');
    Money limitWith(int rupeesIn) =>
        (start + rs(rupeesIn)).floorDiv(30).floorToRupee();
    expect(high, limitWith(9000));
    final old = ready().todayEntries.single;

    final undo = await home.editEntry(old, changed(old, amount: rs(1000)));
    expect(
      ready().day.allowance,
      limitWith(1000),
      reason: 'only the ₹1,000 that came in today counts now',
    );
    expect(await services.snapshots.allowanceFor(today), limitWith(1000));

    expect(await undo!(), isTrue);
    expect(ready().day.allowance, high);
  });

  test('a failed re-price rolls the change back, and so does Undo', () async {
    final failing = _FlakySnapshots(services.snapshots);
    final h = services.home(
      profile,
      today: () => today,
      now: () => DateTime.utc(today.year, today.month, today.day, 12),
      snapshots: failing,
    );
    await h.refresh();
    await h.addIncome(
      amount: rs(1000),
      accountId: PersonaA.hdfcId,
      isSalary: false,
    );
    final old = (await services.transactions.between(
      today,
      today,
    )).singleWhere((t) => t.type == TxnType.income);
    Future<Money> stored() async => (await services.transactions.between(
      today,
      today,
    )).singleWhere((t) => t.id == old.id).amount;

    failing.fail = true;
    expect(await h.editEntry(old, changed(old, amount: rs(400))), isNull);
    expect(await stored(), rs(1000), reason: 'the change was rolled back');

    failing.fail = false;
    final undo = await h.editEntry(old, changed(old, amount: rs(400)));
    expect(undo, isNotNull);
    expect(await stored(), rs(400));
    failing.fail = true;
    expect(await undo!(), isFalse);
    expect(await stored(), rs(400), reason: 'a failed Undo changes nothing');
    h.dispose();
  });
}

/// Daily limits whose `forget` can be made to fail.
class _FlakySnapshots implements DailySnapshotRepository {
  _FlakySnapshots(this._real);
  final DailySnapshotRepository _real;
  bool fail = false;

  @override
  Future<Money?> allowanceFor(CalendarDate day) => _real.allowanceFor(day);

  @override
  Future<void> saveIfAbsent(CalendarDate day, Money allowance) =>
      _real.saveIfAbsent(day, allowance);

  @override
  Future<void> replace(CalendarDate day, Money allowance) =>
      _real.replace(day, allowance);

  @override
  Future<void> forget(CalendarDate day) async {
    if (fail) throw StateError('disk full');
    await _real.forget(day);
  }
}
