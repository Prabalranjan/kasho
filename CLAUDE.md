# Kasho: briefing for every agent

Android (Flutter) safe-to-spend app with a talking-purse persona. Money never moves inside the app; it tracks real accounts and gives every rupee a job.

**Read on demand, not up front:** `BLUEPRINT.md` (product + money rules + decision log) · `docs/adr/` (why things are the way they are) · `docs/backlog.md` (known gaps) · `docs/phases/phase-1b.md` (current work) · `docs/test-data/persona-A-*.md` (golden numbers). Read only the sections your task touches.

## Toolchain (Windows, Git Bash)
- Flutter is **not on PATH**. In Bash: `export PATH="/d/dev/flutter/bin:$PATH" PUB_CACHE="D:/dev/pub-cache"` (Flutter 3.50.3 / Dart 3.14.3 at `D:\dev\flutter`).
- **Build lock:** never run `flutter`/`dart run`/Gradle directly: use `bash app/tool/locked.sh <command>` (from `app/`). `check.sh` takes the same lock, so parallel agents queue instead of running two jobs at once.
- **Quality gate in one command:** `bash app/tool/check.sh [test/path]`. It runs analyze, the format check, tests and a coverage summary, and prints only failures. Run it before every commit.
- Drift codegen after changing `lib/data/database/tables.dart`: `cd app && dart run build_runner build` (~1 min).
- Schema change: bump `KashoDatabase.latestSchemaVersion`, add a `case` in `_upgradeFrom`, then `dart run drift_dev schema dump lib/data/database/kasho_database.dart test/data/drift_schemas/` and `dart run drift_dev schema generate test/data/drift_schemas/ test/data/generated_migrations/`, and add a migration test in `test/data/schema_test.dart`.
- 8 GB RAM laptop: **never run two Gradle/Flutter builds or test runs at once.** No emulator; the device is the owner's S26 Ultra (install with `adb install -r`, never `flutter install`, which wipes the owner's data; see BLUEPRINT §9 gotchas).

## Code map (`app/`)
| Path | What |
|---|---|
| `lib/core/` | `Money` (integer paise, ADR-0004), `CalendarDate` |
| `lib/domain/ledger/ledger.dart` | `Account`, `LedgerTransaction`, `TxnType` (effect table BLUEPRINT §4.1) |
| `lib/domain/budget/` | `budget_engine.dart` (contract), `default_budget_engine.dart` (impl), `cycle.dart`, `salary_cycle_calendar.dart`, `cycle_close.dart` + `cycle_close_service.dart` (ADR-0010) |
| `lib/domain/goals/` | `Goal`, `PriorityGoalPlanner` |
| `lib/domain/categories/` | regular payees and spend categories (answers kept per payee, not on transactions) |
| `lib/domain/persona/` | moods, message bank (EN + Hinglish), streaks |
| `lib/domain/repositories.dart` | persistence interfaces |
| `lib/data/` | Drift + SQLite3MultipleCiphers (ADR-0003/0009) implementations; schema v2 |
| `lib/app/` | App core: typed settings, `BudgetInputAssembler` (the only builder of `BudgetInput` from storage), `HomeController`, `KashoServices` (composition root) |
| `lib/app/theme/` | Design tokens (`KashoTokens`, `KashoType`), `KashoTheme`, `KashoMotion` (honours Remove animations), `KashoHaptics` — never hard-code colours or durations (docs/design/ui-direction.md) |
| `lib/features/` | Flutter UI: `onboarding/companion/` (guided setup), `home/`, `settings/`, `purse/` (code-drawn purse), `inputs/` (wheel, rough dates, keypad, segmented), `common/components/`; `engine_preview/` is legacy |
| `test/fixtures/persona_a.dart` | `PersonaA` + `PersonaALedger` builders; use these for any money scenario |
| `test/scenarios/persona_a_test.dart` | A-01…A-26 golden scenarios; must always pass |

## Rules that are easy to get wrong
- Money is `Money` (integer paise). Never use `double` for money.
- `lib/core` and `lib/domain` are pure Dart: no Flutter imports, no I/O, no clock.
- The engine is deterministic: the same `BudgetInput` always gives the same result. Today's allowance is fixed at the start of the day (ADR-0005).
- Golden numbers that must never change (synthetic Persona A, 2026-12-20): Dec 5 ₹1,669 · Dec 14 ₹943 · Jan 5 ₹1,379.
- Contracts (`budget_engine.dart`, `goal.dart`, `ledger.dart`, `persona.dart`, `repositories.dart`, `cycle_close.dart`) belong to the Chief Architect. If one looks wrong, report it; don't change it silently.
- Pay is `TxnType.salary` (replaces expected income; which cycle it funds comes from `attributeSalaries` over `TransactionRepository.salaries()`, passed as `BudgetInput.salaries`); `TxnType.income` is only extra money on top.
- Widget tests: set `tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: true)` (the purse animates forever, so `pumpAndSettle` would hang otherwise).
- Surprise goals: never show `Goal.name` on public surfaces; use `publicName` (D13).
- Personal financial data never leaves the device and is never logged. The repo is **public**: `docs/test-data/` and every fixture are synthetic; never commit real names, account digits, references, screenshots or anyone's real figures (anonymise alert samples first).

## Workflow
- Branch `wp/<phase>-<nn>-<slug>`; Conventional Commits (`docs/process/GIT_CONVENTIONS.md`); merge to `main` with `--no-ff` after review. Never force-push `main`.
- Every decision goes in the BLUEPRINT decision log; new gaps go in `docs/backlog.md`.
- Definition of Done: `check.sh` green, engine ≥ 90% line coverage, dartdoc on public APIs citing the BLUEPRINT/ADR section, code review with no blocking findings.
