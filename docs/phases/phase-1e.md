# Phase 1E: Manager briefs (2026-12-18)

Source: `docs/phases/phase-1e-architecture.md` (Architect). Read `CLAUDE.md` first, then **only your WP below** and the shared rules at the end.

**CEO, 2026-12-18: "Money is sacred: every rupee must be right."** No engine shortcuts, no rounding drift, no double counting. Every money assertion in a test is an exact `Money` (paise), never "greater than".

| WP | Owner | Branch / worktree | Merge order |
|---|---|---|---|
| 1e-T Money tests | Tester | `wp/1e-t-money-tests` | 1st |
| 1e-01 Money correctness | Dev A | `wp/1e-01-money` | 2nd |
| 1e-02 Security & your data | Dev B | `wp/1e-02-security` | 3rd (rebase on 1e-01) |
| 1e-03 Companion | Dev C | `wp/1e-03-companion` | 4th (rebase on 1e-02) |

Each WP merges only after: `check.sh` green, the Tester's money suite green on the branch, Manager acceptance against this file, Architect review + `/code-review high`.

---

## WP 1e-01 Money correctness (Dev A). Highest care.

**Goal:** every setup change re-prices today at once and says so, money moved between your own accounts in the first month is counted once, and a typed spend and its bank alert are never both counted.

### Read first
- `app/lib/app/home_controller.dart`: `setForSpending` (l. ~683, dartdoc still says "stays as it was this morning"), `correctBalance` (l. ~696, dartdoc says "from tomorrow"), `applyRaise` + `_limitWithMoneyInToday` (l. ~620–675, the 1d-06 re-price/raise pattern), `addSpend` (l. ~349), `_load` (l. ~797).
- `app/lib/app/bills_editor.dart` (l. 83, 100) and `app/lib/app/goals_editor.dart` (`_save`, l. 29): the existing `snapshots.forget(today())` pattern to copy.
- `app/lib/app/settings_controller.dart`: `addAccount` (l. ~93).
- `app/lib/app/budget_input_assembler.dart`: `load`, the `midCycleStart` / `openingFunds` block (l. ~63–95).
- `app/lib/app/kasho_settings.dart`: `spendingAccounts` / `setSpendingAccount` (l. ~270): pattern for a per-account JSON map.
- `app/lib/app/capture/capture_service.dart`: `process`, `_processOne`, `_merge`; `app/lib/domain/capture/deduplicator.dart` (`Deduplicator`, `DuplicateMatch`: capture-vs-capture today); `app/lib/domain/capture/fingerprint.dart` (`ReviewReason`, stored **by name**, so new values are safe); `app/lib/app/capture/capture_review_controller.dart` (`ReviewChoice`, `ReviewItem`).
- `app/lib/app/kasho_app.dart` `_setupDone` (l. ~303): the setup lump and the capture cut-off `setSince(DateTime.now())`.
- UI: `app/lib/features/home/side_menu.dart` l. ~355–375 (the "Today's limit is now ₹X (was ₹Y)" pop message to reuse), `app/lib/features/home/account_sheet.dart` (`EditAccountSheet`, `AccountEdit`), `app/lib/features/settings/settings_screen.dart` (`_addAccount`, `_AccountSheet`, l. ~734 and ~915–970), `app/lib/features/home/home_screen.dart` (`AddEntrySheet`, l. ~1153).
- Docs: `docs/adr/0005-stable-daily-allowance.md` (amendment), `docs/backlog.md` B-26, B-63, B-64.

### Files expected to change
`home_controller.dart`, `settings_controller.dart`, `budget_input_assembler.dart`, `kasho_settings.dart` (append only), `capture_service.dart`, `capture_review_controller.dart`, `fingerprint.dart` (append enum values), **new** `lib/domain/capture/typed_match.dart`, `account_sheet.dart`, `settings_screen.dart` (account sheet only), `home_screen.dart` (one call into the duplicate question), review copy (`lib/app/capture/ledger_copy.dart` or wherever review reasons get their text), ADR-0005, BLUEPRINT, backlog.

