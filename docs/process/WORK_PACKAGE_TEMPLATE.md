# Work Package Template

Every task given to a developer agent uses this structure. Incomplete WPs are not issued.

```markdown
# WP <phase>-<nn>: <title>

**Role:** <Platform Engineer | Core Engine Dev | Data Dev | Capture Dev | UI Dev | Persona Writer | QA>
**Branch:** wp/<phase>-<nn>-<slug>
**Depends on:** <WP ids or "none">

## Goal
<One paragraph: what this delivers and why it matters to the product.>

## Spec references
- BLUEPRINT §<x.y>
- ADR-<nnnn>
- Contract: <file path of interface to implement>

## Owned files (you may create/modify ONLY these)
- app/lib/...
- app/test/...

## Inputs
<Data, samples, designs or prior WPs this builds on.>

## Acceptance criteria
1. <Observable, testable statement>
2. ...

## Out of scope
- <Things explicitly NOT to do>

## Definition of Done
See docs/process/ENGINEERING_PROCESS.md §4. All items must be ticked in the report.

## Report back
- Summary of what was built
- DoD checklist with command outputs (analyze, format, test, coverage)
- Commit hashes
- Deviations from this WP and why
- Open questions for the Architect
```
