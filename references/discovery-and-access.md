# Discovery and access

## Purpose

Prove authority, project identity, production identity, and access before designing or executing a migration.

## Authority preflight

Record:

- owner and authorised operator;
- exact product and local project path;
- canonical repository, organisation, branch, and revision;
- working-tree state and any user-owned changes;
- current production frontend, backend, domains, DNS, registrar, and deployment branch;
- requested stage and explicitly prohibited operations;
- evidence sources read, with dates;
- unresolved ambiguity and the hard stop it creates.

Use this wording when scope is narrow:

> Authorised: read-only inspection and a written plan. Not authorised: file edits, commits, pushes, deployments, provider changes, database writes, DNS, email, payments, or decommissioning.

Change that statement only to match explicit owner approval.

## Evidence order

Prefer evidence in this order:

1. current explicit owner instruction;
2. owner-decision ledger and operations runbook;
3. provider dashboards or APIs showing the correct account and target;
4. canonical repository, deployment linkage, and current production revision;
5. tests and contracts;
6. local configuration and environment-variable names;
7. historical plans and memory, labelled as potentially stale.

Do not let a stale `.env`, project reference, screenshot, or remembered provider override the owner ledger. A successful connector call proves only that some account responded.

## Read-only identity checks

For each system capture an owner-safe evidence reference rather than credentials:

- account or organisation label;
- project, site, workspace, or domain label;
- environment such as production, preview, rehearsal, or development;
- read-only method used;
- date verified;
- mismatch or missing access.

Never paste session cookies, tokens, API keys, database URLs, signing secrets, recovery codes, private keys, or full credential-bearing remote URLs into a report.

## Access matrix

Cover these areas:

1. Lovable workspace and project ownership
2. canonical Git repository and organisation
3. database organisation and project
4. frontend hosting project and production branch
5. DNS provider and zone
6. registrar and registrant control
7. authentication providers, redirect URLs, and email delivery
8. transactional email provider and sending domains
9. payment account, products, webhooks, and mode
10. storage buckets and administrative access
11. scheduled jobs, queues, workers, and their control plane
12. AI providers and gateways
13. analytics, monitoring, logs, and error reporting
14. recovery accounts, billing ownership, and 2FA

Use the statuses consistently:

- **Green:** correct account and exact target verified read-only; required recovery and billing control are understood.
- **Amber:** access exists but the owner, target, environment, recovery path, or operational control is incomplete.
- **Red:** access is absent, belongs to the wrong account, or cannot be proved.

Do not average the matrix into a false green. State which red or amber item blocks which migration stage.

## Deployment-linkage check

Before any push, verify:

- which repository and branch the host watches;
- whether preview and production builds are automatic;
- whether database or function deployments run in CI;
- whether a push can trigger DNS, payments, email, or other side effects;
- which revision is currently live.

If linkage is unknown, treat a push as a possible production deployment and stop.

## Stage exit gate

Discovery passes only when:

- the project and current production stack are unambiguous;
- the authorised scope is written down;
- the access matrix is complete enough for the next stage;
- every blocking red or amber item has an owner decision or remediation path;
- no secret value entered the evidence report.
