# ADR-0003: On-device encrypted SQLite, no backend in v1

- **Status:** Accepted; encryption library amended by ADR-0009
- **Date:** 2026-12-13
- **Deciders:** Chief Architect

## Context
- The data is highly sensitive (transactions, balances, merchants).
- Privacy-first is a core product differentiator (BLUEPRINT D11).
- No server budget; running a backend means cost, security liability and DPDP Act obligations.
- The ledger is relational (accounts, transactions, goals, cycles) and needs reporting queries.

## Decision
Store everything locally in **SQLite via Drift**, encrypted with **SQLCipher**, key held in Android Keystore. No backend in v1. Backups are user-initiated encrypted exports.

## Consequences
- **Positive:** zero server cost; strong privacy story; works offline; typed queries and migrations.
- **Negative:** data is lost if the phone is lost and the user never exported a backup; no multi-device sync.
- **Follow-ups:** v2 Google Drive backup (user's own Drive); migration tests for every schema change.
