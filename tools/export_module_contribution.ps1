<#
.SYNOPSIS
    Infinite Worlds World Builder (IWWB v4) — Module Contribution File Exporter (Windows PowerShell).
.DESCRIPTION
    Zero-dependency Windows PowerShell 5.1 script that validates a custom module Markdown file
    (YAML metadata card, attribution, balanced code fences, manifest ID collision check, and IW 2.6
    hazard advisories) and writes a self-contained, drop-in Module Contribution File to
    world/contributions/<id>-contribution.md.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\export_module_contribution.ps1 iwwb\presets\custom\my-module.md
    powershell -ExecutionPolicy Bypass -File tools\export_module_contribution.ps1 iwwb\presets\custom\my-module.md -Evidence sandbox -Notes "Tested in 12-turn run"
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Source,
    [string]$Out = '',
    [ValidateSet('static', 'sandbox', 'live')]
    [string]$Evidence = 'static',
    [string]$Notes = '',
    [switch]$AllowOverride
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Source)) {
    Write-Error "Module file not found: $Source"
    exit 2
}

$footerMarker = '<!-- IWWB-CONTRIBUTION-FOOTER-START -->'
$requiredKeys = @('id', 'name', 'tier', 'genres', 'solves', 'when_to_apply', 'when_to_skip', 'token_cost', 'iw_schema_version', 'attribution')
$validTiers = @('base', 'module', 'archetype')
$evidenceLabels = @{
    static  = 'Static validation only (not yet Sandbox or live-play tested)'
    sandbox = 'IW PawScript Sandbox checked (not yet live-play verified)'
    live    = 'Observed in live Infinite Worlds play'
}
$tierDirMap = @{
    base      = 'engine-core'
    module    = 'modules'
    archetype = 'archetypes'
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

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $workspaceRoot 'iwwb\presets\manifest.json'
$officialIds = New-Object 'System.Collections.Generic.HashSet[string]'
if (Test-Path -LiteralPath $manifestPath) {
    $manifest = Get-Content -Raw -LiteralPath $manifestPath -Encoding UTF8 | ConvertFrom-Json
    foreach ($m in $manifest.modules) {
        if ($m.id) { [void]$officialIds.Add([string]$m.id) }
    }
}

$rawText = Get-Content -Raw -LiteralPath $Source -Encoding UTF8
$markerIdx = $rawText.IndexOf($footerMarker)
$cleanBody = if ($markerIdx -ge 0) { $rawText.Substring(0, $markerIdx).TrimEnd() + "`n" } else { $rawText.TrimEnd() + "`n" }
$meta = Parse-SimpleYamlCard -Text $cleanBody

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

if ($meta.Count -eq 0) {
    $errors.Add('Missing top ```yaml ... ``` metadata card.')
} else {
    foreach ($k in $requiredKeys) {
        if (-not $meta.ContainsKey($k)) {
            $errors.Add("Missing or empty required YAML metadata key: '$k'")
        } else {
            $v = $meta[$k]
            if ($v -is [System.Array]) {
                if ($v.Count -eq 0) { $errors.Add("Missing or empty required YAML metadata key: '$k'") }
            } elseif ([string]::IsNullOrWhiteSpace([string]$v)) {
                $errors.Add("Missing or empty required YAML metadata key: '$k'")
            }
        }
    }

    $modId = if ($meta.ContainsKey('id')) { [string]$meta['id'] } else { '' }
    if ($modId -and ($modId -notmatch '^[a-z0-9][a-z0-9-]*$')) {
        $errors.Add("Module id '$modId' should be lowercase kebab-case (a-z, 0-9, hyphens).")
    }

    $tier = if ($meta.ContainsKey('tier')) { [string]$meta['tier'] } else { '' }
    if ($tier -and ($tier -notin $validTiers)) {
        $errors.Add("Invalid tier '$tier'; must be one of: base, module, archetype.")
    }

    $attr = if ($meta.ContainsKey('attribution')) { [string]$meta['attribution'] } else { '' }
    if ($attr -and ($attr.ToLowerInvariant() -match 'your name|placeholder|^(tbd|todo|none)$')) {
        $errors.Add("Attribution looks like an unfilled placeholder: '$attr'. Add the creator name/handle or 'Original'.")
    }

    if ($modId -and $officialIds.Contains($modId) -and (-not $AllowOverride)) {
        $errors.Add("Module id '$modId' collides with an official preset in iwwb/presets/manifest.json. Use a unique custom id or pass -AllowOverride if proposing a revision.")
    }

    $fences = ([regex]::Matches($cleanBody, '(?m)^```')).Count
    if ($fences % 2 -ne 0) {
        $errors.Add("Unbalanced Markdown code fences ($fences fence markers found).")
    }

    if (-not $meta.ContainsKey('integration_mode') -or [string]::IsNullOrWhiteSpace([string]$meta['integration_mode'])) {
        $warnings.Add("Optional 'integration_mode:' key not set (recommended: 'harmonized' or 'preserve_as_is'). Defaulting to 'harmonized' in submission card.")
    }
    if (-not $meta.ContainsKey('short_label') -or [string]::IsNullOrWhiteSpace([string]$meta['short_label'])) {
        $warnings.Add("Optional 'short_label:' key not set; using truncated 'solves' text for manifest snippet.")
    }

    if ($cleanBody -match '(?im)^\s*(?:name:\s*|##\s+.*?`)(?:True|False|Null)\b') {
        $warnings.Add('Detected a possible Tracked Item display name starting with True/False/Null - IW drops AI updates on such names.')
    }

    $pawSnippets = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($cleanBody, '<<[\s\S]*?>>')) { $pawSnippets.Add($m.Value) }
    foreach ($m in [regex]::Matches($cleanBody, '(?i)```(?:pawscript|text|script)\r?\n([\s\S]*?)```')) { $pawSnippets.Add($m.Groups[1].Value) }
    foreach ($sn in $pawSnippets) {
        if ($sn.Contains('==')) {
            $warnings.Add("Detected '==' inside a PawScript/script snippet - PawScript uses single '=' equality.")
            break
        }
    }
    foreach ($sn in $pawSnippets) {
        if ($sn.Contains('.remove(') -and (-not $sn.Contains('count()'))) {
            $warnings.Add("Detected '.remove(' in a PawScript snippet without a visible '.count()' guard - verify empty-list safety.")
            break
        }
    }
}

