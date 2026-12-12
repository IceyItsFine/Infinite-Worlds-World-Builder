<#
.SYNOPSIS
    Deterministic GUI Copy-Paste Installation Guide Exporter (Windows PowerShell 5.1).
.DESCRIPTION
    Zero-dependency Windows companion to tools/export_gui_guide.py.
    Reads a validated Infinite Worlds schemaVersion 2.6 JSON file and writes a clean,
    editor-ordered Markdown installation guide.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\export_gui_guide.ps1 world\builds\my_world_v1.json
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,
    [Parameter(Mandatory = $false, Position = 1)]
    [string]$OutPath
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Path)) { Write-Error "File not found: $Path"; exit 2 }

$data = Get-Content -Raw -LiteralPath $Path -Encoding UTF8 | ConvertFrom-Json
$sb = New-Object System.Text.StringBuilder

function Add-Line([string]$s = "") { [void]$sb.AppendLine($s) }
function Add-Fence([string]$text, [string]$lang = "text") {
    $t = if ($null -eq $text) { "" } else { [string]$text }
    $f = if ($t -match '```') { '````' } else { '```' }
    Add-Line "$f$lang"
    Add-Line $t
    Add-Line $f
    Add-Line ""
}

$title = if ($data.title) { $data.title } else { "Untitled World" }
Add-Line "# GUI Installation Guide — $title"
Add-Line ""
Add-Line "> Generated deterministically from the canonical `schemaVersion: 2.6` JSON build. Paste each block verbatim into the matching Infinite Worlds web editor field."
Add-Line ""

Add-Line "## 1. Core World Setup & Storefront Fields"
foreach ($pair in @(
    @('Title', 'title'), @('Description (Storefront)', 'description'),
    @('Background Story', 'background'), @('First Action (Fallback)', 'firstInput'),
    @('Objective', 'objective'), @('Author Style', 'authorStyle'),
    @('Design Notes (0-Token Editor Notes & Credits)', 'designNotes'),
    @('Recommended AI Model', 'recommendedAIModel')
)) {
    $v = $data.($pair[1])
    if ($v) { Add-Line "### $($pair[0])"; Add-Fence ([string]$v) }
}
foreach ($pair in @(
    @('Victory Condition', 'victoryCondition'),
    @('Defeat Condition', 'defeatCondition')
)) {
    $v = $data.($pair[1])
    if ($v -is [PSCustomObject]) {
        $cond = [string]$v.condition
        $txt = [string]$v.text
        if (-not [string]::IsNullOrWhiteSpace($cond) -or -not [string]::IsNullOrWhiteSpace($txt)) {
            Add-Line "### $($pair[0])"
            if (-not [string]::IsNullOrWhiteSpace($cond)) { Add-Line "**Condition:**"; Add-Fence $cond }
            if (-not [string]::IsNullOrWhiteSpace($txt)) { Add-Line "**Ending Text:**"; Add-Fence $txt }
        }
    } elseif ($v) {
        Add-Line "### $($pair[0])"; Add-Fence ([string]$v)
    }
}
Add-Line "### Platform & Visual Flags"
Add-Line "- ``hideSkillSystem``: ``$($data.hideSkillSystem)``"
Add-Line "- ``allowChangeCharacterSkills``: ``$($data.allowChangeCharacterSkills)``"
Add-Line "- ``enableAISpecificInstructionBlocks``: ``$($data.enableAISpecificInstructionBlocks)``"
Add-Line "- ``skills``: ``$($data.skills | ConvertTo-Json -Compress)``"
Add-Line "- ``imageModel``: ``$($data.imageModel)``"
Add-Line "- ``imageStyle``: ``$($data.imageStyle)``"
Add-Line ""
if ($data.imagePromptDetails -is [PSCustomObject] -and @($data.imagePromptDetails.PSObject.Properties | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_.Value) }).Count -gt 0) {
    Add-Line "### Cover Image Prompt Details (``imagePromptDetails``)"
    Add-Fence ($data.imagePromptDetails | ConvertTo-Json -Depth 4) 'json'
}

Add-Line "## 2. Main Instructions & Extra Instruction Blocks"
Add-Line "### Main Instructions"
Add-Fence ([string]$data.instructions)
$i = 0
foreach ($ib in @($data.instructionBlocks)) {
    $i++
    Add-Line "### Extra Instruction Block ${i}: $($ib.name) (``id: $($ib.id)``)"
    Add-Fence ([string]$ib.content)
}

