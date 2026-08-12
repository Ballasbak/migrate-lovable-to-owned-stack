[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$ExpectedProjectName,

    [ValidateSet("Markdown", "Json")]
    [string]$Format = "Markdown",

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Resolve-ExactProjectRoot {
    param([string]$Path)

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
            throw "ProjectPath is not the exact Git repository root. Pass the canonical root explicitly."
        }
    }

    $manifestSignals = @(@(
        'package.json', 'pyproject.toml', 'requirements.txt', 'Cargo.toml',
        'go.mod', 'pom.xml', 'build.gradle', 'supabase/config.toml'
    ) | Where-Object { Test-Path -LiteralPath (Join-Path $root $_) })

    if (-not $hasGit -and $manifestSignals.Count -eq 0) {
        throw "Project identity is ambiguous: no root Git repository or recognised root manifest was found."
    }

    return [pscustomobject]@{
        Root = $root
        HasGit = $hasGit
        ManifestSignals = @($manifestSignals | Sort-Object)
    }
}

function Get-SafeRemoteIdentity {
    param([string]$RemoteUrl)

    if (-not $RemoteUrl) {
        return [pscustomobject]@{ Host = $null; Repository = $null }
    }

    $hostName = $null
    $repository = $null
    try {
        if ($RemoteUrl -match '^[^@]+@([^:]+):(.+)$') {
            $hostName = $Matches[1].ToLowerInvariant()
            $repository = [System.IO.Path]::GetFileNameWithoutExtension($Matches[2])
        } else {
            $uri = [System.Uri]$RemoteUrl
            $hostName = $uri.Host.ToLowerInvariant()
            $repository = [System.IO.Path]::GetFileNameWithoutExtension($uri.AbsolutePath.TrimEnd('/'))
        }
    } catch {
        return [pscustomobject]@{ Host = "unparsed"; Repository = $null }
    }

    return [pscustomobject]@{ Host = $hostName; Repository = $repository }
}

function Get-ProjectFiles {
    param([string]$Root)

    $excluded = '(^|[\\/])(\.git|node_modules|dist|build|coverage|\.next|\.vercel|\.wrangler|vendor|target)([\\/]|$)'
    return @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction Stop |
        Where-Object { $_.FullName.Substring($Root.Length) -notmatch $excluded } |
        Sort-Object FullName)
}

