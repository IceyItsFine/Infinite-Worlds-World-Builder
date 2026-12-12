<#
.SYNOPSIS
    Infinite Worlds schemaVersion 2.6 JSON-to-Source Unpacker (Windows PowerShell 5.1, Lossless).
.DESCRIPTION
    Zero-dependency Windows companion to tools/unpack_iw_json.py.
    Splits any existing Infinite Worlds JSON export into clean, unescaped modular
    source files under world/src/ for rapid surgical edits and rebuilding.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\unpack_iw_json.ps1 world\builds\my_world.json world\src
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,
    [Parameter(Position = 1)]
    [string]$OutDir = 'world\src'
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Path)) { Write-Error "File not found: $Path"; exit 2 }

$CoreTextFields = @('description','background','firstInput','authorStyle','instructions','evaluationRequest','descriptionRequest','summaryRequest')
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

function Safe-Slug([string]$Name, [string]$Fallback = 'item') {
    $s = ([regex]::Replace(([string]$Name).Trim().ToLowerInvariant(), '[^a-z0-9]+', '_')).Trim('_')
    if ($s.Length -gt 48) { $s = $s.Substring(0, 48).TrimEnd('_') }
    if ([string]::IsNullOrEmpty($s)) { return $Fallback }
    return $s
}

function Write-CleanFile([string]$FilePath, [string]$Content) {
    $parent = Split-Path -Parent $FilePath
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    [System.IO.File]::WriteAllText($FilePath, $Content, $Utf8NoBom)
}

function Reset-ManagedDir([string]$DirPath) {
    New-Item -ItemType Directory -Path $DirPath -Force | Out-Null
    Get-ChildItem -LiteralPath $DirPath -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension.ToLowerInvariant() -in @('.txt','.json') } |
        Remove-Item -Force
}

$data = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

# 1. Core text/consumer files
$coreDir = Join-Path $OutDir 'core'
Reset-ManagedDir $coreDir
foreach ($f in $CoreTextFields) {
    if ($data.PSObject.Properties.Name -contains $f) {
        $v = if ($null -eq $data.$f) { '' } else { [string]$data.$f }
        Write-CleanFile (Join-Path $coreDir "$f.txt") $v
    }
}

# 2. Root world.json (all other root keys preserved losslessly)
$excluded = $CoreTextFields + @('instructionBlocks','loreBookEntries','trackedItems','possibleCharacters','triggerEvents')
$rootMeta = [ordered]@{}
foreach ($p in $data.PSObject.Properties) {
    if ($p.Name -notin $excluded) { $rootMeta[$p.Name] = $p.Value }
}
Write-CleanFile (Join-Path $OutDir 'world.json') (($rootMeta | ConvertTo-Json -Depth 12) + "`n")

# 3. Extra Instruction Blocks
$ibDir = Join-Path $OutDir 'blocks'
Reset-ManagedDir $ibDir
$idx = 0
foreach ($ib in @($data.instructionBlocks)) {
    $idx++
    $fname = "{0:D2}_{1}.txt" -f $idx, (Safe-Slug $ib.name 'block')
    $body = "id: $($ib.id)`nname: $($ib.name)`n===content===`n$($ib.content)`n"
    Write-CleanFile (Join-Path $ibDir $fname) $body
}

# 4. KIBs
$kibDir = Join-Path $OutDir 'kibs'
Reset-ManagedDir $kibDir
$idx = 0
foreach ($k in @($data.loreBookEntries)) {
    $idx++
    $fname = "{0:D2}_{1}.txt" -f $idx, (Safe-Slug $k.name 'kib')
    $kwStr = if ($k.keywords -is [System.Array]) { ($k.keywords -join ', ') } else { [string]$k.keywords }
    $body = "id: $($k.id)`nname: $($k.name)`nkeywords: $kwStr`n===content===`n$($k.content)`n"
    Write-CleanFile (Join-Path $kibDir $fname) $body
}

# 5. Tracked Items
$tiDir = Join-Path $OutDir 'trackers'
Reset-ManagedDir $tiDir
$tiIdToName = @{}
$idx = 0
foreach ($ti in @($data.trackedItems)) {
    $idx++
    $tiIdToName[[string]$ti.id] = [string]$ti.name
    $fname = "{0:D2}_{1}.txt" -f $idx, (Safe-Slug $ti.name 'tracker')
    $drift = if ($null -eq $ti.driftAcknowledgedForName) { '' } else { [string]$ti.driftAcknowledgedForName }
    $pos = if ($null -ne $ti.positionInList) { $ti.positionInList } else { $idx - 1 }
    $parts = New-Object 'System.Collections.Generic.List[string]'
    $parts.Add("id: $($ti.id)")
    $parts.Add("name: $($ti.name)")
    $parts.Add("variableName: $($ti.variableName)")
    $parts.Add("dataType: $($ti.dataType)")
    $parts.Add("visibility: $($ti.visibility)")
    $parts.Add("autoUpdate: $(if ($ti.autoUpdate) { 'true' } else { 'false' })")
    $parts.Add("initialValueBasedOnPC: $($ti.initialValueBasedOnPC)")
    $parts.Add("enforceFormat: $(if ($ti.enforceFormat) { 'true' } else { 'false' })")
    $parts.Add("driftAcknowledgedForName: $drift")
    $parts.Add("positionInList: $pos")
    $parts.Add('===initialValue===')
    $parts.Add($(if ($null -eq $ti.initialValue) { '' } else { [string]$ti.initialValue }))
    $parts.Add('===description===')
    $parts.Add($(if ($null -eq $ti.description) { '' } else { [string]$ti.description }))
    $parts.Add('===updateInstructions===')
    $parts.Add($(if ($null -eq $ti.updateInstructions) { '' } else { [string]$ti.updateInstructions }))
    if ($ti.formatExample) { $parts.Add('===formatExample==='); $parts.Add([string]$ti.formatExample) }
    if ($ti.formatSchema) { $parts.Add('===formatSchema==='); $parts.Add([string]$ti.formatSchema) }
    Write-CleanFile (Join-Path $tiDir $fname) (($parts -join "`n") + "`n")
}

