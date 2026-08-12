[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [Parameter(Mandatory = $true)]
    [string]$EvidencePath,

    [string]$ExpectedProjectName,

    [ValidateSet("Markdown", "Json")]
    [string]$Format = "Markdown",

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$requiredAreas = @(
    'Lovable workspace and project ownership',
    'Canonical Git repository and organisation',
    'Database organisation and project',
    'Frontend hosting project and production branch',
    'DNS provider and zone',
    'Domain registrar and registrant control',
    'Authentication providers and recovery',
    'Transactional email provider and sending domains',
    'Payment account, mode, and webhooks',
    'Storage buckets and administrative access',
    'Scheduled jobs, queues, and workers',
    'AI providers and gateways',
    'Analytics, monitoring, and error reporting',
    'Recovery accounts, billing ownership, and 2FA'
)

$allowedFields = @(
    'area', 'provider', 'account', 'target', 'status', 'verifiedWith',
    'evidenceRef', 'blocker', 'ownerDecision'
)

function Resolve-ExactProjectRoot {
    param([string]$Path, [string]$ExpectedName)

    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
    if (-not (Test-Path -LiteralPath $resolved -PathType Container)) {
        throw "ProjectPath must identify an existing directory."
    }
    $root = [System.IO.Path]::GetFullPath($resolved).TrimEnd([char[]]@('\', '/'))
    $hasGit = Test-Path -LiteralPath (Join-Path $root '.git')
    if ($hasGit) {
        $gitRootOutput = @(& git -C $root rev-parse --show-toplevel 2>$null)
        $gitExitCode = $LASTEXITCODE
        $gitRoot = $gitRootOutput | Select-Object -First 1
        if ($gitExitCode -ne 0 -or -not $gitRoot) { throw "Git could not verify the repository root." }
        $gitRoot = [System.IO.Path]::GetFullPath($gitRoot).TrimEnd([char[]]@('\', '/'))
        if (-not $gitRoot.Equals($root, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "ProjectPath is not the exact Git repository root."
        }
    }

    $packageName = $null
    $packagePath = Join-Path $root 'package.json'
    if (Test-Path -LiteralPath $packagePath) {
        $package = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
        if ($package.PSObject.Properties.Name -contains 'name') { $packageName = [string]$package.name }
    }
    $directoryName = Split-Path -Leaf $root
    if (-not $hasGit -and -not $packageName -and -not (Test-Path -LiteralPath (Join-Path $root 'supabase/config.toml'))) {
        throw "Project identity is ambiguous: no root Git repository or recognised manifest was found."
    }
    $signals = @($directoryName, $packageName) | Where-Object { $_ } | Sort-Object -Unique
    if ($ExpectedName -and @($signals | Where-Object { $_.Equals($ExpectedName, [System.StringComparison]::OrdinalIgnoreCase) }).Count -eq 0) {
        throw "Project identity mismatch. ExpectedProjectName does not match a safe root identity signal."
    }
    return [pscustomobject]@{
        Root = $root
        Identity = if ($packageName) { $packageName } else { $directoryName }
        IdentityStatus = if ($ExpectedName) { 'expected-name-verified' } else { 'derived-requires-owner-confirmation' }
    }
}

function Assert-SafeString {
    param([string]$Field, [object]$Value)

    if ($null -eq $Value) { return '' }
    $text = [string]$Value
    if ($text.Length -gt 300) { throw "Evidence field '$Field' exceeds the 300-character safety limit." }
    if ($text -match '(?i)bearer\s+|password\s*[=:]|secret\s*[=:]|token\s*[=:]|api[_ -]?key\s*[=:]|service[_ -]?role\s*[=:]|private[_ -]?key\s*[=:]') {
        throw "Evidence field '$Field' appears to contain a credential. Store only owner-safe labels and references."
    }
    if ($text -match '[A-Za-z0-9_-]{18,}\.[A-Za-z0-9_-]{18,}\.[A-Za-z0-9_-]{18,}') {
        throw "Evidence field '$Field' resembles a token and was rejected."
    }
    if ($text -match 'https?://[^\s]+\?[^\s]+') {
        throw "Evidence field '$Field' contains a query-bearing URL and was rejected. Use a safe dashboard or document label instead."
    }
    return $text.Trim()
}

function Assert-SafeOutputPath {
    param([string]$Root, [string]$Path)
    if (-not $Path) { return $null }
    $full = [System.IO.Path]::GetFullPath($Path)
    $rootPrefix = $Root.TrimEnd([char[]]@('\', '/')) + [System.IO.Path]::DirectorySeparatorChar
    if ($full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "OutputPath must remain outside ProjectPath during read-only discovery."
    }
    $parent = Split-Path -Parent $full
    if (-not $parent -or -not (Test-Path -LiteralPath $parent -PathType Container)) {
        throw "OutputPath parent directory must already exist."
    }
    return $full
}

function Convert-ToMarkdown {
    param($Matrix)

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Ownership and access matrix')
    $lines.Add('')
    $lines.Add("- Project: ``$($Matrix.project.identity)``")
    $lines.Add("- Project root: ``$($Matrix.project.root)``")
    $lines.Add("- Identity status: **$($Matrix.project.identityStatus)**")
    $lines.Add("- Green: $($Matrix.summary.green); Amber: $($Matrix.summary.amber); Red: $($Matrix.summary.red)")
    $lines.Add("- Execution readiness: **$($Matrix.summary.executionReadiness)**")
    $lines.Add('')
    $lines.Add('| Area | Status | Provider | Account | Target | Verification | Blocker / decision |')
    $lines.Add('|---|---|---|---|---|---|---|')
    foreach ($entry in $Matrix.entries) {
        $detail = @($entry.blocker, $entry.ownerDecision) | Where-Object { $_ } | Select-Object -First 1
        $values = @($entry.area, $entry.status, $entry.provider, $entry.account, $entry.target, $entry.verifiedWith, $detail) |
            ForEach-Object { ([string]$_).Replace('|', '\|') }
        $lines.Add('| ' + ($values -join ' | ') + ' |')
    }
    $lines.Add('')
    $lines.Add('## Boundary')
    $lines.Add('')
    $lines.Add('This matrix never marks a migration complete. Execution still requires dependency inventory, rehearsal reconciliation, business-journey evidence, and separate owner approval for the exact mutation stage.')
    return $lines -join [Environment]::NewLine
}

$project = Resolve-ExactProjectRoot -Path $ProjectPath -ExpectedName $ExpectedProjectName
$evidenceResolved = (Resolve-Path -LiteralPath $EvidencePath -ErrorAction Stop).ProviderPath
if (-not (Test-Path -LiteralPath $evidenceResolved -PathType Leaf)) {
    throw "EvidencePath must identify an existing JSON file."
}

$rawEvidence = Get-Content -LiteralPath $evidenceResolved -Raw
if (-not $rawEvidence.Trim()) { throw "EvidencePath is empty." }
$evidence = $rawEvidence | ConvertFrom-Json
if (-not ($evidence.PSObject.Properties.Name -contains 'entries') -or $null -eq $evidence.entries) {
    throw "Evidence JSON must contain an entries array."
}

if ($evidence.PSObject.Properties.Name -contains 'projectIdentity' -and $evidence.projectIdentity) {
    $evidenceIdentity = Assert-SafeString -Field 'projectIdentity' -Value $evidence.projectIdentity
    $identityCandidates = @($project.Identity, (Split-Path -Leaf $project.Root))
    if (@($identityCandidates | Where-Object { $_.Equals($evidenceIdentity, [System.StringComparison]::OrdinalIgnoreCase) }).Count -eq 0) {
        throw "Evidence projectIdentity does not match ProjectPath."
    }
}

$inputByArea = @{}
foreach ($entry in @($evidence.entries)) {
    foreach ($property in $entry.PSObject.Properties) {
        if ($allowedFields -notcontains $property.Name) {
            if ($property.Name -match '(?i)secret|token|password|key|credential|connection') {
                throw "Evidence contains prohibited credential-like field '$($property.Name)'."
            }
            throw "Evidence contains unsupported field '$($property.Name)'."
        }
    }
    $area = Assert-SafeString -Field 'area' -Value $entry.area
    if ($requiredAreas -notcontains $area) { throw "Unknown access-matrix area '$area'. Use the canonical area labels." }
    if ($inputByArea.ContainsKey($area)) { throw "Duplicate evidence for '$area' makes provider identity ambiguous." }
    $inputByArea[$area] = $entry
}

$matrixEntries = New-Object System.Collections.Generic.List[object]
foreach ($area in $requiredAreas) {
    if (-not $inputByArea.ContainsKey($area)) {
        $matrixEntries.Add([ordered]@{
            area = $area
            provider = 'unverified'
            account = ''
            target = ''
            status = 'Red'
            verifiedWith = ''
            evidenceRef = ''
            blocker = 'No evidence supplied.'
            ownerDecision = ''
        })
        continue
    }

    $source = $inputByArea[$area]
    $provider = Assert-SafeString -Field 'provider' -Value $source.provider
    $account = Assert-SafeString -Field 'account' -Value $source.account
    $target = Assert-SafeString -Field 'target' -Value $source.target
    $status = (Assert-SafeString -Field 'status' -Value $source.status)
    $verifiedWith = Assert-SafeString -Field 'verifiedWith' -Value $source.verifiedWith
    $evidenceRef = Assert-SafeString -Field 'evidenceRef' -Value $source.evidenceRef
    $blocker = Assert-SafeString -Field 'blocker' -Value $source.blocker
    $ownerDecision = Assert-SafeString -Field 'ownerDecision' -Value $source.ownerDecision

    $status = switch -Regex ($status) {
        '^(?i)green$' { 'Green'; break }
        '^(?i)amber$' { 'Amber'; break }
        '^(?i)red$' { 'Red'; break }
        default { throw "Status for '$area' must be Red, Amber, or Green." }
    }

    if ($status -eq 'Green') {
        if (-not $provider -or -not $account -or -not $target -or -not $verifiedWith -or -not $evidenceRef) {
            throw "Green status for '$area' requires provider, account, target, verifiedWith, and evidenceRef."
        }
        if ($provider -match '(?i)unknown|unverified|multiple|tbd|unsure' -or $target -match '(?i)unknown|unverified|multiple|tbd|unsure') {
            throw "Green status for '$area' contains ambiguous provider or target identity."
        }
    }
    if ($status -eq 'Red' -and -not $blocker) {
        throw "Red status for '$area' requires a blocker."
    }

    $matrixEntries.Add([ordered]@{
        area = $area
        provider = $provider
        account = $account
        target = $target
        status = $status
        verifiedWith = $verifiedWith
        evidenceRef = $evidenceRef
        blocker = $blocker
        ownerDecision = $ownerDecision
    })
}

$green = @($matrixEntries | Where-Object { $_.status -eq 'Green' }).Count
$amber = @($matrixEntries | Where-Object { $_.status -eq 'Amber' }).Count
$red = @($matrixEntries | Where-Object { $_.status -eq 'Red' }).Count
$executionReadiness = if ($red -gt 0) { 'blocked-red-access-items' } elseif ($amber -gt 0) { 'blocked-pending-owner-review' } else { 'access-gate-passed-only' }

$matrix = [ordered]@{
    schemaVersion = 1
    project = [ordered]@{
        root = $project.Root
        identity = $project.Identity
        identityStatus = $project.IdentityStatus
    }
    summary = [ordered]@{
        green = $green
        amber = $amber
        red = $red
        executionReadiness = $executionReadiness
        migrationComplete = $false
        completionBlockedUntil = @('dependency inventory', 'rehearsal reconciliation', 'business-journey evidence', 'separate owner approval')
    }
    entries = $matrixEntries.ToArray()
}

$rendered = if ($Format -eq 'Json') { $matrix | ConvertTo-Json -Depth 8 } else { Convert-ToMarkdown -Matrix $matrix }
$safeOutput = Assert-SafeOutputPath -Root $project.Root -Path $OutputPath
if ($safeOutput) { Set-Content -LiteralPath $safeOutput -Value $rendered -Encoding UTF8 }
Write-Output $rendered
