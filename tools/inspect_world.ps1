<#
.SYNOPSIS
    Infinite Worlds JSON Architectural Inspector (Windows PowerShell 5.1).
.DESCRIPTION
    Zero-dependency Windows companion to tools/inspect_world.py.
    Prints a compact architectural manifest of any imported Infinite Worlds JSON,
    or dumps a specific Instruction Block (-DumpIB) or Tracked Item (-DumpTI).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\inspect_world.ps1 world\builds\imported_world.json
    powershell -ExecutionPolicy Bypass -File tools\inspect_world.ps1 world\builds\imported_world.json -DumpTI "Skill"
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,
    [Parameter(Mandatory = $false)]
    [string]$DumpIB,
    [Parameter(Mandatory = $false)]
    [string]$DumpTI
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Path)) { Write-Error "File not found: $Path"; exit 2 }
$data = Get-Content -Raw -LiteralPath $Path -Encoding UTF8 | ConvertFrom-Json

function WcNoExpr([string]$t) {
    if ([string]::IsNullOrEmpty($t)) { return 0 }
    $s = [regex]::Replace($t, '<<[\s\S]*?>>', '')
    return ([regex]::Matches($s, '\S+')).Count
}

if ($DumpIB) {
    foreach ($b in @($data.instructionBlocks)) {
        if ([string]$b.name -match [regex]::Escape($DumpIB)) {
            Write-Output "=== IB: $($b.name) ($($b.id)) ==="
            Write-Output $b.content
            Write-Output ""
        }
    }
    exit 0
}

if ($DumpTI) {
    foreach ($ti in @($data.trackedItems)) {
        if ([string]$ti.name -match [regex]::Escape($DumpTI)) {
            $ti | ConvertTo-Json -Depth 6
            Write-Output ""
        }
    }
    exit 0
}

Write-Output "=== Infinite Worlds Architectural Manifest: $($data.title) ==="
Write-Output "schemaVersion: $($data.schemaVersion) | version: $($data.version) | recommendedAIModel: $($data.recommendedAIModel)"
Write-Output "hideSkillSystem: $($data.hideSkillSystem) | allowChangeCharacterSkills: $($data.allowChangeCharacterSkills) | enableAISpecificInstructionBlocks: $($data.enableAISpecificInstructionBlocks)"

$imgModel = ([string]$data.imageModel).Trim()
$imgStyle = ([string]$data.imageStyle).Trim()
$cPre = ([string]$data.imageStyleCharacterPre).Trim()
$cPost = ([string]$data.imageStyleCharacterPost).Trim()
$ncPre = ([string]$data.imageStyleNonCharacterPre).Trim()
$ncPost = ([string]$data.imageStyleNonCharacterPost).Trim()
$hasWrappers = ($cPre.Length -gt 0 -or $cPost.Length -gt 0 -or $ncPre.Length -gt 0 -or $ncPost.Length -gt 0)
$isCustomStyle = ($imgStyle.ToLowerInvariant() -eq 'custom' -or $imgStyle.ToLowerInvariant().StartsWith('user_'))
$styleStatus = if ($imgModel.ToLowerInvariant() -eq 'gryphon' -and $isCustomStyle -and $hasWrappers) {
    'CUSTOM GRYPHON ACTIVE'
} elseif ($isCustomStyle -and $hasWrappers) {
    "CUSTOM STYLE (model=$(if ($imgModel) { $imgModel } else { 'unset' }))"
} elseif ($imgModel.ToLowerInvariant() -ne 'gryphon') {
    "NON-GRYPHON / STOCK ($(if ($imgModel) { $imgModel } else { 'unset' }) / $(if ($imgStyle) { $imgStyle } else { 'unset' }))"
} else {
    "STOCK PRESET ($(if ($imgStyle) { $imgStyle } else { 'unset' }))"
}
Write-Output "`n--- Visual / Image Style ---"
Write-Output ("  imageModel: {0} | imageStyle: {1} | status: {2}" -f $(if ($imgModel) { $imgModel } else { '(empty)' }), $(if ($imgStyle) { $imgStyle } else { '(empty)' }), $styleStatus)
Write-Output ("  wrappers  : CharPre={0}c, CharPost={1}c, NonCharPre={2}c, NonCharPost={3}c" -f $cPre.Length, $cPost.Length, $ncPre.Length, $ncPost.Length)
$hpC = ([string]$data.illustrationStyleCharacterHighPriority).Trim()
$hpNc = ([string]$data.illustrationStyleNonCharacterHighPriority).Trim()
if ($hpC.Length -gt 0 -or $hpNc.Length -gt 0) {
    Write-Output ("  highPrio  : Char='{0}' | NonChar='{1}' (verify these match the world's genre!)" -f $hpC, $hpNc)
}

