<#
.SYNOPSIS
    Infinite Worlds schemaVersion 2.6 Modular Source-to-JSON Compiler (Windows PowerShell 5.1).
.DESCRIPTION
    Zero-dependency Windows companion to tools/build_iw_json.py.
    Compiles clean, unescaped modular source files from world/src/ into a single valid,
    directly importable Infinite Worlds JSON build.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\build_iw_json.ps1 world\src world\builds\my_world_v1.json
#>
param(
    [Parameter(Position = 0)]
    [string]$SrcDir = 'world\src',
    [Parameter(Position = 1)]
    [string]$OutPath = ''
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $SrcDir)) { Write-Error "Source directory not found: $SrcDir"; exit 2 }

$CoreTextFields = @('description','background','firstInput','authorStyle','instructions','evaluationRequest','descriptionRequest','summaryRequest')

function Get-StableId([string]$Seed, [int]$Len = 8) {
    $sha = [System.Security.Cryptography.SHA1]::Create()
    $bytes = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Seed))
    $sha.Dispose()
    return ([BitConverter]::ToString($bytes).Replace('-','').ToLowerInvariant()).Substring(0, $Len)
}

function Get-IwNativeId([string]$Seed, [int]$Len = 9) {
    $alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
    $sha = [System.Security.Cryptography.SHA1]::Create()
    $bytes = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Seed))
    $sha.Dispose()
    $rev = [byte[]]@($bytes[7], $bytes[6], $bytes[5], $bytes[4], $bytes[3], $bytes[2], $bytes[1], $bytes[0])
    [uint64]$n = [BitConverter]::ToUInt64($rev, 0)
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $Len; $i++) {
        $rem = [int]($n % [uint64]62)
        [void]$sb.Append($alphabet[$rem])
        $n = [uint64](($n - [uint64]$rem) / [uint64]62)
    }
    return $sb.ToString()
}

function Get-SlugVar([string]$Name) {
    $s = ([regex]::Replace($Name.Trim().ToLowerInvariant(), '[^a-z0-9]+', '_')).Trim('_')
    if ([string]::IsNullOrEmpty($s)) { return 'item' }
    return $s
}

function Parse-Bool([string]$Val, [bool]$Default = $false) {
    if ([string]::IsNullOrWhiteSpace($Val)) { return $Default }
    return $Val.Trim().ToLowerInvariant() -in @('true','yes','1')
}

function Parse-SectionFile {
    param(
        [string]$FilePath,
        [string[]]$AllowedSections = $null,
        [bool]$AllowPcPrefix = $false
    )
    $raw = [System.IO.File]::ReadAllText($FilePath, [System.Text.Encoding]::UTF8)
    if ($raw.Length -gt 0 -and $raw[0] -eq [char]0xFEFF) { $raw = $raw.Substring(1) }
    $raw = $raw -replace "`r`n", "`n"
    $headers = [ordered]@{}
    $sections = [ordered]@{}
    $currentSec = $null
    $secLines = New-Object 'System.Collections.Generic.List[string]'

    foreach ($line in ($raw -split "`n", -1)) {
        if ($line -match '^===([^=\r\n]+)===\s*$') {
            $candidate = $Matches[1].Trim()
            $isKnown = (
                $null -eq $AllowedSections -or
                $AllowedSections -contains $candidate -or
                ($AllowPcPrefix -and $candidate.StartsWith('pc:'))
            )
            if ($isKnown) {
                if ($null -ne $currentSec) {
                    $joined = ($secLines -join "`n")
                    $sections[$currentSec] = $joined
                }
                $currentSec = $candidate
                $secLines = New-Object 'System.Collections.Generic.List[string]'
                continue
            }
        }
        if ($null -eq $currentSec) {
            if ([string]::IsNullOrWhiteSpace($line) -or $line.TrimStart().StartsWith('#')) { continue }
            $colonIdx = $line.IndexOf(':')
            if ($colonIdx -gt 0) {
                $k = $line.Substring(0, $colonIdx).Trim()
                $v = $line.Substring($colonIdx + 1).Trim()
                $headers[$k] = $v
            }
        } else {
            $secLines.Add($line)
        }
    }
    if ($null -ne $currentSec) {
        $joined = ($secLines -join "`n")
        if ($joined.EndsWith("`n")) { $joined = $joined.Substring(0, $joined.Length - 1) }
        $sections[$currentSec] = $joined
    }
    return [PSCustomObject]@{ Headers = $headers; Sections = $sections }
}

