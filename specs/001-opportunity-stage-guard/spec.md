# Feature Specification: Opportunity Stage Regression Guard

**Feature Branch**: `feature/opportunity-stage-guard`

**Created**: 2026-07-30

**Status**: Draft

**Input**: User description: "Guard against moving an Opportunity's Stage backward (e.g. from Closed Won back to an open stage) unless the user holds a bypass permission."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Block backward stage movement (Priority: P1)

A sales rep or manager edits an Opportunity and changes `StageName` to an earlier stage than it currently holds (e.g. from "Negotiation/Review" back to "Qualification", or from "Closed Won" back to an open stage). The system rejects the update with a clear validation error, preserving pipeline/forecast integrity, unless the user holds the bypass permission.

**Why this priority**: This is the core business rule motivating the feature — without it, reps can quietly walk back forecast-committed stages (accidentally or to manipulate pipeline reporting), which undermines forecast trust.

**Independent Test**: Update a single Opportunity's `StageName` from "Negotiation/Review" to "Prospecting" as a user without the bypass permission; confirm the DML is rejected with an error naming the field.

**Acceptance Scenarios**:

1. **Given** an Opportunity currently at "Negotiation/Review", **When** a user without the bypass permission updates `StageName` to "Qualification", **Then** the update is rejected with a validation error.
2. **Given** an Opportunity currently at "Closed Won", **When** a user without the bypass permission updates `StageName` to any open stage, **Then** the update is rejected with a validation error.
3. **Given** an Opportunity currently at "Qualification", **When** a user without the bypass permission updates `StageName` to "Negotiation/Review" (a forward move), **Then** the update succeeds normally.
4. **Given** an Opportunity currently at "Closed Won", **When** a user without the bypass permission updates `StageName` to "Closed Lost", **Then** the update is rejected with a validation error, even though `OpportunityStage.SortOrder` for "Closed Lost" (10) is numerically higher than "Closed Won" (9).
5. **Given** an Opportunity currently at "Closed Lost", **When** a user without the bypass permission updates `StageName` to "Closed Won", **Then** the update is rejected with a validation error.

---

### User Story 2 - Bypass permission for authorized correction (Priority: P2)

An admin or ops user occasionally needs to correct a genuine data-entry mistake (e.g. an Opportunity was advanced to the wrong stage by error). Users holding a specific Custom Permission can move an Opportunity's stage backward without restriction.

**Why this priority**: Without an escape hatch, legitimate corrections become impossible without direct data tooling (Data Loader / Workbench), which is a worse outcome than the rule it's meant to enforce.

**Independent Test**: Assign the bypass Permission Set to a test user; confirm that user can move any Opportunity's `StageName` backward successfully, including from a closed stage.

**Acceptance Scenarios**:

1. **Given** a user with the `Bypass_Stage_Guard` Custom Permission, **When** they update any Opportunity's `StageName` to an earlier stage, **Then** the update succeeds.

---

### User Story 3 - Bulk-safe enforcement (Priority: P3)

A bulk data operation (Data Loader, an integration, or an Apex batch) updates 200+ Opportunities in a single transaction, some of which include backward stage moves.

**Why this priority**: Real org usage is rarely single-record; the guard must not degrade performance or hit governor limits under bulk load, and must apply the rule per-record independently.

**Independent Test**: Update 200 Opportunities in one DML call, where a subset move backward and the rest move forward or stay the same; confirm only the backward-moving subset is rejected, and no SOQL/DML-in-loop governor limit issues occur.

**Acceptance Scenarios**:

1. **Given** a batch of 200 Opportunity updates mixing forward, unchanged, and backward stage moves, **When** the batch is committed, **Then** exactly the backward-moving records are rejected and the rest succeed, in a single trigger invocation with no per-record SOQL.

---

### Edge Cases

