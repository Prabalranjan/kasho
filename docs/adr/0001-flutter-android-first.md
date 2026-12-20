# ADR-0001: Flutter, Android first

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect, CEO

## Context
- Core feature (auto-tracking) depends on reading notifications, which only Android permits.
- iOS needs a Mac and $99/year; budget is ₹0 beyond Claude Pro (plus $25 Play fee).
- The target market (India) is overwhelmingly Android.
- We want an iOS path later for manual entry and shared goals.

## Decision
Build with **Flutter (Dart)**, targeting **Android only** for v1. Platform-specific code (the notification listener) lives in Kotlin behind a platform channel.

## Consequences
- **Positive:** one codebase that can later reach iOS; fast UI iteration; strong testing story for pure Dart domain logic.
- **Negative:** native Android work still needed for capture; Flutter adds app size (~15–20 MB).
- **Follow-ups:** keep domain logic free of Flutter imports so it stays portable and fast to test.