function ConvertFrom-JsonHashtable([string]$JsonText) {
    # PowerShell 5.1 ConvertFrom-Json returns PSCustomObject; convert top-level to ordered hashtable cleanly
    $obj = $JsonText | ConvertFrom-Json
    $ht = [ordered]@{}
    foreach ($p in $obj.PSObject.Properties) { $ht[$p.Name] = $p.Value }
    return $ht
}

# 1. Start with all 56 default IW 2.6 root keys (exact platform types)
$world = [ordered]@{
    schemaVersion = 2.6
    title = 'Untitled World'
    version = '1.0'
    autoAdvanceVersion = $true
    favorite = $false
    mature = $false
    nsfw = $false
    contentWarnings = ''
    permissionsOnceShared = [ordered]@{ sharing = $true; editing = $true }
    recommendedAIModel = $null
    description = ''
    background = ''
    firstInput = ''
    objective = ''
    victoryCondition = $null
    defeatCondition = [ordered]@{
        condition = 'The player character has died'
        text = "Your adventure ends here.`n`nGame over."
        alreadyFired = $false
    }
    conditions = @()
    authorStyle = ''
    designNotes = ''
    instructions = ''
    evaluationRequest = ''
    descriptionRequest = ''
    summaryRequest = ''
    hideSkillSystem = $false
    allowChangeCharacterName = $true
    allowChangeCharacterDescription = $true
    allowChangeCharacterItemValues = $true
    allowChangeCharacterPortrait = $true
    allowChangeCharacterNewPortrait = $true
    allowChangeCharacterSkills = $true
    allowUnlimitedSkillPoints = $false
    enableAISpecificInstructionBlocks = $false
    skills = @()
    imageModel = 'gryphon'
    imageStyle = 'colorful_fantasy_no_glitter'
    imagePromptDetails = [ordered]@{}
    imageStyleFilters = @()
    imageStylePromptRewriting = $null
    imageStyleCharacterPre = ''
    imageStyleCharacterPost = ''
    imageStyleNonCharacterPre = ''
    imageStyleNonCharacterPost = ''
    illustrationStyleCharacterHighPriority = ''
    illustrationStyleCharacterLowPriority = ''
    illustrationStyleNonCharacterHighPriority = ''
    illustrationStyleNonCharacterLowPriority = ''
    previewImage = ''
    fullSizePreviewImage = ''
    previewImageOptions = @()
    fullSizePreviewImageOptions = @()
    currentPreviewImageIndex = 0
    instructionBlocks = @()
    loreBookEntries = @()
    trackedItems = @()
    possibleCharacters = @()
    triggerEvents = @()
}

$metaPath = Join-Path $SrcDir 'world.json'
$metaHt = @{}
if (Test-Path -LiteralPath $metaPath) {
    $metaHt = ConvertFrom-JsonHashtable ([System.IO.File]::ReadAllText($metaPath, [System.Text.Encoding]::UTF8))
    foreach ($k in $metaHt.Keys) { $world[$k] = $metaHt[$k] }
}

