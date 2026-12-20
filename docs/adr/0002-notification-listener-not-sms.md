# ADR-0002: Auto-capture via notification listener, not SMS

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect

## Context
- Google Play restricts `READ_SMS`/`RECEIVE_SMS` to default SMS handlers; expense tracking is not an allowed exception, and finance apps requesting it get rejected.
- RBI Account Aggregator access requires being a regulated entity (an AA needs ₹2 Cr net owned funds). Not feasible.
- Android's `NotificationListenerService` lets a user-approved app read notifications from bank apps, UPI apps and the SMS app's own notifications.

## Decision
Capture transactions through a **user-enabled NotificationListenerService**, filtered to an allow-list of bank/UPI/SMS packages, parsed **on-device**.

## Consequences
- **Positive:** Play-policy-compatible path; covers SMS alerts (via the messaging app's notification) plus UPI and bank app alerts; no data leaves the device.
- **Negative:** Android only; misses alerts when the listener is disabled or killed (Samsung battery optimisation); notification formats vary and change.
- **Follow-ups:** prominent-disclosure consent screen; battery-optimisation onboarding; listener health check; `needs_review` fallback; parser test corpus; manual entry always available.
