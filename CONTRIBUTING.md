# Contributing

Contributions are welcome when they make Lovable migrations safer, clearer or more portable across projects.

## Before changing the skill

1. Open an issue for broad workflow or safety changes.
2. Explain the migration scenario and the evidence behind the proposed lesson.
3. Separate project-specific facts from reusable guidance.
4. Do not include real project identifiers, private endpoints, customer data, credentials, database exports or provider screenshots.
5. Do not add production mutation or cutover automation without a separately reviewed and testable safety contract.

## Development rules

- Keep `SKILL.md` concise and below 500 lines.
- Put detailed procedures in `references/` and link them directly from `SKILL.md`.
- Keep scripts read-only by default and require explicit project paths.
- Report environment-variable names only, never their values.
- Stop on ambiguous project, account, provider or environment identity.
- Preserve separate approval boundaries for planning, deployment, DNS, databases, payments and decommissioning.
- Supersede contradictory guidance rather than retaining both versions.

## Test

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\run-tests.ps1
```

For a substantial workflow change, also forward-test in read-only mode against:

- a completed historical migration;
- a complex Lovable project that has not adopted a migration architecture;
- a generic fixture with deliberately ambiguous provider and side-effect evidence.

Do not use a contributor's live production system as an automated test target.

## Pull requests

Describe:

- the reusable problem being solved;
- the evidence supporting the change;
- the safety or regression check added;
- the tests run;
- any provider-specific or project-specific detail deliberately excluded.
