# ADR-0009: SQLite3MultipleCiphers instead of SQLCipher

- **Status:** Accepted (amends the encryption detail of ADR-0003)
- **Date:** 2026-12-14
- **Deciders:** Chief Architect (proposed by Data Dev, WP 1a-02)

## Context
ADR-0003 named SQLCipher. Since drift 2.32 with `sqlite3` 3.x, the drift documentation recommends selecting the bundled SQLite build through `sqlite3`'s build hook. `sqlcipher_flutter_libs` is no longer needed, and SQLite3MultipleCiphers is the documented default for encryption. The same build hook also gives the Windows test host an encryption-capable SQLite, so data tests run without a device.

## Decision
- Use **SQLite3MultipleCiphers** via `hooks: user_defines: sqlite3: source: sqlite3mc` in `pubspec.yaml`.
- Key: 32 random bytes from `Random.secure`, stored hex-encoded in `flutter_secure_storage` (Android Keystore-backed), applied with `PRAGMA key` after a `PRAGMA cipher` check. A corrupt stored key raises an error and is never silently replaced.
- Pin `drift 2.35.4`, `drift_dev 2.35.3`, `sqlite3 3.9.2` (latest versions at least two weeks old).

## Consequences
- **Positive:** follows the maintained, documented path; host tests use the real encrypted engine.
- **Negative:** the first build downloads a prebuilt, sha256-verified library (needs network). The file format differs from SQLCipher; `source: sqlcipher` remains available if we ever need SQLCipher compatibility.
- **Follow-ups:** key-loss behaviour (phone reset) is covered by user-initiated encrypted backups (ADR-0003).
