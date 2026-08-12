---
name: migrate-lovable-to-owned-stack
description: Safely audit, plan, rehearse, execute, validate, stabilise, or decommission migrations from Lovable-managed applications to owner-controlled infrastructure. Use for Lovable Cloud or Lovable-connected projects involving GitHub, Supabase or another database, hosting, domains and DNS, authentication, storage, Edge Functions, jobs and queues, payments, transactional email, AI gateways, analytics, webhooks, or external integrations. Also use for migration-readiness reviews, access matrices, dependency inventories, rehearsal plans, cutover runbooks, rollback decisions, and post-migration reconciliation.
---

# Migrate Lovable To Owned Stack

## Safety contract

Treat migration as a sequence of independently authorised operations. Permission to inspect or plan does not authorise local edits, provider changes, preview deployments, production deployments, database writes, DNS changes, payment changes, email sends, or decommissioning.

Default to read-only discovery. Before any mutation:

1. Name the project, repository, revision, environment, provider, owning account, target, and authorised action.
2. Read the project's owner decisions, status, runbooks, deployment identity, and global lessons.
3. Verify the target through current read-only evidence. Do not trust memory, a stale environment file, or a connector response alone.
4. State the rollback boundary and irreversible side effects.
5. Obtain separate owner approval for the exact stage.

Stop on project, account, provider, environment, branch, deployment linkage, or target ambiguity. Never print or commit secret values. Treat a push to a production-linked branch as a possible deployment.

## Start here

1. Confirm the request is inspection, planning, local preparation, rehearsal, preview deployment, production deployment, DNS, data migration, payment work, or decommissioning.
2. Inspect the exact repository and read its durable decision sources before drawing conclusions.
3. Run the read-only inventory scripts when appropriate:
   - `scripts/inventory_lovable_project.ps1` for repository identity and portable assets.
   - `scripts/scan_provider_dependencies.ps1` for provider and side-effect evidence.
   - `scripts/build_access_matrix.ps1` after collecting owner-safe access evidence.
4. Keep generated evidence outside the project unless the owner separately approves documentation changes.
5. Route detailed work through the references below.

## Gated workflow

### Stage 0 — Authority and preflight

Confirm the project path, canonical repository, branch, revision, working tree, current production frontend and backend, domain, DNS provider, deployment branch, and exact authorised scope. Read [discovery-and-access.md](references/discovery-and-access.md). Stop if identity is not proved.

### Stage 1 — Ownership and access

Build a red/amber/green matrix for Lovable, source control, database, hosting, DNS, registrar, authentication, email, payments, storage, jobs and queues, AI, monitoring, billing, recovery, and 2FA. Green means the correct account and target were verified, not merely that a tool responded. Use [discovery-and-access.md](references/discovery-and-access.md).

### Stage 2 — Dependencies and side effects

Inventory schema, migrations, grants, RLS, auth, storage, functions, callers, jobs, queues, webhooks, email, AI, routing, environment-variable names, and all actions that can charge, send, notify, or mutate. Create an explicit active-function allowlist. Never bulk-deploy every discovered function. Use [dependency-inventory.md](references/dependency-inventory.md) and [provider-portability.md](references/provider-portability.md).

### Stage 3 — Architecture and plan

Compare destination options from evidence. Prefer the smallest owner-controlled architecture that preserves behaviour. Do not rewrite a Supabase-dependent application onto another database merely to exit Lovable unless the owner adopts that rewrite.

Produce four to six phases. For each phase record scope, owner decisions, prerequisites, actions, verification, exit gate, rollback boundary, and prohibited actions. Choose among a short maintenance window and final copy, a delta migration, or engineered dual-write/CDC. Default to a short maintenance window for a low-usage product unless evidence requires more complexity.

Keep frontend rollback separate from database rollback. A hosting rollback cannot reverse schema or data writes, captured payments, sent messages, processed webhooks, or DNS propagation.

### Stage 4 — Rehearsal

Use a clean isolated destination. Replay migrations without silently rewriting history. If replay is not reproducible, design and review a baseline strategy. Preserve identifiers and relationships, reconcile data and storage, validate RLS and tenant isolation, and test real business journeys. Keep payments, outbound email, outreach, cron, queues, and other side effects disabled or safely restricted. Use [rehearsal-and-reconciliation.md](references/rehearsal-and-reconciliation.md).

Do not mark rehearsal complete without reconciliation evidence and journey evidence.

### Stage 5 — Controlled cutover

Require separate owner approval. Define the write freeze, final backup or delta, import order, reconciliation gate, secrets handling, webhook overlap, job activation order, traffic sequence, DNS/TLS verification, monitoring, and split-brain prevention. Use [cutover-and-rollback.md](references/cutover-and-rollback.md).

### Stage 6 — Stabilisation and decommissioning

Observe for an owner-approved period, verify backups with a restore test, reconcile delayed work, rotate credentials where appropriate, update durable project records, and disable old jobs and webhooks before deletion. Retain Lovable as rollback until the owner separately approves decommissioning. Record intentionally retained dependencies.

## Required outputs

Produce only the artifacts needed for the authorised stage:

- ownership and access matrix;
- dependency and side-effect inventory;
- provider portability report;
- architecture recommendation and unresolved owner decisions;
- phased plan with exit gates;
- rehearsal checklist and reconciliation report;
- cutover runbook and rollback decision record;
- stabilisation and decommissioning checklist.

Label every claim as verified, owner-confirmed, inferred, proposed, blocked, or stale. Separate current evidence from historical plans.

## Hard stops

Stop and report the blocker when:

- project or provider identity is ambiguous;
- the canonical repository or production branch is unverified;
- the working tree contains conflicting user changes;
- required access is in the wrong account or environment;
- auth users, identities, UUID relationships, storage objects, or secrets cannot be exported as assumed;
- a rehearsal would contact real users, charge money, or run live jobs;
- data reconciliation or tenant-isolation checks fail;
- webhook overlap can create duplicate processing;
- rollback would create split-brain writes;
- business journeys have not been proved.

Fail closed on charging and sending when authorisation is uncertain.

## Reference routing

- Read [discovery-and-access.md](references/discovery-and-access.md) for authority preflight, identity proof, and the access matrix.
- Read [dependency-inventory.md](references/dependency-inventory.md) for inventory fields, function classification, and side-effect mapping.
- Read [provider-portability.md](references/provider-portability.md) when choosing destinations or replacing Lovable-managed services.
- Read [rehearsal-and-reconciliation.md](references/rehearsal-and-reconciliation.md) before preparing or evaluating a rehearsal.
- Read [cutover-and-rollback.md](references/cutover-and-rollback.md) only when planning or executing cutover, rollback, stabilisation, or decommissioning.
- Read [alcatraz-case-study.md](references/alcatraz-case-study.md) for the transferable evidence behind the safeguards.
- Read [validated-lessons.md](references/validated-lessons.md) when reviewing outcomes or proposing a reusable-skill update.

## Continuous improvement

After a real rehearsal or migration, compare outcomes with this workflow. Keep product-specific findings in that product's repository. Propose only cross-project lessons for `references/validated-lessons.md`; do not self-modify. Require owner approval, supersede contradictory guidance, add a proportionate regression check, rerun the official skill validator and affected scripts, and forward-test against historical Alcatraz evidence, a complex read-only project, and a generic scenario.

Never store project IDs, private endpoints, secrets, customer data, or short-lived provider facts in this skill.
