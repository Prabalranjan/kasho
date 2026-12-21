/// The spending floor: the share of what is left after bills Kasho keeps
/// safe for daily spending (backlog B-07; CEO rulings 2026-12-21 and
/// 2026-12-22, BLUEPRINT decision log).
///
/// Testers kept seeing a ₹0 limit because goals were handed everything left
/// after bills. The 2026-12-21 ruling capped goals at the other half; the
/// 2026-12-22 ruling ("warn and allow") replaced the cap: goals the user
/// accepts get their money, and the goal sheet warns when a goal pushes the
/// day below this level. The engine does not use it. Pure Dart, integer
/// paise.
library;

import '../../core/money.dart';

/// Percent of what is left after bills each cycle that Kasho keeps safe for
/// daily spending (B-07: "at least half"); goals beyond the other
/// `100 − spendingFloorShare` percent get a warning, not a refusal
/// (2026-12-22). Change it here only.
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

/// The goal half: what goals together may take in a cycle while the days
/// keep the safe level (B-07):
/// `floor(freeAfterBills × (100 − floorShare) ÷ 100)`, never negative.
///
/// [floorShare] is clamped to 0…100.
Money goalCapFor(Money freeAfterBills, {int floorShare = spendingFloorShare}) {
  if (!freeAfterBills.isPositive) return Money.zero;
  final share = floorShare.clamp(0, 100);
  return freeAfterBills.times(100 - share).floorDiv(100);
}
