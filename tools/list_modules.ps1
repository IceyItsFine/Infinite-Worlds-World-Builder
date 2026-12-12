<#
.SYNOPSIS
    Infinite Worlds World Builder (IWWB v4) — Installed Modules Discovery & Menu Tool (Windows PowerShell).
.DESCRIPTION
    Zero-dependency Windows PowerShell 5.1 script that reads iwwb/presets/manifest.json and scans
    iwwb/presets/ (including iwwb/presets/custom/) to display every installed Official, Custom/Community,
    Unregistered, or Missing module.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\list_modules.ps1
    powershell -ExecutionPolicy Bypass -File tools\list_modules.ps1 -Detailed
    powershell -ExecutionPolicy Bypass -File tools\list_modules.ps1 -Check
#>
param(
    [Parameter(Position = 0)]
    [string]$PresetsDir = '',
    [switch]$Detailed,
    [switch]$Json,
    [switch]$Check
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($PresetsDir)) {
    $scriptRoot = Split-Path -Parent $PSScriptRoot
    $candidate = Join-Path $scriptRoot 'iwwb\presets'
    if (Test-Path -LiteralPath $candidate) {
        $PresetsDir = $candidate
    } else {
        $PresetsDir = Join-Path (Get-Location).Path 'iwwb\presets'
    }
}

$manifestPath = Join-Path $PresetsDir 'manifest.json'
if (-not (Test-Path -LiteralPath $manifestPath)) {
    Write-Error "Manifest not found: $manifestPath"
    exit 2
}

function Parse-SimpleYamlCard {
    param([string]$Text)
    $meta = @{}
    if ($Text -match '(?s)^\s*```yaml\r?\n(.*?)\r?\n```') {
        $block = $Matches[1]
        foreach ($rawLine in ($block -split "`r?`n")) {
            $line = $rawLine.Trim()
            if ([string]::IsNullOrWhiteSpace($line) -or $line.StartsWith('#') -or ($line.IndexOf(':') -lt 0)) { continue }
            $idx = $line.IndexOf(':')
            $key = $line.Substring(0, $idx).Trim()
            $val = $line.Substring($idx + 1).Trim()
            if ($val.StartsWith('[') -and $val.Contains(']')) {
                $inner = $val.Substring(1, $val.LastIndexOf(']') - 1).Trim()
                $arr = @()
                if (-not [string]::IsNullOrWhiteSpace($inner)) {
                    foreach ($piece in ($inner -split ',')) {
                        $clean = $piece.Trim().Trim([char[]]@('"', "'"))
                        if (-not [string]::IsNullOrWhiteSpace($clean)) { $arr += $clean }
                    }
                }
                $meta[$key] = $arr
            } else {
                if ($val -match '^(.*?)\s{2,}#') { $val = $Matches[1].Trim() }
                if (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'"))) {
                    $val = $val.Substring(1, $val.Length - 2)
                }
                $meta[$key] = $val
            }
        }
    }
    return $meta
}

$manifest = Get-Content -Raw -LiteralPath $manifestPath -Encoding UTF8 | ConvertFrom-Json
$presetsFull = (Resolve-Path -LiteralPath $PresetsDir).Path
$skipFiles = @('catalog.md', 'CONTRIBUTING.md', 'README.md')
$officialDirs = @('engine-core', 'modules', 'archetypes')

$officialList = New-Object System.Collections.Generic.List[object]
$customList = New-Object System.Collections.Generic.List[object]
$unregisteredList = New-Object System.Collections.Generic.List[object]
$issues = New-Object System.Collections.Generic.List[string]
$manifestFiles = New-Object 'System.Collections.Generic.HashSet[string]'

