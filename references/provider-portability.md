# Provider portability

## Decision rule

Choose destinations from current evidence and owner constraints. Do not copy the providers used by a previous migration. Preserve the portability lesson, not the provider choice.

Compare options on behavioural compatibility, data portability, security model, operational ownership, rollback complexity, support, region, cost evidence, and migration effort. Label costs and product limits with the date and source because they change.

## Portability matrix

For each capability record:

- current provider and exact role;
- destination candidates;
- portable code and configuration;
- non-portable credentials, identity, data, templates, or managed features;
- behaviour that must be rebuilt;
- verification journey;
- fallback and rollback boundary;
- owner decision.

## Common capability checks

### Source control and frontend hosting

Verify the canonical repository and protected production branch. Determine whether the frontend is a portable static or server-rendered build, which runtime features the host supplies, and whether CI also deploys backend resources. Verify environment names, redirects, headers, build outputs, domains, preview behaviour, and live revision.

### Database and backend services

Managed Supabase is often the lowest-change destination for a Supabase-dependent application, but confirm extensions, auth, storage, Edge Functions, realtime, queues, cron, network access, backups, logs, and quotas. Do not assume another Postgres service reproduces Supabase behaviour.

### Authentication

Code may be portable while passwords, OAuth identities, MFA enrolments, sessions, auth hooks, SMTP, templates, and provider redirect registrations are not. Verify export and import capabilities from the actual accounts before promising seamless login continuity.

### Storage

Verify object export, metadata, bucket policies, signed URL behaviour, public URLs, cache rules, and file path compatibility. Plan a content reconciliation rather than relying on row counts alone.

### Functions, jobs, and queues

Check runtime compatibility, region, secrets injection, invocation authentication, network egress, timeout, concurrency, schedule ownership, and queue semantics. Deploy only the reviewed active allowlist.

### Email

Treat application mail, auth mail, outreach, and provider-managed templates as separate transports. Domain ownership does not prove portable sending credentials. Verify sender authentication, suppression, bounces, complaints, templates, queue consumers, and fallback.

### Payments

Verify account ownership and mode before changing endpoints. Products may stay with the payment provider while webhook URLs, signing secrets, Connect callbacks, and backend credentials change. Use test mode first and reconcile real financial events after cutover.

### AI gateways

Identify whether the application calls Lovable's gateway, a provider directly, or a compatibility proxy. Credentials, model names, request shapes, structured output, tool calls, data policies, quotas, and billing may all change. Build provider-specific contract tests before swapping.

### DNS, registrar, workers, and prerendering

Separate registrar control, authoritative DNS, proxy/worker routing, frontend assignment, certificate issuance, redirects, canonicalisation, bot rendering, and cache invalidation. A green deployment is not proof that DNS and TLS are correct.

### Monitoring and recovery

Migrate logs, alerts, error reporting, analytics, backups, billing ownership, recovery email, and 2FA. Ownership is incomplete if only one person's short-lived session can operate the platform.

## Recommendation format

For each candidate architecture provide:

- what remains unchanged;
- what moves;
- what must be rebuilt;
- the largest unproved assumption;
- migration and rollback complexity;
- owner-controlled operational burden;
- why it is recommended or rejected.

Prefer the smallest architecture that preserves existing behaviour and gives the owner durable control.
