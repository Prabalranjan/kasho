# Phase 1A Report: Core Engine
Date: 2026-12-14

## Verdict
**Gate PASSED.** The money brain of Kasho exists, is fully tested, and reproduces every Persona A golden number exactly. Three design gaps found during the phase are logged and scheduled as the first Phase 1B work package, before any UI work.

## Delivered
| WP | What | Review | Final commit |
|---|---|---|---|
| Contracts | Money, CalendarDate, ledger, cycles, goals, budget engine, persona, repositories, stubs | Architect | 6001a0c |
| 1a-01 | Salary cycle calendar, priority goal planner, budget engine | ❌ → fixed → ✅ | 4cad803 |
| 1a-02 | Encrypted database (Drift + SQLite3MultipleCiphers), 6 repositories, schema v1 | ✅ first time | e79a611 |
| 1a-03 | Persona engine, message bank (3 voices × 2 languages), streaks, surprise redaction | ❌ → fixed → (branch mix-up) → Architect-approved | f5bb338 |
| 1a-04 | Persona A scenario suite A-01…A-26, written test-first | ✅ first time | 42b5d3c |
| Integration | Merge, range-goal release fix, final verification | Architect | see `main` |

## Gate evidence (re-run by the Architect, not taken from reports)
- Golden numbers: **₹1,669** (Dec 5) · **₹943** (Dec 14) · **₹1,379** (Jan 5), each asserted by a passing test
- Tests: **376 passed, 10 skipped, 0 failed**
- Coverage: engine (core + budget + goals) **404/404 = 100%**; persona 144/144 = 100%; data handwritten 317/407 (misses are drift table declarations read only by codegen)
- `flutter analyze` 0 issues · `dart format` clean · no Flutter imports in `lib/core` or `lib/domain`

## Bugs caught by the process (before reaching main)
| Bug | Caught by | Impact if missed |
|---|---|---|
| A bounced EMI auto-debit (debit + reversal) released the full ₹12,000 reserve into spendable money | Code Reviewer | Allowance inflated by ~₹400/day until the bank retried |
| Shortfalls truncated: "₹0 over" next to a dizzy purse; "₹0 still needed" on an unfunded goal | Code Reviewer | Confusing, untrustworthy messages |
| Unused range-goal money (trip leftover) never released after the deadline | Integration Engineer | Leftover trip money locked forever |
| Trip deadline set to Dec 30 while the trip ran to Dec 31 → release mid-trip | Integration Engineer (dispute) → Architect ruling | Wrong allowance on Dec 31 |

## Problems & how they were handled
| Problem | Handling |
|---|---|
| Two fix commits were left on detached worktree HEADs (git refuses to move a branch checked out elsewhere), so the persona re-review saw old code and the integration missed the engine fix | Architect verified both commits, reviewed the persona fix personally, re-pointed the branches, cleaned all worktrees, re-integrated. **Process fix for next phase:** fix rounds use a new `-fixN` branch, merged by the manager. |
| ADR-0003 named SQLCipher; drift now recommends SQLite3MultipleCiphers | Accepted as ADR-0009 |
| QA and Core Dev read "release after deadline" differently | Ruling: deadline = last day goal money may be spent; fixture corrected |

## Skipped scenario parts (10, all with reasons)
A-03 purse warning, A-14 ceremony, A-18 prompt, A-20 options sheet, A-23 explanation, A-24 warning, A-25 prompt → UI/persona events (Phase 1B; backlog B-05, B-07). A-08 dedup, A-09 UPI mapping → capture (Phase 1C). A-26 widgets → v2. Every engine-observable part of these scenarios **is** tested.

## Known gaps (docs/backlog.md)
- **B-01 High:** virtual goal savings must be persisted at cycle close, or multi-month goals (your May gift) recompute from zero each month.
- **B-02 High:** salary credited early (e.g. on the 4th) or a small income before salary confuses income attribution.
- **B-03 High:** truth check only correct in the first cycle.
- B-04…B-15 Medium/Low.

## CEO actions needed
1. **Approve Phase 1A.**
2. Approve the Phase 1B plan below (hardening first, then screens).

## Next phase proposal: Phase 1B (Engine hardening + App UI)
1. **WP 1b-00 Engine hardening** (Core Engine Dev + Data Dev): fix B-01…B-06 with contract updates by the Architect. Gate: new scenarios for a 5-cycle gift goal, early salary and multi-cycle truth check.
2. **Wave 2 UI** (parallel): onboarding, home (purse + safe-to-spend), quick add + cash ±, accounts, goals (incl. surprise mode), monthly summary + leftover ceremony, settings (biometric lock, backup). Purse character drawn in code. Morning/night notifications.
3. **Gate:** you complete the golden path on your S26 Ultra.