foreach ($entry in $manifest.modules) {
    $relFile = ($entry.file -replace '\\', '/')
    [void]$manifestFiles.Add($relFile)
    $fullPath = Join-Path $presetsFull ($relFile -replace '/', '\')
    $exists = Test-Path -LiteralPath $fullPath
    $status = if ($exists) { 'installed' } else { 'missing' }
    if (-not $exists) {
        $issues.Add("Official preset missing on disk: $relFile ($($entry.id))")
    } else {
        $raw = Get-Content -Raw -LiteralPath $fullPath -Encoding UTF8
        $meta = Parse-SimpleYamlCard -Text $raw
        if ($meta.ContainsKey('id') -and $meta['id'] -ne $entry.id) {
            $issues.Add("Manifest ID mismatch for ${relFile}: manifest='$($entry.id)' vs file='$($meta['id'])'")
        }
    }
    $officialList.Add([ordered]@{
        id            = $entry.id
        name          = $entry.name
        shortLabel    = $entry.shortLabel
        tier          = $entry.tier
        origin        = 'official'
        file          = $relFile
        genres        = @($entry.genres)
        tokenCost     = $entry.tokenCost
        attribution   = $entry.attribution
        solves        = $entry.solves
        status        = $status
    })
}

$customDirName = if ($manifest.customDir) { [string]$manifest.customDir } else { 'custom' }
$customDir = Join-Path $presetsFull $customDirName
if (Test-Path -LiteralPath $customDir) {
    $cFiles = Get-ChildItem -LiteralPath $customDir -Recurse -File |
        Where-Object { ($_.Name -notin $skipFiles) -and ($_.Extension.ToLowerInvariant() -in @('.md', '.txt')) } |
        Sort-Object FullName
    foreach ($f in $cFiles) {
        $rel = $f.FullName.Substring($presetsFull.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
        $raw = Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8
        $meta = Parse-SimpleYamlCard -Text $raw
        $hasCard = ($meta.ContainsKey('id') -and $meta.ContainsKey('name') -and $meta['id'] -and $meta['name'])
        $solvesStr = if ($meta.ContainsKey('solves')) { [string]$meta['solves'] } else { '' }
        $shortLbl = if ($meta.ContainsKey('short_label') -and $meta['short_label']) {
            [string]$meta['short_label']
        } elseif ($solvesStr.Length -gt 0) {
            if ($solvesStr.Length -gt 72) { $solvesStr.Substring(0, 72) } else { $solvesStr }
        } else {
            'Raw custom module (ready for intake)'
        }
        $customList.Add([ordered]@{
            id              = if ($meta.ContainsKey('id') -and $meta['id']) { [string]$meta['id'] } else { $f.BaseName }
            name            = if ($meta.ContainsKey('name') -and $meta['name']) { [string]$meta['name'] } else { ($f.BaseName -replace '[-_]', ' ') }
            shortLabel      = $shortLbl
            tier            = if ($meta.ContainsKey('tier') -and $meta['tier']) { [string]$meta['tier'] } else { 'module' }
            origin          = 'custom'
            file            = $rel
            genres          = if ($meta.ContainsKey('genres')) { @($meta['genres']) } else { @() }
            tokenCost       = if ($meta.ContainsKey('token_cost') -and $meta['token_cost']) { [string]$meta['token_cost'] } else { 'Unset' }
            attribution     = if ($meta.ContainsKey('attribution') -and $meta['attribution']) { [string]$meta['attribution'] } else { 'Unattributed (ask creator)' }
            integrationMode = if ($meta.ContainsKey('integration_mode') -and $meta['integration_mode']) { [string]$meta['integration_mode'] } elseif (-not $hasCard) { 'unformatted' } else { 'custom' }
            solves          = $solvesStr
            status          = if ($hasCard) { 'installed' } else { 'unformatted' }
        })
    }
}

foreach ($sub in $officialDirs) {
    $subPath = Join-Path $presetsFull $sub
    if (-not (Test-Path -LiteralPath $subPath)) { continue }
    $sFiles = Get-ChildItem -LiteralPath $subPath -Filter '*.md' -File | Where-Object { $_.Name -notin $skipFiles } | Sort-Object FullName
    foreach ($f in $sFiles) {
        $rel = $f.FullName.Substring($presetsFull.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
        if ($manifestFiles.Contains($rel)) { continue }
        $raw = Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8
        $meta = Parse-SimpleYamlCard -Text $raw
        $issues.Add("Unregistered preset file outside custom/: $rel")
        $defaultTier = if ($sub -eq 'engine-core') { 'base' } elseif ($sub -eq 'archetypes') { 'archetype' } else { 'module' }
        $solvesStr = if ($meta.ContainsKey('solves')) { [string]$meta['solves'] } else { '' }
        $shortLbl = if ($meta.ContainsKey('short_label') -and $meta['short_label']) {
            [string]$meta['short_label']
        } elseif ($solvesStr.Length -gt 0) {
            if ($solvesStr.Length -gt 72) { $solvesStr.Substring(0, 72) } else { $solvesStr }
        } else {
            'Unregistered local preset'
        }
        $unregisteredList.Add([ordered]@{
            id              = if ($meta.ContainsKey('id') -and $meta['id']) { [string]$meta['id'] } else { $f.BaseName }
            name            = if ($meta.ContainsKey('name') -and $meta['name']) { [string]$meta['name'] } else { $f.BaseName }
            shortLabel      = $shortLbl
            tier            = if ($meta.ContainsKey('tier') -and $meta['tier']) { [string]$meta['tier'] } else { $defaultTier }
            origin          = 'unregistered'
            file            = $rel
            genres          = if ($meta.ContainsKey('genres')) { @($meta['genres']) } else { @() }
            tokenCost       = if ($meta.ContainsKey('token_cost') -and $meta['token_cost']) { [string]$meta['token_cost'] } else { 'Unset' }
            attribution     = if ($meta.ContainsKey('attribution') -and $meta['attribution']) { [string]$meta['attribution'] } else { 'Unattributed' }
            integrationMode = if ($meta.ContainsKey('integration_mode') -and $meta['integration_mode']) { [string]$meta['integration_mode'] } else { 'unregistered' }
            solves          = $solvesStr
            status          = 'unregistered'
        })
    }
}

$report = [ordered]@{
    manifestVersion = [string]$manifest.manifestVersion
    iwwbVersion     = [string]$manifest.iwwbVersion
    iwSchemaVersion = [string]$manifest.iwSchemaVersion
    official        = $officialList.ToArray()
    custom          = $customList.ToArray()
    unregistered    = $unregisteredList.ToArray()
    issues          = $issues.ToArray()
}

if ($Json) {
    $report | ConvertTo-Json -Depth 6
} else {
    $allCustom = @($customList.ToArray()) + @($unregisteredList.ToArray())
    $bases = @($officialList.ToArray() | Where-Object { $_.tier -eq 'base' })
    $mods  = @($officialList.ToArray() | Where-Object { $_.tier -eq 'module' })
    $archs = @($officialList.ToArray() | Where-Object { $_.tier -eq 'archetype' })

    Write-Output "=== Installed IWWB v$($report.iwwbVersion) Modules ($($officialList.Count) official, $($allCustom.Count) custom) ==="
    Write-Output "Manifest v$($report.manifestVersion) | IW Schema $($report.iwSchemaVersion) | Tip: ask for details on any module, or add your own!"

    Write-Output ""
    Write-Output "Engine Core [$($bases.Count)] (stock foundation - included by default):"
    foreach ($m in $bases) {
        $flag = if ($m.status -ne 'installed') { ' [MISSING]' } else { '' }
        Write-Output "  - $($m.name) (``$($m.id)``) - $($m.shortLabel) [$($m.tokenCost)]$flag"
    }

    Write-Output ""
    Write-Output "Opt-In Modules [$($mods.Count)] (applied only when your premise needs them):"
    foreach ($m in $mods) {
        $flag = if ($m.status -ne 'installed') { ' [MISSING]' } else { '' }
        Write-Output "  - $($m.name) (``$($m.id)``) - $($m.shortLabel) [$($m.tokenCost)]$flag"
    }

    Write-Output ""
    Write-Output "Genre Archetypes [$($archs.Count)] (turnkey starting playbooks):"
    foreach ($m in $archs) {
        $flag = if ($m.status -ne 'installed') { ' [MISSING]' } else { '' }
        Write-Output "  - $($m.name) (``$($m.id)``) - $($m.shortLabel) [$($m.tokenCost)]$flag"
    }

    Write-Output ""
    Write-Output "Custom / Community Installed [$($allCustom.Count)]:"
    if ($allCustom.Count -eq 0) {
        Write-Output "  (None installed yet - drop .md/.txt files in iwwb/presets/custom/ or paste a custom module in chat to add it with attribution!)"
    } else {
        foreach ($m in $allCustom) {
            Write-Output "  - $($m.name) (``$($m.id)``) - $($m.shortLabel) [$($m.tokenCost) | $($m.integrationMode) | By: $($m.attribution)]"
        }
    }

    if ($issues.Count -gt 0) {
        Write-Output ""
        Write-Output "Manifest / Discovery Warnings ($($issues.Count)):"
        foreach ($i in $issues) { Write-Output "  [WARN] $i" }
    }

    if ($Detailed) {
        Write-Output ""
        Write-Output "--- Detailed Attribution & File Paths ---"
        foreach ($pair in @(
            @('Official Presets', $officialList.ToArray()),
            @('Custom / Community Presets', $customList.ToArray()),
            @('Unregistered Local Presets', $unregisteredList.ToArray())
        )) {
            $grpName = $pair[0]
            $items = $pair[1]
            if ($items.Count -eq 0) { continue }
            Write-Output ""
            Write-Output "[$grpName]"
            foreach ($m in $items) {
                Write-Output "  * $($m.id) ($($m.tier)) -> iwwb/presets/$($m.file)"
                Write-Output "    Name       : $($m.name)"
                Write-Output "    Token Cost : $($m.tokenCost) | Status: $($m.status)"
                Write-Output "    Attribution: $($m.attribution)"
                Write-Output "    Solves     : $($m.solves)"
            }
        }
    }
}

if ($Check -and $issues.Count -gt 0) { exit 1 }
exit 0
