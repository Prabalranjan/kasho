# Kasho (formerly "Batua"): Product & Technical Blueprint

> Single source of truth for the project. Every decision, open question and thread lives here.
> Last updated: 2026-12-13 · Role: Claude = senior technical architect · Owner: the CEO

---

## 0. Context & Constraints (why this project, why this way)

| Item | Detail |
|---|---|
| Owner | Full-time IT employee. Can be hands-on during build; afterwards wants mostly **monitoring** only. |
| Budget | **₹0 beyond Claude Pro**, except unavoidable: Google Play dev account **$25 one-time** (only at publish). |
| Equipment | Personal laptop (i5-10300H, **8 GB RAM**, 1 TB SSD: C 72 GB free, D 205 GB free, GTX 1650 Ti, Win 11). Personal Claude subscription. |
| Test phone | Samsung Galaxy **S26 Ultra** (Android, One UI). |
| Strategy | Market-driven and **dynamic**: re-check trends regularly, pivot or kill what doesn't work. |
| ✅ Employment | CEO checked employment contract on 2026-12-14: **no moonlighting/IP issues**. |

### How we got here (decision trail)
1. Explored: micro-SaaS, local websites, digital products, AI services, content/YouTube.
2. Freelancing rejected: needs daily client availability, which doesn't fit the owner's job.
3. Market check (Dec 2026): spreadsheet templates rising; Notion/planners cooling; **ad-supported tool sites rejected** (AI search cut small-site traffic about 60%).
4. Owner proposed **expense tracker app** → researched competitors → chose app with a distinct angle (below).
5. Fallback kept alive: **Google Sheets "Safe-to-Spend Planner"** (Sheet + Google Form + Apps Script Gmail bank-alert import). Zero cost; can validate demand or become a companion product.

---

## 1. Market Research Summary

| App | Tracking | Model |
|---|---|---|
| axio (ex-Walnut) | Bank SMS (likely pre-2019 grandfathered) | Free; earns from loans/Pay Later |
| Fold | RBI Account Aggregator | Free + ads; Plus ₹999/yr or ₹349/mo |
| Money Manager (Realbyte) | Manual | 1 Cr+ downloads, 4.6★; ~₹1,799/yr iOS |
| Expanager | SMS + notifications | ₹30/mo, ₹300/yr, ₹850 lifetime |
| Easy Hisab | Manual + auto | ₹99/mo, ₹899/yr |
| Others | CRED, INDmoney, Money View, ET Money | Free, financial-product revenue |

**Hard technical/regulatory facts**
- **SMS permission is effectively blocked** on Google Play for non-default-SMS apps; expense tracking is not an allowed exception.
- **Account Aggregator** access needs an RBI-regulated entity (AA needs ₹2 Cr NOF). Not possible for us.
- **Notification reading (NotificationListenerService) is the viable path** (Android only). iOS cannot do this.

**Our differentiation**
1. **Safe-to-spend-today** as the hero number (not a spending history).
2. **Talking purse** with personality and moods: emotional, habit-forming.
3. **Multiple goals**, goal-aware budget, and **shared goals** (friends/couples/family).
4. **Privacy-first**: personal finance data never leaves the phone.
5. **Cash-first support** (cash wallet, physical goal jars).
6. Indian context: salary-cycle months, UPI, Hinglish → regional languages.

---

## 2. Product Concept

**One line:** *"Tell me how much I can spend today and still hit all my goals."*

**Soul of the app:** "If a purse had a mouth." The app is a companion character, not a calculator. People open it because it makes them feel good and in control, **never guilt or shame**.

---

## 3. Product Decisions (locked)

| # | Topic | Decision | Rationale |
|---|---|---|---|
| D1 | Income | Fixed salary default + "extra income" events (bonus, freelance, gift, refund). Purse asks where extras go. | Simple for salaried users; doesn't break for others; engaging moment. |
| D2 | Credit cards | Count spending **on swipe day**. Bill payment = **Transfer** (not counted twice). Track bill due separately. | Honest; prevents hidden debt. |
| D3 | Auto-tracked txns | **Auto-add** + notification reaction + daily swipe-review of uncertain items. Learns merchant → category from corrections. | Confirm-every-time causes churn. |
| D4 | Month-end leftover | Purse asks: goal / carry over / split. Default after ~2 days → top-priority goal. | Reward moment; user stays in control. |
| D5 | Cash | Separate Cash account with quick +/−. ATM withdrawal auto-detected = Transfer bank→cash. Weekly "count your cash" reconciliation. | Some users still use cash; cash drifts. |
| D6 | Goals | Unlimited goals: fixed (₹X by date), recurring (₹X/month), open (leftovers). Priority order. App computes monthly reserve; suggests deadline changes if unrealistic. | App shapes itself to the user's own plans. |
| D7 | Shared goals | Friends/couple/family goals via invite link; equal/custom/% split; progress board; playful nudges; trip expense split + settle-up. **App never holds money.** | Viral growth loop; no RBI licensing. |
| D8 | Personality | Default **friendly-funny, slightly sassy**; switchable to sweet / calm. | Shareable and memorable. |
| D9 | Language | English + Hinglish at launch; architecture ready for Telugu, Tamil, Hindi. | Emotional connection; few competitors do it. |
| D10 | Platform | **Android first.** iOS deferred (no notification access, needs Mac + $99/yr). | Feasibility + cost. |
| D11 | Privacy | All personal data on device. Only shared-goal data syncs (v2). | Trust + no server costs + less liability. |
| D13 | Surprise mode | **v1 feature.** Any goal can be marked "surprise": its name/details are hidden behind 🎁 on the home screen, in notifications, the review list and (later) widgets. Shown in full only inside the goal's own screen after app unlock. | Protects gift surprises; emotional and shareable; cheap to build. CEO approved 2026-12-14. |
| D12 | Name | **Kasho** (cash + "o", Gen Z), **LOCKED by CEO 2026-12-14**. Package `com.kashoapp.kasho`. Pre-launch gate: IP India trademark search + direct Play Store search. Known near-matches: Kashoo (US business accounting app), KASHU (US payments TM). | No app named Kasho found; different market from Kashoo. |

---

## 4. Money Model: "Every rupee has a job"

The app **never moves real money.** It labels money with virtual envelopes.

```
Total money (all banks + wallets + cash)
├── Fixed costs (rent, EMI, SIP, bills, subscriptions, CC bill due)
├── Goal reserves (per goal)
└── Free to spend  → drives safe-to-spend
```

**Truth check (continuous):** total real money ≥ fixed costs due + goal reserves. If violated, the purse warns ("you've dipped into Goa money").

### 4.1 Transaction types
| Type | Examples | Effect on free-to-spend |
|---|---|---|
| Spend | UPI, card, cash spending | − |
| Salary | The pay that funds a cycle | Replaces the expected salary; funds the earliest unpaid cycle from its own (an early one funds the next cycle) |
| Income | Bonus, cashback, cash received | + on top of salary (extras prompt allocation) |
| Refund / reversal | Amazon return, failed UPI | Undoes a spend (not income) |
| Transfer | ATM, own-account moves, CC bill payment, goal-account deposit | 0 |
| Goal saving | Reserve or real deposit to goal | Free → goal |
| Goal spending | Buying the goal item, trip costs | From goal, **not** daily budget |
| Lent / borrowed | "Gave Ravi ₹500" | Tracked separately + reminder |

