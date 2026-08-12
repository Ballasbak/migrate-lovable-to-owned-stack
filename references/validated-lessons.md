# Validated reusable lessons

## Status model

Keep only owner-approved, cross-project lessons here. Product-specific decisions belong in the owning repository.

For each future addition record:

- lesson;
- evidence from at least one completed rehearsal or migration;
- whether a second project confirmed it;
- superseded guidance;
- regression prevention added;
- owner approval date.

Do not include project IDs, private endpoints, secrets, customer data, or short-lived pricing and quota facts.

## Current validated lessons

### Authority and identity

- Read owner decisions and deployment identity before local environment files or remembered provider references.
- A connector response is not proof of the correct account, project, or environment.
- A production-branch push can be a deployment; verify hosting and CI linkage before pushing.
- Keep inspection, planning, preparation, preview, production, DNS, data, payments, and decommissioning separately authorised.

### Rehearsal and baseline

- A clean isolated rehearsal is required for a credible exit.
- Preserve raw migration evidence. If history cannot replay, use a reviewed baseline rather than silently altering history.
- Validate a proposed baseline in another disposable destination before adopting it.
- Reconciliation must cover identifiers, relationships, important aggregates, auth, storage, and tenant boundaries.

### Portability

- Preserve behaviour before considering a technology rewrite.
- Provider-managed credentials, authentication email, templates, AI gateways, schedules, and queue wiring may not be portable even when application code is.
- Email transports and authentication email are independent migration surfaces.
- Provider choices from one migration are examples, not defaults for another.

### Side effects and rollback

- Use explicit allowlists for deployed functions and activated jobs.
- Do not bulk-deploy held, legacy, or uncertain functions.
- Disable or restrict charging, email, outreach, webhooks, queues, and schedules during rehearsal.
- Fail closed on charging and sending when authorisation is uncertain.
- Hosting rollback cannot undo database writes, payments, messages, or external webhook effects.
- Keep the old Lovable backend untouched and write-fenced until stabilisation passes and decommissioning is separately approved.

### Completion evidence

- A build, green deployment, homepage response, or empty error log is insufficient.
- Prove actual business journeys and reconcile data before declaring a migration complete.
- Verify backups with a restore test, not merely a configured schedule.

## Controlled update procedure

After a real migration or rehearsal:

1. compare outcome with the skill's predictions and gates;
2. identify missed dependencies, unsafe assumptions, unnecessary work, and successful safeguards;
3. keep project-only facts in that repository;
4. propose the reusable change and obtain owner approval;
5. replace contradictory guidance rather than preserving both;
6. add a hard stop, validation, script check, or checklist item;
7. run the official validator and affected script tests;
8. forward-test the revision against historical Alcatraz evidence, a complex read-only project, and a generic scenario;
9. accept the change only if it generalises without leaked project context.
