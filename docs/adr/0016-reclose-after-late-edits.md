# ADR-0016: Re-close a month after a late edit

- **Status:** Proposed (2026-12-20, Chief Architect). Build in a WP once the CEO answers the question below.
- **Backlog:** B-16. **Amends:** ADR-0010 §7 ("closed cycles are frozen").

## Context

A closed cycle is frozen (ADR-0010 §7). Its leftover, its goal credits and the carry-over into the next cycle are stored once and never change. Since WP 1e-03, Month in review shows a later edit as its own line (`laterChanges`, B-141), so the numbers still add up. But the money stays wrong:

- A spend added or edited later, dated in a closed month, never reaches the leftover. A user who forgot a ₹2,000 cash spend in December still carried the extra ₹2,000 into January.
- Automatic tracking (WP 1e-04) makes this common: a phone that was off over salary day backfills alerts dated in the month that just closed.
- Salary attribution: a salary backfilled into a closed cycle can re-attribute a later salary that the closed summary already counted.

## Decision (proposed)

1. **What triggers a re-close.** Saving, editing, deleting or re-classifying a transaction dated in a closed cycle marks the **oldest affected cycle** as stale. This also covers a captured alert dated there, and a salary that changes attribution. Nothing is recomputed in the save itself, so saving stays fast and atomic.
2. **When.** The next `catchUp` (first open of the day, or right after the edit) re-closes from the stale cycle forward, oldest first. Reuse the existing close path, so a re-close and a first close are the same code.
3. **How.**
   - In one transaction, delete the stored closes and goal-close entries for the stale cycle and every later one.
   - Close them again in order: the engine is deterministic (ADR-0005), so unchanged cycles give unchanged numbers.
4. **The user's leftover decisions are kept where still valid.** Each decision was "to goal G", "carry over" or "split X to G".
   - Replay it on the new leftover: "to goal" moves the new leftover, "carry" carries it, and a split keeps X if X ≤ the new leftover, else moves all of it to G.
   - If the new leftover is zero or negative, it carries over (as today).
   - If G can no longer take money, the default applies (top-priority goal, BLUEPRINT D4).
5. **Today's number is never lowered by a re-close.** A changed carry-over into the running cycle reaches the allowance like money in (ADR-0005 amendment, 2026-12-18):
   - More money is offered as a raise.
   - Less money shows tomorrow.
6. **The purse says so once.** For example: "December changed: a ₹2,000 spend from Dec 20 came in. Your carry-over is now ₹1,200." The amount is hidden when "Hide amounts" is on.
7. **Contract changes** (Chief Architect):
   - `CycleCloseRepository` gains `reopenFrom(CalendarDate cycleStart)`. It returns the decisions it removed, for replay.
   - A small `stale_from` setting.
   - `TransactionRepository` writes call a `ClosedCycleGuard`, which marks the cycle stale when the date is before the latest close.
8. **Not in scope:** editing a closed month's *goals* or bills after the fact. They keep their stored snapshot, as in ADR-0010.

## Question for the CEO

When a late spend lands in a month whose leftover the user already moved **into a goal**, which should happen?

- **(a)** The goal gives the money back (its balance drops).
- **(b)** The goal keeps it and the shortfall becomes a smaller carry-over, possibly negative, into the current month.

**Recommended: (b).** It matches "goals are never cut" (ADR-0010 §6), and the money in the goal is real (the user may have moved it to a savings account).

## Consequences

- Month in review's `laterChanges` line goes to zero after a re-close. It remains as the safety net between the edit and the next `catchUp`.
- The money simulator (test/scenarios) gets late-edit scenarios: a back-dated spend, a backfilled salary, and a deleted spend, each across one and two closed cycles.
- Cost: one re-close is a handful of engine runs (milliseconds). A phone off for months re-closes at most the cycles since the edit.
