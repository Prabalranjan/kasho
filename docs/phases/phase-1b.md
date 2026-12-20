# Phase 1B: Engine Hardening + Phase 1 Screens

**Status:** 🟡 In progress (started 2026-12-14). WP 1b-00…05 merged to `main`; **ratified by the CEO 2026-12-14** and installed on the S26 Ultra (setup completed on device).
**Goal:** close the engine gaps that could show a wrong hero number (backlog B-01…B-06), then build manual entry, goals, cash and home/purse v1 screens (BLUEPRINT §8).

## WP 1b-00: Engine hardening (before any UI)
| Item | What | Status | Branch / ADR |
|---|---|---|---|
| B-01 + B-06 | Cycle close, goal carry-over, leftover decision; deposits fill the reserve first | ✅ Reviewed (9 findings fixed), merged | `wp/1b-00-cycle-close`, ADR-0010 |
| B-02 | Salary attribution (early salary, small credit before salary) | ✅ Merged (6 reviews; final rule in BLUEPRINT §4.2) | `wp/1b-00-salary-attribution` |
| B-03 | Truth check across cycles (account balances at cycle start) | ✅ Merged | `wp/1b-00-truth-check` |
| B-04 | `releasedGoalSurplus` field on `CycleBudget` | ✅ Merged | `wp/1b-00-goal-events` |
| B-05 | Persona events: fixed cost exceeded, surplus released, reserve changed, goal unrealistic | ✅ Merged | `wp/1b-00-goal-events` |

