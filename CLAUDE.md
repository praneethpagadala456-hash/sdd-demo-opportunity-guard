# CLAUDE.md

Project-specific conventions for AI-assisted development on this Salesforce DX project. These rules are binding for any code the agent generates or modifies.

## Apex

- **Sharing**: Every top-level Apex class MUST declare an explicit sharing keyword (`with sharing` by default; `without sharing` only with a one-line comment justifying why, e.g. a controller that must aggregate cross-user data for a dashboard). Never leave sharing unspecified.
- **Handler pattern**: Triggers contain no logic. Each trigger delegates immediately to a single `<SObject>TriggerHandler` class (one trigger per object). The handler class holds one method per context (`beforeUpdate`, `afterInsert`, etc.) and receives `Trigger.new` / `Trigger.oldMap` as parameters — it does not reach into `Trigger.*` globals itself, so it stays unit-testable outside a trigger context.
- **No SOQL/DML in loops**: Never issue a SOQL query or DML statement inside a `for`/`while` loop. Bulkify: query/collect once outside the loop (e.g. into a `Map<Id, ...>`), loop over in-memory collections only, then issue at most one DML statement per operation type per invocation.
- **Never hardcode Salesforce setup-object metadata.** Values like picklist order, record type Ids, or profile Ids must be queried from their source setup object, not hardcoded as literals or inferred from assumed ordering. Salesforce admins can and do reorder/rename stages; hardcoded logic silently breaks when they do.
- Bypass logic (feature flags, guard overrides) is granted via Custom Permission + Permission Set, checked with `FeatureManagement.checkPermission('Permission_API_Name')` — never via profile name string-matching or hardcoded User Ids.

## LWC

- Any navigation to a record, list view, or another page uses `NavigationMixin` — never a hardcoded URL or `window.location`.
- Server calls go through an `@AuraEnabled(cacheable=true)` Apex method where the data is read-only; use `@wire`, not imperative Apex calls, unless the action is a write or depends on runtime-only input.

## Metadata / retrieval

- Before generating or referencing any field, object, or picklist value, confirm it exists in the org via `sf sobject describe` or a SOQL query against the real org — do not assume or hallucinate API names. See the graded quiz note in this project's history: the base retrieval command is `sf project retrieve start`.

## Testing

- Every Apex class/trigger with logic ships with a `@isTest` class covering: the primary allowed path, the primary blocked/guarded path, a bulk (200-record) scenario, and any explicitly called-out edge case from the feature's spec.md.
- Tests must not depend on existing org data (no `SELECT ... FROM Account LIMIT 1` assumptions) — create all test data in the test method or a `@testSetup`.
- Coverage bar: org default (≥75% overall, and the new class/trigger itself should sit meaningfully above that, not skate the line).
