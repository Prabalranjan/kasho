# Kasho Documentation Index

Kasho (formerly "Batua") is an Android app: a talking-purse companion that tells you
**how much you can safely spend today** while hitting all your savings goals.

| Document | Purpose | Owner |
|---|---|---|
| [`../BLUEPRINT.md`](../BLUEPRINT.md) | **Single source of truth**: product decisions, money model, persona, architecture, roadmap, open questions, risks, decision log | Chief Architect |
| [`process/ENGINEERING_PROCESS.md`](process/ENGINEERING_PROCESS.md) | Org model, workflow, Definition of Done, review and rejection loop | Chief Architect |
| [`process/GIT_CONVENTIONS.md`](process/GIT_CONVENTIONS.md) | Branching, commit message format, merge rules | Chief Architect |
| [`process/WORK_PACKAGE_TEMPLATE.md`](process/WORK_PACKAGE_TEMPLATE.md) | Template every task given to a developer agent must follow | Engineering Manager |
| [`process/PHASE_REPORT_TEMPLATE.md`](process/PHASE_REPORT_TEMPLATE.md) | Template for the report the CEO approves at each phase gate | Chief Architect |
| [`adr/`](adr/) | Architecture Decision Records: one file per significant technical decision | Chief Architect |
| [`test-data/`](test-data/) | Canonical test personas with golden numbers that engine tests and QA must reproduce | QA + Chief Architect |
| [`backlog.md`](backlog.md) | Known gaps, ranked by severity, plus architect rulings | Chief Architect |
| [`phases/`](phases/) | Status tracker per phase (scope, work packages, gate checklist) | Engineering Manager |
| [`../CHANGELOG.md`](../CHANGELOG.md) | Human-readable history of notable changes | Everyone |

## Rules
1. If code and docs disagree, **the docs are wrong until fixed**. Fix them in the same commit as the code.
2. Every significant technical decision gets an ADR. Every product decision gets a row in the BLUEPRINT decision log.
3. Docs are written for a reader who wasn't in the conversation.