## WP 1b-01: App core (no UI)
| Piece | What | Status |
|---|---|---|
| `lib/app/kasho_settings.dart` | Typed onboarding answers (salary day, expected salary, tracking start, first cycle paid?, purse voice) | ✅ Merged |
| `lib/app/budget_input_assembler.dart` | The one loader of `BudgetInput` (salaries, goal balances, carry-over, cycle-start balances) | ✅ Merged |
| `lib/app/home_controller.dart` | Refresh on open (close cycles, fix today's allowance, purse mood/line), add spend | ✅ Merged |
| `lib/app/kasho_services.dart` | Composition root | ✅ Merged |

Tests reproduce the golden ₹1,669 through the real database, the stable-allowance rule, the month-end close and leftover prompt, and early-salary loading.

## WP 1b-02: First screens
| Screen | What | Status |
|---|---|---|
| Setup (`features/onboarding/`) | Salary + salary day, "salary already arrived?", main bank balance, cash, monthly bills (fixed or min–max), monthly savings, purse voice/language | ✅ Merged |
| Home (`features/home/`) | Purse face by mood, purse line, safe to spend today, left/over today, days to salary, free this month, pending leftover card; refreshes on resume | ✅ Merged |
| Add spend (sheet) | Amount, where, paid-from account; purse reaction as a snackbar | ✅ Merged |
| Leftover choice (sheet) | Tap last month's leftover: into a goal that can still take money, or keep it for this month (D4) | ✅ Merged |
| Money in (same sheet) | Spend · Salary · Other money in. Pay is saved as `salary` (B-19), extras as `income` | ✅ Merged |
| Today list (home) | Today's entries newest first; swipe left to delete a mistake | ✅ Merged |

Setup logic lives in `lib/app/onboarding.dart` (tested: entering Persona A on salary day gives the golden ₹1,669). Setup part-way through a month budgets the rest of that month from the balances entered (plus the salary if it hasn't arrived), and skips bills already due; all setup writes are one transaction. Widget tests run the whole first-run flow. Engine Preview is no longer the start screen.
## WP 1b-06: Settings
| Piece | What | Status |
|---|---|---|
| Settings screen (gear on home) | Edit salary amount; add/edit/remove bills; add bank, cash or **credit card with amount owed**; purse voice and language | 🔍 Built |
| `FixedCost.activeFrom` (schema v3) | A bill added after its due date this month starts next month (B-18) | 🔍 Built |

**Not yet:** goals screen, transaction list/edit, salary/income entry. Purse art is emoji placeholders (open question 5).

### B-01 + B-06 delivered
- **Contracts:** `domain/budget/cycle_close.dart` (CycleClose, GoalCycleResult, leftover decisions, `resolveLeftover`, `defaultLeftoverDecision`); `BudgetInput.carriedOver`; `CycleBudget.carriedOver` and `extraGoalSaving`; `BudgetEngine.closeCycle`; `CycleCloseRepository`.
- **Engine:** `closeCycle` (releases a by-date envelope even when its deadline is the cycle's last day; ignores goals created after the cycle); deposit-fills-reserve rule; carried-over money in the free pool.
- **Service:** `CycleCloseService.catchUp(today)` closes every finished cycle in order and applies due leftover defaults between closes.
- **Data:** schema v2 + migration step 1→2; `DriftCycleCloseRepository` (in-order, gap-free, atomic); `balancesBefore` now reads closed-cycle summaries only.
- **Tests:** 409 passing (+33): engine close/deposit/leftover unit tests, repository tests, v1→v2 migration test, end-to-end Persona A Dec→May run on the real database. Engine `lib/domain/budget` line coverage 391/394, goals 100%.
- **Gate checks:** `flutter analyze` 0 issues; `dart format` clean.
- **Review (`/code-review high`):** 5 important + 1 pre-existing + 3 minor findings, all fixed with regression tests (or logged as B-18). After fixes: **419 tests**, `lib/domain/budget` 100% line coverage.

### Rulings (ADR-0010)
- Pending leftover counts for neither side until decided (≤ 2 days).
- Deficit carries over automatically; goals are never cut to cover overspending.
- Closed cycles are frozen; late edits → backlog B-16.

## Overnight plan (2026-12-15, autonomous, CEO asleep)
Follow `docs/design/ui-direction.md` §10 work packages in order; one review per WP; merge when findings are fixed; install on the S26 Ultra at the end.
1. UI-00 spike: add `flutter_animate 4.5.2`, `animations 3.0.0`, `lucide_icons_flutter 4.0.5`, bundle Inter (+ OFL.txt); prove they build.
2. UI-01/02 tokens + components (light/dark), motion helper honouring reduce-motion, haptics helper.
3. UI-03 purse drawn in code (8 moods, idle/blink/talk/celebrate).
4. UI-04 wheel picker (haptic ticks, Exact | Roughly) + amount keypad.
5. Engine/app: profile name + optional birthday; bill frequency monthly/quarterly/yearly with rough renewal (ADR-0011 sinking fund via system goals).
6. UI-05 companion onboarding; then home, add sheet, settings re-skin.
Stop and leave a status note if usage runs low; never merge with failing checks.

## WP 1b-UI-06: Premium pass
Status: 🔍 Built (branch `wp/1b-UI-06-premium`), for review. Design: `docs/design/ui-direction.md` v2.

| Item | What | Status |
|---|---|---|
| 1. No purse illustration | `features/purse/` removed; the persona is a serif italic voice line (`VoiceLine`), no bubble, emoji stripped at render (`voiceText`) | 🔍 Built |
| 2. One page per screen | Every setup step, the bill sheet, add entry and the settings sheets fit 360×740 and 412×915 with the keyboard open; the button is pinned above the keyboard; the voice line collapses and the title steps down (instant under Remove animations). Tests: `test/features/onboarding/one_page_test.dart`, `test/features/home/sheets_keyboard_test.dart` | 🔍 Built |
| 3. Review edit bug | Editing an answer from the review shows "Save" and returns to the review; Back returns too; the card follow-ups run first. Test: `review_edit_test.dart` | 🔍 Built |
| 4. Privacy mask | Amounts on home, the voice line and snackbars show `₹ ••••` (fixed width); hidden by default; eye toggle remembered (`KashoSettings.hideAmounts`); press and hold the hero to peek; "Hide amounts on open" in Settings | 🔍 Built |
| 5. Premium visual pass | v2 tokens (near-black + champagne, paper + bronze, follows the system), Inter + Inter Display Light + Instrument Serif, Lucide 300 icons, new component kit, home/setup/sheets/settings restyled; screenshot harness `test/screenshots/` (`KASHO_SHOTS=<dir>`) | 🔍 Built |
| 6. Reset Kasho | Settings → "Erase all data and start again" → sheet explaining what is erased → press and hold 1.6 s. Wipes every table (`KashoServices.eraseAll`), closes and deletes the file (`deleteKashoDatabase`), restarts setup on a fresh database without an app restart. Notification queue hook: `TODO(capture-lead)` (B-34). Test: `test/app/reset_test.dart` | 🔍 Built |

New backlog: B-31 to B-35 (renumbered from B-23…B-27 at integration; the capture WP keeps B-23…B-30).

## WP 1b-UI-07: Interactive home
Status: 🔍 Built (branch `wp/1b-UI-07-interactive-home`), for review. Design: `docs/design/ui-direction.md` v3. CEO rulings: BLUEPRINT decision log 2026-12-15.

| Item | What | Status |
|---|---|---|
| 1. One upright family | No italics anywhere; Inter + Inter Display only; Instrument Serif fonts and licence removed. Test: `theme_test.dart` | 🔍 Built |
| 2. Glass | `GlassSurface` (backdrop blur, translucent fill, hairline edge; tokens only), `GlassBackdrop` glow; one blur per card, none in list rows. Tests: `components_test.dart` (glass) | 🔍 Built |
| 3. Review on home | "To review" with a count badge: swipe right confirms, left ignores, tap changes type/account/bill (haptics). The review screen left Settings; the status/permissions stay. Home refreshes on every capture change. Test: `review_on_home_test.dart` | 🔍 Built |
| 4. Day selector + entries | 30-day strip (today first, no future); every counted entry of the day from any source (fixes captured spends counted but never listed), source mark, payee as title; line-item details (when, paid to / received from, type, account(s), source, status) with Change / ignore / delete; swipe left deletes a typed entry and ignores a captured one. Tests: `day_entries_test.dart`, `home_controller_test.dart` | 🔍 Built |
| 5. Reveal animation | Hero and "left today" count up from 0 on reveal, the spending bar fills (`KashoMotion.reveal`), light haptic; hiding is instant; instant under Remove animations. Test: `reveal_test.dart` | 🔍 Built |
| 6. Tappable + cards | Hero and "Free this month" → breakdown (engine figures only); bar → today; This week (tap a bar → that day), Bills due soon, Goals ("Surprise"), Accounts (→ that account's activity); empty cards hidden. Test: `home_cards_test.dart` | 🔍 Built |
| A. All activity | Every counted entry, paid or received, captured or typed, waiting ones marked; by day, newest first; All / Paid / Received + account dropdowns; rows open the details; mask applies. Test: `activity_test.dart` | 🔍 Built |
| B. Light mode + switch | Settings → Appearance System / Light / Dark (saved); all tokens cross-fade over `KashoMotion.theme`, instant under Remove animations; glass AA in both palettes; screenshot harness renders the new surfaces in both modes. Tests: `appearance_test.dart`, `theme_test.dart`, `widget_test.dart` | 🔍 Built |

New backlog: B-36 to B-40.

## WP 1d-02: Tester feedback, home and accounts
Status: 🔍 Built (branch `wp/1c-04-capture-visibility`, on top of 1c-04), for review. CEO rulings: BLUEPRINT decision log 2026-12-18. Design: ui-direction v6.

| Item | What | Tests |
|---|---|---|
| Hero | Spent and left at one size, % spent, four fuel colours, pop messages | `today_hero_test.dart`, `living_home_test.dart` |
| Accounts | Several spending accounts under one limit, balance line and picker, balance edit, other banks in setup, who paid in the day summary | `test/app/accounts_test.dart`, `accounts_ui_test.dart` |
| Bills | Yearly bills added, changed and deleted from the menu page | `side_menu_test.dart` |
| Settings | Search | `settings_screen_test.dart` |
| Categories | `lib/domain/categories/spend_categories.dart`, Menu → Spend categories | `spend_categories_test.dart`, `categories_page_test.dart` |

No schema change: switches, the chosen balance and payee categories are JSON in the encrypted settings table.
