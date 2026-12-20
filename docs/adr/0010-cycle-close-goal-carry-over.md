# ADR-0010: Cycle close, goal carry-over and the leftover decision

- **Status:** Accepted
- **Date:** 2026-12-14
- **Deciders:** Chief Architect (backlog B-01 + B-06, WP 1b-00)

## Context
Goal reserves are virtual (ADR-0006): the engine decides each cycle how much of the salary belongs to each goal, but nothing records it. Next cycle, `GoalRepository.balancesBefore` only sees `goalSaving` / `goalSpending` transactions, so a multi-cycle goal (Gift ₹50k over 5 cycles, A-22) restarts from zero every month and its reserve never goes down. The month-end leftover (BLUEPRINT D4) has nowhere to go either.

Two related questions were open:
- **B-06:** when a goal has a ₹12,000 reserve and the user really moves ₹5,000 to a savings account tagged to that goal, does the deposit *fill* the reserve or *add* to it?
- Where do virtual reserves live? Writing them as ledger transactions would change account balances and break the truth check (ADR-0006), because a virtual reserve is not a real money movement.

## Decision
1. **Closing a cycle writes a frozen summary, not ledger entries.** When a cycle has ended, the app stores one `CycleClose` row (leftover, decision) and one `GoalCycleEntry` row per goal: balance carried in, amount credited this cycle, amount spent, amount released. Real transactions are untouched, so the truth check keeps working.
2. **Carried goal balance** going into a cycle = Σ over earlier closed cycles of (credited − spent − released) + leftover sent to the goal. `balancesBefore` reads only these summaries. Cycles must therefore be closed **in order, with no gaps**.
3. **When:** lazily, on the first app open on or after the day after a cycle ends (same approach as the daily rollover in ADR-0005). If the phone was off for two cycles, both are closed in order. Catch-ups run one at a time. Reading goal balances past an unclosed cycle is refused rather than silently missing a cycle.
4. **B-06: a real deposit fills the reserve first.** Within a cycle, deposits (`goalSaving` tagged to a goal) first fill that cycle's reserve, which free money already paid for. Only the part beyond the reserve moves money from free-to-spend into the goal (it lowers `remaining` and counts in today's spending on the day it happens). The goal's credit for the cycle = max(reserve, deposits). A transfer pair counts once (the credit leg).
5. **Release at close.** A by-date goal whose deadline falls in the closing cycle releases its unused envelope, even when the deadline is the cycle's last day. The released money is part of the leftover, and the goal's carried balance becomes zero.
6. **Leftover = remaining free money at the end of the cycle.**
   - **Positive:** the purse asks: to a goal, carry over to the next cycle, or split. Until the user decides, the money counts for **neither** (it is safe, not spendable). The 2-day grace period counts **from the close** (so a phone that was off at month end still gets asked). After it, the default sends the money to the top-priority goal that can still take money on that day (active or reached, and not past its deadline). With no such goal, it carries over. A choice naming a goal that cannot take money is refused. If a whole further cycle has ended while a leftover is still pending, the default is applied before that cycle closes, so only the latest close can be waiting.
   - **Zero or negative (overspent):** the shortfall carries over automatically and lowers the next cycle's free pool. Goals are never cut to cover it: savings stay protected, and the purse explains the lower allowance.
   - Carried-over money enters the next cycle through `BudgetInput.carriedOver` and is added to the free pool **after** the cycle-start goal reserves are planned, so a deficit lowers the daily allowance, never the reserves. A goal created mid-cycle plans from what is really left, carry included.
7. **Closed cycles are frozen.** Editing or adding a transaction dated in a closed cycle does not change its summary yet (follow-up B-16). Fixed costs have no start date, so a late close uses today's fixed costs (B-18).
8. **Withdrawals:** a single-leg `goalSaving` credit (money back from an untracked goal account) reduces that cycle's deposits. Withdrawals recorded as a linked pair are not yet distinguishable (B-17).

## Consequences
- **Positive:** multi-cycle goals progress correctly; the leftover ceremony (D4) has a data model; deposits never double-count; the truth check stays based on real money only.
- **Negative / trade-offs:** a summary can go stale when an old transaction is edited (B-16). A pending leftover holds money for up to 2 days. Schema v2 adds two tables (the first real migration).
- **Follow-ups:** B-16 reopen and re-close a cycle when a transaction in it changes. UI: leftover ceremony sheet and the "goal reserve changed" purse event (B-05).