$kibs = @($data.loreBookEntries)
Add-Line "## 3. Keyword Instruction Blocks ($($kibs.Count))"
$i = 0
foreach ($k in $kibs) {
    $i++
    Add-Line "### KIB ${i}: $($k.name) (``id: $($k.id)``)"
    $kwStr = if ($k.keywords -is [System.Array]) { ($k.keywords -join ', ') } else { [string]$k.keywords }
    Add-Line "**Keywords (literal text only):** ``$kwStr``"
    Add-Fence ([string]$k.content)
}

$tis = @($data.trackedItems)
Add-Line "## 4. Tracked Items ($($tis.Count))"
$i = 0
foreach ($ti in $tis) {
    $i++
    Add-Line "### Tracked Item ${i}: $($ti.name)"
    Add-Line "- **Variable Name:** ``$($ti.variableName)`` | **Data Type:** ``$($ti.dataType)`` | **Visibility:** ``$($ti.visibility)`` | **Auto-Update:** ``$($ti.autoUpdate)`` | **Initialize From:** ``$($ti.initialValueBasedOnPC)``"
    if ($ti.initialValue) {
        $lang = if ($ti.dataType -eq 'yaml') { 'yaml' } else { 'text' }
        Add-Line "**Initial Value:**"; Add-Fence ([string]$ti.initialValue) $lang
    }
    if ($ti.description) { Add-Line "**Description:**"; Add-Fence ([string]$ti.description) }
    if ($ti.updateInstructions) { Add-Line "**Update Instructions:**"; Add-Fence ([string]$ti.updateInstructions) }
    if ($ti.formatExample) { Add-Line "**Format Example:**"; Add-Fence ([string]$ti.formatExample) }
}

$chars = @($data.possibleCharacters)
Add-Line "## 5. Playable Characters ($($chars.Count))"
$i = 0
foreach ($ch in $chars) {
    $i++
    Add-Line "### Character ${i}: $($ch.name) (``characterId: $($ch.characterId)``)"
    if ($ch.description) { Add-Line "**ABOUT (``description``):**"; Add-Fence ([string]$ch.description) }
    if ($ch.portraitPromptDetails -is [PSCustomObject] -and @($ch.portraitPromptDetails.PSObject.Properties | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_.Value) }).Count -gt 0) {
        Add-Line "**Portrait Prompt Details:**"; Add-Fence ($ch.portraitPromptDetails | ConvertTo-Json -Depth 4) 'json'
    } elseif ($ch.portraitPromptDetails -is [string] -and -not [string]::IsNullOrWhiteSpace($ch.portraitPromptDetails)) {
        Add-Line "**Portrait Prompt Details:**"; Add-Fence $ch.portraitPromptDetails
    }
    foreach ($pv in @($ch.initialTrackedItemValues)) {
        Add-Line "- **$($pv.name):**"
        Add-Fence ([string]$pv.initialPCValue)
    }
}

Add-Line "## 6. Specialist Instructions"
foreach ($pair in @(
    @('Evaluation Instructions (`evaluationRequest`)', 'evaluationRequest'),
    @('Description Instructions (`descriptionRequest`)', 'descriptionRequest'),
    @('Summarisation Instructions (`summaryRequest`)', 'summaryRequest')
)) {
    $v = $data.($pair[1])
    if ($v) { Add-Line "### $($pair[0])"; Add-Fence ([string]$v) }
}

$trigs = @($data.triggerEvents)
Add-Line "## 7. Trigger Events ($($trigs.Count)) — Enter in Exact Order"
$i = 0
foreach ($tr in $trigs) {
    $i++
    Add-Line "### Trigger ${i}: $($tr.name)"
    Add-Line "- **Start of Game:** ``$($tr.triggerOnStartOfGame)`` | **Mid-Game:** ``$($tr.triggerMidGame)`` | **Repeatable:** ``$($tr.canTriggerMoreThanOnce)`` | **Advanced Logic:** ``$($tr.advancedLogic)``"
    Add-Line "**Conditions:**"
    foreach ($c in @($tr.triggerConditions)) { Add-Line "- ``$($c.type)``: ``$($c.data | ConvertTo-Json -Compress)``" }
    Add-Line "**Effects:**"
    foreach ($e in @($tr.triggerEffects)) {
        Add-Line "- ``$($e.type)``:"
        if ($e.data -is [string]) { Add-Fence $e.data } else { Add-Fence ($e.data | ConvertTo-Json -Depth 6) 'json' }
    }
}

if ([string]::IsNullOrEmpty($OutPath)) {
    $fi = Get-Item -LiteralPath $Path
    $OutPath = Join-Path $fi.DirectoryName ($fi.BaseName + '_GUI_Guide.md')
}
[System.IO.File]::WriteAllText($OutPath, $sb.ToString(), [System.Text.UTF8Encoding]::new($false))
Write-Output "GUI Installation Guide written to: $OutPath ($($sb.Length) chars)"
