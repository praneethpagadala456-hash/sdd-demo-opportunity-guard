# Implementation Plan: Opportunity Stage Regression Guard

**Branch**: `feature/opportunity-stage-guard` | **Date**: 2026-07-30 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-opportunity-stage-guard/spec.md`

## Summary

Guard Opportunity `StageName` updates against backward movement (including closed-to-closed flips, per FR-001a) using a `before update` Apex trigger delegating to a handler class, with a Custom Permission bypass. Chosen over Flow for bulk-safety and testability reasons detailed below.

## Architecture Decision: Apex over Flow

**Decision**: Implement as an Apex trigger + handler class (`OpportunityTriggerHandler`), not a Record-Triggered Flow.

**Justification (one line)**: The rule requires a bulk-safe map lookup of `OpportunityStage.SortOrder`/`IsClosed` across all records in one trigger context plus a Custom Permission check per transaction — Apex does this in a single collection-based query and a plain conditional, while a Flow needs a Get Records element per evaluation path (or a per-record loop with a Get Records inside it) and has materially worse governor-limit and unit-test characteristics for this shape of bulk record-vs-record comparison logic.

**Elaboration** (beyond the one-liner, for reviewers who want the full reasoning):
- Flow *can* technically do this (a Get Records on `OpportunityStage` filtered by `MasterLabel`, compared via a Decision element), but a Record-Triggered Flow evaluates once per record by default; keeping it bulk-safe (one shared query for the whole batch, not one Get Records per record) requires either a Before-Save Flow with a Loop + collection variable, which is exactly the same "SOQL/DML in loop" problem Apex bulkification exists to solve, just built with declarative elements instead of code.
- Apex unit tests (`@isTest`) can assert exact error messages and run true 200-record bulk scenarios deterministically in CI; Flow testing (Flow Test / Flow debug) is comparatively weak for asserting bulk behavior and exact error text.
- This logic has zero UI/approval/notification component (out of scope per spec) — no user-facing screens, no case for Flow's strengths (guided UI, admin-editable business logic) apply here. If the bypass/allow-list logic later needs to become admin-configurable without a deploy, that would be a reason to revisit Flow or a Custom Metadata Type-driven approach — noted as a future option, not needed for this scope.
- This keeps with CLAUDE.md's established handler pattern (one trigger per object, logic in a testable handler class) already used elsewhere in this org's codebase (see existing `AccountTrigger` → handler pattern).

## Technical Context

**Language/Version**: Apex (org API v67.0, matching `sfdx-project.json`)

**Primary Dependencies**: None beyond the Salesforce platform — no external packages.

**Storage**: Standard `Opportunity` object; standard `OpportunityStage` setup object (read-only, queried not modified).

**Testing**: Apex `@isTest` classes, run via `sf apex run test`; org default coverage bar (≥75% overall, new class targeted ≥90%).

**Target Platform**: Salesforce (SddDemoorg sandbox for this exercise).

**Project Type**: Salesforce DX metadata (force-app source format).

**Performance Goals**: Zero additional SOQL queries per record in trigger context (one query for the whole `OpportunityStage` reference set per transaction, cached in a static variable for the transaction's lifetime).

**Constraints**: Must not exceed 100 SOQL queries / 150 DML statements per transaction (standard Apex governor limits); must remain correct at 200-record bulk (Salesforce's default trigger batch size).

**Scale/Scope**: Single trigger, single handler class, one Custom Permission, one Permission Set, one test class. No LWC/UI component (out of scope per spec).

## Constitution Check

*GATE: Must pass before task breakdown.*

This project's `.specify/memory/constitution.md` is still the unfilled template (no project-specific principles have been ratified yet) — there is nothing to check this plan against beyond the conventions already established in `CLAUDE.md` (sharing keyword, handler pattern, no SOQL/DML in loops, query-don't-hardcode metadata), which this plan follows. **No violations to justify.**

## Project Structure

### Documentation (this feature)

```text
specs/001-opportunity-stage-guard/
├── spec.md               # Feature specification (corrected at gate — see git history)
├── plan.md               # This file
└── tasks.md              # Task breakdown (next: /speckit-tasks equivalent)
```

### Source Code (repository root)

```text
force-app/main/default/
├── triggers/
│   ├── OpportunityStageGuard.trigger
│   └── OpportunityStageGuard.trigger-meta.xml
├── classes/
│   ├── OpportunityTriggerHandler.cls
│   ├── OpportunityTriggerHandler.cls-meta.xml
│   ├── OpportunityTriggerHandlerTest.cls
│   └── OpportunityTriggerHandlerTest.cls-meta.xml
├── permissionsets/
│   └── Stage_Guard_Bypass.permissionset-meta.xml
└── customPermissions/
    └── Bypass_Stage_Guard.customPermission-meta.xml
```

**Structure Decision**: Standard SFDX source-format layout under `force-app/main/default/`, matching the existing project's structure (no new package directories needed — this is a small, single-package addition).

## Test Approach

1. **Unit-level, `@isTest`, no org data dependency** — all test data created in `@testSetup` or inline per method (per CLAUDE.md: never assume existing org records).
2. **Coverage matrix** (each row is at least one test method):
   | Scenario | Expected |
   |---|---|
   | Backward move, no bypass (open→open) | Rejected |
   | Backward move, no bypass (closed→open) | Rejected |
   | Closed Won → Closed Lost, no bypass | Rejected (FR-001a — this is the case the spec-gate correction added) |
   | Closed Lost → Closed Won, no bypass | Rejected |
   | Forward move, no bypass | Allowed |
   | Same-stage update (no `StageName` change) | Allowed, guard not evaluated |
   | Backward move, WITH bypass permission | Allowed |
   | Insert (new Opportunity, any stage) | Allowed, guard not evaluated |
   | 200-record bulk mixed batch | Only backward-without-bypass records rejected; 0 extra SOQL per record (assert via `Limits.getQueries()` before/after) |
3. **Bypass test user setup**: create a test `User` (system-mode DML in test, standard pattern), assign the `Stage_Guard_Bypass` Permission Set, run assertions via `System.runAs`.
4. **Deployment verification**: after local test pass, deploy to `SddDemoorg` via `sf project deploy start` and run `sf apex run test` against the org to confirm coverage bar is met in the actual sandbox, not just via any local static-analysis proxy.

## Complexity Tracking

No constitution violations to justify — table intentionally omitted.
