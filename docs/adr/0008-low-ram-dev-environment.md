# ADR-0008: Low-RAM dev environment, physical device, no emulator

- **Status:** Accepted
- **Date:** 2026-12-13
- **Deciders:** Chief Architect

## Context
Dev laptop: i5-10300H, **8 GB RAM** (often ~1 GB free), C: 72 GB free, D: 205 GB free. Android Studio + emulator + browser would exhaust memory. Notification capture must be tested on a real device anyway.

## Decision
- Use **VS Code + Flutter SDK + Android command-line tools**; no Android Studio IDE, no emulator.
- All tooling and caches on **D:** (`D:\dev\flutter`, `D:\dev\android-sdk`, `GRADLE_USER_HOME=D:\dev\gradle`, `PUB_CACHE=D:\dev\pub-cache`).
- Gradle heap capped at **2 GB**, max 2 workers, no parallel builds.
- Test on the CEO's **Samsung S26 Ultra** over USB debugging.
- Agent teams never run builds concurrently.

## Consequences
- **Positive:** workable on current hardware at ₹0; realistic device testing.
- **Negative:** slower builds; no automated UI tests on emulators in v1.
- **Follow-ups:** revisit if RAM is upgraded to 16 GB (~₹2,500–3,500).
