# Changelog

All notable changes to Kasho are recorded here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning: [SemVer](https://semver.org/) once the app ships.

## [Unreleased]

### Added
- Product and technical blueprint (`BLUEPRINT.md`): product decisions, money model, persona, architecture, roadmap.
- Documentation set: docs index, engineering process, git conventions, work package and phase report templates, ADRs 0001–0008, phase 0 tracker.

### Added (Phase 1A: core engine)
- Money and CalendarDate core types; domain contracts for ledger, cycles, goals, budget engine, persona, repositories.
- Budget engine: salary cycles, stable daily allowance, variable fixed costs, opening credit card liability, transfers, refunds, goal spending and overflow, range and multi-cycle goals with priority allocation, range-goal surplus release, truth check.
- Encrypted on-device database (Drift + SQLite3MultipleCiphers) with repositories for all domain contracts.
- Purse persona: moods, 3 personalities × English/Hinglish message bank, streaks, surprise-mode redaction, Indian rupee formatting.
- Persona A scenario suite (A-01…A-26); 376 tests passing.
- Engineering backlog and ADR-0009.

### Added (Phase 1B: WP 1b-00 engine hardening)
- Cycle close (ADR-0010): goal progress is saved when a cycle ends, so multi-cycle goals keep their balance (B-01); month-end leftover goes to a goal, carries over, or splits (default after 2 days → top-priority goal); an overspent cycle carries its deficit forward without touching goals.
- Real deposits to a goal fill that cycle's reserve first; only the excess reduces free money (B-06).
- Salary attribution (B-02): salary is its own transaction type; a salary funds the next cycle only when its own cycle already had earlier pay, so late pay stays put and an early salary or festival advance funds the next cycle, and nothing ever cascades; bonuses and cashback add to the salary instead of replacing it.
- Settings screen: edit salary amount, add/edit/remove monthly bills, add a bank, cash or credit card (amount owed is set aside), change the purse voice. A bill added after its due date starts next month (schema v3).
- Released goal money is reported per goal (B-04); the purse can now react to a fixed cost above its max, released goal money, a changed goal reserve and an unrealistic goal (B-05).
- Truth check works after the first month: it starts from each account's real balance at the start of the cycle (B-03).
- Database schema v2 (`cycle_closes`, `goal_cycle_entries`) with the first migration and a migration test.

### Changed
- App name changed from "Batua" to **Kasho** (locked 2026-12-14; package `com.kashoapp.kasho`; trademark check before launch).