### 4.2 Calculations
- **Cycle** = salary date → next salary date (configurable; calendar month fallback). **Salary attribution** (B-02): a salary funds **the next cycle** when its own cycle is already paid (salary dated earlier in that cycle ≥ a quarter of the expected salary); otherwise **its own cycle**. Local by design: a salary moves at most one cycle and never shifts the ones after it. So late pay (even on the 29th) stays; an early salary or festival advance funds the next cycle; a ₹1 test credit doesn't count as pay; a reversal goes with the latest credit but never into an earlier (closed) cycle. **Income** = salary credits − reversals; the expected salary stands in only until pay arrives, or while the only money is a small early advance (under half), so reversals always lower income and unpaid months show real pay. Derived on every read, never stored. Onboarding asks whether the first cycle's salary already arrived. Extra income adds to the salary and never stands in for it.
- **Goal monthly reserve** = (target − saved) ÷ cycles left until deadline. Recurring goals = fixed amount.
- **Free pool** = cycle income − fixed costs − goal reserves.
- **Remaining** = free pool − spends this cycle + refunds.
- **Today's allowance** = computed **once at start of day** = remaining_at_day_start ÷ days_left (incl. today). Stays stable within the day.
- **Left today** = today's allowance − today's spends. Overspend reduces future days; underspend raises them.
- **Shortfall rule:** if money can't cover all reserves, fund goals in **priority order**, then mark the rest *underfunded* and offer catch-up or a new deadline.
- Money stored as **integer paise** (never floating point).
- **Variable fixed costs** (e.g. home-loan EMI ₹7–11k): reserve the **maximum** at cycle start; when the actual debit arrives, match it to the fixed cost (not a Spend) and **release the surplus** to free-to-spend. A debit above the max reduces free-to-spend by the excess.
- **Recurring debits** (EMI, subscriptions) that match a fixed cost are consumed from that reserve and are never counted as Spends.
- **Mid-cycle goals:** a goal created mid-cycle reserves from the *remaining* free money immediately; the allowance is recomputed from the next day start (or immediately if the user confirms).
- **Cycle close** (ADR-0010): when a cycle ends, the app freezes a summary of each goal's progress; the next cycle's goal balances and carried-over money come from it. **A real deposit to a goal fills that cycle's reserve first**; only the part beyond the reserve moves free money into the goal. A **leftover** waits for the user's choice (goal / carry over / split; default after 2 days → top-priority goal); an **overspent** cycle carries its deficit into the next cycle and never cuts goals.
- **Range goals** (e.g. trip ₹10–14k): reserve the max; after the deadline, release the unused part (purse asks where it goes); overflow comes out of free-to-spend.
- **Opening liability:** at install, any outstanding credit-card balance is entered once as a liability for cycle 1 (those swipes were never counted). After that, CC bill payments are always Transfers.

### 4.3 Scenarios
1. **Daily use:** salary → auto-reserve → free pool. Each spend updates allowance. Own-account transfers ignored.
2. **Individual goal:** virtual reserve (default) or real separation (detect transfer to savings/RD). Spending on the goal item asks "pay from goal?"
3. **Group/couple goal:** each member's share = a goal in their own app; only progress numbers sync. Optional real pool: organiser's app shows money **held for group** (not spendable). Trip spending = goal spending + splits + settle-up.
4. **Cash-only:** Cash is the only account; manual +/−; goals = physical jars/envelopes; weekly reconciliation.
5. **Mixed:** all accounts roll into one total and one safe-to-spend.

### 4.4 Edge cases
Failed/reversed UPI · refunds · duplicate notifications (same txn from SMS + bank app + UPI app) · bills split with friends (only your share counts) · own-account transfers · CC bill payment · ATM withdrawals · salary arriving early/late.

---

## 5. The Purse Persona

**Mood states** (driven by budget state + events): Happy/full · Nervous · Dizzy/thin (overspent) · Excited (payday) · Celebrating (goal) · Proud (zero-spend day) · Missing you (inactive) · Low cash.

**Touchpoints**
- Instant reaction to each auto-tracked transaction.
- Morning: "You can spend ₹870 today." Night: daily recap.
- Streaks (days under budget, zero-spend days, no-food-delivery days).
- Goal progress messages; honest trade-offs ("that pushed Goa back 4 days, worth it?").
- Month-end leftover ceremony.
- Group nudges (playful, never shaming).

**Rules:** never shame, never fear-based; quiet hours; user controls notification frequency. Message templates per personality × language.

---

## 6. Feature Roadmap

### v1: MVP (solo)
1. Onboarding: salary amount/date, fixed costs, first goal, accounts, personality.
2. Home: purse character + safe-to-spend-today + cycle progress + goal status.
3. Accounts: multiple banks, credit cards, cash.
4. Manual add (fast: amount → category → done), cash +/−.
5. Multiple goals with priority, reserve calculation, goal spending; goal types: recurring, fixed-by-date (multi-cycle), range amounts, mid-cycle creation; **Surprise mode** (D13).
6. **Auto-tracking via notification listener** (bank apps, SMS-app notifications, GPay/PhonePe/Paytm), with dedup + daily review list.
7. Categories with merchant learning.
8. Monthly summary + month-end leftover flow.
9. Morning/night notifications; streaks.
10. App lock (biometric) + encrypted local DB; manual export/backup.

### v2
Shared goals (Firebase) · trip expense splitting + settle-up · category budgets & smart alerts · subscription detector · weekly report · home-screen widget · Google Drive backup · more languages · bill reminders · long-range goals.

### Later
Family budgets · remote-updatable parser rules · iOS (manual + shared goals only) · optional Sheets companion product.

---

## 7. Technical Architecture

### 7.1 Stack
| Layer | Choice | Why |
|---|---|---|
| App framework | **Flutter (Dart)** | One codebase; iOS possible later; fast UI iteration |
| Native bridge | **Kotlin** platform channel for NotificationListenerService | Not available in pure Dart |
| Local DB | **Drift (SQLite)**, encrypted (SQLCipher) | Relational ledger, migrations, queries for reports |
| State management | **Riverpod** | Testable, scalable |
| Background jobs | WorkManager | Morning/night messages, daily allowance roll-over |
| Notifications | flutter_local_notifications | Purse messages |
| Security | local_auth (biometric app lock) | Sensitive data |
| i18n | Flutter ARB files | English/Hinglish → regional |
| v2 sync | Firebase Auth + Firestore (free Spark tier), strict security rules | Shared goals only |
| Dev setup | VS Code + Flutter SDK + Android cmdline-tools on **D:\dev**, **physical phone, no emulator** | 8 GB RAM constraint |

### 7.2 Module layout
```
lib/
  core/        money (paise), dates/cycles, result types
  data/        Drift DB, tables, repositories
  domain/
    ledger/    accounts, transactions, transaction types
    budget/    cycle engine, safe-to-spend, reserves, shortfall rules   ← pure Dart, heavily unit-tested
    goals/     goal types, priority allocation, deadline suggestions
    capture/   notification parsers, dedup, merchant→category learning
    persona/   mood state machine, message selection, streaks
  features/    UI screens (home, add, accounts, goals, review, summary, settings, onboarding)
  platform/    Kotlin bridge: notification listener
android/       Kotlin NotificationListenerService
test/          engine tests + parser corpus (real anonymised notification samples)
```

### 7.3 Data model (v1 core)
- **Account**(id, name, type: bank/credit_card/cash/wallet, opening_balance, bill_day, due_day)
- **Transaction**(id, account_id, amount_paise, direction, type, category_id, merchant, timestamp, source: manual/notification, raw_text_hash, goal_id?, transfer_pair_id?, status: confirmed/needs_review)
- **Category**(id, name, icon) · **MerchantRule**(pattern → category_id, learned_from_user)
- **FixedCost**(id, name, amount, day_of_cycle, account_id)
- **Goal**(id, name, kind: fixed/recurring/open, target_min, target_max, deadline, priority, saving_style: virtual/real, is_surprise, shared_goal_id?)
- **GoalCycleEntry**(cycle_start, goal_id, saved_before, credited, spent, released): written at cycle close (ADR-0010)
- **CycleClose**(cycle_start, cycle_end, closed_on, leftover, leftover_goal_id, leftover_to_goal, carried_over, decided_on) (ADR-0010)
- **DailySnapshot**(date, allowance_paise, spent_paise): stable daily allowance
- **PersonaState**(mood, streaks, last_seen)

