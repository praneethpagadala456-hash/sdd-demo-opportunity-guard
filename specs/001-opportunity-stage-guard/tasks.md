# Tasks: Opportunity Stage Regression Guard

**Input**: Design documents from `specs/001-opportunity-stage-guard/` (spec.md, plan.md)

**Tests**: Included — spec.md's Success Criteria (SC-004) and plan.md's Test Approach both require them.

**Organization**: Grouped by user story (US1 = core guard, US2 = bypass, US3 = bulk-safety), matching spec.md priorities.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on other unfinished tasks)
- **[Story]**: Which user story this task belongs to

## Phase 1: Setup (Shared Infrastructure)

- [ ] T001 Confirm real `OpportunityStage` field names/values via `sf sobject describe -s OpportunityStage -o SddDemoorg` and the SOQL query already run (done — see spec.md Edge Cases correction); no new retrieval needed since standard object.
- [ ] T002 [P] Create `force-app/main/default/customPermissions/Bypass_Stage_Guard.customPermission-meta.xml`
- [ ] T003 [P] Create `force-app/main/default/permissionsets/Stage_Guard_Bypass.permissionset-meta.xml` granting the `Bypass_Stage_Guard` Custom Permission

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core trigger/handler skeleton all user stories build on.

- [ ] T004 Create `force-app/main/default/triggers/OpportunityStageGuard.trigger` (before update, delegates to handler; no logic in trigger body, per CLAUDE.md handler pattern)
- [ ] T005 Create `force-app/main/default/classes/OpportunityTriggerHandler.cls` skeleton: `with sharing`, one public method `beforeUpdate(Map<Id, Opportunity> newMap, Map<Id, Opportunity> oldMap)`, one bulk SOQL query of `OpportunityStage` (MasterLabel/SortOrder/IsClosed) cached in a `Map<String, OpportunityStage>` keyed by MasterLabel, built once per invocation (no per-record SOQL — CLAUDE.md rule)

## Phase 3: User Story 1 — Block backward stage movement (P1) 🎯 MVP

**Goal**: Reject backward `StageName` moves (open→open and closed→open) for users without the bypass permission, per FR-001/FR-001a.

**Independent Test**: Update a single Opportunity's `StageName` backward as a non-bypassed user; confirm rejection with a field-level error.

- [ ] T006 [US1] Implement `SortOrder` backward-comparison logic in `OpportunityTriggerHandler` (FR-001)
- [ ] T007 [US1] Implement closed-to-closed flip detection independent of `SortOrder` (FR-001a) — **do not** infer from `SortOrder`; check both records' `IsClosed` flag from the cached `OpportunityStage` map
- [ ] T008 [US1] Wire `FeatureManagement.checkPermission('Bypass_Stage_Guard')` check that skips both T006 and T007 when true (FR-005)
- [ ] T009 [US1] Add `addError()` call with a message naming the field, attempted stage, and current stage (FR-007)
- [ ] T010 [US1] `OpportunityTriggerHandlerTest.cls`: test methods for backward open→open, backward closed→open, Closed Won→Closed Lost, Closed Lost→Closed Won, forward move, same-stage no-op, insert no-op — each asserting via `Database.update(..., false)` + `SaveResult.getErrors()` (not raw DML exceptions, so bulk partial-success assertions are possible later in T013)

## Phase 4: User Story 2 — Bypass permission (P2)

**Goal**: Users holding `Bypass_Stage_Guard` can move stages backward freely.

**Independent Test**: Assign the Permission Set to a test user; confirm backward moves succeed under `System.runAs`.

- [ ] T011 [US2] `OpportunityTriggerHandlerTest.cls`: create test `User`, assign `Stage_Guard_Bypass` Permission Set in `@testSetup`, add test method(s) asserting backward moves (including closed-to-closed) succeed under `System.runAs(bypassUser)`

## Phase 5: User Story 3 — Bulk-safe enforcement (P3)

**Goal**: Correct partial-success behavior and zero extra SOQL at 200-record scale.

**Independent Test**: 200-record mixed-transition bulk update; only backward-without-bypass records rejected; SOQL count unchanged regardless of batch size.

- [ ] T012 [US3] `OpportunityTriggerHandlerTest.cls`: bulk test method building 200 Opportunities with a mix of forward/same/backward transitions in one `update` DML, asserting per-record success/failure via `Database.SaveResult[]`
- [ ] T013 [US3] Same test: assert `Limits.getQueries()` delta for the whole 200-record operation equals the delta for a 1-record operation (i.e., O(1) queries, not O(n))

## Phase 6: Polish & Deployment

- [ ] T014 Run `sf apex run test` locally against `SddDemoorg` (not just deploy) — confirm all tests pass and coverage ≥ 90% on the new class (plan.md Test Approach step 4)
- [ ] T015 `sf project deploy start` to `SddDemoorg`, confirm no deploy errors
- [ ] T016 Re-run org-side `sf apex run test -o SddDemoorg` post-deploy to confirm coverage bar holds in the actual org, not just a local proxy
- [ ] T017 Update CLAUDE.md if any implementation-time correction reveals a durable rule not already captured (expected: SortOrder vs IsClosed distinction — see plan.md Architecture Decision)

## Dependencies

- T001-T003 (Setup) block nothing in Phase 2 except T008 needs T002/T003 to exist for the permission check to resolve to a real API name.
- T004-T005 (Foundational) block all of Phase 3-5.
- T006-T007 must both land before T010's full test matrix passes (T007 specifically covers the spec-gate-added FR-001a case).
- T011 depends on T002/T003 (needs the Custom Permission + Permission Set to exist to assign).
- T014-T016 depend on all prior phases being complete.