# Guard against common IW 2.6 import-crashing root type mismatches
if ($world['schemaVersion'] -is [string]) {
    try { $world['schemaVersion'] = [double]$world['schemaVersion'] } catch { $world['schemaVersion'] = 2.6 }
}
if ($null -ne $world['version'] -and -not ($world['version'] -is [string])) {
    $world['version'] = [string]$world['version']
}
if ($world['contentWarnings'] -is [System.Array]) {
    $world['contentWarnings'] = ($world['contentWarnings'] -join '; ')
}
if (-not ($world['permissionsOnceShared'] -is [System.Collections.IDictionary]) -and -not ($world['permissionsOnceShared'] -is [PSCustomObject])) {
    $world['permissionsOnceShared'] = [ordered]@{ sharing = $true; editing = $true }
}
foreach ($ck in @('defeatCondition', 'victoryCondition')) {
    if ($world[$ck] -is [string]) {
        $ct = $world[$ck].Trim()
        if ($ct.Length -gt 0) {
            $world[$ck] = [ordered]@{ condition = $ct; text = "Your adventure ends here.`n`nGame over."; alreadyFired = $false }
        } else {
            $world[$ck] = $null
        }
    }
}
if ($world['imagePromptDetails'] -is [string]) {
    $ipdTxt = $world['imagePromptDetails'].Trim()
    if ($ipdTxt.Length -gt 0) {
        $world['imagePromptDetails'] = [ordered]@{
            illustrClothes = ''
            illustrSetting = $ipdTxt
            illustrSubject = ''
            illustrAppearance = $ipdTxt
            illustrIsCharacter = $false
            illustrExpressionPosition = ''
        }
    } else {
        $world['imagePromptDetails'] = [ordered]@{}
    }
}
if ($world['imageStylePromptRewriting'] -is [bool]) { $world['imageStylePromptRewriting'] = $null }
if (($world['recommendedAIModel'] -is [string]) -and $world['recommendedAIModel'] -eq '') { $world['recommendedAIModel'] = $null }
if ([string]::IsNullOrWhiteSpace([string]$world['imageModel'])) { $world['imageModel'] = 'gryphon' }
$hasCustomWrappers = $false
foreach ($wk in @('imageStyleCharacterPre','imageStyleCharacterPost','imageStyleNonCharacterPre','imageStyleNonCharacterPost')) {
    if (-not [string]::IsNullOrWhiteSpace([string]$world[$wk])) { $hasCustomWrappers = $true; break }
}
$hasExplicitStyle = $metaHt.Contains($('imageStyle')) -and (-not [string]::IsNullOrWhiteSpace([string]$metaHt['imageStyle']))
if (-not $hasExplicitStyle -or [string]::IsNullOrWhiteSpace([string]$world['imageStyle'])) {
    $world['imageStyle'] = if ($hasCustomWrappers) { 'custom' } else { 'colorful_fantasy_no_glitter' }
}

# 2. Core text fields
$coreDir = Join-Path $SrcDir 'core'
if (Test-Path -LiteralPath $coreDir) {
    foreach ($f in $CoreTextFields) {
        $p = Join-Path $coreDir "$f.txt"
        if (Test-Path -LiteralPath $p) {
            $t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n"
            if ($t.Length -gt 0 -and $t[0] -eq [char]0xFEFF) { $t = $t.Substring(1) }
            $world[$f] = $t.TrimEnd("`n")
        }
    }
}

# 3. Extra Instruction Blocks
$ibDir = Join-Path $SrcDir 'blocks'
$ibs = New-Object 'System.Collections.Generic.List[object]'
if (Test-Path -LiteralPath $ibDir) {
    foreach ($f in (Get-ChildItem -LiteralPath $ibDir -Filter '*.txt' | Sort-Object Name)) {
        $parsed = Parse-SectionFile -FilePath $f.FullName -AllowedSections @('content')
        $name = if ($parsed.Headers['name']) { $parsed.Headers['name'] } else { $f.BaseName }
        $bid = if ($parsed.Headers['id']) { $parsed.Headers['id'] } else { Get-StableId "ib:$($f.Name):$name" }
        $content = if ($parsed.Sections.Contains('content')) { $parsed.Sections['content'] } else { '' }
        $ibs.Add([ordered]@{ id = $bid; name = $name; content = $content })
    }
    $world['instructionBlocks'] = $ibs.ToArray()
}

