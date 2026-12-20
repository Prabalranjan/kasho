# Git Conventions

## Branches
| Branch | Purpose | Who merges |
|---|---|---|
| `main` | Always builds, always passes the Definition of Done | Chief Architect only |
| `wp/<phase>-<nn>-<slug>` | One work package, e.g. `wp/1a-03-budget-engine` | Architect merges after review |
| `fix/<slug>` | Bug fix found in dogfooding or beta | Architect merges after review |
| `docs/<slug>` | Documentation-only change | Architect |

- Merge into `main` with `git merge --no-ff` so each work package stays visible in history.
- Never rewrite `main` history. Never force-push `main`.
- Delete a branch after merging.

## Commit messages
Format: [Conventional Commits](https://www.conventionalcommits.org/).

```
<type>(<scope>): <imperative summary, ≤ 72 chars>

<body: what changed and WHY; reference BLUEPRINT section / ADR / WP id>

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

| Type | Use for |
|---|---|
| `feat` | New user-facing behaviour |
| `fix` | Bug fix |
| `refactor` | Code change with no behaviour change |
| `test` | Adding or fixing tests only |
| `docs` | Documentation only |
| `build` | Build system, dependencies, Gradle, toolchain |
| `ci` | Automation pipelines |
| `chore` | Housekeeping (renames, ignores) |

Scopes: `core`, `ledger`, `budget`, `goals`, `capture`, `persona`, `data`, `ui`, `platform`, `l10n`, `docs`, `repo`.

Example:
```
feat(budget): compute stable daily allowance at start of day

Implements BLUEPRINT §4.2: allowance = remaining at day start ÷ days left,
fixed for the whole day so the number doesn't jump after every spend.
WP 1a-03.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

## Rules
- One logical change per commit. Don't mix refactors with features.
- Never commit secrets, keystores, `.env`, `local.properties`, build outputs or personal financial data (including raw notification samples; corpus files must be anonymised).
- `main` must pass `flutter analyze` and `flutter test` at every commit.
