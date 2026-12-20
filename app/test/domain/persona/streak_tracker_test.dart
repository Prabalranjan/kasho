import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/persona/streak_tracker.dart';

DayRecord day(int allowance, int spent) =>
    DayRecord(allowance: Money.rupees(allowance), spent: Money.rupees(spent));

void main() {
  group('StreakTracker.evaluate', () {
    test('empty history has no streaks', () {
      final s = StreakTracker.evaluate(const []);
      expect(s.underBudget, 0);
      expect(s.zeroSpend, 0);
      expect(s.longestUnderBudget, 0);
      expect(s.longestZeroSpend, 0);
      expect(s.underBudgetMilestone, isNull);
      expect(s.zeroSpendMilestone, isNull);
    });

    test('counts trailing under-budget days; equal counts as under', () {
      final s = StreakTracker.evaluate([
        day(1000, 1200), // over, breaks the run
        day(1000, 1000), // exactly on budget
        day(1000, 400),
        day(1000, 0),
      ]);
      expect(s.underBudget, 3);
      expect(s.underBudgetMilestone, 3);
      expect(s.zeroSpend, 1);
      expect(s.zeroSpendMilestone, isNull);
    });

    test('an overspent latest day resets the current streak to 0', () {
      final s = StreakTracker.evaluate([
        day(1000, 100),
        day(1000, 100),
        day(1000, 1001),
      ]);
      expect(s.underBudget, 0);
      expect(s.longestUnderBudget, 2);
    });

    test('zero-spend streak and longest runs', () {
      final s = StreakTracker.evaluate([
        day(900, 0),
        day(900, 0),
        day(900, 0),
        day(900, 0),
        day(900, 50),
        day(900, 0),
        day(900, 0),
        day(900, 0),
      ]);
      expect(s.zeroSpend, 3);
      expect(s.zeroSpendMilestone, 3);
      expect(s.longestZeroSpend, 4);
      expect(s.underBudget, 8);
      expect(s.longestUnderBudget, 8);
    });

    test('zero allowance with zero spend counts as under budget', () {
      final s = StreakTracker.evaluate([day(0, 0)]);
      expect(s.underBudget, 1);
      expect(s.zeroSpend, 1);
    });

    for (final m in StreakTracker.milestones) {
      test('milestone $m fires on the day it is reached only', () {
        final hit = List.generate(m, (_) => day(500, 100));
        expect(StreakTracker.evaluate(hit).underBudgetMilestone, m);
        final after = [...hit, day(500, 100)];
        expect(StreakTracker.evaluate(after).underBudgetMilestone, isNull);
      });
    }
  });

  test('milestones are 3, 7, 14, 30', () {
    expect(StreakTracker.milestones, [3, 7, 14, 30]);
  });

  test('milestoneAt and nextMilestone', () {
    expect(StreakTracker.milestoneAt(7), 7);
    expect(StreakTracker.milestoneAt(8), isNull);
    expect(StreakTracker.milestoneAt(0), isNull);
    expect(StreakTracker.nextMilestone(0), 3);
    expect(StreakTracker.nextMilestone(3), 7);
    expect(StreakTracker.nextMilestone(13), 14);
    expect(StreakTracker.nextMilestone(29), 30);
    expect(StreakTracker.nextMilestone(30), isNull);
  });

  test('DayRecord flags', () {
    expect(day(100, 100).isUnderBudget, isTrue);
    expect(day(100, 101).isUnderBudget, isFalse);
    expect(day(100, 0).isZeroSpend, isTrue);
    expect(
      const DayRecord(allowance: Money.zero, spent: Money.paise(1)).isZeroSpend,
      isFalse,
    );
  });
}
