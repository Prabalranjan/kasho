# Phase 1C: Automatic tracking from notifications

**Status:** 🟡 In progress (started 2026-12-15). WP 1c-01 built on `wp/1c-01-capture`; Chief Architect review found 9 issues, all fixed and merged; WP 1c-02 wires it into the app.
**Goal:** spends, salary and bills appear by themselves from bank SMS and bank/UPI app notifications (BLUEPRINT §7.4, ADR-0002), with one payment counted once and anything uncertain asked, never guessed.
**Design:** ADR-0012 (queue, encryption, dedup, confidence, learning).

## WP 1c-01: Capture pipeline
| Item | What | Status |
|---|---|---|
| 1. Android listener (`android/.../capture/`) | `NotificationListenerService`, package allow-list, money-only filter, MessagingStyle split, Keystore AES-GCM queue file, event signal; channel: drain/ack, access granted?, open access settings, battery optimised?, open battery settings, Sample inbox, erase all | 🔍 Built |
| 2. Domain (`lib/domain/capture/`) | `RawNotification`, `ParsedTransaction`, parser registry + noise filter, parsers (HDFC Bank, HDFC Card, TMB, Google Pay, PhonePe, Paytm, BHIM, CRED, fallback), upcoming-debit notices, `Deduplicator`, `AccountResolver`, `CaptureMapper`, merchant keys, category stub (B-24) | 🔍 Built |
| 3. Service (`lib/app/capture/`) | `CaptureService` (drain → parse → dedup/enrich → resolve → save → `changes`), `clearAll()`, `CaptureSettings` (learned accounts, own names, employers, consent), `CaptureReviewController`, `CaptureModule` | 🔍 Built |
| 4. Screens (`lib/features/capture/`) | Disclosure/consent, Automatic tracking status (access, Samsung battery, review count), review list (swipe to confirm/ignore, tap to change type/account/bill), developer Sample inbox (`KASHO_DEV` only); one Settings row | 🔍 Built |
| 5. Tests (`test/capture/`) | REAL-ANONYMISED HDFC corpus (R1–R10) + SYNTHETIC corpus, each as received / joined / heading-as-title; dedup, failed/reversal, card bill, salary, NACH, notices, account learning, raw-text-never-stored, `clearAll`, bridge, settings, widget tests | 🔍 Built |
| Schema v4 | `capture_fingerprints` (hashes + parsed fields, no text) | 🔍 Built |

### Review fixes (2026-12-15, `test/capture/review_fixes_test.dart`)
1. A parser error on one item no longer blocks the queue (per-item handling; zero amounts rejected by the templates).
2. `Rs`/`INR` must start a word (Dart and Kotlin), so "2 hours 30" in a chat is not ₹30.
3. Two SMS in one conversation are two messages (per-message key in Kotlin; SMS packages never "update in place" in dedup).
4. Card-bill pairing needs opposite directions, non-conflicting refs and a compatible card; fingerprints store the counter hint (same `account_hint` column, no schema change).
5. Review learning uses the creating alert, and only for its own leg.
6. A verified alert sets the account when it would confirm on its own.
7. Joined card-bill legs keep only real questions (no stale "check the accounts").
8. Queue: append-only lines, cached Keystore key, background thread.
9. OTP messages are never queued (consent screen promise).

### Wiring (WP 1c-02, Architect) ✅
- `kasho_app.dart` starts `CaptureModule` once home is ready, drains the queue again on resume, and refreshes home on `service.changes`. Capture failures are logged by type only and never block home.
- "Erase all data" calls `service.clearAll()` before the database wipe (B-34).
- `MethodChannelNotificationBridge.arrivals` probes the method channel first, so host tests and desktop get an empty stream instead of a framework error.
- Tests: `test/app/reset_test.dart` (capture started, drained on resume, queue erased on reset), `bridge_and_settings_test.dart` (no-plugin arrivals).
- Still open: purse reaction to a captured spend (B-29); home does not yet show the review count (only Settings → Automatic tracking does).

## WP 1c-03: Ten common banks
Status: 🔍 Built (branch `wp/1c-03-bank-formats`, on top of `wp/1b-UI-08-calm-home`), for review. Trigger: CEO 2026-12-18, a tester (OnePlus 9R, Android 14, Union Bank) had notification access on but nothing was captured. Cause: the wording (`Rs:20.00`, `Dr Rs20.00`), not the Android version.

| Item | What |
|---|---|
| Banks | SBI, ICICI, Axis, Kotak, PNB, Bank of Baroda, Canara, Union Bank, Indian Bank, Bank of India: UPI, IMPS/NEFT, ATM, debit card, credit card, card payments and refunds (as far as samples exist per bank) |
| `bank_grammar.dart` | The sentence shapes the banks share; also used by the fallback (low confidence) for unknown banks |
| `common_banks_parser.dart` | `issuerOf`: the bank by sender id, else by its signature in the text |
| Safer | Balance/limit never read as the amount; foreign-currency card spends and "credited to beneficiary" notices ignored; a message carrying an OTP code is always an OTP (Dart and Kotlin) |
| Confidence | Wordings from public samples: medium, always reviewed. Union Bank's two mobile-banking wordings (REAL R11, R12): high |
| Setup | Bank choices add PNB, Baroda, Canara, Union Bank, Indian Bank, Bank of India |
| Tests | `test/capture/corpus/common_banks.dart` (97 samples), `common_banks_test.dart` |

Sample sources (message wordings only, no code copied): github.com/sarim2000/pennywiseai-tracker, github.com/akhilnarang/bank-sms-parser, github.com/itsluminous/ClearSMS.

## WP 1c-04: Nothing disappears
Status: 🔍 Built (branch `wp/1c-04-capture-visibility`, on top of 1c-03), for review. Closes B-60.

| Item | What |
|---|---|
| Unread alerts | An alert that looks like a payment but no parser reads is kept as `UnreadAlert` (sender id, time, suggested amount, hash; never the text) in the encrypted settings table, at most 50, for 35 days. Review shows it: tap to type it in (dated when the alert came), swipe left to ignore, with Undo |
| SMS apps | The phone's default SMS app is read whatever it is; the listener queues it as `sms:<package>` |
| Tracking page | Last alert received, SMS app in use, "Paused by your phone" when Android has unbound the listener, background steps per brand, and the Android 13+ "Allow restricted settings" step for apps installed from a file |
| Not proven | None of this has run on a real OnePlus, Xiaomi, vivo or Android 13 phone yet; menu names come from general knowledge |

### Real samples still needed (B-23)
HDFC card-bill debit from the bank account, card "payment received", card refund, debit card POS/ATM, NACH/UPI-mandate actual debits (other than R4), everything from TMB, every UPI app (GPay, PhonePe, Paytm, BHIM), CRED. Collect with a `KASHO_DEV=true` build: Settings → Automatic tracking → Sample inbox → Copy, anonymise, send.