function Get-RelativePathSafe {
    param([string]$Root, [string]$FullName)
    return $FullName.Substring($Root.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
}

function Get-EnvironmentVariableNames {
    param([System.IO.FileInfo[]]$Files)

    $names = New-Object System.Collections.Generic.List[string]
    foreach ($file in $Files) {
        if ($file.Name -notmatch '^\.env($|\.)' -and $file.Name -notmatch 'env\.example$') {
            continue
        }
        foreach ($line in Get-Content -LiteralPath $file.FullName -ErrorAction Stop) {
            if ($line -match '^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=') {
                $names.Add($Matches[1])
            }
        }
    }
    return @($names | Sort-Object -Unique)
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
    param($Evidence)

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Lovable migration project inventory')
    $lines.Add('')
    $lines.Add("- Project root: ``$($Evidence.project.root)``")
    $lines.Add("- Identity: ``$($Evidence.project.identity)``")
    $lines.Add("- Identity status: **$($Evidence.project.identityStatus)**")
    $lines.Add("- Git repository: $($Evidence.git.present)")
    if ($Evidence.git.present) {
        $lines.Add("- Git branch: ``$($Evidence.git.branch)``")
        $lines.Add("- Git revision: ``$($Evidence.git.revision)``")
        $lines.Add("- Working tree clean: $($Evidence.git.clean)")
        $lines.Add("- Remote host: ``$($Evidence.git.remoteHost)``")
        $lines.Add("- Remote repository: ``$($Evidence.git.remoteRepository)``")
    }
    $lines.Add('')
    $lines.Add('## Root identity signals')
    $lines.Add('')
    foreach ($signal in $Evidence.project.manifestSignals) { $lines.Add("- ``$signal``") }
    if ($Evidence.project.manifestSignals.Count -eq 0) { $lines.Add('- None') }
    $lines.Add('')
    $lines.Add('## Portable repository assets')
    $lines.Add('')
    $lines.Add("- Migration files: $($Evidence.assets.migrationFileCount)")
    $lines.Add("- Edge Function directories: $($Evidence.assets.edgeFunctionCount)")
    $lines.Add("- Source files inspected: $($Evidence.assets.sourceFileCount)")
    $lines.Add("- Environment-variable names found: $($Evidence.environmentVariableNames.Count)")
    $lines.Add('')
    $lines.Add('### Edge Function directories')
    $lines.Add('')
    foreach ($name in $Evidence.assets.edgeFunctions) { $lines.Add("- ``$name``") }
    if ($Evidence.assets.edgeFunctions.Count -eq 0) { $lines.Add('- None found') }
    $lines.Add('')
    $lines.Add('### Deployment and provider configuration files')
    $lines.Add('')
    foreach ($file in $Evidence.assets.configurationFiles) { $lines.Add("- ``$file``") }
    if ($Evidence.assets.configurationFiles.Count -eq 0) { $lines.Add('- None found') }
    $lines.Add('')
    $lines.Add('### Environment-variable names')
    $lines.Add('')
    foreach ($name in $Evidence.environmentVariableNames) { $lines.Add("- ``$name``") }
    if ($Evidence.environmentVariableNames.Count -eq 0) { $lines.Add('- None found') }
    $lines.Add('')
    $lines.Add('## Interpretation boundary')
    $lines.Add('')
    $lines.Add('This is repository evidence only. It does not prove which providers, functions, jobs, branches, or revisions are live. Verify those against the owner ledger and the correct provider accounts.')
    return $lines -join [Environment]::NewLine
}

$identity = Resolve-ExactProjectRoot -Path $ProjectPath
$root = $identity.Root
$files = Get-ProjectFiles -Root $root

$packageName = $null
$dependencyNames = @()
$packagePath = Join-Path $root 'package.json'
if (Test-Path -LiteralPath $packagePath) {
    $package = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
    if ($package.PSObject.Properties.Name -contains 'name') { $packageName = [string]$package.name }
    $allDependencies = New-Object System.Collections.Generic.List[string]
    foreach ($propertyName in @('dependencies', 'devDependencies', 'peerDependencies', 'optionalDependencies')) {
        if ($package.PSObject.Properties.Name -contains $propertyName -and $package.$propertyName) {
            foreach ($property in $package.$propertyName.PSObject.Properties) { $allDependencies.Add($property.Name) }
        }
    }
    $dependencyNames = @($allDependencies | Sort-Object -Unique)
}

$gitBranch = $null
$gitRevision = $null
$gitClean = $null
$safeRemote = [pscustomobject]@{ Host = $null; Repository = $null }
if ($identity.HasGit) {
    $gitBranch = @(& git -C $root branch --show-current 2>$null) | Select-Object -First 1
    $gitRevision = @(& git -C $root rev-parse HEAD 2>$null) | Select-Object -First 1
    $statusLines = @(& git -C $root status --porcelain 2>$null)
    $gitClean = ($statusLines.Count -eq 0)
    $remoteUrl = @(& git -C $root remote get-url origin 2>$null) | Select-Object -First 1
    $safeRemote = Get-SafeRemoteIdentity -RemoteUrl $remoteUrl
}

$directoryName = Split-Path -Leaf $root
$identityCandidates = @($directoryName, $packageName, $safeRemote.Repository) |
    Where-Object { $_ } | Sort-Object -Unique

if ($ExpectedProjectName) {
    $matchesExpected = @($identityCandidates | Where-Object {
        $_.Equals($ExpectedProjectName, [System.StringComparison]::OrdinalIgnoreCase)
    })
    if ($matchesExpected.Count -eq 0) {
        throw "Project identity mismatch. ExpectedProjectName does not match the root directory, package name, or safe remote repository name."
    }
}

if ($identityCandidates.Count -eq 0) {
    throw "Project identity is ambiguous: no safe identity candidate was found."
}

$migrationFiles = @($files | Where-Object {
    (Get-RelativePathSafe -Root $root -FullName $_.FullName) -match '(^|/)supabase/migrations/.+\.sql$'
})
$sourceFiles = @($files | Where-Object { $_.Extension -match '^\.(ts|tsx|js|jsx|mjs|cjs|sql|py|go|rs|java|cs)$' })
$functionRoot = Join-Path $root 'supabase/functions'
$edgeFunctions = @()
if (Test-Path -LiteralPath $functionRoot -PathType Container) {
    $edgeFunctions = @(Get-ChildItem -LiteralPath $functionRoot -Directory |
        Where-Object { $_.Name -ne '_shared' } | Sort-Object Name | Select-Object -ExpandProperty Name)
}

$configurationPatterns = @(
    '^vercel\.json$', '^netlify\.toml$', '^wrangler(\..+)?\.toml$', '^cloudflare/',
    '^supabase/config\.toml$', '^dockerfile$', '^docker-compose.*\.ya?ml$',
    '^\.github/workflows/', '^vite\.config\.', '^next\.config\.', '^astro\.config\.'
)
$configurationFiles = @($files | ForEach-Object {
    $relative = Get-RelativePathSafe -Root $root -FullName $_.FullName
    foreach ($pattern in $configurationPatterns) {
        if ($relative -match $pattern) { $relative; break }
    }
} | Sort-Object -Unique)

$envNames = @(Get-EnvironmentVariableNames -Files $files)
$projectIdentity = if ($safeRemote.Repository) { $safeRemote.Repository } elseif ($packageName) { $packageName } else { $directoryName }

$evidence = [ordered]@{
    schemaVersion = 1
    project = [ordered]@{
        root = $root
        identity = $projectIdentity
        identityStatus = if ($ExpectedProjectName) { 'expected-name-verified' } else { 'derived-requires-owner-confirmation' }
        manifestSignals = @($identity.ManifestSignals)
    }
    git = [ordered]@{
        present = [bool]$identity.HasGit
        branch = $gitBranch
        revision = $gitRevision
        clean = $gitClean
        remoteHost = $safeRemote.Host
        remoteRepository = $safeRemote.Repository
    }
    assets = [ordered]@{
        migrationFileCount = $migrationFiles.Count
        edgeFunctionCount = $edgeFunctions.Count
        sourceFileCount = $sourceFiles.Count
        edgeFunctions = @($edgeFunctions)
        configurationFiles = @($configurationFiles)
        packageDependencies = @($dependencyNames)
    }
    environmentVariableNames = @($envNames)
    limitations = @(
        'Repository evidence does not prove live deployment state.',
        'Environment-variable values were not collected.',
        'Provider ownership and target identity require separate read-only verification.'
    )
}

$rendered = if ($Format -eq 'Json') {
    $evidence | ConvertTo-Json -Depth 8
} else {
    Convert-ToMarkdown -Evidence $evidence
}

$safeOutput = Assert-SafeOutputPath -Root $root -Path $OutputPath
if ($safeOutput) {
    Set-Content -LiteralPath $safeOutput -Value $rendered -Encoding UTF8
}

Write-Output $rendered
