# Phase 1A: Core Engine

**Status:** ✅ Gate passed and **approved by CEO 2026-12-14** (see [phase-1a-report.md](phase-1a-report.md))
**Goal:** the money brain of Kasho as pure Dart (no Flutter imports in `lib/core` or `lib/domain`), with exhaustive tests. No screens.

## Contracts (Chief Architect, done before Wave 1)
| File | What |
|---|---|
| `app/lib/core/money.dart` | `Money`: integer paise, floor/ceil division, rupee rounding (ADR-0004). **Complete** |
| `app/lib/core/calendar_date.dart` | `CalendarDate`: time-zone-free dates. **Complete** |
| `app/lib/domain/ledger/ledger.dart` | `Account`, `LedgerTransaction`, `TxnType` (incl. `fixedCostPayment`, lent/borrowed repaid) |
| `app/lib/domain/budget/cycle.dart` | `Cycle`, `CycleCalendar`, `FixedCost` (min/max for variable costs) |
| `app/lib/domain/budget/budget_engine.dart` | `BudgetInput`, `CycleBudget`, `DayStatus`, `TruthCheck`, `BudgetEngine` |
| `app/lib/domain/goals/goal.dart` | `Goal` (range, by-date, recurring, open, surprise), `GoalPlanner` |
| `app/lib/domain/persona/persona.dart` | `Mood`, `Personality`, `PurseLanguage`, `MessageSurface`, events, `PersonaEngine` |
| `app/lib/domain/repositories.dart` | Repository interfaces implemented by the data layer |
| Stubs (throw `UnimplementedError`) | `SalaryCycleCalendar`, `DefaultBudgetEngine`, `PriorityGoalPlanner`, `DefaultPersonaEngine` |

Contracts are owned by the Architect. A developer who believes a contract is wrong **reports it** rather than changing it.

### Contract clarifications
- **A-12 late salary:** the cycle stays anchored on the scheduled salary day. Until an actual `income` transaction arrives in the cycle, `expectedIncome` is used, so a salary on the 6th never makes the 5th negative.
- **Mid-cycle goals:** a goal counts for a day only if `createdOn ≤ day`. Allowances already persisted for earlier days are untouched (ADR-0005).
- **Allowance rounding:** `floorToRupee(remainingAtDayStart ÷ daysLeft)`, never negative.
- **Goal reserve rounding:** `ceil` to the paisa per cycle (`Money.ceilDiv`); Persona A rounds up to the rupee for display only.

## Work packages (Wave 1, parallel)
| WP | Title | Role | Branch | Owned files |
|---|---|---|---|---|
| 1a-01 | Cycle calendar, goal planner, budget engine | Core Engine Dev | `wp/1a-01-budget-engine` | `lib/domain/budget/salary_cycle_calendar.dart`, `lib/domain/budget/default_budget_engine.dart`, `lib/domain/goals/priority_goal_planner.dart`, new private helpers under `lib/domain/{budget,goals}/`, `test/domain/{budget,goals}/` unit tests, `test/core/` |
| 1a-02 | Drift + SQLCipher database and repositories | Data Dev | `wp/1a-02-data` | `lib/data/**`, `pubspec.yaml` (deps only), `test/data/**` |
| 1a-03 | Persona engine, message bank, streaks | Persona Writer | `wp/1a-03-persona` | `lib/domain/persona/**` (except `persona.dart`), `test/domain/persona/**` |
| 1a-04 | Persona A scenario suite (test-first) | QA Engineer | `wp/1a-04-scenarios` | `test/scenarios/**`, `test/fixtures/**` |

Then **1a-05 Code review** (Code Reviewer) on each branch, then Architect merge.

## Gate
- [x] Persona A golden numbers reproduced exactly: ₹1,669 (Dec 5), ₹943 (Dec 14), ₹1,379 (Jan 5)
- [x] Scenarios A-01…A-26 implemented and passing; 10 UI/capture parts skipped with stated reasons (see report)
- [x] Engine (`lib/core`, `lib/domain/{budget,goals}`) line coverage **100%** (404/404); persona 100%
- [x] `flutter analyze` 0 issues; `dart format` clean
- [x] No Flutter imports in `lib/core` or `lib/domain`
- [x] Code review: no blocking findings (2 blocking bugs caught and fixed in review)
- [x] Merged to `main`, pushed, phase report written
