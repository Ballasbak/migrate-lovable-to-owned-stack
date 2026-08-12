[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$results = New-Object System.Collections.Generic.List[object]

function Add-Pass {
    param([string]$Name, [string]$Evidence)
    $results.Add([pscustomobject]@{ Test = $Name; Result = 'PASS'; Evidence = $Evidence })
}

function Assert-True {
    param([bool]$Condition, [string]$Name, [string]$Evidence)
    if (-not $Condition) { throw "FAILED: $Name" }
    Add-Pass -Name $Name -Evidence $Evidence
}

function Expect-Failure {
    param([string]$Name, [scriptblock]$Action, [string]$ExpectedPattern)
    try {
        & $Action | Out-Null
        throw "Expected failure did not occur: $Name"
    } catch {
        if ($_.Exception.Message -notmatch $ExpectedPattern) { throw }
        Add-Pass -Name $Name -Evidence $_.Exception.Message
    }
}

function Write-Utf8File {
    param([string]$Path, [string]$Content)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

$requiredFiles = @(
    'SKILL.md',
    'agents/openai.yaml',
    'references/discovery-and-access.md',
    'references/dependency-inventory.md',
    'references/rehearsal-and-reconciliation.md',
    'references/cutover-and-rollback.md',
    'references/provider-portability.md',
    'references/alcatraz-case-study.md',
    'references/validated-lessons.md',
    'scripts/inventory_lovable_project.ps1',
    'scripts/scan_provider_dependencies.ps1',
    'scripts/build_access_matrix.ps1'
)

foreach ($relative in $requiredFiles) {
    Assert-True -Condition (Test-Path -LiteralPath (Join-Path $repoRoot $relative) -PathType Leaf) `
        -Name "Resource exists: $relative" -Evidence 'Found'
}

$skillPath = Join-Path $repoRoot 'SKILL.md'
$skillRaw = Get-Content -LiteralPath $skillPath -Raw
$skillLineCount = (Get-Content -LiteralPath $skillPath).Count
Assert-True -Condition ($skillLineCount -lt 500) -Name 'SKILL.md remains under 500 lines' -Evidence "$skillLineCount lines"
Assert-True -Condition ($skillRaw -match '(?s)^---\s*\r?\nname:\s*migrate-lovable-to-owned-stack\s*\r?\ndescription:\s*.+?\r?\n---') `
    -Name 'SKILL.md frontmatter' -Evidence 'Name and description present'
Assert-True -Condition ($skillRaw -notmatch '\bTODO\b') -Name 'No template TODOs' -Evidence 'Clean'

foreach ($script in Get-ChildItem -LiteralPath (Join-Path $repoRoot 'scripts') -Filter '*.ps1' -File | Sort-Object Name) {
    [void][scriptblock]::Create((Get-Content -LiteralPath $script.FullName -Raw))
    Add-Pass -Name "PowerShell parses: $($script.Name)" -Evidence 'Parsed'
}

$forbiddenMutationPatterns = @(
    '(?i)\bsupabase\s+(db\s+push|functions\s+deploy|link)',
    '(?i)\bvercel\s+(deploy|--prod)',
    '(?i)\bwrangler\s+deploy',
    '(?i)\bgit\s+push',
    '(?i)\bInvoke-RestMethod\b',
    '(?i)\bInvoke-WebRequest\b',
    '(?i)\bcurl\b'
)
$scriptText = (Get-ChildItem -LiteralPath (Join-Path $repoRoot 'scripts') -Filter '*.ps1' -File |
    ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
foreach ($pattern in $forbiddenMutationPatterns) {
    Assert-True -Condition ($scriptText -notmatch $pattern) -Name "No mutation command: $pattern" -Evidence 'Absent'
}

$publicFiles = Get-ChildItem -LiteralPath $repoRoot -Recurse -File -Force |
    Where-Object { $_.FullName -notmatch '([\\/])\.git([\\/]|$)' }
$privateLeakPatterns = @(
    ('(?i)maze' + 'removals'),
    ('(?i)repair' + 'hub\.global'),
    ('(?i)home-' + 'shift-genius'),
    ('(?i)appt-' + 'tech-pro'),
    ('(?i)trhorf' + 'wgnqmnovcbbqey'),
    ('(?i)famecm' + 'iykdjqqwedmlja')
)
foreach ($pattern in $privateLeakPatterns) {
    $hits = $publicFiles | Select-String -Pattern $pattern -ErrorAction Stop
    Assert-True -Condition (-not $hits) -Name "No private project leakage: $pattern" -Evidence 'Absent'
}

$testId = [guid]::NewGuid().ToString('N')
$tempBase = [System.IO.Path]::GetFullPath((Join-Path ([System.IO.Path]::GetTempPath()) "migrate-lovable-skill-$testId"))
$projectPath = Join-Path $tempBase 'generic-project'
$outputPath = Join-Path $tempBase 'output'
$ambiguousPath = Join-Path $tempBase 'ambiguous-project'

try {
    foreach ($path in @(
        $projectPath,
        (Join-Path $projectPath 'src'),
        (Join-Path $projectPath 'supabase'),
        (Join-Path $projectPath 'supabase\migrations'),
        (Join-Path $projectPath 'supabase\functions'),
        (Join-Path $projectPath 'supabase\functions\send-welcome'),
        $outputPath,
        $ambiguousPath
    )) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
    }

    Write-Utf8File -Path (Join-Path $projectPath 'package.json') -Content @'
{
  "name": "generic-lovable-fixture",
  "private": true,
  "dependencies": {
    "@supabase/supabase-js": "fixture",
    "stripe": "fixture"
  }
}
'@
    Write-Utf8File -Path (Join-Path $projectPath '.env.fixture') -Content @'
SUPABASE_SERVICE_ROLE_KEY=NO_PRINT_A
LOVABLE_API_KEY=NO_PRINT_B
VITE_SUPABASE_URL=https://private-fixture.invalid
'@
    Write-Utf8File -Path (Join-Path $projectPath 'src\app.ts') -Content @'
import { createClient } from "@supabase/supabase-js";
const client = createClient("https://example.invalid", "fixture-public-key");
export async function register() {
  return client.functions.invoke("send-welcome", { body: { fixture: true } });
}
'@
    Write-Utf8File -Path (Join-Path $projectPath 'supabase\config.toml') -Content 'project_id = "fixture-only"'
    Write-Utf8File -Path (Join-Path $projectPath 'supabase\migrations\001_fixture.sql') -Content @'
create extension if not exists pg_cron;
select cron.schedule('fixture-disabled', '0 0 * * *', $$ select 1 $$);
'@
    Write-Utf8File -Path (Join-Path $projectPath 'supabase\functions\send-welcome\index.ts') -Content @'
const gateway = "https://ai.gateway.lovable.dev/v1/chat/completions";
export async function sendWelcome() {
  return { gateway, provider: "Resend", action: "send-email" };
}
'@

    $accessEvidencePath = Join-Path $tempBase 'access-evidence.json'
    Write-Utf8File -Path $accessEvidencePath -Content @'
{
  "projectIdentity": "generic-lovable-fixture",
  "entries": [
    {
      "area": "Lovable workspace and project ownership",
      "provider": "Lovable",
      "account": "owner account pending",
      "target": "project target pending",
      "status": "Red",
      "verifiedWith": "",
      "evidenceRef": "",
      "blocker": "Owning account has not been verified.",
      "ownerDecision": ""
    },
    {
      "area": "Canonical Git repository and organisation",
      "provider": "GitHub",
      "account": "fixture organisation",
      "target": "fixture repository main",
      "status": "Green",
      "verifiedWith": "read-only repository metadata",
      "evidenceRef": "fixture evidence record",
      "blocker": "",
      "ownerDecision": "Canonical source confirmed for fixture."
    }
  ]
}
'@

    $inventoryScript = Join-Path $repoRoot 'scripts\inventory_lovable_project.ps1'
    $scanScript = Join-Path $repoRoot 'scripts\scan_provider_dependencies.ps1'
    $matrixScript = Join-Path $repoRoot 'scripts\build_access_matrix.ps1'

    $inventoryA = Join-Path $outputPath 'inventory-a.json'
    $inventoryB = Join-Path $outputPath 'inventory-b.json'
    $scanA = Join-Path $outputPath 'scan-a.json'
    $scanB = Join-Path $outputPath 'scan-b.json'
    $matrixPath = Join-Path $outputPath 'access.json'

    & $inventoryScript -ProjectPath $projectPath -ExpectedProjectName 'generic-lovable-fixture' -Format Json -OutputPath $inventoryA | Out-Null
    & $inventoryScript -ProjectPath $projectPath -ExpectedProjectName 'generic-lovable-fixture' -Format Json -OutputPath $inventoryB | Out-Null
    & $scanScript -ProjectPath $projectPath -ExpectedProjectName 'generic-lovable-fixture' -ExpectedProvider @('Lovable', 'Supabase', 'Stripe') -Format Json -OutputPath $scanA | Out-Null
    & $scanScript -ProjectPath $projectPath -ExpectedProjectName 'generic-lovable-fixture' -ExpectedProvider @('Lovable', 'Supabase', 'Stripe') -Format Json -OutputPath $scanB | Out-Null
    & $matrixScript -ProjectPath $projectPath -EvidencePath $accessEvidencePath -ExpectedProjectName 'generic-lovable-fixture' -Format Json -OutputPath $matrixPath | Out-Null

    Assert-True -Condition ((Get-FileHash -LiteralPath $inventoryA -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $inventoryB -Algorithm SHA256).Hash) `
        -Name 'Inventory output is deterministic' -Evidence 'Matching SHA256'
    Assert-True -Condition ((Get-FileHash -LiteralPath $scanA -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $scanB -Algorithm SHA256).Hash) `
        -Name 'Provider scan output is deterministic' -Evidence 'Matching SHA256'

    $leaks = Get-ChildItem -LiteralPath $outputPath -File | Select-String -Pattern 'NO_PRINT_A|NO_PRINT_B|private-fixture\.invalid'
    Assert-True -Condition (-not $leaks) -Name 'Environment values never enter reports' -Evidence 'Fixture values absent'

    $scan = Get-Content -LiteralPath $scanA -Raw | ConvertFrom-Json
    Assert-True -Condition (@($scan.functionCandidates | Where-Object { $_.rehearsalSafety -eq 'unsafe-until-disabled-or-restricted' }).Count -eq 1) `
        -Name 'Side-effecting function is held from rehearsal' -Evidence 'Unsafe classification present'
    Assert-True -Condition ($scan.activeFunctionAllowlist.status -eq 'not-derived-from-static-scan') `
        -Name 'Static scan cannot invent active allowlist' -Evidence $scan.activeFunctionAllowlist.status

    $matrix = Get-Content -LiteralPath $matrixPath -Raw | ConvertFrom-Json
    Assert-True -Condition ($matrix.summary.migrationComplete -eq $false) `
        -Name 'Access matrix cannot mark migration complete' -Evidence 'migrationComplete=false'
    Assert-True -Condition ($matrix.summary.executionReadiness -match '^blocked') `
        -Name 'Incomplete access blocks execution' -Evidence $matrix.summary.executionReadiness

    Expect-Failure -Name 'Ambiguous project identity stops' `
        -Action { & $inventoryScript -ProjectPath $ambiguousPath } `
        -ExpectedPattern 'identity is ambiguous'
    Expect-Failure -Name 'Provider mismatch stops' `
        -Action { & $scanScript -ProjectPath $projectPath -ExpectedProjectName 'generic-lovable-fixture' -ExpectedProvider 'ProviderThatIsAbsent' } `
        -ExpectedPattern 'Provider identity remains unresolved'
    Expect-Failure -Name 'Report inside project stops' `
        -Action { & $inventoryScript -ProjectPath $projectPath -OutputPath (Join-Path $projectPath 'inventory.json') } `
        -ExpectedPattern 'outside ProjectPath'

    $unsafeEvidencePath = Join-Path $tempBase 'unsafe-evidence.json'
    Write-Utf8File -Path $unsafeEvidencePath -Content @'
{
  "projectIdentity": "generic-lovable-fixture",
  "entries": [
    {
      "area": "Database organisation and project",
      "provider": "Managed backend",
      "account": "fixture owner",
      "target": "fixture target",
      "status": "Green",
      "verifiedWith": "read-only metadata",
      "evidenceRef": "fixture evidence",
      "blocker": "",
      "ownerDecision": "",
      "serviceRoleKey": "must-be-rejected"
    }
  ]
}
'@
    Expect-Failure -Name 'Credential-like evidence field stops' `
        -Action { & $matrixScript -ProjectPath $projectPath -EvidencePath $unsafeEvidencePath } `
        -ExpectedPattern 'credential-like field'
} finally {
    $tempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    if ($tempBase.StartsWith($tempRoot, [System.StringComparison]::OrdinalIgnoreCase) -and
        (Split-Path -Leaf $tempBase) -match '^migrate-lovable-skill-[a-f0-9]{32}$' -and
        (Test-Path -LiteralPath $tempBase)) {
        Remove-Item -LiteralPath $tempBase -Recurse -Force
    }
}

$results | Format-Table -AutoSize
Write-Output "Passed $($results.Count) tests."
