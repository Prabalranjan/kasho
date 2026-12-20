# ADR-0007: Firebase only for shared goals (v2)

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect, CEO

## Context
Shared goals (friends/couples/family, BLUEPRINT D7) need data synced between phones; everything else stays on-device (ADR-0003). Budget is ₹0.

## Decision
In v2, use **Firebase Auth + Cloud Firestore (free Spark tier)** for shared-goal data **only**: goal name, target, deadline, members, per-member contribution totals, trip split entries. Personal transactions, balances and bank data never sync. Invites use invite codes or our own App Links (Firebase Dynamic Links is discontinued).

## Consequences
- **Positive:** free at our scale; no server to run; strict security rules restrict access to goal members.
- **Negative:** introduces login and a Google dependency for users who use shared goals; privacy policy must cover it (DPDP Act 2023).
- **Follow-ups:** security-rules test suite; data-minimisation review before v2 launch.
