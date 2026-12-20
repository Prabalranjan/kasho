# ADR-0005: Stable daily allowance computed at start of day

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect

## Context
"Safe to spend today" is the app's hero number. If it were recomputed as remaining ÷ days-left after every transaction, spending ₹100 would change today's limit by less than ₹100, which confuses users ("I spent 100, why did it drop 95?").

## Decision
- At the start of each day (or first app open/transaction of the day), compute **today's allowance = remaining free money at day start ÷ days left in cycle (including today)**, rounded down to the rupee, and persist it in a `DailySnapshot`.
- During the day, **left today = allowance − today's spending**. It moves rupee-for-rupee.
- Over- or under-spending flows into the next day's computation.

## Consequences
- **Positive:** intuitive, stable number; overspending visibly lowers tomorrow.
- **Negative:** needs a day-rollover job and handling for missed days (phone off); timezone/date-change edge cases.
- **Follow-ups:** rollover is computed lazily on first access so a missed background job never corrupts data.

## Amendment 2026-12-18 (CEO, WP 1d-06)
Device test: a morning without money fixed today at ₹0 and nothing could lift it all day; a new ₹1,500 bill changed nothing until tomorrow.
- **Spending** still never re-prices the day: left today moves rupee-for-rupee.
- **Your own plan changes re-price today at once:** bills added, changed or removed, like goals since 2026-12-16 (`BillsEditor` and `GoalsEditor` drop today's snapshot).
- **Money in raises today on Refresh:** income or a refund dated today, or a corrected balance, that makes today's limit higher offers it ("Money came in. Refresh to see today's new limit"); Refresh saves the higher number (`HomeController.applyRaise`). A rise is never applied silently, and money in never lowers today.

## Amendment completed 2026-12-18 (Architect, WP 1e-01; closes backlog B-64)
The rule now has three parts and no "from tomorrow" case:
- **Spending never re-prices today** (a spend, a refund of a spend, goal spending, a captured spend answered as spending): left today moves rupee-for-rupee.
- **Every deliberate setup change re-prices today at once, both ways**, and the screen says how the limit moved ("Today's limit is now ₹X (was ₹Y)", "Today's limit stays the same", or "Your daily limit changed" while amounts are hidden; with the user's plan, Kasho's number): goal added, changed or removed; monthly bill added, changed or removed; account added; account switched on or off for daily spending; first-month moved-in amount set (B-63); balance corrected lower without a record, and Undo of any correction; the month-end leftover choice (carry over, to a goal, split).
- **Money in raises today only through the pop-up and Refresh** (`HomeController.applyRaise`): income, a refund or pay dated today, or a balance corrected higher. Never applied silently, never lowers today. Taking that money away again (deleting it, ignoring it, or changing it into something else) re-prices today, so a raise never outlives the money that gave it.

**How a re-price works:** today's snapshot is dropped (`DailySnapshotRepository.forget`) and home reloads; the first load of the day saves today's limit from the one function `HomeController._today`, which counts today's money in. A re-price therefore keeps a raise already taken, and there is no second way to compute it. Side effect: a raise that was offered but not yet taken is included by the next re-price (the user still sees the new number in the message).