### Tasks
1. **Re-price on setup changes (B-64 closes).** In `SettingsController.addAccount`, `HomeController.setForSpending` (on **and** off), `HomeController.correctBalance` (both the opening-balance path and the card transfer path) and the account edit save path: call `snapshots.forget(today())` after the write, before `refresh()`. Do it in the controller, not the widget.
2. Make sure a re-price **never drops a raise already applied today**. `forget` wipes the raised snapshot from `applyRaise`. After forgetting, the new limit must still include today's money in, so build it with `_limitWithMoneyInToday` (or an equivalent) and save that. Bills and goals already have this gap: fix it in one shared helper (for example `HomeController.repriceToday()` returning `(before, after)`) and call it from `BillsEditor`/`GoalsEditor` too, so there is one way to re-price.
3. UI: each of those actions shows the existing pop message: "Today's limit is now ₹X (was ₹Y)", "Today's limit stays the same", or "Your daily limit changed" when amounts are hidden. Reuse the side-menu helper; if you move it to `lib/features/common/` keep the old call sites working.
4. Fix every dartdoc/comment that promises "from tomorrow" or "stays as it was this morning" for these actions. Amend ADR-0005 (spending never re-prices; setup changes re-price both ways; money in raises via Refresh only).
5. **B-63, first month counted twice.** Add `KashoSettings.firstMonthMovedIn()` → `Map<String, Money>` and `setFirstMonthMovedIn(accountId, Money)` (key `first_month_moved_in`, JSON accountId → paise). In `BudgetInputAssembler.load`, when `midCycleStart`, each spending account contributes `max(0, openingBalance − movedIn[id])` to `openingFunds`. Outside the first cycle the value is ignored.
6. Account add sheet (`_AccountSheet` in settings) and `EditAccountSheet`: shown **only** while today is inside the first cycle and the account is (or is being switched) on for daily spending: "Did any of this money come from your other accounts since you started Kasho?" with a rupee field, default ₹0, capped at the opening balance (reject higher; do not clip silently). Editable later on the account sheet; saving it re-prices today (task 1).
7. **B-26, pure matching** in new `lib/domain/capture/typed_match.dart` (no clock, no I/O, no Flutter): given a candidate and a list of transactions plus the set of already linked ids, return the match or null. Rule: same amount in paise, same `date`, both debits of spending type, not already linked, and if both have timestamps `|Δ| ≤ 3 h`. Ties: the closest timestamp, then the oldest id. Document the rule with a BLUEPRINT/ADR-0012 reference.
8. Captured → typed: in `CaptureService` (the place where a new captured spend is saved), if `typed_match` finds an unlinked typed spend, save the captured one as `needsReview` with new `ReviewReason.looksLikeTyped` (append to the enum) and copy "Looks like one you added by hand". Add `ReviewChoice`s **Same payment** (captured ignored, typed keeps counting, typed takes the payee if it had none, link stored) and **Different payment** (captured counts as a normal spend, link stored so it never asks again). Store the link without a schema change if possible (KashoSettings `typed_links` JSON or the existing fingerprint `transactionId`); if a schema change is unavoidable, follow the CLAUDE.md schema steps and tell the Architect.
9. Typed → captured: `HomeController.addSpend` gains a check: if a **counted** captured spend matches, it returns a "possible duplicate" result before saving, and the add sheet asks "Already added from your bank alert?" with **Add anyway** / **Don't add**. Keep the API additive (for example a new `checkDuplicate(...)` method, or an optional `force` flag on `addSpend`) so existing callers and tests compile unchanged.
10. Setup lump: captured spends dated on the tracking-start day with a timestamp **before setup finished** go to To review with new `ReviewReason.beforeSetup` ("Before you set up Kasho") instead of counting. Store the setup-finished moment (KashoSettings `setup_finished_at`, written in `_setupDone`). First check what `CaptureSettings.setSince` already filters (it cuts on the time the alert was **posted**; this rule is about the payment's own time) and cover only the gap.
11. Tests (below), BLUEPRINT log row, ADR-0005, backlog: close B-26, B-63, B-64; update B-26's "±30 min" to the ruled ±3 h.

### Acceptance criteria
- A-01…A-26 green, unchanged; Dec 5 ₹1,669, Dec 14 ₹943, Jan 5 ₹1,379 unchanged.
- Adding an account for daily spending mid-day: today's limit is replaced at once by `floorToRupee(remainingAtDayStart ÷ daysLeft)` computed with the new account, and the pop message shows both numbers. Switching it off brings back exactly the previous number (same day, nothing else changed).
- Spend ₹300 today, then add an account: today's spent stays ₹300 and left today = new limit − ₹300, exact.
- Income ₹2,000 today → Refresh (raise applied) → add an account: the new limit includes **both** the income and the account; it is never below the raised limit plus the account's share.
- `correctBalance` in the first month re-prices today at once in both directions; Undo restores the earlier limit exactly.
- B-63: Persona A mid-cycle setup, add a ₹10,000 account with ₹4,000 moved in → `openingFunds` rises by exactly ₹6,000 (600000 paise), not ₹10,000. Moved-in ₹12,000 on a ₹10,000 account is rejected. Moved-in set in the first cycle has no effect on the next cycle's `BudgetInput` (assert the Jan 5 cycle input equals the one without it).
- B-26: typed ₹250 at 13:00, captured ₹250 the same day at 15:30 → captured is `needsReview`/`looksLikeTyped`, today's spent ₹250 (not ₹500). "Same payment" → still ₹250, typed entry has the payee; the same alert again never asks. "Different payment" → ₹500. Captured at 16:30 (3 h 30 min) → counts directly, ₹500. Different day or ₹251 → no match.
- Typing ₹250 when a counted captured ₹250 exists within 3 h → the question appears; "Don't add" leaves spent unchanged; "Add anyway" adds ₹250.
- Captured spend on setup day timed before `setup_finished_at` → To review "Before you set up Kasho", not counted; one timed after → counts.

### Tests to add
- `app/test/domain/capture/typed_match_test.dart` (pure rule, boundaries: exactly 3 h matches, 3 h 1 min does not; ties).
- `app/test/app/reprice_today_test.dart` (add/switch/correct/edit account, bills/goals through the shared helper, raise kept).
- `app/test/app/first_month_moved_in_test.dart` (assembler, cap, first cycle only).
- `app/test/capture/typed_duplicates_test.dart` (both directions, setup lump).
- Widget: extend `app/test/features/settings/settings_screen_test.dart` and `app/test/features/home/accounts_ui_test.dart` for the moved-in field and the pop message.

### Top risks
1. **Undoing an applied raise or double-counting today's money in** when forgetting the snapshot. One shared re-price helper, tested with income + Refresh first.
2. **Hiding a real second payment** (two ₹250 coffees). Never drop silently: the captured one always goes to To review with a choice, and a link stops repeat questions.
3. **Contracts:** stay out of `budget_engine.dart`, `ledger.dart`, `repositories.dart`. If the link needs a repository method, ask the Architect first and say so in the commit.

---

## WP 1e-02 Security & your data (Dev B)

**Goal:** Kasho can be locked with the phone's fingerprint/PIN, hidden from recents, and the user can back up, restore and export their data without it ever leaving their control unencrypted (CSV excepted, with a warning).

### Read first
- `app/android/app/src/main/kotlin/com/kashoapp/kasho/MainActivity.kt` (all of it: `configureFlutterEngine` registers `CaptureChannel`/`Haptics`, `cleanUpFlutterEngine`, `onRequestPermissionsResult` → `NotifyPermission.answer`, `preferHighestRefreshRate`, `rebindListener`).
- `.../capture/CaptureChannel.kt` (channel pattern, `NotifyPermission` at l. ~231), `.../capture/SecureStore.kt`.
- `app/android/app/src/main/res/values/styles.xml` (`LaunchTheme`/`NormalTheme`, currently `Theme.Light.NoTitleBar`), `AndroidManifest.xml`.
- `app/lib/app/kasho_services.dart` (`KashoServices`, `eraseAll`), `app/lib/app/kasho_app.dart` (app stages, `_open`, `_setupDone`), `app/lib/app/kasho_settings.dart`, `app/lib/data/database/kasho_database.dart` (`latestSchemaVersion`, `_upgradeFrom`), `tables.dart`, `app/lib/data/security/database_key.dart`, `app/lib/app/capture/capture_module.dart` (`clearAll`).
- `app/lib/features/settings/settings_screen.dart` (categories `look` "Appearance & privacy" and `data` "Data", l. ~74; the erase dialog l. ~1094), `spend_alerts_section.dart` (pattern for a section in its own file), `app/lib/features/onboarding/companion/` (first setup screen).
- ADR-0003, ADR-0009; `pubspec.yaml`.

### Files expected to change
`MainActivity.kt` (base class, `FLAG_SECURE`, register one new channel), **new** `DocumentChannel.kt` (create/open document), `styles.xml` (AppCompat parent if `local_auth` needs it), `pubspec.yaml` (`local_auth`, `cryptography` **or** `pointycastle`), **new** `lib/app/security/app_lock.dart`, **new** `lib/app/backup/backup_service.dart`, `backup_crypto.dart`, `csv_export.dart`, **new** `lib/platform/document_bridge.dart`, **new** `lib/features/settings/lock_section.dart`, `data_section.dart`, **new** `lib/features/lock/lock_screen.dart`, `kasho_app.dart` (lock gate around the app, restore re-opens home), `kasho_settings.dart` (append `lockEnabled`), `settings_screen.dart` (two one-line insertions), the first setup screen (one "Restore from backup" link).

### Tasks
1. `MainActivity : FlutterFragmentActivity()`. Keep every existing override working. Switch `LaunchTheme`/`NormalTheme` to an AppCompat parent only if `local_auth`'s docs require it for your version; check the splash still looks the same.
2. **App lock**: `AppLock` (pure state + injectable clock) with off by default, lock on cold start, lock after **60 s** in background (`AppLifecycleState.paused` → `resumed`). `LockScreen`: purse + "Unlock"; nothing of home is built behind it (gate the widget tree, don't overlay). `local_auth` with `biometricOnly: false`. A failed or cancelled unlock stays locked.
3. `FLAG_SECURE` on while the lock is on, via a method on the new channel; off when turned off. Set it in `onCreate` too from a stored flag so recents never shows a frame on cold start.
4. Settings → Appearance & privacy → "Lock Kasho" toggle in `lock_section.dart`; turning it on authenticates once first (proves the device can unlock).
5. **DocumentChannel.kt**: `createDocument(name, mime, bytes)` via `ACTION_CREATE_DOCUMENT`, `openDocument(mimes)` via `ACTION_OPEN_DOCUMENT` returning bytes. Use the activity result API (FragmentActivity makes `registerForActivityResult` available). No storage permission.
6. **Backup format** (`backup_crypto.dart`, pure Dart): magic + format version + KDF params + 16-byte random salt + 12-byte random nonce + AES-256-GCM ciphertext/tag. Key = PBKDF2-HMAC-SHA256, **≥ 210,000** iterations (stored in the header; the constant is asserted in a test). Run the KDF in `Isolate.run` so the UI does not freeze. Plaintext = JSON: `{schemaVersion, createdAt, tables: {...every Drift table...}, settings: {...settings rows...}}`. **Excluded**: the database key, the capture queue key (Keystore), anything in `SecureStore`. Money stays integer paise in JSON.
7. **Back up now**: passphrase twice (≥ 8 chars, must match), file name `kasho-backup-YYYY-MM-DD.kasho`.
8. **Restore** (Settings → Data, after the existing erase confirmation; and a link on the first setup screen): pick file → passphrase → decrypt and fully parse **before** touching the database → replace every table in **one** transaction → rebuild `KashoServices`/home. Wrong passphrase, damaged or truncated file, or a newer schema than the app → error message, nothing changed. Older schema: map rows forward with the same steps as `_upgradeFrom` (simplest safe path: restore into a fresh database created at the backup's version, then open it normally so the migrations run; discuss with the Architect before coding if you choose another way).
9. **Export payments (CSV)**: columns `date,time,type,amount,account,payee,category,source`; amount as rupees with 2-decimal paise from `Money` (no `double`); category from payee answers; RFC 4180 quoting (payees contain commas). The sheet warns "This file is not encrypted".
10. Never log passphrases, file contents, row counts per account or amounts.
11. BLUEPRINT log row, new ADR (`docs/adr/0014-backup-format.md`: format, KDF, what is excluded), backlog updates.

### Acceptance criteria
- Round trip: Persona A data (accounts, Dec transactions, goals, bills, snapshots, cycle closes, settings) → backup → `eraseAll` → restore → every table equal row-for-row, and today's limit equal **to the paise** (Dec 14 ₹943 in the fixture case).
- Wrong passphrase → `BackupError.wrongPassphrase`, database byte-identical/row-identical to before. Truncated file (last 10 bytes cut) and a flipped byte → `BackupError.damaged`, nothing changed.
- The backup plaintext contains no database key or capture key (test searches the JSON for both).
- CSV: ₹1,234.50 exports as `1234.50`; a payee `Ravi, Kumar` is quoted; row count = transaction count.
- Lock on → cold start shows the lock screen only; 59 s in background → no lock; 61 s → lock. Lock off → no `FLAG_SECURE`, no lock.
- Release build compiles: `bash tool/locked.sh flutter build apk --release`; on the phone (installed with `adb install -r`): capture still works, notification permission result still arrives, refill vibration still works.

### Tests to add
`app/test/app/backup_crypto_test.dart`, `app/test/app/backup_round_trip_test.dart`, `app/test/app/csv_export_test.dart`, `app/test/app/app_lock_test.dart`, `app/test/features/settings/data_section_test.dart`, `app/test/features/lock/lock_screen_test.dart`. Platform channels faked in tests.

### Top risks
1. **`FlutterFragmentActivity` migration breaks capture, the permission result, Haptics or the theme.** Change the base class first, in its own commit, and check it on a release build and on the phone before building on it.
2. **Restore that half-applies or loses money** (partial write, older schema, settings keys missed). Parse and validate everything before the transaction; one transaction; round-trip test to the paise.
3. **Crypto mistakes**: nonce reuse, key in the file, KDF on the UI thread, weak iteration count. Random salt and nonce every backup, header-stored params, isolate, tests for each.

---

## WP 1e-03 Companion (Dev C)

**Goal:** the user can see each month's story with numbers that add up to the paise, sees a gentle streak, gets optional morning/night reminders with exactly home's numbers, and can fix a typed entry.

### Read first
- `app/lib/domain/budget/budget_engine.dart` (`cycleBudget`, `dayStatus`), `cycle_close.dart`, `cycle_close_service.dart` (`catchUp`), `app/lib/domain/repositories.dart` (`CycleCloseRepository.latest/pending/decide/carriedInto`, `DailySnapshotRepository.allowanceFor`).
- `app/lib/app/home_controller.dart`: `_load` (l. ~797, the exact home computation incl. `closeService.catchUp`), `pastDay`, `entriesOn`, `leftoverGoals`/`decideLeftover`, `addSpend`/`addIncome`/`deleteEntry`/`restoreEntry`.
- `app/lib/app/plan/plan_controller.dart` `load` (the "compute today like home" pattern), `app/lib/app/budget_input_assembler.dart` `load`.
- `app/lib/domain/persona/streak_tracker.dart` (`DayRecord`, `StreakSummary`, `StreakTracker.evaluate`) + `test/domain/persona/streak_tracker_test.dart`; `companion_lines.dart`, `message_bank.dart`.
- `app/lib/main.dart` (`captureInBackground` entry point), `app/lib/app/background_capture.dart` (`runBackgroundCapture`), `.../capture/BackgroundCapture.kt` (headless engine), `.../capture/SpendNotifier.kt` (channel + `post(title, text, publicText)`), `app/lib/app/alerts/alert_service.dart`, `app/lib/features/settings/spend_alerts_section.dart` (permission pattern).
- `app/lib/features/home/home_screen.dart` (`AddEntrySheet` l. ~1153, leftover card l. ~520), `home_sheets.dart` (`EntryDetailSheet` l. ~167, the Change/Delete buttons l. ~200), `side_menu.dart`, `app/lib/domain/categories/spend_categories.dart`.

### Files expected to change
**New** `lib/features/summary/` (`month_review_screen.dart`, `month_review_controller.dart` in `lib/app/summary/`), **new** `lib/domain/summary/month_review.dart` (pure reconciliation), `side_menu.dart` (one menu row), `home_screen.dart` (leftover card "See your month"; `AddEntrySheet` gets an optional `initial` entry), `home_sheets.dart` (Change on typed entries), `home_controller.dart` (append `editEntry` and the streak field; no edits to 1e-01's methods), `today_hero.dart` or `plan_chip.dart` (streak line), **new** `lib/app/reminders/reminder_service.dart`, **new** `lib/features/settings/reminders_section.dart`, `settings_screen.dart` (one insertion), `main.dart` (new `@pragma('vm:entry-point') reminderInBackground`), **new** `ReminderScheduler.kt`, `ReminderReceiver.kt`, `SpendNotifier.kt` (second channel "Daily reminders"), `MainActivity.kt` (register one channel), `AndroidManifest.xml` (receivers, `RECEIVE_BOOT_COMPLETED`), `kasho_settings.dart` (append reminder settings), message bank (EN + Hinglish lines).

### Tasks
1. **Month in review (pure first).** `lib/domain/summary/month_review.dart`: from a `BudgetInput`, the engine result and the cycle's transactions, build `MonthReview { moneyIn, bills, goalsSetAside, spent, spentByCategory, left, daysWithinLimit, bestDay, toughestDay }` with the invariant **`moneyIn − bills − goalsSetAside − spent == left` to the paise**, and `left` equal to the engine's / `CycleClose` leftover for closed cycles. If the equation needs another term (carry-over, opening funds, card opening liability), show it as its own line; never fudge.
2. Controller loads the current cycle (to today) and each closed cycle. If listing all closed cycles needs a new `CycleCloseRepository` method, that is a **contract change**: ask the Architect, state the OK in the commit.
3. Screen: cycle picker, the equation line, categories (payee answers, then "Other"), days within limit, best/toughest day. Menu → "Month in review"; the month-end leftover card gets "See your month" opening the just-closed cycle. Respect amount privacy (`amount_privacy.dart`) and surprise goals (`publicName`, D13).
4. **Streaks.** For each past day in tracking: limit = the saved snapshot (`allowanceFor(day)`); within = that day's spent ≤ limit. Days with no snapshot (app not opened) are **skipped**: they neither count nor break (Manager ruling; log it). Feed `StreakTracker.evaluate`; show "N days within your limit" from N ≥ 2, quietly (under the plan chip or in the companion line rotation). A broken streak shows nothing. With a user plan, use the plan's daily figure for days it applied (same as `HomeSnapshot.limitDay`).
5. **Reminders, Dart side.** `ReminderService.compute(kind)` uses exactly home's path (`catchUp`, `BudgetInputAssembler.load`, snapshot `saveIfAbsent` the way `_load` does, plan via `PlanController`) so the morning reminder can be the day's first computation and fixes today's snapshot. Better: extract the shared "today's numbers" function from `_load` rather than copying it; keep that extraction small and additive. Morning: "Today you can spend ₹X". Night: "Today you spent ₹Y of ₹X". `publicText` without amounts. Hidden-amounts setting on → no amounts at all.
6. **Reminders, Android.** `ReminderScheduler.kt`: `AlarmManager.setAndAllowWhileIdle` (inexact, no exact-alarm permission), re-armed after each fire and on `BOOT_COMPLETED`/`MY_PACKAGE_REPLACED`. `ReminderReceiver` starts a headless engine on `reminderInBackground` like `BackgroundCapture` (copy its engine lifecycle, `goAsync`, finish/destroy). If a capture run holds the database, wait/serialise; never open two writers.
7. Settings → "Reminders" in `reminders_section.dart`: off by default; turning on asks notification permission like Spend alerts; morning 8:30 and night 21:30 editable with the existing wheel inputs.
8. **Edit a typed entry (B-36).** `EntryDetailSheet` shows **Change** for typed spends and incomes (not captured, not salary/transfer). Opens `AddEntrySheet(initial: entry)` with amount, account, payee, date/time. `HomeController.editEntry(old, updated)` upserts the same id, keeps `source: manual`, does **not** forget today's snapshot (spending rule), and returns an undo that restores the old row exactly. A change to a past day flows into following days through the normal engine.
9. Tests, BLUEPRINT row, close B-36, add backlog items for anything left (Tamlish/Tenglish reminder lines, etc.).

### Acceptance criteria
- Month in review for Persona A's closed Dec cycle: `left` equals `CycleClose.leftover` for that cycle exactly, and the equation holds to the paise; the current cycle's `spent` equals the sum of the cycle's spending transactions shown in Activity.
- Category totals sum exactly to `spent` (Other absorbs the rest).
- Streak: limits ₹1,000/₹1,000/(no snapshot)/₹1,000 with spends ₹900/₹1,000/₹5,000/₹999 → streak 3 (exactly at limit counts; the unsnapshotted day is skipped). A day at ₹1,001 → no line.
- Reminder on Dec 14 for Persona A with no app open that day: morning shows ₹943, and opening home afterwards shows ₹943 (snapshot fixed once, not twice). Night after ₹300 spent: "Today you spent ₹300 of ₹943".
- Editing a typed ₹500 spend today to ₹350: today's limit unchanged, left today rises by exactly ₹150; Undo gives back ₹500 and the original left. Editing yesterday's spend from ₹500 to ₹200: yesterday's fixed limit unchanged; today's limit computed tomorrow reflects +₹300 in remaining money.
- Reminders off by default; no alarm is scheduled until turned on; after reboot the alarm is re-armed.

### Tests to add
`app/test/domain/summary/month_review_test.dart`, `app/test/app/month_review_controller_test.dart`, `app/test/features/summary/month_review_screen_test.dart`, `app/test/app/streak_on_home_test.dart`, `app/test/app/reminder_service_test.dart`, `app/test/app/edit_entry_test.dart`, `app/test/features/home/edit_entry_sheet_test.dart`, `app/test/features/settings/reminders_section_test.dart`.

### Top risks
1. **Month in review not reconciling with the engine** (opening funds, carry-over, card liability, goal spending). Reconcile from the engine's own numbers, assert the equation in tests for closed and open cycles.
2. **Reminder fixes a different snapshot than home would**, or races a background capture on the encrypted database. One shared "today's numbers" path; serialise headless runs.
3. **Three WPs editing `home_screen.dart`/`home_controller.dart`/`MainActivity.kt`.** You merge last: rebase on 1e-02, keep your edits as new methods and new files.

---

## WP 1e-T Money tester (Tester)

**Goal:** an independent end-to-end money suite over the real database that proves every rupee, then a mismatch report for each WP branch.

### Read first
`app/test/app/home_controller_test.dart` (setup: `KashoServices(openTestDatabase())`, `services.home(...)` with injected `today`/`now`), `app/test/data/support/fixtures.dart` (`openTestDatabase`), `app/test/fixtures/persona_a.dart` (`PersonaA` dates/ids, `PersonaALedger`), `app/test/scenarios/persona_a_test.dart`, `app/lib/app/home_controller.dart` (public API), `app/lib/app/settings_controller.dart`, `bills_editor.dart`, `goals_editor.dart`, `plan/plan_controller.dart`, `lib/domain/budget/default_budget_engine.dart` (rounding: `floorDiv` then `floorToRupee`), BLUEPRINT §4 and §6.

### Files
Only **new** `app/test/scenarios/money_flows_test.dart` (helpers in `app/test/scenarios/money_flows_support.dart` if needed). **Never change `lib/`.**

### Tasks
1. One `group` per flow, each with exact `Money` expectations (`Money.rupees`/paise), derived by hand in a comment above each `expect` (the derivation is the review artefact):
   mid-month setup with balances; spends across accounts and cash; a credit-card spend; delete and undo; income → raise offer → `applyRaise`; refund; own transfer (no effect on limit or spent); bill add/change/remove (today re-priced, delta as the engine defines it); goal add/remove; plan set; day rollover (tomorrow = `floorToRupee(remaining ÷ daysLeft)`); cycle close with each leftover choice; the three golden numbers (Dec 5 ₹1,669, Dec 14 ₹943, Jan 5 ₹1,379) through the controller, not only the engine.
2. Run on `main` through the lock: `bash tool/check.sh test/scenarios/money_flows_test.dart`. Anything red on `main` is a real bug: report it, mark the test `skip: 'B-xx'` with a new backlog id so `main` stays green, and tell the Manager.
3. Add flows for the new behaviour as each WP lands (account add re-prices, B-63, B-26, restore round trip, edit entry, reminder numbers) on your branch, run them against each WP branch, and report **every** mismatch as `flow · expected ₹X (paise) · actual ₹Y · branch@commit`.

### Acceptance criteria
- Suite green on `main` (or skipped with backlog ids), no `greaterThan`/`closeTo` on money, every flow uses the real database.
- One report per WP branch to the Manager before that WP merges.

### Top risks
1. Writing expectations by reading the code's output instead of deriving them by hand. Always derive first.
2. Clock leaks: inject `today`/`now`; never use `DateTime.now()`.
3. Test speed on the 8 GB laptop: one database per group, not per test, where state allows.

---

## Shared files: who owns what

Rule: **add, don't rewrite.** New behaviour goes in a new file or a new method; existing lines in a shared file change only when your WP owns them. Keep each insertion in a shared file to a few lines (an import + a call). Do not reformat or reorder code you don't own (run `dart format` on your new files and the lines you touched only). Later merges rebase on earlier ones and resolve their own conflicts.

| File | Owner of existing code | Others may only |
|---|---|---|
| `lib/app/home_controller.dart` | 1e-01 (`setForSpending`, `correctBalance`, `addSpend`, `applyRaise`, the re-price helper) | 1e-03: append `editEntry` and a streak field in `_load`/`HomeSnapshot` (new named param with default) |
| `lib/features/settings/settings_screen.dart` | 1e-01 (`_addAccount`, `_AccountSheet`) | 1e-02: one row each in `look` and `data` pointing at `lock_section.dart` / `data_section.dart`; 1e-03: one row for `reminders_section.dart` |
| `lib/features/home/home_screen.dart` | 1e-03 (`AddEntrySheet` `initial`, leftover card) | 1e-01: one call to the duplicate question at the add-spend save point |
| `lib/main.dart` | 1e-03 (`reminderInBackground`) | 1e-02: no edits expected (lock gate goes in `kasho_app.dart`) |
| `lib/app/kasho_app.dart` | 1e-02 (lock gate, restore re-open) | 1e-01: write `setup_finished_at` in `_setupDone` (one line) |
| `MainActivity.kt` | 1e-02 (base class, `FLAG_SECURE`, `DocumentChannel`) | 1e-03: one line registering the reminder channel in `configureFlutterEngine` |
| `AndroidManifest.xml` | 1e-03 (receivers, boot permission) | 1e-02: only what `local_auth` needs |
| `lib/app/kasho_settings.dart` | nobody | each WP appends its keys/methods in its own block at the end, headed `// WP 1e-0x` |
| `pubspec.yaml` | 1e-02 (`local_auth`, crypto package) | others: no new packages without the Architect's OK |
| `BLUEPRINT.md` log, `docs/backlog.md` | everyone | append rows only; on conflict keep both rows |
| ADR-0005 | 1e-01 | none |

## Definition of done (every WP)
1. `bash tool/check.sh` green, run from `app/` (it takes the build lock; never run `flutter`/`dart`/Gradle directly, never two builds at once). Engine ≥ 90% line coverage.
2. A-01…A-26 and the three golden numbers unchanged.
3. Dartdoc on every new public API, citing the BLUEPRINT section or ADR.
4. A BLUEPRINT decision-log row; backlog items closed (B-26, B-63, B-64 / B-36) or added.
5. No personal data, amounts, passphrases or file contents in logs.
6. Conventional Commits on the WP branch, author `Gowtham <317418086+rvgowtham23-cell@users.noreply.github.com>`, every message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Contract changes name the Architect's OK in the commit.
7. Tester's money suite green on the branch; Manager acceptance; Architect review + `/code-review high` with no blocking findings. Then merge to `main` with `--no-ff`. Never push or force-push `main`.
8. Phone installs only with `adb install -r` (never `flutter install`).