# 6. Playable Characters
$chDir = Join-Path $OutDir 'characters'
Reset-ManagedDir $chDir
$idx = 0
foreach ($ch in @($data.possibleCharacters)) {
    $idx++
    $fname = "{0:D2}_{1}.txt" -f $idx, (Safe-Slug $ch.name 'char')
    $pOpts = New-Object System.Collections.ArrayList
    if ($null -ne $ch.portraitOptions) { foreach ($o in @($ch.portraitOptions)) { [void]$pOpts.Add($o) } }
    $fpOpts = New-Object System.Collections.ArrayList
    if ($null -ne $ch.fullSizePortraitOptions) { foreach ($o in @($ch.fullSizePortraitOptions)) { [void]$fpOpts.Add($o) } }
    $pmeta = [ordered]@{
        portrait = $ch.portrait
        fullSizePortrait = $ch.fullSizePortrait
        portraitOptions = $pOpts
        fullSizePortraitOptions = $fpOpts
        currentPortraitIndex = if ($null -ne $ch.currentPortraitIndex) { $ch.currentPortraitIndex } else { 0 }
    }
    $skillsJson = if ($null -ne $ch.skills) { ConvertTo-Json -InputObject $ch.skills -Depth 4 -Compress } else { '{}' }
    $pmetaJson = $pmeta | ConvertTo-Json -Depth 6 -Compress
    $ppdStr = if ($ch.portraitPromptDetails -is [PSCustomObject]) {
        ConvertTo-Json -InputObject $ch.portraitPromptDetails -Depth 6 -Compress
    } elseif ($null -eq $ch.portraitPromptDetails) {
        '{}'
    } else {
        [string]$ch.portraitPromptDetails
    }
    $parts = New-Object 'System.Collections.Generic.List[string]'
    $parts.Add("characterId: $($ch.characterId)")
    $parts.Add("name: $($ch.name)")
    $parts.Add("skills: $skillsJson")
    $parts.Add("portraitMeta: $pmetaJson")
    $parts.Add('===description===')
    $parts.Add($(if ($null -eq $ch.description) { '' } else { [string]$ch.description }))
    $parts.Add('===portraitPromptDetails===')
    $parts.Add($ppdStr)
    foreach ($pv in @($ch.initialTrackedItemValues)) {
        $tname = if ($tiIdToName.ContainsKey([string]$pv.id)) { $tiIdToName[[string]$pv.id] } else { [string]$pv.name }
        $parts.Add("===pc:$tname===")
        $parts.Add($(if ($null -eq $pv.initialPCValue) { '' } else { [string]$pv.initialPCValue }))
    }
    Write-CleanFile (Join-Path $chDir $fname) (($parts -join "`n") + "`n")
}

# 7. Triggers
$trDir = Join-Path $OutDir 'triggers'
Reset-ManagedDir $trDir
$idx = 0
foreach ($tr in @($data.triggerEvents)) {
    $idx++
    $stem = "{0:D2}_{1}" -f $idx, (Safe-Slug $tr.name 'trigger')
    $conds = @($tr.triggerConditions)
    $effs = @($tr.triggerEffects)
    $simple = (
        $conds.Count -eq 1 -and
        $effs.Count -eq 1 -and
        $effs[0].type -in @('effectRunScript','effectChangeFirstAction') -and
        ($effs[0].data -is [string]) -and
        $conds[0].type -in @('triggerOnTurn','triggerOnPawScript','triggerOnCharacter')
    )
    if ($simple) {
        $c = $conds[0]; $e = $effs[0]
        $cdataStr = if ($c.data -is [System.Array]) { ($c.data -join ',') } else { [string]$c.data }
        $parts = New-Object 'System.Collections.Generic.List[string]'
        $parts.Add("id: $($tr.id)")
        $parts.Add("name: $($tr.name)")
        $parts.Add("advancedLogic: $(if ($tr.advancedLogic) { 'true' } else { 'false' })")
        $parts.Add("triggerOnStartOfGame: $(if ($tr.triggerOnStartOfGame) { 'true' } else { 'false' })")
        $parts.Add("triggerMidGame: $(if ($tr.triggerMidGame) { 'true' } else { 'false' })")
        $parts.Add("canTriggerMoreThanOnce: $(if ($tr.canTriggerMoreThanOnce) { 'true' } else { 'false' })")
        $parts.Add("conditionId: $($c.id)")
        $parts.Add("condition: $($c.type) | $cdataStr")
        $parts.Add("effectId: $($e.id)")
        $parts.Add("effectType: $($e.type)")
        if ($e.name) { $parts.Add("effectName: $($e.name)") }
        $parts.Add('===script===')
        $parts.Add([string]$e.data)
        Write-CleanFile (Join-Path $trDir "$stem.txt") (($parts -join "`n") + "`n")
    } else {
        Write-CleanFile (Join-Path $trDir "$stem.json") (($tr | ConvertTo-Json -Depth 12) + "`n")
    }
}

Write-Output ("UNPACKED: {0} -> {1} | IBs={2} | KIBs={3} | TIs={4} | Chars={5} | Triggers={6}" -f $Path, $OutDir, @($data.instructionBlocks).Count, @($data.loreBookEntries).Count, @($data.trackedItems).Count, @($data.possibleCharacters).Count, @($data.triggerEvents).Count)
