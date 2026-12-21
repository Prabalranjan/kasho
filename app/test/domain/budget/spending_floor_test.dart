// Backlog B-07: half of what is left after bills is the level Kasho keeps
// safe for daily spending (2026-12-22: a warning, not a cap).
// Synthetic numbers only.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/core/money.dart';
import 'package:kasho/domain/budget/spending_floor.dart';

import '../../fixtures/persona_a.dart';

void main() {
  group('goalCapFor', () {
    test('goals may take half of what is left after bills', () {
      expect(spendingFloorShare, 50);
      expect(goalCapFor(rs(60000)), rs(30000));
    });

    test('rounds down to the paisa', () {
      expect(goalCapFor(const Money.paise(10001)), const Money.paise(5000));
    });

    test('never negative', () {
      expect(goalCapFor(Money.zero), Money.zero);
      expect(goalCapFor(rs(-5000)), Money.zero);
    });

    test('the share can change, clamped to 0…100', () {
      expect(goalCapFor(rs(1000), floorShare: 70), rs(300));
      expect(goalCapFor(rs(1000), floorShare: 0), rs(1000));
      expect(goalCapFor(rs(1000), floorShare: 150), Money.zero);
      expect(goalCapFor(rs(1000), floorShare: -10), rs(1000));
    });

    test('freeAfterBills is income − bills − opening liabilities', () {
      expect(
        freeAfterBills(
          income: rs(78000),
          fixedCostReserve: rs(14246),
          openingLiabilities: rs(1000),
        ),
        rs(62754),
      );
    });
  });
}
