# Alcatraz case study

## Scope

Alcatraz was a migration of a Lovable-origin application to an owner-controlled GitHub, frontend-hosting, and managed-backend stack. This case study retains only cross-project lessons. It deliberately omits project references, private endpoints, credentials, customer data, and product-specific provider choices.

## What the evidence showed

The repository became the implementation source of truth before the production backend cutover. Security and release gates were established for public submission, privileged operations, allocation, credit handling, email, and payments.

The historical migration chain could not simply be assumed reproducible. A clean-baseline candidate was generated from a controlled rehearsal environment using schema-only evidence, then separated into:

- raw evidence;
- a reviewed clean baseline;
- deterministic bootstrap for approved reference infrastructure;
- verification checks.

Data, auth relationships, queue infrastructure, extensions, RLS, functions, and business journeys required separate proof. Backend functions were not treated as a directory to bulk-deploy; active work was isolated from held or uncertain code.

The old Lovable backend remained untouched as a rollback safeguard during stabilisation. Email migration exposed an important boundary: ordinary transactional email and authentication email are separate systems, and a Lovable-managed credential or auth hook may remain after the main transport moves. The chosen replacement transport was specific to that product and is not a reusable recommendation.

## Transferable safeguards

1. Make the canonical repository and deployment branch explicit before migration work.
2. Rehearse a clean destination and prove the migration artifacts are reproducible.
3. Preserve raw history; use a reviewed baseline when history cannot replay cleanly.
4. Keep the old backend intact and write-fenced during stabilisation.
5. Verify auth email separately from application transactional email.
6. Assume Lovable-specific email and AI credentials are non-portable until proved otherwise.
7. Use explicit function and job allowlists; do not deploy held or uncertain components in bulk.
8. Activate payments, email, queues, and schedules separately and fail closed when authorisation is uncertain.
9. Reconcile data and prove real customer, admin, partner, payment/credit, notification, and recovery journeys as applicable.
10. Treat hosting rollback, data rollback, and irreversible external effects as different decisions.

## What must not be copied

Do not copy the historical project's:

- provider project identifiers or account details;
- email provider choice;
- DNS layout;
- domain names;
- queue names, table names, or customer data;
- function list;
- release timing;
- architecture choices that were driven by that product's traffic, budget, or operations.

Use the case study to ask better questions, not to predetermine another project's destination.

## Limitation

Historical plans are evidence, not current provider truth. Reverify the live account, target, deployment linkage, and product behaviour before applying any lesson.