Write-Output "=== IWWB v4 Module Contribution Check: $Source ==="
foreach ($e in $errors) { Write-Output "  [ERR]  $e" }
foreach ($w in $warnings) { Write-Output "  [WARN] $w" }

if ($errors.Count -gt 0) {
    Write-Output ""
    Write-Output "EXPORT BLOCKED: Fix $($errors.Count) error(s) above before exporting."
    exit 1
}

$modId = [string]$meta['id']
$name = [string]$meta['name']
$tier = [string]$meta['tier']
$genres = if ($meta['genres'] -is [System.Array]) { @($meta['genres']) } else { @([string]$meta['genres']) }
$tokenCost = [string]$meta['token_cost']
$attribution = [string]$meta['attribution']
$solves = [string]$meta['solves']
$whenApply = [string]$meta['when_to_apply']
$whenSkip = [string]$meta['when_to_skip']
$integrationMode = if ($meta.ContainsKey('integration_mode') -and $meta['integration_mode']) { [string]$meta['integration_mode'] } else { 'harmonized' }
$shortLabel = if ($meta.ContainsKey('short_label') -and $meta['short_label']) {
    [string]$meta['short_label']
} elseif ($solves.Length -gt 68) {
    $solves.Substring(0, 68).TrimEnd() + '...'
} else {
    $solves
}
$requires = if ($meta.ContainsKey('requires') -and $meta['requires']) { @($meta['requires']) } else { @() }
$conflicts = if ($meta.ContainsKey('conflicts_with') -and $meta['conflicts_with']) { @($meta['conflicts_with']) } else { @() }
$pairs = if ($meta.ContainsKey('pairs_well_with') -and $meta['pairs_well_with']) { @($meta['pairs_well_with']) } else { @() }

$suggestedSubdir = if ($tierDirMap.ContainsKey($tier)) { $tierDirMap[$tier] } else { 'modules' }
$suggestedSlug = ($modId -replace '^(?:core|mod|arch)-', '') + '.md'
$suggestedRelFile = "$suggestedSubdir/$suggestedSlug"

