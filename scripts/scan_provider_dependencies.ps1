[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$ExpectedProjectName,

    [string[]]$ExpectedProvider,

    [ValidateSet("Markdown", "Json")]
    [string]$Format = "Markdown",

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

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
        if ($gitExitCode -ne 0 -or -not $gitRoot) {
            throw "The path contains .git but Git could not verify the repository root."
        }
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
    $signals = @($directoryName, $packageName) | Where-Object { $_ } | Sort-Object -Unique
    if (-not $hasGit -and -not $packageName -and -not (Test-Path -LiteralPath (Join-Path $root 'supabase/config.toml'))) {
        throw "Project identity is ambiguous: no root Git repository or recognised manifest was found."
    }
    if ($ExpectedName) {
        $matching = @($signals | Where-Object { $_.Equals($ExpectedName, [System.StringComparison]::OrdinalIgnoreCase) })
        if ($matching.Count -eq 0) {
            throw "Project identity mismatch. ExpectedProjectName does not match a safe root identity signal."
        }
    }

    return [pscustomobject]@{
        Root = $root
        Identity = if ($packageName) { $packageName } else { $directoryName }
        IdentityStatus = if ($ExpectedName) { 'expected-name-verified' } else { 'derived-requires-owner-confirmation' }
    }
}

function Get-RelativePathSafe {
    param([string]$Root, [string]$FullName)
    return $FullName.Substring($Root.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
}

function Get-InspectableFiles {
    param([string]$Root)

    $excluded = '(^|[\\/])(\.git|node_modules|dist|build|coverage|\.next|\.vercel|\.wrangler|vendor|target)([\\/]|$)'
    $extensions = '^\.(ts|tsx|js|jsx|mjs|cjs|sql|py|go|rs|java|cs|json|toml|ya?ml|md|txt|html|css|scss)$'
    return @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction Stop |
        Where-Object {
            $_.Length -le 2097152 -and
            $_.FullName.Substring($Root.Length) -notmatch $excluded -and
            ($_.Extension -match $extensions -or $_.Name -match '^\.env($|\.)')
        } | Sort-Object FullName)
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

$providerPatterns = @(
    [pscustomobject]@{ Name = 'Lovable'; Pattern = '(?i)lovable|ai\.gateway\.lovable\.dev|@lovable/' },
    [pscustomobject]@{ Name = 'Supabase'; Pattern = '(?i)supabase|auth\.users|storage\.from|pgmq|pg_cron|pg_net|vault\.' },
    [pscustomobject]@{ Name = 'Vercel'; Pattern = '(?i)vercel|VERCEL_' },
    [pscustomobject]@{ Name = 'Cloudflare'; Pattern = '(?i)cloudflare|workers\.dev|wrangler|env\.ASSETS' },
    [pscustomobject]@{ Name = 'Netlify'; Pattern = '(?i)netlify|NETLIFY_' },
    [pscustomobject]@{ Name = 'Stripe'; Pattern = '(?i)stripe|checkout\.session|payment_intent' },
    [pscustomobject]@{ Name = 'Resend'; Pattern = '(?i)resend|RESEND_' },
    [pscustomobject]@{ Name = 'SMTP'; Pattern = '(?i)nodemailer|smtp|SMTP_' },
    [pscustomobject]@{ Name = 'Twilio'; Pattern = '(?i)twilio|TWILIO_' },
    [pscustomobject]@{ Name = 'OpenAI'; Pattern = '(?i)openai|OPENAI_' },
    [pscustomobject]@{ Name = 'Google Gemini'; Pattern = '(?i)gemini|generativelanguage\.googleapis\.com|GEMINI_' },
    [pscustomobject]@{ Name = 'Anthropic'; Pattern = '(?i)anthropic|ANTHROPIC_' },
    [pscustomobject]@{ Name = 'Prerender'; Pattern = '(?i)prerender\.io|PRERENDER_' }
)

$sideEffectPatterns = @(
    [pscustomobject]@{ Name = 'payments-or-credits'; Pattern = '(?i)stripe|payment|checkout|refund|charge|credit_deduction' },
    [pscustomobject]@{ Name = 'email-or-messaging'; Pattern = '(?i)send[_-]?(email|sms)|resend|smtp|twilio|notification|outreach' },
    [pscustomobject]@{ Name = 'webhooks'; Pattern = '(?i)webhook|signature|idempotenc' },
    [pscustomobject]@{ Name = 'scheduled-work'; Pattern = '(?i)cron\.schedule|pg_cron|schedule|daily|weekly|sweep' },
    [pscustomobject]@{ Name = 'queues-or-workers'; Pattern = '(?i)pgmq|queue|dequeue|dead.?letter|worker' },
    [pscustomobject]@{ Name = 'storage-mutation'; Pattern = '(?i)storage\.(from|upload|remove)|bucket' },
    [pscustomobject]@{ Name = 'routing-or-search'; Pattern = '(?i)canonical|robots\.txt|sitemap|hostname|redirect|prerender' },
    [pscustomobject]@{ Name = 'hard-coded-url-candidate'; Pattern = '(?i)https?://[^\s"''`<>]+' }
)

function New-Match {
    param(
        [string]$Kind,
        [string]$Name,
        [string]$File,
        [int]$Line
    )
    return [pscustomobject]@{ Kind = $Kind; Name = $Name; File = $File; Line = $Line }
}

function Summarize-Matches {
    param([object[]]$Findings, [string]$Kind)

    $summaries = New-Object System.Collections.Generic.List[object]
    $groups = @($Findings | Where-Object { $_.Kind -eq $Kind } | Group-Object Name | Sort-Object Name)
    foreach ($group in $groups) {
        $locations = @($group.Group | Sort-Object File, Line | ForEach-Object { "$($_.File):$($_.Line)" } | Select-Object -First 25)
        $summaries.Add([ordered]@{
            name = $group.Name
            matchCount = $group.Count
            evidence = $locations
            evidenceTruncated = ($group.Count -gt 25)
        })
    }
    return $summaries.ToArray()
}

function Classify-Functions {
    param([string]$Root, [System.IO.FileInfo[]]$Files)

    $functionRoot = Join-Path $Root 'supabase/functions'
    if (-not (Test-Path -LiteralPath $functionRoot -PathType Container)) { return @() }
    $results = New-Object System.Collections.Generic.List[object]
    $candidateSourceFiles = @($Files | Where-Object { $_.Name -notmatch '^\.env($|\.)' })

    foreach ($directory in Get-ChildItem -LiteralPath $functionRoot -Directory | Where-Object { $_.Name -ne '_shared' } | Sort-Object Name) {
        $functionFiles = @(Get-ChildItem -LiteralPath $directory.FullName -Recurse -File -ErrorAction Stop |
            Where-Object { $_.Length -le 2097152 } | Sort-Object FullName)
        $content = ($functionFiles | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
        $escapedName = [regex]::Escape($directory.Name)
        $callerFiles = @($candidateSourceFiles | Where-Object {
            -not $_.FullName.StartsWith($directory.FullName, [System.StringComparison]::OrdinalIgnoreCase) -and
            (Select-String -LiteralPath $_.FullName -Pattern $escapedName -Quiet -ErrorAction SilentlyContinue)
        } | ForEach-Object { Get-RelativePathSafe -Root $Root -FullName $_.FullName } | Sort-Object -Unique)

        $isScheduled = $directory.Name -match '(?i)daily|weekly|cron|schedule|sweep|process.*queue' -or $content -match '(?i)cron\.schedule|pg_cron|schedule'
        $isManual = $directory.Name -match '(?i)admin|manage|bootstrap|reset|retry|adhoc|test'
        $isCriticalCandidate = $directory.Name -match '(?i)auth|signup|register|booking|lead|quote|payment|checkout|invoice|subscription|order'
        $sideEffects = @($sideEffectPatterns | Where-Object { $content -match $_.Pattern } | Select-Object -ExpandProperty Name | Sort-Object -Unique)

        $activityClass = if ($isScheduled) {
            'scheduled'
        } elseif ($isManual) {
            'manual-admin-only-candidate'
        } elseif ($callerFiles.Count -gt 0 -and $isCriticalCandidate) {
            'active-and-customer-critical-candidate'
        } elseif ($callerFiles.Count -gt 0) {
            'active-but-non-critical-candidate'
        } else {
            'legacy-or-uncertain'
        }

        $rehearsalSafety = if (@($sideEffects | Where-Object { $_ -match 'payments|email|webhooks|scheduled|queues' }).Count -gt 0) {
            'unsafe-until-disabled-or-restricted'
        } else {
            'requires-review-with-isolated-data'
        }

        $results.Add([ordered]@{
            name = $directory.Name
            activityClass = $activityClass
            rehearsalSafety = $rehearsalSafety
            repositoryCallerFiles = @($callerFiles | Select-Object -First 15)
            callerEvidenceTruncated = ($callerFiles.Count -gt 15)
            sideEffectIndicators = $sideEffects
        })
    }
    return $results.ToArray()
}

function Convert-ToMarkdown {
    param($Evidence)

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Provider dependency and side-effect scan')
    $lines.Add('')
    $lines.Add("- Project: ``$($Evidence.project.identity)``")
    $lines.Add("- Project root: ``$($Evidence.project.root)``")
    $lines.Add("- Identity status: **$($Evidence.project.identityStatus)**")
    $lines.Add("- Files inspected: $($Evidence.filesInspected)")
    $lines.Add('')
    $lines.Add('## Provider indicators')
    $lines.Add('')
    $lines.Add('| Provider | Matches | Evidence (first 25) |')
    $lines.Add('|---|---:|---|')
    foreach ($item in $Evidence.providerIndicators) {
        $locations = ($item.evidence | ForEach-Object { "``$_``" }) -join '<br>'
        $lines.Add("| $($item.name) | $($item.matchCount) | $locations |")
    }
    if ($Evidence.providerIndicators.Count -eq 0) { $lines.Add('| None found | 0 | |') }
    $lines.Add('')
    $lines.Add('## Side-effect indicators')
    $lines.Add('')
    $lines.Add('| Type | Matches | Evidence (first 25) |')
    $lines.Add('|---|---:|---|')
    foreach ($item in $Evidence.sideEffectIndicators) {
        $locations = ($item.evidence | ForEach-Object { "``$_``" }) -join '<br>'
        $lines.Add("| $($item.name) | $($item.matchCount) | $locations |")
    }
    if ($Evidence.sideEffectIndicators.Count -eq 0) { $lines.Add('| None found | 0 | |') }
    $lines.Add('')
    $lines.Add('## Edge Function candidates')
    $lines.Add('')
    $lines.Add('| Function | Activity class | Rehearsal safety | Side-effect indicators |')
    $lines.Add('|---|---|---|---|')
    foreach ($function in $Evidence.functionCandidates) {
        $effects = ($function.sideEffectIndicators -join ', ')
        $lines.Add("| ``$($function.name)`` | $($function.activityClass) | $($function.rehearsalSafety) | $effects |")
    }
    if ($Evidence.functionCandidates.Count -eq 0) { $lines.Add('| None found | | | |') }
    $lines.Add('')
    $lines.Add('## Environment-variable names')
    $lines.Add('')
    foreach ($name in $Evidence.environmentVariableNames) { $lines.Add("- ``$name``") }
    if ($Evidence.environmentVariableNames.Count -eq 0) { $lines.Add('- None found') }
    $lines.Add('')
    $lines.Add('## Hard stop')
    $lines.Add('')
    $lines.Add('Static evidence does not prove provider ownership, deployment state, runtime activity, or the correct target. Confirm those read-only before producing an active-function allowlist or provider-specific execution plan.')
    return $lines -join [Environment]::NewLine
}

$identity = Resolve-ExactProjectRoot -Path $ProjectPath -ExpectedName $ExpectedProjectName
$root = $identity.Root
$files = Get-InspectableFiles -Root $root
$scanFindings = New-Object System.Collections.Generic.List[object]
$envNames = New-Object System.Collections.Generic.List[string]

foreach ($file in $files) {
    $relative = Get-RelativePathSafe -Root $root -FullName $file.FullName
    $isEnvironmentFile = $file.Name -match '^\.env($|\.)' -or $file.Name -match 'env\.example$'
    $lineNumber = 0
    foreach ($line in Get-Content -LiteralPath $file.FullName -ErrorAction Stop) {
        $lineNumber++
        if ($isEnvironmentFile) {
            if ($line -match '^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=') {
                $name = $Matches[1]
                $envNames.Add($name)
                foreach ($provider in $providerPatterns) {
                    if ($name -match $provider.Pattern) { $scanFindings.Add((New-Match -Kind 'provider' -Name $provider.Name -File $relative -Line $lineNumber)) }
                }
            }
            continue
        }

        foreach ($provider in $providerPatterns) {
            if ($line -match $provider.Pattern) { $scanFindings.Add((New-Match -Kind 'provider' -Name $provider.Name -File $relative -Line $lineNumber)) }
        }
        foreach ($sideEffect in $sideEffectPatterns) {
            if ($line -match $sideEffect.Pattern) { $scanFindings.Add((New-Match -Kind 'side-effect' -Name $sideEffect.Name -File $relative -Line $lineNumber)) }
        }
    }
}

$providerSummaries = @(Summarize-Matches -Findings $scanFindings.ToArray() -Kind 'provider')
$providerNames = @($providerSummaries | ForEach-Object { $_.name })
if ($ExpectedProvider) {
    foreach ($expected in @($ExpectedProvider | Sort-Object -Unique)) {
        if (@($providerNames | Where-Object { $_.Equals($expected, [System.StringComparison]::OrdinalIgnoreCase) }).Count -eq 0) {
            throw "Expected provider '$expected' was not found in repository evidence. Provider identity remains unresolved."
        }
    }
}

$functionCandidates = @(Classify-Functions -Root $root -Files $files)
$evidence = [ordered]@{
    schemaVersion = 1
    project = [ordered]@{
        root = $root
        identity = $identity.Identity
        identityStatus = $identity.IdentityStatus
    }
    filesInspected = $files.Count
    providerIndicators = $providerSummaries
    sideEffectIndicators = @(Summarize-Matches -Findings $scanFindings.ToArray() -Kind 'side-effect')
    environmentVariableNames = @($envNames | Sort-Object -Unique)
    functionCandidates = $functionCandidates
    activeFunctionAllowlist = [ordered]@{
        status = 'not-derived-from-static-scan'
        requiredEvidence = @('current deployment', 'runtime callers', 'owner decision', 'safe rehearsal classification')
    }
    limitations = @(
        'Matches identify candidates, not live providers or active functions.',
        'Environment files were inspected for variable names only.',
        'Evidence locations contain file names and line numbers, never matched line contents or URLs.'
    )
}

$rendered = if ($Format -eq 'Json') { $evidence | ConvertTo-Json -Depth 10 } else { Convert-ToMarkdown -Evidence $evidence }
$safeOutput = Assert-SafeOutputPath -Root $root -Path $OutputPath
if ($safeOutput) { Set-Content -LiteralPath $safeOutput -Value $rendered -Encoding UTF8 }
Write-Output $rendered
