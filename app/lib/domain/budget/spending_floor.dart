/// The spending floor: goals may take only part of what is left after bills
/// (CEO ruling 2026-12-21, backlog B-07; BLUEPRINT decision log).
///
/// Testers kept seeing a ₹0 limit because goals were handed everything left
/// after bills. Now at least [spendingFloorShare]% of that money stays for
/// daily spending each cycle, and goals together may take at most the rest
/// ([goalCapFor]). Pure Dart, integer paise.
library;

import '../../core/money.dart';

/// Percent of what is left after bills each cycle that always stays for
/// daily spending (CEO ruling 2026-12-21, B-07: "at least half"). Goals may
/// take at most `100 − spendingFloorShare` percent. Change it here only.
///
/// A whole percent, not a fraction, so money math stays in integer paise
/// (ADR-0004), like `salaryTopUpShare`.
const int spendingFloorShare = 50;

/// What is left after bills in a cycle: income − fixed-cost reserve −
/// opening liabilities (the engine's own "base", BLUEPRINT §4.2 step 1,
/// `CycleBudget` figures). It may be negative.
Money freeAfterBills({
  required Money income,
  required Money fixedCostReserve,
  required Money openingLiabilities,
}) => income - fixedCostReserve - openingLiabilities;

/// The most all goals together may receive in a cycle (B-07 ruling):
/// `floor(freeAfterBills × (100 − floorShare) ÷ 100)`, never negative.
///
/// [floorShare] is clamped to 0…100.
Money goalCapFor(Money freeAfterBills, {int floorShare = spendingFloorShare}) {
  if (!freeAfterBills.isPositive) return Money.zero;
  final share = floorShare.clamp(0, 100);
  return freeAfterBills.times(100 - share).floorDiv(100);
}
