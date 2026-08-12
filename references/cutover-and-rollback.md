# Cutover and rollback

## Approval boundary

Do not execute this runbook from planning approval. Require explicit owner approval for the named project, source, destination, date, maintenance window, and exact operations.

## Cutover strategy

Choose one from evidence:

- **Maintenance window and final copy:** default for low-usage products when a short write freeze is acceptable.
- **Delta migration:** use when export/import duration exceeds the acceptable freeze and changed rows can be captured reliably.
- **Dual-write or CDC:** use only when near-zero downtime is required and the added consistency, idempotency, observation, and rollback complexity is justified.

Do not invent dual-write late in a migration. It is product engineering, not a toggle.

## Pre-cutover gate

Confirm:

- rehearsal exit gate passed on the intended architecture;
- source and destination backups exist and are restorable;
- exact source and destination identities are reverified;
- destination secrets are configured without entering source control or reports;
- migrations, data, auth, storage, functions, jobs, queues, webhooks, domains, and monitoring have named owners;
- active-function and scheduled-job allowlists are approved;
- side effects remain disabled until their activation step;
- user communication, maintenance mode, and support coverage are ready;
- go/no-go and rollback decision makers are available.

## Deliberate sequence

Adapt the order to the product, but document every dependency:

1. announce maintenance and stop or fence source writes;
2. pause jobs, queue consumers, outreach, email, and payment-triggering automation;
3. capture final backup or delta and immutable evidence identifiers;
4. import schema, data, auth, and storage in the rehearsed order;
5. reconcile before directing traffic;
6. deploy only allowlisted backend functions with side effects disabled;
7. add and verify new webhooks in test or controlled mode;
8. deploy the frontend and verify its exact backend target;
9. change traffic and DNS in the documented order;
10. verify authoritative DNS, hosting assignment, certificate, HTTPS, redirects, canonical host, human traffic, and bot traffic separately;
11. activate payment, email, queue, and schedule components one at a time with observation between steps;
12. run smoke journeys and financial/message reconciliation;
13. end maintenance only after the written exit gate passes.

Prevent both frontends from writing to different backends. If the old frontend remains available for rollback, either point it at the new backend or keep it write-fenced according to the approved rollback design.

## Webhook overlap

Adding the destination endpoint before removing the source may deliver the same event twice. Record:

- provider retry window;
- endpoint activation time;
- unique signing secret per endpoint;
- event allowlist;
- idempotency key and uniqueness constraint;
- duplicate reconciliation query;
- safe disable order.

## Rollback decision record

For every rollback trigger state:

- symptom and threshold;
- observation source;
- decision owner;
- safe stopping point;
- frontend action;
- backend/data action;
- webhook/job/queue/payment/email action;
- user communication;
- data written since cutover;
- irreversible effects and reconciliation required.

Distinguish:

- **frontend rollback:** route traffic or deploy an older build;
- **backend rollback:** restore service code while preserving compatible data;
- **data rollback:** restore or reverse writes with an explicit loss/reconciliation decision;
- **side-effect recovery:** reconcile payments, messages, webhooks, and notifications that cannot be unsent;
- **DNS rollback:** restore records while accounting for caches and certificate state.

Never describe a frontend rollback as full migration rollback.

## Stabilisation

For an owner-approved observation period:

- monitor authentication, primary journeys, payments, email, webhooks, queues, jobs, storage, errors, latency, and support issues;
- reconcile delayed webhooks, retries, queued work, and financial totals;
- verify scheduled backups and perform a restore test;
- retain source evidence and the old Lovable backend without accepting new writes;
- rotate credentials where cutover exposure or overlap justifies it;
- update decision ledgers, runbooks, provider identities, and recovery ownership.

## Decommissioning

Require a separate explicit owner decision. Before deleting or cancelling:

1. confirm the stabilisation gate and restore test passed;
2. export final audit and recovery artifacts;
3. disable old jobs, queues, webhooks, email, AI, and payment callbacks;
4. verify no traffic or writes reach the old platform;
5. record any intentionally retained project, backup, domain, or account;
6. remove access and credentials in a recoverable order;
7. cancel billing only after dependencies are proved absent.

Deletion is not proof of independence. The proof is that all active journeys and operational controls work on the owner-controlled stack.
