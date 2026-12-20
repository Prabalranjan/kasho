# ADR-0013: The user's own spending plan and spend alerts

- **Status:** Accepted (Chief Architect, WP 1d-01)
- **Date:** 2026-12-15
- **Deciders:** CEO (rulings 2026-12-15), Chief Architect

## Context
- Kasho is a companion, not only a tracker (CEO, 2026-12-15). The engine's safe-to-spend (BLUEPRINT §4.2, ADR-0005) is fixed at the start of the day and deterministic. The user must still be able to say "today I'll spend only ₹500" or "₹1,200 a day until salary", and get honest advice about what that means.
- A notification for every small payment is noise. The user wants to hear only when it matters: a big single payment, or when a share of the day's limit is used. Alerts must arrive with the app closed, but capture only runs in Dart while the app is open (ADR-0012).

## Decision
1. **Plan is a preference, not an engine input.** `SpendingPlan` (`lib/domain/plan/`) = daily amount + scope (`today` | `untilSalary`) + the day it was set. A `today` plan expires at the end of that day; an `untilSalary` plan at the end of the cycle it was set in. The engine, its contract and the persisted allowance (ADR-0005) are unchanged. **Effective daily limit = active plan, else the day's allowance.** It drives alerts and the home tank (UI-08).
2. **Advice comes from the engine, not a formula.** `PlanProjection` reruns the existing `BudgetEngine` on the same `BudgetInput` plus synthetic spends at the plan amount (today: the part of the plan not yet spent; every later day of the cycle for `untilSalary`). It compares with a baseline where each day spends its allowance and reports one outcome: `saveMore(extra)`, `leavesLess(perDayAfter, usual)`, `savingShort(amount)`, `goalShort(name, amount)` or `onTrack`. Shortfalls walk the cycle's goal reserves from the lowest priority up; a shortfall beyond all reserves, or one that lands on the main savings goal, is `savingShort`. Surprise goals are named by `publicName` only (D13).
3. **Alerts by threshold, not per payment.** `AlertPolicy` (`lib/domain/alerts/`, pure) gives at most one alert per payment: a **big payment** (≥ `bigPaymentShare` of the limit, default 20%, or ≥ an optional absolute amount) wins; otherwise the highest newly crossed threshold (default 50/70/90/100%). Thresholds fire once per day; small payments that cross nothing stay silent. Only captured payments trigger alerts (the user knows what they typed), but every counted spend fills the day. Alerts are **off until the user turns them on**; turning them on asks Android 13+ for notification permission after explaining why.
4. **Posting without a plugin.** `notify` on the capture channel builds a platform notification on the "Spending alerts" channel, `VISIBILITY_PRIVATE` with a public version that has no amounts, opening the app on tap.
5. **Background capture.** When the listener queues an alert and no Flutter UI is listening, it starts (after a short coalescing delay, one at a time) a headless `FlutterEngine` on the Dart entry point `captureInBackground`. It opens the encrypted database, drains the queue (ADR-0012 pipeline), evaluates alerts against today's effective limit, posts at most one notification, closes the database and tells Kotlin to destroy the engine. While a background drain runs, the UI's `pending` returns nothing and the UI is signalled when it ends, so the two never process the same items. Nothing is logged except error types.

## Consequences
- The safe-to-spend number never moves because of a plan; only advice, alerts and the tank use it.
- Projection costs a handful of engine evaluations per keystroke (≤ 2 cycle evaluations); fine on device.
- Background runs need the listener process alive (Samsung battery setting, ADR-0012) and cost one short engine start per burst of alerts.
- Alert texts are EN and Hinglish; Tamlish and Tenglish fall back to EN (backlog).