- What happens when an Opportunity is **newly inserted** (no prior `StageName` to compare against)? → Guard does not apply on insert; there is no "backward" without a prior value.
- What happens when an update does **not change `StageName`** at all (e.g. only `Amount` changes)? → Guard does not evaluate; no restriction on non-stage-changing updates regardless of current stage.
- What happens when the **new value equals the old value**? → No-op for guard purposes; allowed.
- What happens when a user with the bypass permission is part of a **bulk update mixed with non-bypassed users**? → Not applicable — DML runs under one running user's permission set assignments per transaction; the guard checks the running user once per invocation, not per record.
- What happens when an Opportunity moves from a **closed stage back to an open stage** (e.g. Closed Won → Qualification)? → Rejected (covered by Acceptance Scenario 1.2), same as any backward move.
- What happens when an Opportunity moves **between the two closed stages** (Closed Won → Closed Lost, or Closed Lost → Closed Won)? → Rejected in both directions, regardless of `SortOrder`. **Corrected during spec review**: this org's real `OpportunityStage` data has `Closed Won` at `SortOrder 9` and `Closed Lost` at `SortOrder 10` — a higher SortOrder than Closed Won. A rule based on `SortOrder` comparison alone would incorrectly *allow* Closed Won → Closed Lost (10 is not less than 9) while blocking the reverse direction only by accident of that numbering. Reversing either closed outcome is a forecast-integrity violation the same way reopening a closed deal is, so this case is guarded explicitly by checking `IsClosed` independent of `SortOrder`, not inferred from it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST reject an Opportunity update when `StageName` changes to a stage with a lower `OpportunityStage.SortOrder` than the record's prior `StageName`, unless the running user holds the bypass Custom Permission.
- **FR-001a**: System MUST reject an Opportunity update when both the prior and new `StageName` are closed stages (`IsClosed = true`) and the two differ (i.e. Closed Won ↔ Closed Lost in either direction), unless the running user holds the bypass Custom Permission. This check is evaluated independently of `SortOrder` — it MUST NOT be inferred from `SortOrder` comparison alone (see spec-review correction under Edge Cases).
- **FR-002**: System MUST allow an Opportunity update when `StageName` changes to a stage with an equal or higher `SortOrder` than the prior value, **and** the transition is not a closed-to-closed flip covered by FR-001a.
- **FR-003**: System MUST allow all Opportunity updates where `StageName` is unchanged, regardless of the current stage.
- **FR-004**: System MUST NOT evaluate this guard on Opportunity insert.
- **FR-005**: System MUST expose the bypass as a Custom Permission (`Bypass_Stage_Guard`) grantable via a dedicated Permission Set, checked via `FeatureManagement.checkPermission`.
- **FR-006**: System MUST evaluate and reject records individually within a single bulk DML operation (no per-record SOQL/DML), rejecting only the offending records via `addError` while allowing compliant records in the same batch to proceed.
- **FR-007**: The validation error message MUST name the field and state both the attempted and current stage, so the user understands what was rejected and why.

### Key Entities

- **Opportunity**: The guarded record; relevant field is `StageName`.
- **OpportunityStage**: Standard setup object; `SortOrder` field provides the authoritative stage ordering used to determine "backward."
- **Bypass_Stage_Guard (Custom Permission)**: Grants exemption from the guard; assigned via a Permission Set.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of unauthorized backward `StageName` transitions (single-record and bulk), including closed-to-closed flips (FR-001a), are rejected in testing, with zero false positives on same-or-forward transitions.
- **SC-002**: Users holding the bypass permission can move any Opportunity's stage backward with 0 rejections attributable to this guard.
- **SC-003**: A 200-record mixed-transition bulk update completes in a single trigger invocation with 0 additional SOQL queries per record (bulk-safe).
- **SC-004**: Apex test coverage for the new trigger/handler class is ≥ 90%, with all four Apex Requirements above independently assertable in test methods.

## Assumptions

- The org uses the standard `OpportunityStage` setup object and standard `StageName` picklist; no custom stage-tracking field exists elsewhere.
- "Backward" is defined purely by `OpportunityStage.SortOrder` comparison between the old and new stage values.
- The bypass permission is granted sparingly (ops/admin users), not broadly, since it fully disables the guard for that user.
- This guard applies org-wide to all Opportunities regardless of RecordType or Sales Process (single sales process assumed; see Out of Scope).

## Out of Scope

- Enforcing different stage-order rules per Sales Process / RecordType when an org has multiple sales processes with different stage sets — this org uses a single default sales process. Multi-process support is a future enhancement, not built here.
- Auditing/logging of blocked attempts beyond the standard validation error surfaced to the user (no custom audit object or Platform Event).
- Any UI/LWC surface (e.g. a visual stage-progress guard on the record page) — this is a server-side data-integrity guard only, not a UX feature.
- Reversing a change after the fact (this only blocks the update attempt; it does not provide an "undo" or approval-workflow path for legitimate corrections beyond the bypass permission).