Write-Output "`n--- Core Text & Specialist Consumers (WC_NoExpr) ---"
foreach ($k in @('description','background','firstInput','authorStyle','instructions','evaluationRequest','descriptionRequest','summaryRequest')) {
    $v = if ($null -eq $data.$k) { "" } else { [string]$data.$k }
    Write-Output ("  {0,-20} : {1,5}w ({2,6} chars)" -f $k, (WcNoExpr $v), $v.Length)
}

$ibs = @($data.instructionBlocks)
Write-Output "`n--- Extra Instruction Blocks ($($ibs.Count)) ---"
$i = 0
foreach ($b in $ibs) {
    $i++
    $c = if ($null -eq $b.content) { "" } else { [string]$b.content }
    Write-Output ("  {0,2}. [{1}] {2} -- {3}w ({4} chars)" -f $i, $b.id, $b.name, (WcNoExpr $c), $c.Length)
}

$tis = @($data.trackedItems)
Write-Output "`n--- Tracked Items ($($tis.Count)) ---"
$i = 0
foreach ($ti in $tis) {
    $i++
    $iv = if ($null -eq $ti.initialValue) { "" } else { [string]$ti.initialValue }
    $up = if ($null -eq $ti.updateInstructions) { "" } else { [string]$ti.updateInstructions }
    Write-Output ("  {0,2}. [{1}] {2} (`${3}) | {4} | {5} | auto={6} | init={7}c | upd={8}w" -f $i, $ti.id, $ti.name, $ti.variableName, $ti.dataType, $ti.visibility, $ti.autoUpdate, $iv.Length, (WcNoExpr $up))
}

$kibs = @($data.loreBookEntries)
Write-Output "`n--- Keyword Instruction Blocks ($($kibs.Count)) ---"
$i = 0
foreach ($k in $kibs) {
    $i++
    $kws = if ($k.keywords -is [System.Array]) { @($k.keywords | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -ne '' }) } else { @(([string]$k.keywords -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' }) }
    $c = if ($null -eq $k.content) { "" } else { [string]$k.content }
    $sample = ($kws | Select-Object -First 4) -join ', '
    if ($kws.Count -gt 4) { $sample += '...' }
    Write-Output ("  {0,2}. [{1}] {2} -- {3}w | {4} kw ({5})" -f $i, $k.id, $k.name, (WcNoExpr $c), $kws.Count, $sample)
}

$chars = @($data.possibleCharacters)
Write-Output "`n--- Playable Characters ($($chars.Count)) ---"
$i = 0
foreach ($ch in $chars) {
    $i++
    $pcv = @($ch.initialTrackedItemValues)
    Write-Output ("  {0,2}. [{1}] {2} | ABOUT={3}w | pcValues={4}" -f $i, $ch.characterId, $ch.name, (WcNoExpr ([string]$ch.description)), $pcv.Count)
}

$trigs = @($data.triggerEvents)
Write-Output "`n--- Trigger Events ($($trigs.Count)) ---"
$i = 0
foreach ($tr in $trigs) {
    $i++
    $conds = (@($tr.triggerConditions) | ForEach-Object { $_.type }) -join ','
    $effs = (@($tr.triggerEffects) | ForEach-Object { $_.type }) -join ','
    Write-Output ("  {0,2}. [{1}] {2} | start={3} repeat={4} | IF({5}) -> DO({6})" -f $i, $tr.id, $tr.name, $tr.triggerOnStartOfGame, $tr.canTriggerMoreThanOnce, $conds, $effs)
}
