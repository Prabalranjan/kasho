# ADR-0018: iPhone bank messages through a Shortcuts automation

- **Status:** Proposed (extends ADR-0012 and ADR-0017; not yet ratified by the CEO)
- **Date:** 2026-12-23
- **Deciders:** iOS user of this fork

## Context
- iOS lets no app read Messages or other apps' notifications.
- The user's own Shortcuts automation can run when an SMS contains a word, and pass that SMS to an app's action without opening the app.

## Decision
1. **App action.** `AddBankMessageIntent` ("Add bank message", iOS 16+) in `ios/Runner/AppDelegate.swift` takes the message and, optionally, its sender.
2. **Same filter, same readers.** Messages without money words, and OTPs, are dropped before storage, with the patterns of `CaptureFilter`. The rest wait in a queue that Dart drains through `NotificationBridge`, so parsing, dedup and review are ADR-0012's.
3. **Storage.** One file per message, app-private, under iOS file protection (until first unlock) and out of iCloud backup. It is deleted once read.
4. **Setup by the user.** iOS lets no app create an automation, so Settings, Automatic tracking shows the steps. "Not set up yet" means that no message has ever arrived.

## Consequences
- **Positive:** no Apple fee, nothing leaves the device, no second set of parsers.
- **Negative / trade-offs:** only SMS, never Google Pay or PhonePe notifications; payments appear when Kasho is next opened; iOS can't report whether the automation still exists.
- **Unproven:** the action has not been tried on a phone with a sideloaded build.
