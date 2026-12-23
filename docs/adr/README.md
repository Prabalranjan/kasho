# Architecture Decision Records

Each ADR captures one significant technical decision: the context, what we decided, and the consequences.
ADRs are never edited after acceptance except to change status; a new ADR supersedes an old one.

| ADR | Title | Status |
|---|---|---|
| [0001](0001-flutter-android-first.md) | Flutter, Android first | Accepted |
| [0002](0002-notification-listener-not-sms.md) | Auto-capture via notification listener, not SMS | Accepted |
| [0003](0003-on-device-encrypted-sqlite.md) | On-device encrypted SQLite (Drift + SQLCipher), no backend in v1 | Accepted |
| [0004](0004-integer-paise-money.md) | Money as integer paise | Accepted |
| [0005](0005-stable-daily-allowance.md) | Stable daily allowance computed at start of day | Accepted |
| [0006](0006-virtual-envelopes-ledger.md) | Virtual-envelope ledger with typed transactions | Accepted |
| [0007](0007-firebase-only-for-shared-goals.md) | Firebase only for shared goals (v2) | Accepted |
| [0008](0008-low-ram-dev-environment.md) | Low-RAM dev environment: physical device, no emulator | Accepted |
| [0009](0009-sqlite3multipleciphers.md) | SQLite3MultipleCiphers instead of SQLCipher | Accepted (amends 0003) |
| [0010](0010-cycle-close-goal-carry-over.md) | Cycle close, goal carry-over and the leftover decision | Accepted |
| [0011](0011-yearly-bills-sinking-fund.md) | Yearly bills are set aside monthly (sinking fund) | Accepted |
| [0012](0012-notification-capture-pipeline.md) | Notification capture pipeline: encrypted queue, dedup, review | Proposed |
| [0013](0013-user-plan-and-spend-alerts.md) | The user's own spending plan and spend alerts | Accepted |
| [0014](0014-backup-format.md) | Encrypted backup file, restore and CSV export | Accepted |
| [0015](0015-passwordless-backup.md) | Passwordless backup: key in Google Password Manager | Accepted |
| [0016](0016-reclose-after-late-edits.md) | Re-close a month after a late edit (B-16) | Proposed |
| [0017](0017-ios-cloud-build-sideload.md) | iPhone and iPad by cloud build and sideloading | Proposed |
| [0018](0018-ios-bank-messages-through-shortcuts.md) | iPhone bank messages through a Shortcuts automation | Proposed |

Template: [`0000-template.md`](0000-template.md)
