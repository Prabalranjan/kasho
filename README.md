# Kasho (formerly Batua)

Kasho is a privacy-first, on-device personal finance companion for Android: it tracks spending (including auto-capture from bank/UPI notifications) and turns your budget into a simple daily "safe to spend" amount.
All data stays on the phone; there is no server in v1.

## Repo layout

```
BLUEPRINT.md   Product and technical blueprint (architecture in section 7)
app/           Flutter app (Android)
  lib/
    core/      money (paise), dates/cycles, result types
    data/      Drift DB, tables, repositories
    domain/    ledger, budget, goals, capture, persona (pure Dart)
    features/  UI screens
    platform/  Dart side of the Kotlin notification-listener bridge
    l10n/      ARB translation files
  android/     Android host project (Kotlin)
  test/        unit and widget tests
```

## Toolchain

Flutter SDK, Android SDK and caches live on `D:\dev` (`flutter`, `android-sdk`, `gradle`, `pub-cache`).
Development uses a physical phone over USB; no emulator.

## Run

```
cd app
flutter pub get
flutter run
```

Checks: `flutter analyze`, `flutter test`, `dart format lib test`.