# 4. KIBs
$kibDir = Join-Path $SrcDir 'kibs'
$kibs = New-Object 'System.Collections.Generic.List[object]'
if (Test-Path -LiteralPath $kibDir) {
    foreach ($f in (Get-ChildItem -LiteralPath $kibDir -Filter '*.txt' | Sort-Object Name)) {
        $parsed = Parse-SectionFile -FilePath $f.FullName -AllowedSections @('content')
        $name = if ($parsed.Headers['name']) { $parsed.Headers['name'] } else { $f.BaseName }
        $kid = if ($parsed.Headers['id']) { $parsed.Headers['id'] } else { Get-StableId "kib:$($f.Name):$name" }
        $kwsRaw = if ($parsed.Headers['keywords']) { $parsed.Headers['keywords'] } else { '' }
        $kwList = if ($kwsRaw.TrimStart().StartsWith('[')) {
            @($kwsRaw | ConvertFrom-Json)
        } else {
            @($kwsRaw -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
        }
        $content = if ($parsed.Sections.Contains('content')) { $parsed.Sections['content'] } else { '' }
        $kibs.Add([ordered]@{ id = $kid; name = $name; keywords = @($kwList); content = $content })
    }
    $world['loreBookEntries'] = $kibs.ToArray()
}

# 5. Tracked Items
$tiDir = Join-Path $SrcDir 'trackers'
$tis = New-Object 'System.Collections.Generic.List[object]'
$tiByName = @{}
$tiById = @{}
if (Test-Path -LiteralPath $tiDir) {
    $idx = 0
    foreach ($f in (Get-ChildItem -LiteralPath $tiDir -Filter '*.txt' | Sort-Object Name)) {
        $parsed = Parse-SectionFile -FilePath $f.FullName -AllowedSections @('initialValue','description','updateInstructions','formatExample','formatSchema')
        $h = $parsed.Headers
        $s = $parsed.Sections
        $name = if ($h['name']) { $h['name'] } else { $f.BaseName }
        $rawTid = if ($h['id']) { $h['id'].Trim() } else { '' }
        $tid = if ($rawTid -and ($rawTid -cmatch '^[A-Za-z0-9]{7,9}$')) {
            $rawTid
        } else {
            $seedKey = if ($rawTid) { $rawTid } else { $f.Name }
            Get-IwNativeId "ti:${seedKey}:${name}" 9
        }
        $vname = if ($h['variableName']) { $h['variableName'] } else { Get-SlugVar $name }
        $driftRaw = $h['driftAcknowledgedForName']
        $driftVal = if ([string]::IsNullOrEmpty($driftRaw) -or $driftRaw -in @('null','None')) { $null } else { $driftRaw }
        $pos = if ($h['positionInList'] -match '^\d+$') { [int]$h['positionInList'] } else { $idx }
        $tiObj = [ordered]@{
            id = $tid
            name = $name
            variableName = $vname
            dataType = if ($h['dataType']) { $h['dataType'] } else { 'text' }
            visibility = if ($h['visibility']) { $h['visibility'] } else { 'everyone' }
            autoUpdate = Parse-Bool $h['autoUpdate'] $true
            initialValueBasedOnPC = if ($h['initialValueBasedOnPC']) { $h['initialValueBasedOnPC'] } else { 'same' }
            initialValue = if ($s.Contains('initialValue')) { $s['initialValue'] } else { '' }
            description = if ($s.Contains('description')) { $s['description'] } else { '' }
            updateInstructions = if ($s.Contains('updateInstructions')) { $s['updateInstructions'] } else { '' }
            formatExample = if ($s.Contains('formatExample')) { $s['formatExample'] } else { '' }
            formatSchema = if ($s.Contains('formatSchema')) { $s['formatSchema'] } else { '' }
            enforceFormat = Parse-Bool $h['enforceFormat'] $false
            driftAcknowledgedForName = $driftVal
            positionInList = $pos
        }
        $tis.Add($tiObj)
        $tiByName[$name] = $tiObj
        $tiById[$tid] = $tiObj
        if ($rawTid -and ($rawTid -ne $tid)) {
            $tiById[$rawTid] = $tiObj
        }
        $idx++
    }
    $world['trackedItems'] = $tis.ToArray()
}

# 6. Playable Characters
$chDir = Join-Path $SrcDir 'characters'
$chars = New-Object 'System.Collections.Generic.List[object]'
$charByName = @{}
if (Test-Path -LiteralPath $chDir) {
    foreach ($f in (Get-ChildItem -LiteralPath $chDir -Filter '*.txt' | Sort-Object Name)) {
        $parsed = Parse-SectionFile -FilePath $f.FullName -AllowedSections @('description','portraitPromptDetails') -AllowPcPrefix $true
        $h = $parsed.Headers
        $s = $parsed.Sections
        $name = if ($h['name']) { $h['name'] } else { $f.BaseName }
        $cid = if ($h['characterId']) { $h['characterId'] } else { Get-StableId "ch:$($f.Name):$name" }
        $skillsObj = $null
        if ($h['skills']) {
            $parsedSkills = $h['skills'] | ConvertFrom-Json
            if ($parsedSkills -is [PSCustomObject]) {
                $skillsObj = $parsedSkills
            } else {
                $skillsObj = [ordered]@{}
                foreach ($sk in @($parsedSkills)) { if ($sk) { $skillsObj[[string]$sk] = 3 } }
            }
        } else {
            $skillsObj = [ordered]@{}
            foreach ($sk in @($world['skills'])) { if ($sk) { $skillsObj[[string]$sk] = 3 } }
        }
        $pmeta = if ($h['portraitMeta']) { $h['portraitMeta'] | ConvertFrom-Json } else { $null }

        $ppdRaw = if ($s.Contains('portraitPromptDetails')) { $s['portraitPromptDetails'].Trim() } else { '' }
        $ppdObj = if ($ppdRaw.StartsWith('{')) {
            $ppdRaw | ConvertFrom-Json
        } elseif (-not [string]::IsNullOrEmpty($ppdRaw)) {
            [ordered]@{
                illustrClothes = ''
                illustrSetting = ''
                illustrAppearance = $ppdRaw
                illustrExpressionPosition = ''
            }
        } else {
            [ordered]@{}
        }

        $pOpts = New-Object System.Collections.ArrayList
        if ($pmeta -and ($pmeta.PSObject.Properties.Name -contains 'portraitOptions') -and ($null -ne $pmeta.portraitOptions)) {
            foreach ($o in @($pmeta.portraitOptions)) { [void]$pOpts.Add($o) }
        } else {
            [void]$pOpts.Add($null)
        }
        $fpOpts = New-Object System.Collections.ArrayList
        if ($pmeta -and ($pmeta.PSObject.Properties.Name -contains 'fullSizePortraitOptions') -and ($null -ne $pmeta.fullSizePortraitOptions)) {
            foreach ($o in @($pmeta.fullSizePortraitOptions)) { [void]$fpOpts.Add($o) }
        } else {
            [void]$fpOpts.Add($null)
        }

        $pcVals = New-Object 'System.Collections.Generic.List[object]'
        foreach ($skey in $s.Keys) {
            if ($skey.StartsWith('pc:')) {
                $ref = $skey.Substring(3).Trim()
                $matched = if ($tiByName.ContainsKey($ref)) { $tiByName[$ref] } elseif ($tiById.ContainsKey($ref)) { $tiById[$ref] } else { $null }
                if ($null -eq $matched) {
                    throw "Character '$name' ($($f.Name)) references unknown tracker '$ref' in ===pc:$ref==="
                }
                $pcVals.Add([ordered]@{
                    id = $matched['id']
                    name = $matched['name']
                    visibility = $matched['visibility']
                    initialValueBasedOnPC = 'character'
                    initialPCValue = $s[$skey]
                })
            }
        }

        $chObj = [ordered]@{
            characterId = $cid
            name = $name
            description = if ($s.Contains('description')) { $s['description'] } else { '' }
            skills = $skillsObj
            portrait = if ($pmeta -and ($pmeta.PSObject.Properties.Name -contains 'portrait')) { $pmeta.portrait } else { $null }
            fullSizePortrait = if ($pmeta -and ($pmeta.PSObject.Properties.Name -contains 'fullSizePortrait')) { $pmeta.fullSizePortrait } else { $null }
            portraitOptions = $pOpts
            fullSizePortraitOptions = $fpOpts
            currentPortraitIndex = if ($pmeta -and $null -ne $pmeta.currentPortraitIndex) { $pmeta.currentPortraitIndex } else { 0 }
            portraitPromptDetails = $ppdObj
            initialTrackedItemValues = $pcVals.ToArray()
        }
        $chars.Add($chObj)
        $charByName[$name] = $cid
    }
    $world['possibleCharacters'] = $chars.ToArray()
}

# 7. Triggers (.txt + .json)
$trDir = Join-Path $SrcDir 'triggers'
$trigs = New-Object 'System.Collections.Generic.List[object]'
if (Test-Path -LiteralPath $trDir) {
    $tfiles = Get-ChildItem -LiteralPath $trDir -File | Where-Object { $_.Extension.ToLowerInvariant() -in @('.txt','.json') } | Sort-Object Name
    foreach ($f in $tfiles) {
        if ($f.Extension.ToLowerInvariant() -eq '.json') {
            $trLoaded = ([System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8) | ConvertFrom-Json)
            function Remap-CondIds($CondList) {
                foreach ($c in @($CondList)) {
                    if ($null -eq $c) { continue }
                    if ([string]$c.category -eq 'logic' -and $null -ne $c.data) {
                        Remap-CondIds $c.data
                        continue
                    }
                    if ([string]$c.type -eq 'triggerOnTrackedItem') {
                        $rawCid = if ($c.trackedItemID) { [string]$c.trackedItemID } elseif ($c.data -and $c.data.trackedItemID) { [string]$c.data.trackedItemID } else { '' }
                        $mti = $null
                        if ($rawCid -and $tiById.ContainsKey($rawCid)) { $mti = $tiById[$rawCid] }
                        elseif ($rawCid -and $tiByName.ContainsKey($rawCid)) { $mti = $tiByName[$rawCid] }
                        if ($null -ne $mti) {
                            if ('trackedItemID' -in @($c.PSObject.Properties.Name)) { $c | Add-Member -NotePropertyName trackedItemID -NotePropertyValue ([string]$mti.id) -Force }
                            if (($c.data -is [PSCustomObject]) -and ('trackedItemID' -in @($c.data.PSObject.Properties.Name))) { $c.data | Add-Member -NotePropertyName trackedItemID -NotePropertyValue ([string]$mti.id) -Force }
                        }
                    }
                }
            }
            Remap-CondIds $trLoaded.triggerConditions
            foreach ($eff in @($trLoaded.triggerEffects)) {
                if ($null -ne $eff -and [string]$eff.type -eq 'effectModifyTrackedItemDetails') {
                    if ($null -eq $eff.data -or -not ($eff.data -is [PSCustomObject])) {
                        $eff | Add-Member -NotePropertyName data -NotePropertyValue ([PSCustomObject]@{}) -Force
                    }
                    $rawTid = if ($eff.trackedItemID) { [string]$eff.trackedItemID } elseif ($eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { '' }
                    $matchedTi = $null
                    if ($rawTid -and $tiById.ContainsKey($rawTid)) { $matchedTi = $tiById[$rawTid] }
                    elseif ($rawTid -and $tiByName.ContainsKey($rawTid)) { $matchedTi = $tiByName[$rawTid] }
                    $resolvedTid = if ($null -ne $matchedTi) { [string]$matchedTi.id } else { $rawTid }
                    if ($resolvedTid) {
                        $eff | Add-Member -NotePropertyName trackedItemID -NotePropertyValue $resolvedTid -Force
                        $eff.data | Add-Member -NotePropertyName trackedItemID -NotePropertyValue $resolvedTid -Force
                    }
                    $mtidDefaults = [ordered]@{
                        description = ''
                        autoUpdate = $false
                        overrideUpdateInstructions = $false
                        name = if ($null -ne $matchedTi) { [string]$matchedTi.name } else { '' }
                        overrideVisibility = $false
                        overrideName = $false
                        overrideAutoUpdate = $false
                        overrideDescription = $false
                        updateInstructions = ''
                        visibility = if ($null -ne $matchedTi) { [string]$matchedTi.visibility } else { 'hidden' }
                        trackedItemID = $resolvedTid
                    }
                    $existingNames = @($eff.data.PSObject.Properties.Name)
                    foreach ($dk in $mtidDefaults.Keys) {
                        if ($dk -notin $existingNames) {
                            $eff.data | Add-Member -NotePropertyName $dk -NotePropertyValue $mtidDefaults[$dk] -Force
                        }
                    }
                } elseif ($null -ne $eff -and [string]$eff.type -eq 'effectPresentChoice') {
                    if ($null -eq $eff.data -or -not ($eff.data -is [PSCustomObject])) {
                        $eff | Add-Member -NotePropertyName data -NotePropertyValue ([PSCustomObject]@{}) -Force
                    }
                    $pNames = @($eff.data.PSObject.Properties.Name)
                    $rawTid = if (('targetTrackedItemId' -in $pNames) -and $eff.data.targetTrackedItemId) { [string]$eff.data.targetTrackedItemId } elseif (('trackedItemID' -in $pNames) -and $eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { '' }
                    $matchedTi = $null
                    if ($rawTid -and $tiById.ContainsKey($rawTid)) { $matchedTi = $tiById[$rawTid] }
                    elseif ($rawTid -and $tiByName.ContainsKey($rawTid)) { $matchedTi = $tiByName[$rawTid] }
                    $resolvedTid = if ($null -ne $matchedTi) { [string]$matchedTi.id } else { $rawTid }
                    if ($resolvedTid) {
                        $eff.data | Add-Member -NotePropertyName targetTrackedItemId -NotePropertyValue $resolvedTid -Force
                    }
                    if ('trackedItemID' -in $pNames) { $eff.data.PSObject.Properties.Remove('trackedItemID') }
                    $bogusDelim = $null
                    if ('delimiter' -in $pNames) {
                        $bogusDelim = $eff.data.delimiter
                        $eff.data.PSObject.Properties.Remove('delimiter')
                    }
                    $validDelims = @('newline','comma','semicolon','space','tab')
                    $curVd = if ('valueDelimiter' -in @($eff.data.PSObject.Properties.Name)) { $eff.data.valueDelimiter } else { $null }
                    if (-not ($curVd -is [string]) -or ($curVd -notin $validDelims)) {
                        $chosenVd = if (($bogusDelim -is [string]) -and ($bogusDelim -in $validDelims)) { $bogusDelim } else { 'newline' }
                        $eff.data | Add-Member -NotePropertyName valueDelimiter -NotePropertyValue $chosenVd -Force
                    }
                    $curSm = if ('selectionMode' -in @($eff.data.PSObject.Properties.Name)) { $eff.data.selectionMode } else { $null }
                    if ($curSm -notin @('single','multi','multiple')) {
                        $curSm = 'single'
                        $eff.data | Add-Member -NotePropertyName selectionMode -NotePropertyValue 'single' -Force
                    }
                    if ($curSm -eq 'single') {
                        $eff.data | Add-Member -NotePropertyName minSelections -NotePropertyValue $null -Force
                        $eff.data | Add-Member -NotePropertyName maxSelections -NotePropertyValue $null -Force
                    } else {
                        if ('minSelections' -notin @($eff.data.PSObject.Properties.Name)) { $eff.data | Add-Member -NotePropertyName minSelections -NotePropertyValue $null -Force }
                        if ('maxSelections' -notin @($eff.data.PSObject.Properties.Name)) { $eff.data | Add-Member -NotePropertyName maxSelections -NotePropertyValue $null -Force }
                    }
                    $curUm = if ('updateMode' -in @($eff.data.PSObject.Properties.Name)) { $eff.data.updateMode } else { $null }
                    if (-not ($curUm -is [string]) -or [string]::IsNullOrWhiteSpace([string]$curUm)) {
                        $eff.data | Add-Member -NotePropertyName updateMode -NotePropertyValue 'replace' -Force
                    }
                    if ('path' -notin @($eff.data.PSObject.Properties.Name)) {
                        $eff.data | Add-Member -NotePropertyName path -NotePropertyValue '' -Force
                    }
                } elseif ($null -ne $eff -and [string]$eff.type -eq 'effectRequestInput') {
                    if ($null -eq $eff.data -or -not ($eff.data -is [PSCustomObject])) {
                        $eff | Add-Member -NotePropertyName data -NotePropertyValue ([PSCustomObject]@{}) -Force
                    }
                    $pNames = @($eff.data.PSObject.Properties.Name)
                    $rawTid = if (('targetTrackedItemId' -in $pNames) -and $eff.data.targetTrackedItemId) { [string]$eff.data.targetTrackedItemId } elseif (('trackedItemID' -in $pNames) -and $eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { '' }
                    $matchedTi = $null
                    if ($rawTid -and $tiById.ContainsKey($rawTid)) { $matchedTi = $tiById[$rawTid] }
                    elseif ($rawTid -and $tiByName.ContainsKey($rawTid)) { $matchedTi = $tiByName[$rawTid] }
                    $resolvedTid = if ($null -ne $matchedTi) { [string]$matchedTi.id } else { $rawTid }
                    if ($resolvedTid) {
                        $eff.data | Add-Member -NotePropertyName targetTrackedItemId -NotePropertyValue $resolvedTid -Force
                    }
                    if ('trackedItemID' -in $pNames) { $eff.data.PSObject.Properties.Remove('trackedItemID') }
                    $curIm = if ('inputMode' -in @($eff.data.PSObject.Properties.Name)) { $eff.data.inputMode } else { $null }
                    if ($curIm -notin @('single','multi')) {
                        $eff.data | Add-Member -NotePropertyName inputMode -NotePropertyValue 'single' -Force
                    }
                    $curReq = if ('requiresInput' -in @($eff.data.PSObject.Properties.Name)) { $eff.data.requiresInput } else { $null }
                    if (-not ($curReq -is [bool])) {
                        $eff.data | Add-Member -NotePropertyName requiresInput -NotePropertyValue $true -Force
                    }
                    if ('path' -notin @($eff.data.PSObject.Properties.Name)) {
                        $eff.data | Add-Member -NotePropertyName path -NotePropertyValue '' -Force
                    }
                } elseif ($null -ne $eff -and [string]$eff.type -eq 'effectSetTrackedItemValue') {
                    $rawTid = if ($eff.trackedItemID) { [string]$eff.trackedItemID } elseif ($eff.data -and $eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { '' }
                    $matchedTi = $null
                    if ($rawTid -and $tiById.ContainsKey($rawTid)) { $matchedTi = $tiById[$rawTid] }
                    elseif ($rawTid -and $tiByName.ContainsKey($rawTid)) { $matchedTi = $tiByName[$rawTid] }
                    if ($null -ne $matchedTi) {
                        if ('trackedItemID' -in @($eff.PSObject.Properties.Name)) { $eff | Add-Member -NotePropertyName trackedItemID -NotePropertyValue ([string]$matchedTi.id) -Force }
                        if (($eff.data -is [PSCustomObject]) -and ('trackedItemID' -in @($eff.data.PSObject.Properties.Name))) { $eff.data | Add-Member -NotePropertyName trackedItemID -NotePropertyValue ([string]$matchedTi.id) -Force }
                    }
                }
            }
            $trigs.Add($trLoaded)
            continue
        }
        $parsed = Parse-SectionFile -FilePath $f.FullName -AllowedSections @('script','data')
        $h = $parsed.Headers
        $s = $parsed.Sections
        $name = if ($h['name']) { $h['name'] } else { $f.BaseName }
        $tid = if ($h['id']) { $h['id'] } else { Get-StableId "tr:$($f.Name):$name" }

        $conds = New-Object 'System.Collections.Generic.List[object]'
        if ($h['condition']) {
            $pipeIdx = $h['condition'].IndexOf('|')
            $ctype = if ($pipeIdx -ge 0) { $h['condition'].Substring(0, $pipeIdx).Trim() } else { $h['condition'].Trim() }
            $craw = if ($pipeIdx -ge 0) { $h['condition'].Substring($pipeIdx + 1).Trim() } else { '' }
            $cdata = $craw
            if ($ctype -eq 'triggerOnCharacter') {
                $parts = @($craw -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
                $resolved = @($parts | ForEach-Object { if ($charByName.ContainsKey($_)) { $charByName[$_] } else { $_ } })
                $cdata = $resolved
            }
            $cid = if ($h['conditionId']) { $h['conditionId'] } else { Get-StableId "cond:${tid}:${ctype}" 16 }
            $conds.Add([ordered]@{ id = $cid; category = 'condition'; type = $ctype; data = $cdata })
        }

        $etype = if ($h['effectType']) { $h['effectType'] } else { 'effectRunScript' }
        $edata = if ($s.Contains('script')) { $s['script'] } elseif ($s.Contains('data')) { $s['data'] } else { '' }
        $eid = if ($h['effectId']) { $h['effectId'] } else { Get-StableId "eff:${tid}:${etype}" 16 }
        $effObj = [ordered]@{ id = $eid; type = $etype; data = $edata }
        if ($h['effectName']) { $effObj['name'] = $h['effectName'] }

        $trigs.Add([ordered]@{
            id = $tid
            name = $name
            advancedLogic = Parse-Bool $h['advancedLogic'] $false
            triggerOnStartOfGame = Parse-Bool $h['triggerOnStartOfGame'] $false
            triggerMidGame = Parse-Bool $h['triggerMidGame'] $false
            canTriggerMoreThanOnce = Parse-Bool $h['canTriggerMoreThanOnce'] $false
            triggerConditions = $conds.ToArray()
            triggerEffects = @($effObj)
        })
    }
    $world['triggerEvents'] = $trigs.ToArray()
}

if ([string]::IsNullOrEmpty($OutPath)) {
    $slug = Get-SlugVar ([string]$world['title'])
    $ver = [regex]::Replace([string]$world['version'], '[^a-zA-Z0-9._-]+', '_')
    $OutPath = Join-Path 'world\builds' "${slug}_v${ver}.json"
}

$outParent = Split-Path -Parent $OutPath
if ($outParent -and -not (Test-Path -LiteralPath $outParent)) {
    New-Item -ItemType Directory -Path $outParent -Force | Out-Null
}

# PowerShell 5.1 ConvertTo-Json needs deep depth for nested trigger/character structures
$jsonOut = $world | ConvertTo-Json -Depth 12
[System.IO.File]::WriteAllText($OutPath, $jsonOut, [System.Text.UTF8Encoding]::new($false))
Write-Output ("BUILT: {0} ({1:N0} chars) | IBs={2} | KIBs={3} | TIs={4} | Chars={5} | Triggers={6}" -f $OutPath, $jsonOut.Length, @($world['instructionBlocks']).Count, @($world['loreBookEntries']).Count, @($world['trackedItems']).Count, @($world['possibleCharacters']).Count, @($world['triggerEvents']).Count)
