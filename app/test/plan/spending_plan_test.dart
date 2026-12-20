// ADR-0013 §1: the user's own plan and the effective daily limit.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/plan/plan_store.dart';
import 'package:kasho/core/calendar_date.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/data/data.dart';
import 'package:kasho/domain/budget/cycle.dart';
import 'package:kasho/domain/plan/spending_plan.dart';

import '../data/support/fixtures.dart' show openTestDatabase;

final _cycle = Cycle(
  start: CalendarDate(2026, 12, 1),
  end: CalendarDate(2026, 12, 31),
);
final _next = Cycle(
  start: CalendarDate(2027, 1, 1),
  end: CalendarDate(2027, 1, 31),
);
final _d10 = CalendarDate(2026, 12, 10);

void main() {
  group('SpendingPlan', () {
    test('a today plan applies only on the day it was set', () {
      final p = SpendingPlan(
        daily: const Money.rupees(500),
        scope: PlanScope.today,
        setOn: _d10,
      );
      expect(p.isActiveOn(_d10, _cycle), isTrue);
      expect(p.isActiveOn(_d10.addDays(1), _cycle), isFalse);
      expect(p.isActiveOn(_d10.addDays(-1), _cycle), isFalse);
    });

    test('an until-salary plan runs to the end of its cycle', () {
      final p = SpendingPlan(
        daily: const Money.rupees(800),
        scope: PlanScope.untilSalary,
        setOn: _d10,
      );
      expect(p.isActiveOn(_d10, _cycle), isTrue);
      expect(p.isActiveOn(CalendarDate(2026, 12, 31), _cycle), isTrue);
      expect(p.isActiveOn(_d10.addDays(-1), _cycle), isFalse);
      expect(p.isActiveOn(CalendarDate(2027, 1, 2), _next), isFalse);
    });

    test('effective limit is the active plan, else the allowance', () {
      const allowance = Money.rupees(1725);
      final p = SpendingPlan(
        daily: const Money.rupees(800),
        scope: PlanScope.today,
        setOn: _d10,
      );
      expect(
        effectiveDailyLimit(
          allowance: allowance,
          plan: p,
          day: _d10,
          cycle: _cycle,
        ),
        const Money.rupees(800),
      );
      expect(
        effectiveDailyLimit(
          allowance: allowance,
          plan: p,
          day: _d10.addDays(1),
          cycle: _cycle,
        ),
        allowance,
      );
      expect(
        effectiveDailyLimit(
          allowance: allowance,
          plan: null,
          day: _d10,
          cycle: _cycle,
        ),
        allowance,
      );
    });

    test('equality', () {
      SpendingPlan make() => SpendingPlan(
        daily: const Money.rupees(1),
        scope: PlanScope.today,
        setOn: _d10,
      );
      expect(make(), make());
      expect(make().hashCode, make().hashCode);
    });
  });

  group('PlanStore', () {
    late KashoDatabase db;
    late PlanStore store;
    setUp(() {
      db = openTestDatabase();
      store = PlanStore(DriftSettingsRepository(db));
    });
    tearDown(() => db.close());

    test('saves, loads, filters by day and clears', () async {
      expect(await store.load(), isNull);
      final p = SpendingPlan(
        daily: const Money.paise(80050),
        scope: PlanScope.untilSalary,
        setOn: _d10,
      );
      await store.save(p);
      expect(await store.load(), p);
      expect(await store.activeOn(_d10.addDays(3), _cycle), p);
      expect(await store.activeOn(CalendarDate(2027, 1, 3), _next), isNull);
      await store.clear();
      expect(await store.load(), isNull);
    });

    test('unreadable values give no plan', () async {
      final s = DriftSettingsRepository(db);
      for (final bad in [
        'weekly|100|2026-12-10',
        'today|100|2026-02-30',
        'today|-5|2026-12-10',
        'today|100',
        'today|x|2026-12-10',
      ]) {
        await s.write('plan', bad);
        expect(await store.load(), isNull, reason: bad);
      }
    });
  });
}
