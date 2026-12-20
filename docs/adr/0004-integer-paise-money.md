# ADR-0004: Money as integer paise

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect

## Context
Floating-point arithmetic cannot represent most decimal amounts exactly (0.1 + 0.2 ≠ 0.3). In a money app, accumulated rounding errors destroy user trust.

## Decision
All amounts are stored and computed as **integer paise** (₹1 = 100 paise) inside a `Money` value type. `double` is forbidden for money anywhere in the codebase. Division (e.g. daily allowance) uses explicit, documented rounding (floor for allowances, so we never tell users they can spend money they don't have).

## Consequences
- **Positive:** exact arithmetic; deterministic tests.
- **Negative:** formatting/parsing layer needed at UI and parser boundaries.
- **Follow-ups:** a lint/review rule rejecting `double` in money code.
