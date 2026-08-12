# Rehearsal and reconciliation

## Rehearsal safety envelope

Use a clean isolated destination with no production traffic. Disable or safely replace:

- payment capture and live payment webhooks;
- authentication and transactional email to real users;
- SMS, push, outreach, and partner/customer notifications;
- cron, queues, workers, retries, and automated mutations;
- production DNS, domains, callback URLs, and cache invalidation;
- external integrations that charge, send, publish, or mutate.

Use test mode, mocks, sinks, or an explicit recipient allowlist. Record every suppression mechanism and test that it works.

## Schema strategy

Attempt a clean migration replay first. Capture exact failures and determine whether they are caused by order, missing extensions, stale assumptions, external dependencies, or historical drift.

If replay is not reproducible:

1. preserve the original chain as evidence;
2. create a schema-only snapshot from an approved source;
3. remove data, auth users, secrets, credentials, private endpoints, provider-owned state, and unsafe schedules;
4. separate raw evidence from the reviewed clean baseline;
5. add deterministic bootstrap only for approved reference data and infrastructure;
6. validate the baseline in a second disposable destination before adoption;
7. do not squash or replace history without an explicit owner decision.

## Data snapshot

Define the snapshot point, write behaviour during export, import order, identifier preservation, sequence handling, large-object strategy, and delta approach. Preserve primary keys and relationships wherever possible.

For auth, prove whether password hashes, identities, UUIDs, MFA and metadata can be exported and imported from the actual source. If not, design a controlled reset or mapping process and verify every dependent foreign key.

For storage, preserve paths and metadata and reconcile content, not just bucket creation.

## Reconciliation report

Record source and destination evidence for:

- table row counts;
- critical filtered counts by tenant/status/date;
- sums or aggregates tied to money, credits, orders, or usage;
- orphan and foreign-key checks;
- auth user and identity counts;
- storage bucket, object, byte, and checksum totals;
- queue depth and dead-letter state, with consumers disabled;
- scheduled-job definitions, with execution disabled;
- functions on the reviewed allowlist;
- webhook configuration in test or disabled state.

Explain every variance. An expected variance needs an owner-approved reason; unexplained variance fails the gate.

## Security validation

Test:

- anonymous, authenticated, tenant, staff, and admin boundaries;
- RLS and grants on sensitive tables and views;
- security-definer routines and RPC authorisation;
- service-role use confined to trusted backend code;
- function authentication and rate limiting;
- cross-tenant reads and writes;
- storage policy isolation;
- webhook signature and replay handling;
- fail-closed behaviour for charging and sending.

## Business-journey proof

Derive journeys from the actual product. For each journey record starting state, user role, actions, expected writes, messages, payments, allocations, and final state.

At minimum test:

- sign-up, verification, sign-in, sign-out, and recovery;
- the primary customer transaction or request;
- staff/admin processing;
- payment or credit behaviour in test mode where applicable;
- email/notification creation and safe delivery;
- storage upload and retrieval where applicable;
- scheduled or queued processing under controlled activation;
- tenant isolation and audit history;
- cancellation, failure, retry, and duplicate submission.

A passing build, homepage, health check, or function deployment is not completion evidence.

## Exit gate

Rehearsal passes only when:

- schema application is reproducible from documented artifacts;
- data, auth, and storage reconciliation passes or every variance is approved;
- no unintended external side effect occurred;
- RLS and tenant isolation pass;
- critical business journeys pass end to end;
- the active-function allowlist is confirmed;
- cutover and rollback assumptions were updated from rehearsal evidence;
- defects were recorded and the failed sections rerun.
