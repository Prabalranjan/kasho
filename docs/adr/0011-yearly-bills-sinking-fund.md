# ADR-0011: Yearly bills are set aside monthly (sinking fund)

- **Status:** Accepted (implementation in a later work package)
- **Date:** 2026-12-14
- **Deciders:** Chief Architect; CEO asked for yearly subscriptions

## Context
Some subscriptions renew once a year (Amazon Prime ₹1,499, domain names, insurance premiums). Today a bill (`FixedCost`) is monthly only. A yearly bill entered as a monthly one would reserve the full amount every month. Leaving it out would make the renewal month's allowance collapse.

People also rarely remember the exact renewal date; the CEO wants rough entry (a month plus early, mid or late).

## Decision
1. **A yearly bill is a sinking fund.** Each cycle sets aside `ceil((amount − already set aside) ÷ cycles until renewal)`. That is the same rule as a by-date goal (BLUEPRINT §4.2). On renewal the payment is taken from what was set aside; anything left over is released (as with range goals). The countdown then restarts for the next year.
2. **Built on the goal machinery.** Internally each yearly bill owns a hidden, system-managed by-date goal: deadline = next renewal, target = the amount, priority ahead of user goals. Cycle close, carry-over, release, the truth check and the planner all work unchanged (ADR-0010). The goal is never shown as a user goal; it is shown as "₹1,499/yr · ₹125 set aside this month · renews ~mid-March".
3. **Rough dates.** A renewal is stored as a month plus part of the month: early, mid or late, mapped to days 5, 15 and 25. The user can give an exact day if they know it.
4. **First year.** A yearly bill added with only a few cycles left before renewal sets aside more per cycle (the formula already does this). If renewal is inside the current cycle, the whole amount is reserved now, like a monthly bill.
5. **Payment.** A debit matched to the yearly bill (capture or manual "pay bill") is recorded as goal spending against its hidden goal, never as a spend.

## Consequences
- **Positive:** no renewal-month spike; no new engine rules (only a data link between a bill and its goal); rough dates are good enough because the fund fills before any day of the renewal month.
- **Negative:** goals gain a `system` flag that every goal-listing UI must respect. Priority ordering must keep yearly bills ahead of user goals under a shortfall (bills are obligations).
- **Follow-ups:** a schema change (`FixedCost.frequency`, `renewalMonth`, `renewalPart`, `fundGoalId`; `Goal.isSystem`); a work package to implement it after the UI direction is set; the UI Lead specifies the entry picker.
