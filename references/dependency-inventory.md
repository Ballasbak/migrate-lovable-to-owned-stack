# Dependency and side-effect inventory

## Inventory model

Record each dependency with:

- component and purpose;
- current provider and environment;
- code or configuration evidence;
- runtime caller and downstream systems;
- data owned and identifier relationships;
- secret names only, never values;
- portability status;
- rehearsal safety;
- cutover order;
- rollback impact;
- owner decision or blocker.

Label observed code separately from proven runtime use. A file existing in the repository does not prove it is deployed or active.

## Database

Inventory:

- schemas, tables, views, enums, extensions, sequences, and materialised views;
- migrations and whether a clean replay succeeds;
- functions, triggers, grants, ownership, RLS policies, security-definer routines, and publications;
- cron, networking, Vault, queue, or provider-specific extensions;
- migration history drift between repository and live database;
- tables or schemas not represented in migrations;
- foreign keys, UUID relationships, generated values, and idempotency constraints.

Do not “fix” an unreplayable chain silently. Preserve raw evidence and design a reviewed baseline strategy.

## Authentication

Inventory:

- user count and identity providers;
- application references to auth user UUIDs;
- password-hash export capability from the actual source;
- identity records, MFA, sessions, redirect URLs, email templates, hooks, SMTP, and domain configuration;
- service roles, anonymous keys, JWT configuration, and custom claims by name or purpose only.

Never assume password hashes or OAuth identities can be imported. If not, design an owner-approved reset or UUID remap and prove referential integrity.

## Storage

Inventory every bucket, access policy, object count, byte total, path convention, public/private setting, content type, and application caller. Reconcile source and destination by counts and checksums or another content-aware method. A bucket existing is not proof that its objects transferred.

## Functions, jobs, and queues

For every function or worker record callers, authentication, side effects, environment variables, external endpoints, deployment state, and whether it belongs on the active allowlist.

Use these activity classes:

- **active and customer-critical**;
- **active but non-critical**;
- **manual/admin-only**;
- **scheduled**;
- **legacy or uncertain**.

Also mark rehearsal safety separately:

- **safe with isolated data**;
- **safe only with mocks/test mode/restricted recipients**;
- **unsafe for rehearsal until disabled or rewritten**.

Treat static scanning as a candidate classification only. Confirm runtime activity through current deployment and logs. Never bulk-deploy every folder found under a functions directory. Build an explicit reviewed allowlist.

For schedules and queues map:

- scheduler and timezone;
- SQL or HTTP target;
- authentication method;
- queue and dead-letter queue names;
- retry and idempotency behaviour;
- ownership of consumers;
- pause, drain, replay, and recovery procedures.

## Payments and webhooks

Map account and mode, products/prices, Connect or marketplace relationships, endpoint destinations, event allowlists, signing-secret names, idempotency keys, retries, duplicate handling, and financial reconciliation.

Adding a new endpoint before disabling the old one can create duplicates. Define overlap behaviour and prove idempotency. A frontend rollback cannot reverse captured money or webhook-driven writes.

## Email and messaging

Separate:

- authentication email;
- application transactional email;
- queued or scheduled email;
- marketing/outreach email;
- SMS, push, chat, and admin notifications.

Map sender domains, DNS records, templates, hooks, queues, suppression, delivery logs, retries, recipients, and transport credentials by name. Ordinary transactional email may be portable while authentication email remains attached to Lovable.

## AI and external APIs

Record gateway/provider, models, request and response contract, structured-output format, rate limits, safety controls, data sent, fallback, billing owner, and secret names. Treat a provider-compatible API shape as evidence, not proof of portable credentials or terms.

## Routing and search surfaces

Inventory host-based routing, redirects, canonical hosts, TLS, robots, sitemap, prerendering, cache invalidation, application base URLs, callback URLs, and hard-coded domains. Verify human and bot traffic separately when a worker or prerender service branches on user agent.

## Side-effect map

Flag every component capable of:

- charging, refunding, issuing credits, or altering subscriptions;
- sending email, SMS, push, or outreach;
- notifying customers, partners, staff, or external systems;
- mutating records through jobs, queues, webhooks, or admin tools;
- publishing, deleting, or changing public routing.

Default all flagged components to disabled during rehearsal until a restricted test is defined.

## Stage exit gate

The inventory passes only when:

- every critical journey maps to its data, functions, integrations, and side effects;
- active and uncertain functions are separated;
- an active-function allowlist is ready for review;
- hard-coded URLs and provider-specific contracts are identified;
- secret names are recorded without values;
- unknowns are listed as blockers, not filled with assumptions.
