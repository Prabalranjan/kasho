# ADR-0017: iPhone and iPad by cloud build and sideloading

- **Status:** Proposed (extends ADR-0001 and D10; not yet ratified by the CEO)
- **Date:** 2026-12-23
- **Deciders:** iOS user of this fork

## Context
- The iOS user has an iPhone and iPad, no Mac and a budget of ₹0.
- iOS only runs signed apps. A free Apple ID signs for 7 days at a time.
- iOS has no notification listener, no FLAG_SECURE and no Credential Manager.

## Decision
1. **Cloud build.** `.github/workflows/ios.yml` runs the checks on Linux and builds an **unsigned** `Kasho.ipa` on a macOS runner. The user signs and installs it (Sideloadly). Apple credentials never go into GitHub.
2. **Hide, don't fake.** `hasAndroidFeatures` (`lib/platform/phone_features.dart`) is false on iOS and hides automatic tracking, spend alerts, reminders, the widget setting and the first-payment guide.
3. **Files.** `DocumentChannel` in `ios/Runner/AppDelegate.swift` implements the same channel as Kotlin with the system file picker. `setSecure` covers the window in the app switcher; iOS can't block screenshots.
4. **Backups use a typed password** (format version 1, ADR-0014), because there is no Google Password Manager key. A version 2 backup from Android opens with its recovery password.

## Consequences
- **Positive:** no Mac and no fee; backups move between Android and iPhone; Android behaves as before.
- **Negative / trade-offs:** re-signing every 7 days; entries are typed by hand; a forgotten backup password means a lost backup.
- **Data safety:** always install over the existing app with the same Apple ID and bundle ID. Deleting the app deletes its database.
- **Follow-ups:** reminders on iOS; bank SMS through a Shortcuts automation feeding the existing parsers.