$manifestEntry = [ordered]@{
    id            = $modId
    name          = $name
    shortLabel    = $shortLabel
    tier          = $tier
    origin        = 'official'
    file          = $suggestedRelFile
    genres        = $genres
    tokenCost     = $tokenCost
    requires      = $requires
    conflictsWith = $conflicts
    pairsWellWith = $pairs
    attribution   = $attribution
    solves        = $solves
}
$manifestJson = $manifestEntry | ConvertTo-Json -Depth 4

$genresMd = ($genres | ForEach-Object { "``$_``" }) -join ', '
if ($tier -eq 'archetype') {
    $catalogRow = "| ``$modId`` | ``$suggestedRelFile`` | $shortLabel | $tokenCost |"
} elseif ($tier -eq 'base') {
    $catalogRow = "| ``$modId`` | ``$suggestedRelFile`` | $genresMd | $tokenCost | $solves | $whenSkip |"
} else {
    $catalogRow = "| ``$modId`` | ``$suggestedRelFile`` | $genresMd | $tokenCost | $solves | $whenApply | $whenSkip |"
}

$today = (Get-Date).ToString('yyyy-MM-dd')
$notesClean = if ([string]::IsNullOrWhiteSpace($Notes)) { 'None provided.' } else { $Notes.Trim() }
$evidenceDesc = $evidenceLabels[$Evidence]

$footerLines = New-Object System.Collections.Generic.List[string]
$footerLines.Add('')
$footerLines.Add($footerMarker)
$footerLines.Add('')
$footerLines.Add('---')
$footerLines.Add('')
$footerLines.Add('## Module Contribution Submission Card')
$footerLines.Add('')
$footerLines.Add('> **How to Share or Install This File:**')
$footerLines.Add('> - **For Other Creators (Instant Install):** Drop this file directly into `iwwb/presets/custom/` in any `IWWB v4` workspace - it will appear automatically in your Installed Modules Menu with attribution preserved.')
$footerLines.Add('> - **For Community Contribution:** Share this file with the IWWB maintainer or the Infinite Worlds community to propose adding it to the official preset library.')
$footerLines.Add('')
$footerLines.Add('| Field | Value |')
$footerLines.Add('| :--- | :--- |')
$footerLines.Add("| **Module ID** | ``$modId`` |")
$footerLines.Add("| **Module Name** | $name |")
$footerLines.Add("| **Tier** | ``$tier`` |")
$footerLines.Add("| **Integration Mode** | ``$integrationMode`` |")
$footerLines.Add("| **Attribution** | $attribution |")
$footerLines.Add("| **Evidence / Test Tier** | $evidenceDesc |")
$footerLines.Add("| **Static Export Check** | ``0`` errors, ``$($warnings.Count)`` warning(s) |")
$footerLines.Add("| **Exported Date** | ``$today`` |")
$footerLines.Add("| **Contributor Notes** | $notesClean |")

if ($warnings.Count -gt 0) {
    $footerLines.Add('')
    $footerLines.Add('### Static Advisories to Review Before Official Merge')
    foreach ($w in $warnings) { $footerLines.Add("- $w") }
}

$footerLines.Add('')
$footerLines.Add('### Ready-to-Merge `iwwb/presets/manifest.json` Entry')
$footerLines.Add('')
$footerLines.Add('```json')
$footerLines.Add($manifestJson)
$footerLines.Add('```')
$footerLines.Add('')
$footerLines.Add('### Ready-to-Merge `iwwb/presets/catalog.md` Row')
$footerLines.Add('')
$footerLines.Add('```markdown')
$footerLines.Add($catalogRow)
$footerLines.Add('```')
$footerLines.Add('')

if ([string]::IsNullOrWhiteSpace($Out)) {
    $Out = Join-Path $workspaceRoot ("world\contributions\$modId-contribution.md")
}
$outDir = Split-Path -Parent $Out
if (-not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($Out, $cleanBody + ($footerLines -join "`n"), $utf8NoBom)

Write-Output ""
Write-Output "EXPORT SUCCEEDED: $Out"
Write-Output "  Validation : 0 errors, $($warnings.Count) warning(s)"
Write-Output "  Attribution: $attribution"
Write-Output "  Mode       : $integrationMode"
Write-Output "  Evidence   : $evidenceDesc"
exit 0
