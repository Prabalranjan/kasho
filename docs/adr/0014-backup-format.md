# ADR-0014: Encrypted backup file, restore and CSV export

- **Status:** Accepted (Chief Architect rulings, WP 1e-02)
- **Date:** 2026-12-18
- **Deciders:** Chief Architect; CEO (v1 scope: "manual export/backup", BLUEPRINT §5 item 10)

## Context
- All data lives in one encrypted SQLite file on the phone (ADR-0003, ADR-0009) whose key is in the Android Keystore. Losing or replacing the phone loses everything; "Erase all data" is final.
- Nothing may leave the phone except what the user deliberately saves (no network, no cloud, no analytics). Kasho has no server to hold a recovery key.
- The schema changes over time (`KashoDatabase.latestSchemaVersion`, one migration step per version), so a backup must outlive the app version that made it.

## Decision
1. **One file, chosen by the user.** Settings → Data → "Back up now" writes `kasho-backup-YYYY-MM-DD.kasho` wherever the user picks in Android's own document picker (`ACTION_CREATE_DOCUMENT` through `DocumentChannel.kt`; no storage permission, no file or share plugin). "Restore from backup" (Settings → Data, behind a hold-to-confirm like Erase; and a link on the first setup screen) opens one with `ACTION_OPEN_DOCUMENT`.
2. **File layout** (big-endian), `lib/app/backup/backup_crypto.dart`:
   `KASHOBAK` (8) · format version `1` (1) · KDF id `1` = PBKDF2-HMAC-SHA256 (1) · rounds (4) · random salt (16) · random nonce (12) · AES-256-GCM ciphertext · GCM tag (16) · SHA-256 of everything before it (32).
   The 42-byte header is the GCM associated data. The trailing unkeyed SHA-256 separates a **damaged or cut-short file** (hash fails) from a **wrong passphrase** (hash fine, tag fails), so the user is told which. Unknown magic is "not a backup"; a higher format version is "made by a newer Kasho".
3. **Key:** PBKDF2-HMAC-SHA256, **210,000 rounds** for new files (OWASP 2023; the rounds are stored, and a reader accepts 1,000–10,000,000 so a changed header cannot hang the phone), 32-byte key, passphrase typed twice, at least 8 characters. Pure Dart (`package:cryptography`'s Dart implementations), run in `Isolate.run`. Kasho cannot recover a forgotten passphrase and says so.
4. **Plaintext:** UTF-8 JSON `{kasho: "backup", schemaVersion, createdAt, schema, tables, settings}`.
   `tables` holds every table except `settings` as `{columns, rows}` with raw SQL values exactly as stored: money stays **integer paise**, dates stay ISO text, enums stay names. A new table is backed up with no code change. `settings` is the key/value table as an object. `schema` is the database's own `CREATE TABLE` / `CREATE INDEX` statements.
5. **Never in a backup:** the database key and the capture queue key (both only in the Android Keystore / secure store, never in the database), anything in `SecureStore`, and the settings that belong to this phone (`BackupService.deviceOnlySettings`: today `lock_enabled`; a restored lock on a phone without a screen lock could never be opened). Restore keeps this phone's values for them.
6. **Restore is all or nothing.** Decrypt, parse and check the whole file first (names must be plain identifiers, values `null`/int/text, tables and columns must exist); then delete and re-insert every table in **one transaction** with foreign keys deferred. Any refusal (constraint, foreign key) rolls back and is reported as a damaged file. Kasho then reopens as on a cold start (home, appearance, capture), without locking again.
7. **Older schema:** the backup's own `schema` statements (only single `CREATE TABLE`/`CREATE INDEX` statements are accepted) build a throw-away **in-memory** database at the backup's `user_version`; its rows go in; `KashoDatabase` then opens it and the normal `_upgradeFrom` steps migrate it; the migrated rows are read back and restored as above. **Newer schema** than the app: refused ("Update Kasho"), nothing changed.
8. **CSV export** (Settings → Data → "Export payments (CSV)", `csv_export.dart`): `date,time,type,amount,account,payee,category,source`, one row per counted entry (ignored duplicates are not money), oldest first, RFC 4180 with CRLF; amount as rupees with two-digit paise from `Money` (`1234.50`), never via `double`; category from the user's payee answers (money out only); text that starts like a spreadsheet formula (`= + - @`) is prefixed with `'`. The sheet says **"This file is not encrypted"** before saving.
9. Nothing about a backup is logged except an error's type: no passphrase, key, file content, row count or amount.

## Consequences
- **Positive:** the user can move to a new phone or undo an erase; a backup is useless without its passphrase; restores are atomic; old backups keep working through the same migrations as the app.
- **Negative / trade-offs:** a forgotten passphrase means a lost backup. The file is as fresh as the last "Back up now" (no automatic or scheduled backup). Restore replaces, it never merges. Alerts captured after the backup was made and already drained are not in it. The trailing hash lets anyone tell a damaged file from a wrong passphrase, which reveals nothing about the content.
- **Follow-ups:** automatic/periodic backup reminders; Android Auto Backup is still on by default for app data but the database is useless without the Keystore key (consider `allowBackup=false` explicitly); a "last backed up" line in Settings.