### 7.4 Auto-capture pipeline
```
Android notification → Kotlin listener (filter by allow-listed packages)
  → pass to Dart → parser registry (per bank/app regex templates)
  → normalise {amount, direction, account hint, merchant, time, ref no.}
  → dedup (UPI ref no.; else amount + ±3 min window + account)
  → classify type (spend/transfer/refund/income) + category (merchant rules)
  → save (confirmed or needs_review) → recompute budget → purse reaction
```
Risks handled: Samsung battery optimisation (guide user to exempt app), listener disabled (detect + prompt), unknown formats (needs_review + "teach me" flow), privacy (raw text processed on-device, never stored in full).
Design detail (queue encryption, dedup rules, confidence, learning): **ADR-0012**; code in `app/lib/domain/capture/`, `app/lib/app/capture/`, `app/android/.../capture/`.

### 7.5 Compliance & store
- Play Store: prominent disclosure + consent for notification access; Data Safety form; privacy policy (also required under India's **DPDP Act 2023**).
- New personal dev account: **closed test, 12 testers × 14 days** before production.
- App does not hold or move money → no RBI licensing needed.

### 7.6 Quality
- Budget engine and parsers are pure Dart with high unit-test coverage (money bugs destroy trust).
- Parser test corpus from the owner's own real notifications (anonymised).
- Git from day one.

---

## 8. Delivery Plan

| Phase | What | Cost | Owner effort |
|---|---|---|---|
| 0 | Dev environment setup; phone USB debugging | ₹0 | 1 session |
| 1A | Core engine (done) | ₹0 | Several evening/weekend sessions |
| 1B | Engine hardening (WP 1b-00), then manual entry, goals, cash and home/purse screens | ₹0 | Device testing |
| 1C | Notification auto-tracking (owner's banks first) | ₹0 | Testing on S26 Ultra |
| 2 | **Owner dogfoods 2–4 weeks** with real money | ₹0 | Daily use |
| 3 | Friends beta via APK (10–15 people) → become 12 Play testers | ₹0 | Coordination |
| 4 | Play Store launch: freemium, premium ~₹299/yr | $25 | Monitoring |
| 5 | v2: shared goals, widget, languages | ₹0 (Firebase free tier) | |

**Monetisation (draft):** Free core. Premium (~₹299/yr): unlimited goals, shared goals, advanced insights, widget, personalities/languages, backup. To be validated in beta.

---

## 9. Environment Status

| Tool | Status |
|---|---|
| Git 2.43 | ✅ installed |
| Java 17 (Microsoft OpenJDK) | ✅ installed |
| winget | ✅ available |
| Flutter SDK | ✅ 3.50.3 stable (Dart 3.14.3) at D:\dev\flutter |
| Android SDK | ✅ D:\dev\android-sdk: cmdline-tools 24.0, platform-tools 37.0.3, android-36, build-tools 36.0.0, NDK 28.2.13676358. Gradle 9.5.0 / AGP 9.3.1 |
| VS Code | ✅ 1.149.1 + Dart/Flutter extensions |
| GitHub | ✅ public repo https://github.com/rvgowtham23-cell/kasho (synthetic test data only) |

**Known environment gotchas**
- Network is unreliable for large downloads; Flutter/Gradle downloaders don't resume. Fallback: resumable `curl` from the official URL + checksum verification.
- cmdline-tools 24.0 `sdkmanager.bat` bug: package names with `;` fail. Use `/` (e.g. `platforms/android-36`). Automatic SDK installs triggered by Gradle (new NDK/CMake) may fail the same way; install manually with `/`, or downgrade cmdline-tools to 19.0.
- Samsung USB driver is already installed on this laptop. If `adb devices` is empty while Windows shows the phone over MTP, the ADB interface is blocked on the phone: check **Auto Blocker → Block commands by USB cable** and USB debugging, then re-plug and accept the RSA prompt; finally `adb kill-server; adb start-server`.
- Install + launch without an attached debug session: **`adb install -r app/build/app/outputs/flutter-apk/app-debug.apk`** (keeps the app data) then `adb shell am start -n com.kashoapp.kasho/.MainActivity`. **Never `flutter install`: it uninstalls first and wipes the owner's real data** (happened 2026-12-15).
- Kotlin plugins built from `D:/dev/pub-cache` into a project on C: fail with "Could not close incremental caches" (first seen with `sensors_plus`, 2026-12-16): `kotlin.incremental=false` in `app/android/gradle.properties`.
- Debug APK is ~158 MB (all ABIs + debug code); release builds will be far smaller.
| Phone developer mode + USB debugging | ✅ enabled on S26 Ultra (2026-12-14) |

---

## 10. Open Questions

1. App name **Kasho** locked; IP India trademark search + Play Store check required before launch (Phase 4 gate).
2. Exact free vs premium split and price (validate in beta).
3. Parser priority (Persona A's accounts, 2026-12-14): **#1 HDFC Bank** (salary + daily expenses), **#2 TMB, Tamilnad Mercantile Bank** (expenses + occasional savings). **#3 HDFC Credit Card** (spend on swipe day; bill payment = transfer). UPI apps: **Paytm, Google Pay, PhonePe (linked to TMB), BHIM (linked to TMB), CRED** (likely used for CC bill payments → must classify as Transfer, not Spend). Implication: one payment can raise 2–3 notifications (UPI app + bank SMS + bank app), so **dedup is critical**, and the UPI app ↔ bank mapping must be learnt per user.
4. ~~Employment contract check~~: done 2026-12-14, no issues.
5. Visual style of the purse character (who designs it, at ₹0).
6. Invite links for shared goals (Firebase Dynamic Links is discontinued; use own domain App Links or invite codes).

## 11. Risks

| Risk | Mitigation |
|---|---|
| Crowded market, funded competitors | Persona + safe-to-spend + shared goals + privacy |
| Notification formats change | Parser corpus + needs_review fallback + (later) remote rules |
| Play policy on notification access | Clear disclosure, core-function justification |
| Samsung/OEM kills background listener | Onboarding battery-exemption guide; health check |
| Money calculation bugs | Pure engine + heavy tests + dogfooding |
| Owner time | Phase gates; dogfood before investing more |
| 8 GB RAM | No emulator; VS Code; physical device |

---

## 12. Decision Log
| Date | Decision |
|---|---|
| 2026-12-13 | Chose expense/safe-to-spend app over freelancing, tools site, templates (templates kept as fallback). |
| 2026-12-13 | Locked D1–D11 above; money model "every rupee has a job"; shared goals in v2; Android-first Flutter stack. |
| 2026-12-13 | **Org model:** CEO → Chief Architect (main Claude session) → Engineering Manager (phase lead agent) → Developer agents (Platform, Core Engine, Data, Capture, UI, Persona Writer, QA, Code Reviewer) + standing Market Analyst and Launch/Content. Execution plan: `~/.claude/plans/wait-still-i-am-piped-fox-of-88a11c94-10fd-4075-948e-2f8b997d07aa.md`. |
| 2026-12-13 | **Operating choices:** steady waves of 3–5 agents (builds/tests serialised for 8 GB RAM); CEO approves at every phase gate. Definition of Done: analyze 0 issues, tests green, engine ≥90% coverage, integer paise only, independent code review, BLUEPRINT updated. |
| 2026-12-13 | Phase 0 (Foundation) started. |
| 2026-12-13 | Name: rejected Batua; screened Gen Z names (LowkeyRich, Rupzy, Purzy, Jebo, Purzo, Moolo, Stasho, Rupzo, Savzo, Spendzy, Paisly, Kharchu). CEO chose **Kasho**. |
| 2026-12-14 | **Phase 0 approved by CEO. Phase 1A (core engine) built and gate passed**: golden numbers exact, 376 tests, engine coverage 100%. Rulings: goal deadline = last spend day (trip deadline → Dec 31); A-12 cycle anchored on salary day. ADR-0009 (SQLite3MultipleCiphers). Known gaps → `docs/backlog.md`; B-01…B-06 become WP 1b-00 "Engine hardening" before UI. |
| 2026-12-14 | **Phase 1A approved by CEO** after on-device Engine Preview. Phase 1B (WP 1b-00 engine hardening B-01…B-06, then UI) starts next session. |
| 2026-12-14 | **Phase 1B started, WP 1b-00 B-01 + B-06** (Chief Architect): ADR-0010 cycle close. Goal progress persisted per closed cycle (schema v2: `cycle_closes`, `goal_cycle_entries`); real deposits fill the reserve first; leftover pending → default top-priority goal after 2 days; deficits carry over, goals untouched. Delivery plan relabelled: 1B = hardening + screens, **1C = notification capture**. New backlog B-16 (re-close a cycle after an old transaction changes). |
| 2026-12-14 | **B-02 salary attribution:** new `TxnType.salary`; salary replaces expected income, other income adds on top. Two reviews shaped it: a date-only rule double-counted very late pay and festival advances; a stamped-at-record rule went stale on edits and broke split pay. Final (after a fourth review showed the amount-based walk could cascade forever): **derived on every read, local rule** — a salary funds the next cycle only if its own cycle already received ≥ a quarter of the expected salary dated earlier in it, else its own; at most one cycle of movement, no cascade; partly paid cycles keep the expected salary; reversals follow their credit; `BudgetInput.salaries` is required; no schema change. Decided by the Chief Architect as acting CEO (CEO away, delegated 2026-12-14) — for ratification. Onboarding must ask "Has this month's salary arrived?". Capture (1C) and manual entry must record pay as `salary`, never `income`. |
| 2026-12-14 | **B-03 truth check across cycles:** each cycle's truth check starts from the accounts' real balances at cycle start (`AccountRepository.balancesAt`, summed in SQL), not install-day balances. |
| 2026-12-15 | **Overnight build (Architect, CEO asleep; for ratification):** new UI foundation (tokens, Inter, motion, haptics), code-drawn marigold purse (8 moods), wheel picker + rough dates + amount keypad, home redesign, and the companion setup (one question per screen, purse guiding, reveal, "roughly spent today?"). Rulings: keypad keeps paise (`.` key) to match integer-paise money; rough dates map Early/Mid/Late → 5/15/25 for now (B-21); "spent today" lifts the entered bank balance by the same amount so only today's allowance moves. Yearly/quarterly bills in setup become monthly-filling pots (ADR-0011 interim). |
| 2026-12-14 | **UI direction received** (`docs/design/ui-direction.md`, UI Lead). Architect answers to its open questions (CEO may overturn): yearly bills spread monthly (ADR-0011); "every 3 months" offered; birthday optional (full date or month+year), used only for a greeting; 3 tabs (Today · Goals · Activity) + avatar for settings; marigold kiss-lock batua purse drawn in code; v1 UI chrome in English, purse lines in 4 languages; haptics on by default with an off switch; fingerprint lock in settings only. CEO went to sleep at ~23:45 and asked the Architect to continue autonomously after the usage reset (00:50). |
| 2026-12-14 | **Purse languages expanded:** English, Hinglish, **Tamlish, Tenglish** (Roman script). Same rules as Hinglish (no shaming, gender-neutral first person: Tamil -reenga/-om forms, Telugu -aru/-amu forms). Native-speaker review before beta: CEO for Tamlish, a beta friend for Tenglish. Persona Writer work package after the UI direction. |
| 2026-12-14 | **CEO UI brief + decisions:** (1) Apple-like, uncluttered, animation-led UI; a **UI Lead** hired to write `docs/design/ui-direction.md` (free, commercially licensed assets only). (2) Companion-guided onboarding collecting name, DOB, salary, bills, everything editable later. (3) **"How much did I spend today?" after setup: the purse asks for a rough amount, then notification capture takes over** (CEO chose the Play-safe option; no SMS inbox reading, ADR-0002 stands). (4) **Yearly subscriptions** supported; Architect ruling: their cost is set aside a little each month until renewal (sinking fund, ADR-0011), so the renewal month has no spike. (5) Dates may be chosen roughly (month + early/mid/late) with a wheel picker and haptics. |
| 2026-12-14 | **CEO ratified all 5 acting-CEO decisions** after installing on the S26 Ultra and completing setup: (1) leftover waits 2 days, then top-priority goal; (2) overspent month carries the shortfall, goals never cut; (3) salary funds next month only if this month already got ≥ a quarter of the salary; (4) mid-month setup budgets the rest of that month from the balance entered; (5) merging WP 1b-00…05 to main. |
| 2026-12-14 | **Acting-CEO session (CEO away, delegated):** WP 1b-01 app core and 1b-02…05 first screens built (setup, home, add spend/salary/income, leftover choice, today list with delete). Review rulings: **setup mid-month budgets the rest of that month from the balances entered** (salary added only if not yet arrived; bills already due are skipped); setup is one atomic transaction. For CEO ratification. |
| 2026-12-14 | **Process sped up** (CEO asked to find what's slow): added `CLAUDE.md` agent briefing and `app/tool/check.sh` one-command gate; dropped the Engineering Manager layer; Architect builds coupled engine work directly; agents only for parallel file-disjoint work; one `/code-review high` per WP. B-01/B-06 review: 5 important findings fixed with regression tests; 419 tests, engine coverage 100%. |
| 2026-12-14 | CEO: USB debugging on; employment contract clear; banks = HDFC (salary, primary) + TMB (secondary). Capture parsers will target HDFC first, TMB second. |
| 2026-12-14 | **Test Persona A** created (`docs/test-data/persona-A-salaried-homeloan.md`) (figures now synthetic, 2026-12-20): ₹78k salary on 5th, variable home-loan EMI ₹7–11k, HDFC CC bill on 3rd (₹3–6k), 5 subscriptions. New engine rules derived: **variable fixed costs reserve the max and release the surplus on actual debit**; **outstanding CC bill at install = one-time opening liability**; recurring debits matched to fixed costs are not Spends. Repo must stay private while this file exists. |
| 2026-12-14 | Persona A extended: ₹12k savings target this cycle + NYE trip Dec 30–31 (₹10–14k), created mid-cycle. New engine rules: mid-cycle goals, range goals (reserve max, release surplus). Scenarios A-15 to A-21. |
| 2026-12-14 | Persona A extended: 2027 birthday gift goal ₹36–45k (**May 2027**, 5 cycles → ₹9,000/cycle), a long-range multi-cycle goal. Scenarios A-22 to A-26. **"Surprise mode" approved by CEO for v1** (D13). |
| 2026-12-14 | Persona A's payment stack: HDFC Credit Card; UPI via Paytm, GPay, PhonePe (TMB), BHIM (TMB), CRED. Phase 1C parser order: HDFC bank SMS/app → HDFC CC → TMB → GPay → PhonePe → Paytm → BHIM → CRED. |
| 2026-12-14 | CEO also considered CashWell (taken: Ubiplus remittance app) and SpendWell (taken: same-category spending app). **Kasho LOCKED.** Package `com.kashoapp.kasho`. |
| 2026-12-13 | Documentation set created under `docs/` (process, git conventions, templates, ADRs 0001–0008, phase tracker) + `CHANGELOG.md`. Code pushed to a **private** GitHub repo `kasho`. |
| 2026-12-15 | **CEO review of the new UI on device:** the look feels cartoonish, not premium. Rulings: (1) **the purse illustration is removed** everywhere; the persona stays as a voice (short written lines in the chosen language), not a character; (2) a **premium visual pass** (UI direction v2, dark-first, restrained, no illustrations or emoji); (3) **every screen fits one page**, including with the keyboard open (no scrolling to reach the field or the button); (4) editing a step from the setup review returns to the review; (5) **privacy mask:** home amounts can be hidden (₹ ••••) with an eye toggle, hidden by default. Phase 1C (notification capture) starts in parallel. |
| 2026-12-15 | **Build lock** (`app/tool/lock.sh`): `check.sh` and `locked.sh` take one machine-wide lock, so parallel agents in separate worktrees queue for Flutter/Gradle instead of running two jobs at once (ADR-0008). |
| 2026-12-15 | **Phase 1C, WP 1c-01 capture pipeline (Capture Lead; for Architect review, ADR-0012):** Kotlin listener queues allow-listed, money-mentioning notifications in an app-private file encrypted per record with an Android Keystore AES-GCM key; Dart drains on start/resume/live signal; raw text only in memory, DB keeps SHA-256 hashes (schema v4 `capture_fingerprints`). Dedup: same text ±3 min → same UPI ref + direction → card-bill pair ≤24 h → amount + direction ±3 min on compatible accounts (not two notifications of one app). **Only templates verified against real samples auto-confirm; every synthetic/fallback parse, every credit that isn't a remembered employer's salary, own-name payments, unmatched auto-debits and unknown accounts go to the review list.** Salary: credit that says salary, or ≥ ½ expected salary within ±5 days of salary day → "Is this your salary?"; the employer is remembered. NACH/mandate debit → `fixedCostPayment` for the bill (amount within min–max + due-day window + keyword/account), never a spend. Payee = the user's name → transfer candidate. "Will be deducted" notices (AutoPay, e-mandate) never create entries. Review answers teach accounts (per hint and per UPI app), own names and employers. Developer Sample inbox only with `--dart-define=KASHO_DEV=true` (CEO now on release builds). |
| 2026-12-15 | **CEO UI review after first device test (WP 1b-UI-07):** home becomes the interactive centre. (1) Capture review and confirmations live on home, not in Settings (Settings keeps only the tracking switch/permissions). (2) Day selector on home, default today: tap a day → its entries; tap an entry → line-item details (time, paid to / received from, account, source app/SMS, type, status) with correction. (3) Revealing amounts (eye) animates the digits and the spending bar, with haptics. (4) No italic type anywhere; neat, elegant typeface. (5) Glass surfaces with blur. (6) Every number and card is tappable to its details; working home cards (bills due, week's spending, goals, cash). 'Widgets' read as in-app home cards, not an Android launcher widget (CEO confirmed). (7) Every payment paid or received, typed or read from alerts, must be visible: day list + an All activity view with an All / Paid / Received filter (found on device: home listed only typed entries, so captured ₹25/₹23.50 counted but were invisible). (8) Light mode as well as dark, System/Light/Dark choice, colours cross-fade smoothly when switching. |
| 2026-12-15 | **CEO review of UI-07 on device (WP 1b-UI-08):** payments and balances work as expected. (1) 'Add an entry' becomes translucent glass, not an opaque pill. (2) 'Elegant' means a clean, restrained look, not luxury: drop the gold/champagne/bronze accent for a neutral palette with one quiet accent, in both modes. (3) Home holds only the hero, review, the day selector with a **collapsed day summary** (count, spent, received; 'View' → stats first, then the list, then line-item details) and useful widgets (planned to save this month, spending graphs). Bills, goals and accounts move off home into a **side menu** (Activity, Bills & subscriptions, Goals, Accounts, Settings; Analytics comes later). (4) Yearly-bill pots (`billfund-*`: Prime, Hotstar, Insurance) are not goals: shown as 'Set aside for yearly bills' with Bills, separate from savings goals. (5) Settings grouped by category. |
| 2026-12-15 | **CEO: companion, not just a tracker (v1; ADR-0013, WP 1d-01 + UI-08):** (1) **User's own plan:** from home the user can set what they plan to spend, for today only or every day until salary. Kasho's safe-to-spend stays the engine's number (deterministic, ADR-0005); the plan is the user's own limit. Effective daily limit = plan if set, else safe-to-spend. Kasho **advises** from a projection that reruns the engine with the plan as future spending: less → 'you'd save about ₹X more by salary day'; more → 'leaves ₹Y a day after this' or 'your monthly saving / <goal> would fall short by ₹Z'. (2) **Spend alerts, not noise:** no notification per small payment. Notify when today's spending crosses a threshold of the daily limit (default 50/70/90/100%), or when one payment is more than 20% of the limit ('₹X spent, 72% of today's ₹800 used'). All user-adjustable, incl. 'tell me when a payment is over ₹N' and off. Alerts must work with the app closed, so capture runs in the background (headless Dart started by the listener). Lock screen hides amounts (public version without them). (3) **Living home (fuel tank):** the hero reads as a tank that is full in the morning and drains as the day's limit is used; the ambient gradient shifts calmly with use and turns soft red from 90%, elegant and subtle, both modes, Remove animations respected. (4) **Undo** after every swipe-to-delete/ignore. |
| 2026-12-16 | **CEO review of the UI-08 preview on device (WP 1b-UI-08, ui-direction v5):** (1) 'Add an entry' shrinks to a round glass **+** while the page scrolls (it hid the content) and grows back at rest; tapping it slides the add sheet up. (2) Every Save / primary button is transparent glass. (3) Eye and menu move out of the unreachable top corner to a row under the greeting, on the left; a swipe from the left edge opens the menu, from the right edge Settings. (4) Settings gets its own eye (salary and every amount masked) and **Yearly bills** (edit, add, remove the `billfund-*` pots), grouped by category (v4 §6). (5) **A past day on home** shows what was spent that day against that day's fixed limit (ADR-0005 snapshot) and what the unspent part added to the days after it (or what an overspend took from them). (6) The **fuel tank** (ADR-0013 §3) is built in this WP. (7) Goals page gets **+ Add a goal**. (8) **Every card opens something worth seeing:** Planned to save → per-goal plan this month, saved so far, on track or behind, expected finish; This week → average a day, vs last week, biggest days. (9) UI is reviewed by AI 'first-time user' agents on harness screenshots (synthetic data, never the owner's phone data without consent) before each device build. |
| 2026-12-18 | **CEO: feedback from two testers (WP 1c-03, 1c-04, 1d-02):** (1) **Alerts:** the ten common banks' wordings are read; an alert Kasho cannot read shows in To review instead of vanishing (ADR-0012 §10). (2) **Home:** spent and left are shown at one size with "% spent"; the tank goes green → yellow (50%) → orange (75%) → red (90%), replacing v5 §6's neutral dark fuel. (3) **Messages** (saved, Undo, refresh) pop in and out instead of sliding up from the bottom. (4) **Several accounts, one daily limit:** spending from any account comes off the same limit; each bank, cash or wallet account has a "Use for daily spending" switch (setup accounts on, accounts added from now on are on unless switched off while adding, ones added before this version stay off until switched on; never a credit card). A change counts from tomorrow (ADR-0005), and only in the first month, because later months run on salary. (5) **Balance on home** shows all spending accounts or one; it never changes the limit. (6) **Balance edit:** a difference is either a missed payment / money in (recorded) or a correction (nothing recorded, Undo). (7) **Yearly bills** are always on the Bills page, with add, edit, delete. (8) **Settings search.** (9) **Spend categories:** a payee paid 3 days running, or 4 times in 14 days, is asked about once in the side menu; the answer is kept per payee and covers past and future payments. It prepares Analytics. |
| 2026-12-18 | **CEO: Lively and real fuel (WP 1d-03):** (1) **Lively** (Settings → Appearance, off by default): the whole app, every screen, sheet and dialog, takes a light tint of the fuel tank's shade, green → yellow (50%) → orange (75%) → soft red (90%) of today's limit used; neutral while amounts are hidden (v3 §9); eases, instant under Remove animations. (2) **Fuel physics:** the surface leans after the phone's roll with a little overshoot and settles (damped spring), a quick turn, shake or bump starts a slosh wave that rings down, and a level drop ripples it (`features/home/fuel_physics.dart`). Off under Remove animations. Code review finding B-64 deferred. |
| 2026-12-18 | **CEO: companion home (WP 1d-03):** (1) **Hero:** after the first payment, what was spent is the big number (SPENT TODAY), with the share pill and '₹X left of ₹Y' (or over) below; replaces the equal-size pair. (2) **Balance line:** always the total of the spending accounts; a tap opens Accounts (the picker only changed the line, never the limit, and confused). (3) **All activity:** date filter (Any date, Today, Yesterday, Last 7 days, This month, Last month, Pick dates…) with paid/received totals for what is listed. (4) **Companion line:** home's line changes on every open and resume (count kept in settings): today's pace, yesterday's spending, a goal's progress, this month's saving, days to salary; all four languages; never shames; surprise goals by public name (`domain/persona/companion_lines.dart`). |
| 2026-12-18 | **WP 1d-04 plan + spend alerts (ADR-0013 built):** (1) **Your plan** merged from WP 1d-01 and wired: a chip under the tank ('Your plan ₹500 a day · Kasho says ₹1,350' or 'Plan your own limit') opens the plan sheet with engine-rerun advice; with a plan, the hero, tank, Lively and companion line use it as the day's limit (`HomeSnapshot.limitDay`); Kasho's number and the breakdown stay. (2) **Spend alerts** (Settings → Spend alerts, off until turned on, Android 13+ permission asked then): big payment (default 20% of the limit, or over ₹N) wins, else the highest newly crossed share (50/70/90/100%, once a day); only captured payments alert; at most one notification per run; lock screen shows no amounts. (3) **Closed app:** the listener starts a headless engine (`captureInBackground`) after a 2.5 s coalescing delay, one run at a time; the screen's queue reads empty during a run. Alert texts EN + Hinglish; Tamlish/Tenglish use EN (backlog). |
| 2026-12-18 | **CEO feedback, WP 1d-05:** (1) **All activity** opens **by category** (Food, Travel… from the user's payee answers, then 'Other payments', 'Money in', 'Between your accounts'); a line opens to its payments; 'Every payment' shows the old day-by-day list, and the choice is remembered (`activity_every_payment`). (2) **Spend categories shows only repeated payees** (regular, or already given a category); one-off payments no longer appear or count. Kasho **suggests** a category from words in the payee's name (`suggestCategory`, e.g. Swiggy→Food, Uber→Travel, Blinkit→Groceries, Airtel→Bills) with a one-tap 'Yes, Food'; the user can still pick or type any category. (3) **Menu → Bills & subscriptions** lists every monthly bill with 'Add a monthly bill' (shared `BillsEditor` with Settings). (4) **Lively** tints only the top of the screen, fading out before the middle; the lower part keeps its usual look. |
| 2026-12-18 | **CEO device test, WP 1d-06 (ADR-0005 amended):** today was fixed at ₹0 on a morning without money and stayed there; a new bill did not move today. Now bills (like goals) re-price today at once and say how the limit moved; money in (income, refund, corrected balance) offers a higher limit through a pop-up and Refresh. Every Refresh plays a **refill**: the numbers count up from ₹0 and the fuel rises from empty with a soft rising vibration on the phone's motor (Android composed primitives, amplitude ramp before Android 11). The breakdown row is 'Free money now'. |
| 2026-12-18 | **Architect, WP 1d-07 (review of 1d-05/1d-06):** one function works out today's limit with today's money in (income, refunds, pay above the expected salary) and is used for the first number of the day, every re-price and the raise, so a bill or goal change never drops a raise already taken. A taken raise is saved in one write (`DailySnapshotRepository.replace`, Architect-approved contract addition). The breakdown's 'Free money now' includes today's money in. With the user's own plan active, messages say Kasho's number changed and the plan stays. All activity groups by every category answer ever given. **Balance corrections:** a higher balance goes through the Refresh pop-up (CEO: 'once balance is corrected or any income came, an alert should pop'), a lower one re-prices today at once. |
| 2026-12-20 | **CEO rulings, life after month one:** (1) **Backup reminder** once a month on salary day ("New month! Save a backup of last month?"); the backup itself stays manual and encrypted (ADR-0014). (2) **Interests** (emergency fund, gold, mutual funds/SIP, stocks, travel, gadget, education) are **not asked at setup**; they are asked after the first month closes, inside Month in review, and are always in Settings. Kasho never recommends a specific fund or stock (SEBI); it suggests a goal and a monthly amount. (3) **v1.1 (after launch):** Analytics tab (past months, charts, month vs month), Insights (rule-based "spent more on X" tied to goal dates, at most one a day, never shaming), Interests + goal suggestions. (4) Architect: add date indexes on `transactions` (schema v3) and a 3-year performance test before release; target **Play Store late January 2027** (closed test with 12+ testers for 14 days, Jan 4–18). |
| 2026-12-20 | **Architect: money simulator.** CEO asked for simulated users instead of more phones: `test/scenarios/money_simulation_test.dart` sets up random users through the real onboarding and plays ~75 days of random actions, checking balances, spent, fixed limit, fresh re-price, day rollover, month leftover and restart after every action. Bank wording coverage: research ~25 banks' alert formats into a synthetic corpus (WP 1e-04). |
| 2026-12-18 | **WP 1e-02 security & your data (ADR-0014):** (1) **Lock Kasho** (Settings → Appearance & privacy, off by default; turning it on asks the phone's unlock once): fingerprint, face or the phone's PIN (`local_auth`, `biometricOnly: false`) on every cold start and after 60 s or more in the background; the lock screen replaces the app (nothing of it is built behind), and coming back locked closes any open page or sheet. While on, `FLAG_SECURE` hides Kasho from recents and screenshots, set in `onCreate` from a stored flag before the first frame. `MainActivity` is now a `FlutterFragmentActivity`. (2) **Back up now** (Settings → Data): one AES-256-GCM file `kasho-backup-YYYY-MM-DD.kasho`, key from PBKDF2-HMAC-SHA256 with 210,000 rounds over a passphrase typed twice (≥ 8 characters), saved through Android's own picker (no storage permission). The database key, the capture queue key and the lock choice are never in it. (3) **Restore from backup** (Settings → Data behind a hold, and on the first setup screen): wrong passphrase or damaged file changes nothing and says which; all tables are replaced in one transaction; an older schema is migrated in memory by the normal steps; a newer one is refused. (4) **Export payments (CSV)** with a "not encrypted" warning; rupees with paise from `Money`, RFC 4180, formula-safe text. Packages added: `local_auth`, `cryptography`. |
| 2026-12-20 | **CEO ruling (B-90): the user decides where extra money goes.** When extra money in (income, refund; not salary) arrives while goals are behind this cycle, Kasho asks once: catch up on goals / all to spending / choose an amount. Unanswered = goals first (never cut goals stays the default). The choice is stored per transaction and can be changed later. No question when goals are not behind. Engine change, Architect-owned: build after the 1e-01/1e-03 fix rounds merge and before the v1 freeze; exact-rupee tests plus the money simulator. |
| 2026-12-18 | **Architect, WP 1e-01 money correctness (ADR-0005 amendment completed; B-26, B-63, B-64 closed):** (1) **Every deliberate setup change re-prices today at once, both ways, and says how the limit moved** ("Today's limit is now ₹X (was ₹Y)", plan-aware): goal and bill changes (already), an account added, an account switched on or off for daily spending, a first-month moved-in amount, a balance corrected lower (a higher one is offered through the Refresh pop-up, like money in), Undo of a correction, and the month-end leftover choice. Re-pricing is `forget(today)` + reload through the one function that works out today's limit with today's money in, so a raise already taken is kept. Replaces the 2026-12-18 row's "a change counts from tomorrow". (2) **Money in taken away re-prices today:** deleting, ignoring or re-labelling income, a refund or pay dated today drops any raise it gave (₹9,000 income → Refresh ₹2,056 → delete → ₹1,669). (3) **First month, own money counted once (B-63):** adding an account for daily spending (or editing one) in the first month asks "Did any of this money come from your other accounts since you started Kasho?" (₹0 by default, refused above the balance); that part leaves the first month's opening funds (`first_month_moved_in`), and never touches later months. (4) **Typed spend and bank alert (B-26):** same amount, same day, within ±3 h (`findSamePayment`). An alert that matches an unmatched typed spend is held in To review, not counted ("Looks like one you added by hand": **Same payment** keeps the typed one and gives it the payee; **Different payment** counts the alert); the answer is kept (`typed_links`), so the same alert never asks again. Typing a spend that matches a counted alert asks "Already added from your bank alert?" (**Don't add** / **Add anyway**). (5) **Setup lump:** an alert dated on the setup day but paid before setup finished (`setup_finished_at`) waits in To review ("Before you set up Kasho") instead of counting; the posting-time cut-off (`capture.since`) already drops alerts posted before setup. No schema or contract change. |
| 2026-12-18 | **WP 1e-03 Companion:** (1) **Month in review** (menu, and 'See your month' on the month-end leftover card): one cycle at a time, the running one up to today or a closed one; the page shows the engine's own equation, money in (+ money in hand at setup, + carried in) − bills − card owed at setup − set aside for goals − spent = left, exact to the paise (`domain/summary/month_review.dart`); a closed cycle uses the engine's close view (goals/accounts that existed by the end, releases judged the day after) and its left is the stored `CycleClose` leftover; an entry changed after the close shows as its own line 'Changed after the month closed', never hidden. Spending by the user's payee categories, 'Other' takes the rest so the lines add up to spent. Goals are one total, so a surprise goal is never named (D13). Closed cycles are listed without a new repository method (they close in order with no gaps, ADR-0010 §3); only the latest has its frozen leftover through `CycleCloseRepository.latest`, older ones reconcile to `closeCycle` run again. (2) **Streak** under the plan chip: 'N days within your limit' from 2 days; a day counts when its fixed limit (the snapshot, or the user's plan that applied) exists and spending ≤ it (equal counts); **days with no snapshot (app not opened) are skipped: they neither count nor break** (Manager ruling); today never counts; a broken streak says nothing. (3) **Reminders** (Settings → Reminders, off by default, turning on asks notification permission): morning 8:30 'Today you can spend ₹X', night 21:30 'Today you spent ₹Y of ₹X', times on wheels. The numbers come from a `HomeController` refreshed in a headless engine (`reminderInBackground`), so a morning reminder fixes today's limit exactly as opening home would; one headless engine at a time with background capture (`HeadlessGate.kt`). Inexact alarms (`setAndAllowWhileIdle`, no exact-alarm permission), re-armed after each fire, on boot and after an update; channel 'Daily reminders'; the lock screen shows no amounts, and with Hide amounts on (the default) no amounts at all. EN + Hinglish. (4) **Change a typed entry (B-36):** a typed spend or money in has Change in its details: the add sheet opens filled in (amount, payee, account, day and time), the id stays, Undo puts the old entry back; spending rules: today's limit is not re-priced, a past day keeps its fixed limit and the change flows into the days after it. **Money in dated today** (old or new entry) whose amount, day or type changes re-prices today (`forget(today)` then refresh, Architect ruling from WP 1e-01, as deleting it does), so ₹9,000 income edited to ₹1,000 after its raise never leaves today overstated. |
| 2026-12-20 | **CEO ruling "no complications": backup without a password, and a Security page.** (1) Settings gets a top-level **Security** category ("Secure app and backup"): **Secure app** (the old Lock Kasho switch, moved from Appearance & privacy) and **Backup and restore** (moved from Data; CSV export stays in Data). (2) "Back up now" no longer asks for a password: Kasho makes a random 32-byte secret, saves it as the password credential "Kasho backup" in Google Password Manager (Android Credential Manager, end-to-end encrypted, syncs to the user's other phones) and caches it Keystore-encrypted on this phone. The phone's unlock (fingerprint, face or PIN) is required before every backup and restore. The file stays ADR-0014 v1 crypto; header version 2 marks a Password Manager secret, version 1 a typed password. If the phone can't save the key, the typed-password flow is the fallback. See ADR-0015. | CEO / Architect, WP 1e-05 |
| 2026-12-20 | **CEO ruling: repo goes public, with no personal data.** Persona A is now fully synthetic (salary ₹78,000 on the 5th, EMI ₹7,000–11,000, savings ₹12,000, trip ₹10,000–14,000, gift ₹36,000–45,000); new golden numbers Dec 5 ₹1,669 · Dec 14 ₹943 · Jan 5 ₹1,379, re-derived by hand in `docs/test-data/`. Real names, UPI references and account digits in tests are replaced with samples. Published history starts from one clean commit; the full private history is kept as a local git bundle backup, not pushed. | CEO / Architect |
| 2026-12-20 | **WP 1e-04 capture coverage (Architect review):** 17 more banks and 7 more UPI apps read by the shared grammar (always reviewed until real samples verify them); a 200-wording score (`bank_coverage_test`); Automatic tracking shows **Today** (what Kasho saw and did with each alert, no text kept) and warns after a day with no alerts; an unread alert can be shared only after on-device anonymising and only through the share sheet. Review fixes: the anonymiser now masks payees after a slash (`UPI/P2A/…/name`) and payee names that are also bank or app names (Jana, Navi); an OTP notice that says "sent" is an OTP again (Dart and Kotlin rule: "sent" counts as money moving only before an amount). |
| 2026-12-20 | **WP 1e-13 recovery password (B-160, ADR-0015):** Security → Backup and restore gets **Recovery password**: the phone's unlock first, then the 43-character key in groups of four for writing down (from this phone's cache, else Password Manager). Typed restore of a key-based backup ignores spaces and line breaks. No copy button on purpose: the clipboard is readable by other apps and keyboards. |
| 2026-12-21 | **WP 1g-01 money received never read as a payment (CEO device bug):** Google Pay names the sender in the title and writes "Paid you ₹25"; the generic reader saw "paid" and saved −₹25 next to the bank SMS's +₹25, and opposite directions never merge. "Paid/sent you", "sent ₹N to you", "₹N paid by NAME" and a title-named "has sent ₹N to your bank account" are now money in (sender from the title); "paid by your card" stays a payment. |
| 2026-12-21 | **CEO rulings:** (1) **B-16 / ADR-0016 accepted, option (b):** a late entry dated in a closed month re-closes it on the next open; money the user sent to a goal stays there and the difference is carried over (may be negative); today is never lowered, more money is offered as a raise; home says so once. (2) **B-67:** money in paid before setup finished waits in To review like spends. (3) **B-90:** when extra money in arrives while goals are behind, a pop-up asks where it goes (catch up on goals / all to spending / choose an amount), and the choice can be changed later from the entry. (4) **First payment guide:** after setup Kasho guides the user to turn on notification access step by step, then asks for a first small payment; that first alert goes straight to To review, and once the user accepts it Kasho knows this phone's alert wording. Every new kind of alert is reviewed once the same way. |
| 2026-12-21 | **WP 1g-02 part 2, first-payment guide + learn each alert kind once (CEO ruling 4):** after setup (`FirstPaymentStep.turnOn`) home shows the step-by-step turn-on sheet (consent, then Android's Notification access; Restricted-setting tip for sideloaded APKs; Later allowed); on return with access on it asks for one small payment (`firstPayment`). While waiting, **every** alert goes to To review (even a verified bank SMS) and home opens the first one; once one is confirmed home says Kasho learned it (`learned` → `done`). An alert **kind** is `captureShape`: SMS sender (operator prefix/suffix stripped) or app package + parser id + kind + direction; never the message text. Confirming an alert as Kasho read it learns its kind, so later alerts of that kind are added by themselves (an answer that changes the type, or Ignore, teaches nothing). What only the catch-all fallback reader understands is always reviewed (money safety). Phones set up before the guide that already read alerts skip it. Learned kinds are in backups (settings table). |
| 2026-12-21 | **WP 1g-03 home-screen widgets (CEO rulings):** three sizes the user places as they like: **Kasho Today** 2×2 (tank, left today, spent), **Kasho Day & Week** 4×2 (spent today, left of the limit, this week Mon–Sun as bars and total, + Add spend), **Kasho Overview** 4×4 (all that, days to salary, left this month, next bill). **Amounts hidden by default** (Settings → Look → "Show amounts on widgets", separate from "Hide amounts on open"); the tank level and colour always show. Styled like the phone's own widgets (CEO review on the S26, replacing the first glass look): a solid card in a deep shade of the wallpaper's Material You colour (Android 12+), big bold white numbers, list rows with thin dividers; fuel in Kasho's shades. Dart sends display text only (no entries, no arithmetic in Kotlin) after every home change, after a background capture saves something and at the morning/night reminder; data from another day is never shown ("New day · Tap to see"). Erase all data blanks them. |
| 2026-12-21 | **WP 1g-04 widget polish (CEO review on the S26):** every widget has an **eye** that shows or hides amounts without opening Kasho (it starts as "Show amounts on widgets" says; the widget keeps the masked and plain text in app-private storage); amounts count up from zero when the eye opens. Amounts are **bold**; big numbers **shrink to fit** instead of "…". The widgets show the purse's line from home but **keep one line per day and today's spend** (home picks a fresh line on every open; on a home screen that changed the text and its animation every time). The bars are the **last 7 days, today last** (not Mon–Sun with empty future days), drawn at each widget's real size, and **each day takes the tank's colour for how much of its own limit it used** (green, yellow, orange, red when over); the in-app **This week** card uses the same colours (selected day full strength, neutral while amounts are hidden). Days' limits come from the start-of-day snapshots (`DaySpend.limit`). Widget drawing runs off the main thread and only after home has been still ~1 s, identical redraws are skipped, and "+ Add spend" waits for Kasho's return animation and never opens twice. |
| 2026-12-21 | **CEO ruling B-07 spending floor (WP 1g-04):** at least half of what is left after bills each cycle stays for daily spending; goals together may take at most the other half. `freeAfterBills = income − fixed-cost reserve − opening liabilities` (the engine's own base, `CycleBudget` figures; yearly-bill pots are goals and count against the goal share); `goalCap = floor(freeAfterBills × (100 − spendingFloorShare) ÷ 100)`, never negative; `spendingFloorShare = 50` (whole percent, one constant in `lib/domain/budget/spending_floor.dart`, CEO may change it). **Engine guard:** each planning day gets `availableForGoals = min(available, goalCap − already allocated this cycle + envelopes released)`, so lower-priority goals absorb the cut and are reported underfunded (A-20/A-21); goldens unchanged (Dec 5 ₹1,669 · Dec 14 ₹943 · Jan 5 ₹1,379). **Goal sheet:** shows "You can save up to ₹X a month — keeps about ₹Y a day for spending" (X = goalCap − what the other goals need this cycle, Y = floorToRupee((freeAfterBills − goalCap) ÷ days in the cycle)); a monthly amount above X, or a by-date target whose monthly need (planner formula) is above X, is not saved and the sheet offers "Use ₹X" / the earliest date that fits / the largest target for the chosen date; X = 0 explains that bills and current goals use the savings share. **Home note:** when goals ask for more than the cap and one is underfunded, home says once per cycle and goal "{goal} gets ₹N less and your days stay funded" (public name, D13; no amount while hidden). A mid-cycle goal can still take what is left after heavy spending (A-20 unchanged): the floor is a share of the month, not of what remains. B-07 done. |
| 2026-12-22 | **CEO ruling B-07 "warn and allow" (WP 1g-05), replaces the 2026-12-21 strict cap:** on the device a new ₹10 goal was refused ("Bills and your current goals already use the savings share"). **Root cause: the math was right but the rule was too strict and the message unclear:** the existing goals really asked more than half of what was left after bills, so the room for any new goal was ₹0. Checked: the base is the full salary (or, for a mid-month setup, the balance entered, BLUEPRINT §6 ruling 4), not a partial one; reached/released goals add nothing; underfunded goals count their full need. **Now:** (1) the goal sheet **never blocks** on the half; it works out today's limit with the draft goal using the engine itself (`HomeController.goalLimitPreview` = `todayLimit` over the stored input with the goal in it, exactly what saving re-prices to) and, when that falls below the safe level Y = floorToRupee((left after bills − goal half) ÷ days in the cycle), warns under the amount "This lowers your daily spend from ₹A to ₹B, below the ₹Y a day Kasho keeps safe. You can still save it." (₹0: "…to ₹0 for the rest of this month…"). Within the half it says "You can save up to ₹X a month and keep about ₹Y a day"; when goals already use the half, "Your goals already ask ₹N a month, more than the ₹M that keeps about ₹Y a day safe. You can still add one; your days get tighter." Amounts show in the sheet even when hidden (the user is typing one). (2) **Engine guard removed:** goals the user accepted get their money (pre-B-07 funding; A-20/A-21 behaviour and the four test expectations restored); the home "goal gets ₹N less" note and its setting are gone. (3) **Yearly-bill pots are bills for the safe level (B-167):** what pots take is subtracted from what is left after bills before halving; they are not "other goals". `spending_floor.dart` keeps the 50% constant and math for the warning only. Goldens unchanged (Dec 5 ₹1,669 · Dec 14 ₹943 · Jan 5 ₹1,379). |
| 2026-12-23 | **iPhone and iPad build proposed** (ADR-0017, not yet ratified by the CEO): unsigned app built on GitHub Actions and sideloaded with a free Apple ID. Android-only features are hidden there; backups use a typed password. Android is unchanged. |
| 2026-12-23 | **iPhone bank messages proposed** (ADR-0018, not yet ratified by the CEO): the user's own Shortcuts automation hands each bank SMS to Kasho's "Add bank message" action; the existing readers, dedup and To review handle it. Android is unchanged. |
