# Engineering Process

How Kasho gets built: who does what, how work flows, and what "done" means.

## 1. Organisation

```
CEO: approves phase gates, tests on device, supplies anonymised samples, funds
  └── Chief Architect (main Claude session): owns BLUEPRINT, ADRs, contracts, final review, merges
        └── Engineering Manager (phase-lead agent): breaks a phase into work packages, assigns, tracks, reports
              ├── Platform Engineer: toolchain, project config, Kotlin/Android native, builds, releases
              ├── Core Engine Dev: money, cycles, budget engine, goals (pure Dart, TDD)
              ├── Data Dev: Drift/SQLCipher schema, repositories, migrations
              ├── Capture Dev: notification listener bridge, parsers, dedup, categorisation
              ├── UI Dev(s): Flutter screens, purse character, animations
              ├── Persona Writer: purse dialogue (English + Hinglish), tone rules, ARB files
              ├── QA Engineer: scenario tests, parser corpus, regression
              └── Code Reviewer: independent review of every work package
  Standing roles: Market Analyst (monthly trends report) · Launch/Content (store listing, privacy policy)
```

All roles below the CEO are Claude agents. Agents cannot touch the physical phone; anything physical is a CEO task and is called out in each phase report.

## 1a. Fast lane (from Phase 1B, 2026-12-14)
Phase 1A showed where time went: every agent started cold, and the manager layer added a hop plus branch/worktree integration bugs. Changes:
- **`CLAUDE.md` briefing** at the repo root: toolchain, code map, easy-to-break rules. Every agent (and every new session) starts warm instead of re-reading the whole BLUEPRINT.
- **One-command gate:** `bash app/tool/check.sh` runs analyze + format + tests + coverage and prints only failures.
- **No Engineering Manager layer.** The Architect issues WPs directly.
- **Tightly coupled engine/contract work is built by the Architect directly** (one session, no handoffs). Developer agents are used only for work that is truly parallel and file-disjoint (UI feature folders, bank parsers), each in its own worktree.
- **One independent review per WP** (`/code-review high` on the WP branch) before merge. In WP 1b-00 it found 5 important bugs, so it stays.
- **Device installs are batched:** one install per milestone, not per change (8 GB laptop).

## 2. Operating rules
- **Pace:** waves of 3–5 agents at once.
- **Builds and tests are serialised.** The dev laptop has 8 GB RAM; concurrent Gradle builds freeze it.
- **Isolation:** each developer works on its own branch/worktree and only touches files in its ownership area (§5).
- **CEO approval at every phase gate.** No phase starts without it.

## 3. Workflow
1. **Contract first.** The Architect defines interfaces (Dart abstract classes), data types, acceptance tests and file ownership before parallel work starts.
2. **Work package (WP).** The Manager issues each task using [`WORK_PACKAGE_TEMPLATE.md`](WORK_PACKAGE_TEMPLATE.md).
3. **Build.** The developer implements on a `wp/...` branch following [`GIT_CONVENTIONS.md`](GIT_CONVENTIONS.md).
4. **Self-check.** The developer runs the full Definition of Done checklist and attaches the results.
5. **Independent review.** The Code Reviewer agent reviews the diff. Blocking findings send the WP back.
6. **Architect sign-off.** The Architect verifies and merges to `main` (`--no-ff`) and updates docs/CHANGELOG.
7. **Phase gate.** When all WPs are merged, the Architect writes a phase report ([`PHASE_REPORT_TEMPLATE.md`](PHASE_REPORT_TEMPLATE.md)) and waits for the CEO.

### Rejection loop
Work that fails the Definition of Done or review goes back with **specific, actionable findings**. After **two** failed attempts, the Architect takes over directly or re-scopes the WP. Problems are never hidden: a phase report always states what failed and why.

## 4. Definition of Done (non-negotiable)
- [ ] `flutter analyze` reports **0 issues**
- [ ] `dart format --set-exit-if-changed lib test` is clean
- [ ] All tests pass; **budget and goal engine ≥ 90% line coverage**; parsers pass the full corpus
- [ ] Money is **integer paise only**, never `double`
- [ ] No personal financial data leaves the device (v1); nothing sensitive is logged
- [ ] Public APIs have dartdoc comments explaining *why*, not just *what*
- [ ] Independent code review: no blocking findings
- [ ] BLUEPRINT / ADR / CHANGELOG updated if behaviour or decisions changed
- [ ] Commit messages follow [`GIT_CONVENTIONS.md`](GIT_CONVENTIONS.md)

## 5. Code ownership
| Area | Owner |
|---|---|
| `app/lib/core/`, `app/lib/domain/{ledger,budget,goals}/` | Core Engine Dev |
| `app/lib/data/` | Data Dev |
| `app/lib/domain/capture/`, `app/lib/platform/`, `app/android/**/NotificationListener*` | Capture Dev + Platform |
| `app/lib/domain/persona/`, `app/lib/l10n/` | Persona Writer |
| `app/lib/features/<feature>/` | One UI Dev per feature folder |
| `app/test/` | QA (devs write unit tests for their own code; QA owns scenario and corpus tests) |
| `BLUEPRINT.md`, `docs/adr/`, contracts | Chief Architect only |

## 6. Documentation standards
- Every Dart library file starts with a `///` comment saying what it is responsible for.
- Every public class and method has dartdoc. Non-obvious money logic cites the BLUEPRINT section it implements (e.g. `// BLUEPRINT §4.2 stable daily allowance`).
- Significant technical decisions are recorded as ADRs in `docs/adr/`.
- Each feature folder has a short `README.md` once it holds more than a couple of files.
