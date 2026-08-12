# Migrate Lovable to Owned Stack

A reusable Codex skill for safely auditing, planning, rehearsing and carrying out migrations from Lovable-managed applications to infrastructure controlled by the application owner.

It is designed for real applications that may depend on GitHub, Supabase, custom domains, authentication, storage, Edge Functions, scheduled jobs, queues, payments, transactional email, AI gateways, analytics and external integrations.

The skill is evidence-led and provider-agnostic. It does not assume that every project should use the same backend, host, DNS, email, payment or AI provider.

## What it helps produce

- ownership and access matrix;
- dependency and side-effect inventory;
- provider portability report;
- migration architecture recommendation;
- phased migration plan with exit gates;
- rehearsal and reconciliation report;
- cutover and rollback runbook;
- stabilisation and decommissioning checklist;
- unresolved owner-decision list.

## Safety model

The skill defaults to read-only discovery. It treats inspection, planning, local preparation, preview deployment, production deployment, DNS, database migration, payment changes and decommissioning as separately authorised operations.

It stops when project, account, provider, environment or deployment identity is ambiguous. It does not include automated production-cutover scripts.

The three bundled PowerShell tools:

- inspect an explicitly named local project;
- report environment-variable names without values;
- identify provider and side-effect candidates without asserting that they are live;
- refuse to create reports inside the inspected project;
- never call or mutate Lovable, databases, hosting, DNS, payments or email providers.

## Install

Clone the repository directly into your Codex skills directory.

Windows PowerShell:

```powershell
git clone https://github.com/Ballasbak/migrate-lovable-to-owned-stack.git "$env:USERPROFILE\.codex\skills\migrate-lovable-to-owned-stack"
```

macOS or Linux with PowerShell 7 available:

```bash
git clone https://github.com/Ballasbak/migrate-lovable-to-owned-stack.git "$HOME/.codex/skills/migrate-lovable-to-owned-stack"
```

Restart Codex if the skill does not appear immediately.

## Use

Invoke it explicitly:

```text
Use $migrate-lovable-to-owned-stack to audit this Lovable project and produce a read-only migration-readiness report.
```

Or ask for a specific gated artifact:

```text
Use $migrate-lovable-to-owned-stack to build an ownership and access matrix. Do not edit files or change providers.
```

```text
Use $migrate-lovable-to-owned-stack to prepare a rehearsal plan for this application. Do not deploy or touch production.
```

## Read-only scripts

Run the scripts from any PowerShell session. Store generated evidence outside the inspected project.

```powershell
$skill = "$env:USERPROFILE\.codex\skills\migrate-lovable-to-owned-stack"
$project = "C:\path\to\your-project"
$evidence = "C:\path\to\migration-evidence"

& "$skill\scripts\inventory_lovable_project.ps1" `
  -ProjectPath $project `
  -ExpectedProjectName "your-project" `
  -Format Markdown `
  -OutputPath "$evidence\project-inventory.md"

& "$skill\scripts\scan_provider_dependencies.ps1" `
  -ProjectPath $project `
  -ExpectedProjectName "your-project" `
  -Format Markdown `
  -OutputPath "$evidence\provider-scan.md"
```

`build_access_matrix.ps1` accepts owner-safe JSON evidence using the canonical access-area labels documented in `references/discovery-and-access.md`. Never place credentials in that input.

## Validate

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\run-tests.ps1
```

The tests use an isolated generic fixture. They confirm deterministic output, secret-value suppression, ambiguous-identity stops, provider-mismatch stops and the prohibition on marking an incomplete migration complete.

## Contribute

Issues and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before proposing changes, especially the rules separating reusable lessons from project-specific details.

Security concerns should follow [SECURITY.md](SECURITY.md), not a public issue.

## Important limitation

Static repository evidence cannot prove which provider account, project, function, job or revision is currently live. Always verify the correct account and target using current read-only provider evidence before approving migration actions.

This project is an independent community tool and is not affiliated with or endorsed by Lovable.

## Licence

[MIT](LICENSE)
