# ADR-0006: Virtual-envelope ledger with typed transactions

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect, CEO

## Context
The app must support daily use, individual goals, couple/group goals, cash-only users and mixed users (BLUEPRINT §4.3), while **never moving real money** (no RBI licensing).

## Decision
- Money stays in real accounts; the app assigns it to **virtual envelopes**: fixed costs, goal reserves, free-to-spend.
- Every transaction has exactly one **type**: Spend, Income, Refund, Transfer, GoalSaving, GoalSpending, Lent/Borrowed (BLUEPRINT §4.1).
- Transfers (ATM, own accounts, credit card bill, deposits to a goal account) are recorded as linked pairs and never affect spending.
- Credit card purchases count as spending on the swipe day; bill payment is a transfer (BLUEPRINT D2).
- A continuous **truth check** verifies real balances ≥ fixed costs due + goal reserves.

## Consequences
- **Positive:** one model handles every user type; goal spending doesn't hit the daily budget; no regulatory exposure.
- **Negative:** classification must be right (transfer vs spend); wrong types corrupt the hero number.
- **Follow-ups:** review queue for uncertain classifications; scenario tests for every case in BLUEPRINT §4.3–4.4.
