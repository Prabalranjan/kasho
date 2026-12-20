# ADR-0015: Passwordless backup (key in Google Password Manager)

- **Status:** Accepted (CEO request "no complications", 2026-12-20; Architect design, WP 1e-05)
- **Date:** 2026-12-20
- **Deciders:** CEO; Chief Architect. Builds on ADR-0014.

## Context
- ADR-0014 asks the user for a passphrase on every backup and restore, and Kasho cannot recover it. Forgotten passphrases mean lost backups, and typing one on a phone is a chore.
- Kasho has no server and no account. The user's phone already has two things that remember secrets safely: the screen lock (fingerprint, face, PIN) and, with a Google account, Google Password Manager (end-to-end encrypted, synced between the user's phones).

## Decision
1. **A random backup secret, not a password.** On the first "Back up now" with nothing cached, Kasho first asks Password Manager for an existing "Kasho backup" key and reuses it (never overwriting it); only if there is none does it make 32 bytes from `Random.secure`, base64url without padding (43 characters).
2. **Saved to Google Password Manager** through Android Credential Manager (`androidx.credentials`, `CreatePasswordRequest`, id `Kasho backup`, the secret as the password). Kotlin: `security/BackupKeyChannel.kt`; Dart: `lib/platform/backup_key_bridge.dart`, `lib/app/backup/backup_key.dart`.
3. **Never overwrite.** A new secret is generated and saved only when Password Manager has no "Kasho backup" credential. If the user closes the picker, no key is made: "Choose your saved Kasho backup key to continue."
3a. **Cached on this phone**, encrypted with the Android Keystore key (`CaptureCrypto`, file `backup_key.enc`), so later backups here need no Credential Manager prompt. The secret is cached before it is saved; if the save fails the cache is cleared again, so a file can never be sealed with a secret that is stored nowhere.
4. **The phone's unlock first.** Every backup and every restore calls `DeviceAuth.authenticate` (`local_auth`; biometrics with the device PIN as fallback). A refused prompt means no backup and no restore.
5. **No crypto change.** The secret is the passphrase of the existing PBKDF2 → AES-GCM path. The only format change is the header version byte (authenticated as part of the GCM associated data): **1** = typed password, **2** = secret from Password Manager. The reader accepts both; a version above 2 is "newer Kasho".
6. **Restore.** Pick the file. Version 1: type the password, as before. Version 2: try the secret cached on this phone, else `GetCredential` (the user picks "Kasho backup" with their phone's unlock). After a successful restore the secret is cached, so this phone's next backup uses the same one.
7. **No credential found** (not signed in to the Google account that made the backup, or the user declined): "This backup is protected by the Google account that made it. Sign in to that Google account on this phone (Settings → Passwords), then try again." plus **Enter recovery password**, which accepts the 43-character secret typed by hand.
8. **Fallback.** If Credential Manager is missing, there is no Google account, or the user declines the save, the sheet says "Your phone can't save the backup key. Choose a password instead." and writes a version 1 file with the typed password (ADR-0014 as it was).
9. Neither the secret nor any passphrase is ever logged; failures log only their type.

## Trade-off
- A **random key, never any financial data**, goes to the user's own Google Password Manager. Google already holds that account's other passwords the same way (end-to-end encrypted, with the phone's screen lock). Kasho's backup file itself still goes only where the user saves it, and money data never reaches Google.
- The user now depends on their Google account for restore on a new phone. That is the point (nothing to remember), and the recovery password plus the typed-password fallback keep a way out. Showing the recovery password is B-160.
- "Erase all data" deletes the cached `backup_key.enc` but leaves the Password Manager credential: it is the key to the user's old backup files.

## Consequences
- Settings → Security → "Backup and restore" holds backup and restore; Data keeps the CSV export (BLUEPRINT log 2026-12-20).
- The Kotlin side is compile-checked only; the flows need testing on a real phone (B-162).
