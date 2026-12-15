<#
.SYNOPSIS
    Infinite Worlds schemaVersion 2.6 Static Pre-Import Validator (Windows PowerShell 5.1).
.DESCRIPTION
    Zero-dependency Windows companion to tools/validate_iw_json.py.
    Validates JSON syntax, schemaVersion 2.6 structure, hard-ID joins,
    True/False/Null tracker names, 10,000-char storage ceilings, YAML root safety,
    prose-only Markdown leaks, KIB rules/collisions, PawScript syntax/remove guards,
    and WC_NoExpr baseline prompt cost.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\validate_iw_json.ps1 world\builds\my_world_v1.json
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path
)

$ErrorActionPreference = 'Stop'
$TrackerCharLimit = 10000

if (-not (Test-Path -LiteralPath $Path)) {
    Write-Error "File not found: $Path"
    exit 2
}

try {
    $rawText = Get-Content -Raw -LiteralPath $Path -Encoding UTF8
    $data = $rawText | ConvertFrom-Json
} catch {
    Write-Output "ERROR: Invalid JSON in $Path : $($_.Exception.Message)"
    exit 1
}

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

function Strip-PawScript([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return "" }
    return [regex]::Replace($Text, '<<[\s\S]*?>>', '')
}

function Count-Words([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return 0 }
    return ([regex]::Matches($Text, '\S+')).Count
}

function Check-MarkdownLeaks([string]$Label, [string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return }
    if ([regex]::IsMatch($Text, '(?m)^\s*#{1,6}\s+\S')) {
        $errors.Add("[MD-LEAK] ${Label}: contains Markdown heading (`# ...`). Use plain prose paragraphs.")
    }
    if ([regex]::IsMatch($Text, '(?m)^\s*\|[^\n]*\|\s*$')) {
        $errors.Add("[MD-LEAK] ${Label}: contains Markdown table (`|...|`). Use plain prose paragraphs.")
    }
    if ([regex]::IsMatch($Text, '(?m)^\s*[-*]\s+\S')) {
        $warnings.Add("[MD-LEAK] ${Label}: contains Markdown bullet list (`- ` / `* `). Prefer plain prose paragraphs.")
    }
}

function Check-PawScriptExprs([string]$Label, [string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return }
    foreach ($m in [regex]::Matches($Text, '<<[\s\S]*?>>')) {
        if ([regex]::IsMatch($m.Value, '(?<![=!<>])==(?!=)')) {
            $errors.Add("[PAWSCRIPT] ${Label}: uses `==` inside PawScript expression; use single `=`.")
        }
    }
}

function Check-PawScriptBlock([string]$Label, [string]$Script, $KnownVars = $null) {
    if ([string]::IsNullOrEmpty($Script)) { return }
    if ([regex]::IsMatch($Script, '(?<![=!<>])==(?!=)')) {
        $errors.Add("[PAWSCRIPT] ${Label}: uses `==` in script; PawScript requires single `=`.")
    }
    $lines = $Script -split "`r?`n"
    $declaredLocals = New-Object 'System.Collections.Generic.HashSet[string]'
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $ln = $lines[$i]
        if ($ln -match '^\s*set\s+\$([a-zA-Z_][a-zA-Z0-9_]*)\s*=') {
            [void]$declaredLocals.Add($Matches[1])
        } elseif ($null -ne $KnownVars -and $ln -match '^\s*\$([a-zA-Z_][a-zA-Z0-9_]*)\s*=(?!=)') {
            $vn = $Matches[1]
            if ((-not $KnownVars.Contains($vn)) -and (-not $declaredLocals.Contains($vn))) {
                $errors.Add("[PAWSCRIPT] ${Label} (line $($i + 1)): assigns `$$vn = ...` without `set`, and '$vn' is not a tracked item variableName. Use `set `$$vn = ...` for temporary variables.")
            }
        }
        if ($ln -match '\.where\([^)]*\)\.remove\(\)') {
            $start = [Math]::Max(0, $i - 3)
            $prev = ($lines[$start..([Math]::Max(0, $i - 1))] -join "`n")
            if ($i -eq 0 -or ($prev -notmatch '\.count\(\)' -and $prev -notmatch '\bif\s+')) {
                $warnings.Add("[PAWSCRIPT] ${Label} (line $($i + 1)): `.where(...).remove()` without a preceding `if try(...count(), 0) > 0` guard.")
            }
        }
    }
}

$rawSchemaVer = $data.schemaVersion
$schemaVer = [string]$rawSchemaVer
if ($null -eq $rawSchemaVer -or ($rawSchemaVer -is [string]) -or ($rawSchemaVer -is [bool])) {
    $errors.Add("[SCHEMA-TYPE] schemaVersion is '$schemaVer' ($(if ($null -eq $rawSchemaVer) {'null'} else {$rawSchemaVer.GetType().Name})); Infinite Worlds expects a JSON number (2.6), not a string.")
} elseif ([Math]::Abs([double]$rawSchemaVer - 2.6) -gt 0.0001) {
    $warnings.Add("[SCHEMA] schemaVersion is '$schemaVer'; expected 2.6.")
}

if (($data.PSObject.Properties.Name -contains 'version') -and ($null -ne $data.version) -and -not ($data.version -is [string])) {
    $errors.Add("[SCHEMA-TYPE] version is $($data.version.GetType().Name) ($($data.version)); expected a string (e.g. '1.0').")
}

if (($data.PSObject.Properties.Name -contains 'contentWarnings') -and ($null -ne $data.contentWarnings) -and -not ($data.contentWarnings -is [string])) {
    $errors.Add("[SCHEMA-TYPE] contentWarnings is $($data.contentWarnings.GetType().Name); expected a string (e.g. '' or semicolon-separated text), not an array.")
}

if (($data.PSObject.Properties.Name -contains 'permissionsOnceShared') -and -not ($data.permissionsOnceShared -is [PSCustomObject])) {
    $errors.Add("[SCHEMA-TYPE] permissionsOnceShared must be a JSON object like {`"sharing`":true,`"editing`":true} (passing a string crashes IW import with AttributeError).")
}

foreach ($condKey in @('defeatCondition', 'victoryCondition')) {
    if ($data.PSObject.Properties.Name -contains $condKey) {
        $cv = $data.$condKey
        if ($null -ne $cv -and -not ($cv -is [PSCustomObject])) {
            $errors.Add("[SCHEMA-TYPE] $condKey is $($cv.GetType().Name); expected null or a JSON object {`"condition`":...,`"text`":...,`"alreadyFired`":false} (passing a string crashes IW import with AttributeError).")
        }
    }
}

if (($data.PSObject.Properties.Name -contains 'imagePromptDetails') -and ($null -ne $data.imagePromptDetails) -and -not ($data.imagePromptDetails -is [PSCustomObject])) {
    $errors.Add("[SCHEMA-TYPE] imagePromptDetails is $($data.imagePromptDetails.GetType().Name); expected a JSON object or {} (passing a string crashes IW import with AttributeError).")
}

if (($data.PSObject.Properties.Name -contains 'imageStylePromptRewriting') -and ($null -ne $data.imageStylePromptRewriting) -and -not ($data.imageStylePromptRewriting -is [string])) {
    $errors.Add("[SCHEMA-TYPE] imageStylePromptRewriting is $($data.imageStylePromptRewriting.GetType().Name); expected null (or string), not boolean/object.")
}

if ([string]::IsNullOrWhiteSpace([string]$data.imageModel)) {
    $errors.Add("[SCHEMA-VALUE] imageModel is empty (''); Infinite Worlds throws KeyError: '' when generating cover/character images. Set a valid model ID (e.g. 'gryphon').")
}
if ([string]::IsNullOrWhiteSpace([string]$data.imageStyle)) {
    $errors.Add("[SCHEMA-VALUE] imageStyle is empty (''); Infinite Worlds throws KeyError: '' when generating cover/character images. Set a valid style ID (e.g. 'colorful_fantasy_no_glitter' or 'custom').")
}

foreach ($req in @('title', 'instructions', 'trackedItems', 'loreBookEntries', 'triggerEvents')) {
    if (-not ($data.PSObject.Properties.Name -contains $req)) {
        $errors.Add("[SCHEMA] Missing required root key: '$req'.")
    }
}

$trackedItems = @($data.trackedItems)
$instructionBlocks = @($data.instructionBlocks)
$loreEntries = @($data.loreBookEntries)
$triggers = @($data.triggerEvents)
$characters = @($data.possibleCharacters)

$tiById = @{}
$tiVars = New-Object 'System.Collections.Generic.HashSet[string]'
$ibById = @{}
foreach ($b in $instructionBlocks) { if ($b.id) { $ibById[[string]$b.id] = $b } }
$charById = @{}
foreach ($c in $characters) { if ($c.characterId) { $charById[[string]$c.characterId] = $c } }

$aiBilled = 0
$zeroToken = 0

for ($idx = 0; $idx -lt $trackedItems.Count; $idx++) {
    $ti = $trackedItems[$idx]
    $tid = [string]$ti.id
    $name = [string]$ti.name
    $varName = [string]$ti.variableName
    $dtype = [string]$ti.dataType
    $vis = [string]$ti.visibility
    $initVal = if ($null -eq $ti.initialValue) { "" } else { [string]$ti.initialValue }
    $upd = if ($null -eq $ti.updateInstructions) { "" } else { [string]$ti.updateInstructions }
    $desc = if ($null -eq $ti.description) { "" } else { [string]$ti.description }

    if ([string]::IsNullOrEmpty($tid)) {
        $errors.Add("[TRACKER] trackedItems[$idx] ('$name') is missing id.")
    } elseif ($tiById.ContainsKey($tid)) {
        $errors.Add("[TRACKER] Duplicate tracked item id '$tid' on '$name'.")
    } else {
        $tiById[$tid] = $ti
        if ($tid -cnotmatch '^[A-Za-z0-9]{7,9}$') {
            $errors.Add("[TRACKER-ID] Tracked item '$name' uses non-native id '$tid' (must be 7-9 alphanumeric chars like 'k5AXALFAw'). Infinite Worlds regenerates non-native tracker IDs on blank-world import without remapping triggers -- recompile via tools/build_iw_json to auto-generate IW-native 9-char IDs.")
        }
    }

    if ([string]::IsNullOrEmpty($varName)) {
        $warnings.Add("[TRACKER] '$name' has empty variableName.")
    } elseif (-not $tiVars.Add($varName)) {
        $errors.Add("[TRACKER] Duplicate variableName '$varName' on '$name'.")
    }

    if ($name.Trim() -match '^(?i)(true|false|null)\b') {
        $errors.Add("[TRACKER-NAME] '$name' starts with True/False/Null -- IW boolean normalization will silently drop 100% of AI updates!")
    }

    if ($dtype -notin @('text', 'number', 'yaml')) {
        $errors.Add("[TRACKER-TYPE] '$name' uses invalid dataType '$dtype' (expected text/number/yaml).")
    }

    if ($vis -in @('player_only', 'hidden')) {
        $zeroToken++
        if ($ti.autoUpdate -eq $true) {
            $warnings.Add("[TRACKER] '$name' has visibility='$vis' with autoUpdate=true.")
        }
    } else {
        $aiBilled++
    }

    if ($initVal.Length -gt $TrackerCharLimit) {
        $errors.Add("[CHAR-LIMIT] '$name' initialValue is $($initVal.Length) chars (hard limit $TrackerCharLimit).")
    }

    if ($dtype -eq 'yaml') {
        $st = $initVal.Trim()
        if ([string]::IsNullOrEmpty($st)) {
            $errors.Add("[YAML-ROOT] '$name' has empty YAML initialValue (null root). Use '_schema_version: 1'.")
        } elseif ($st.EndsWith(': {}') -or $st.EndsWith(':')) {
            $warnings.Add("[YAML-ROOT] '$name' YAML initialValue looks like an empty/null mapping. Use '_schema_version: 1'.")
        }
        if ($initVal -match '<#|#>') {
            $errors.Add("[YAML-SYNTAX] '$name' uses '<# ... #>' inside YAML; use '#' comments only.")
        }
        if ($ti.autoUpdate -eq $true -and ($upd -notmatch '\.characters\(\)\.count\(\)') -and $upd.Length -gt 200) {
            $warnings.Add("[YAML-GUARD] AI-updated YAML tracker '$name' has no '.characters().count()' compaction watchdog.")
        }
    }

    Check-PawScriptExprs "trackedItem[$name].description" $desc
    Check-PawScriptExprs "trackedItem[$name].updateInstructions" $upd
}

foreach ($pair in @(
    @('instructions', [string]$data.instructions),
    @('evaluationRequest', [string]$data.evaluationRequest),
    @('descriptionRequest', [string]$data.descriptionRequest),
    @('summaryRequest', [string]$data.summaryRequest)
)) {
    Check-MarkdownLeaks $pair[0] $pair[1]
    Check-PawScriptExprs $pair[0] $pair[1]
}

$secretInfoText = ""
foreach ($ib in $instructionBlocks) {
    $bname = if ($ib.name) { [string]$ib.name } else { [string]$ib.id }
    $bcontent = [string]$ib.content
    Check-MarkdownLeaks "instructionBlock[$bname]" $bcontent
    Check-PawScriptExprs "instructionBlock[$bname]" $bcontent
    if ($bname -match '(?i)secret') { $secretInfoText += "`n$bcontent" }
}

foreach ($ch in $characters) {
    $cname = [string]$ch.name
    if ([string]::IsNullOrEmpty([string]$ch.characterId)) {
        $warnings.Add("[CHARACTER] '$cname' has empty characterId.")
    }
    if (($ch.PSObject.Properties.Name -contains 'skills') -and -not ($ch.skills -is [PSCustomObject])) {
        $errors.Add("[SCHEMA-TYPE] Character '$cname' skills must be a JSON object mapping skill names to numbers (e.g. {`"DONT USE THIS`":3} or {}), not an array.")
    }
    if (($ch.PSObject.Properties.Name -contains 'portraitPromptDetails') -and ($null -ne $ch.portraitPromptDetails) -and -not ($ch.portraitPromptDetails -is [PSCustomObject])) {
        $errors.Add("[SCHEMA-TYPE] Character '$cname' portraitPromptDetails is $($ch.portraitPromptDetails.GetType().Name); expected a JSON object or {} (passing a string crashes IW import with AttributeError).")
    }
    foreach ($pv in @($ch.initialTrackedItemValues)) {
        $iid = [string]$pv.id
        $iname = [string]$pv.name
        $ival = if ($null -eq $pv.initialPCValue) { "" } else { [string]$pv.initialPCValue }
        if (-not $tiById.ContainsKey($iid)) {
            $errors.Add("[ID-JOIN] Character '$cname' references missing tracker id '$iid' ('$iname').")
        }
        if ($ival.Length -gt $TrackerCharLimit) {
            $errors.Add("[CHAR-LIMIT] Character '$cname' -> '$iname' initialPCValue is $($ival.Length) chars (> $TrackerCharLimit).")
        }
    }
}

$openingTexts = New-Object System.Collections.Generic.List[object]
$openingTexts.Add([PSCustomObject]@{ Label = 'firstInput'; Text = [string]$data.firstInput })
$openingTexts.Add([PSCustomObject]@{ Label = 'objective'; Text = [string]$data.objective })
$rebindItems = New-Object System.Collections.Generic.List[object]

function Collect-CondRebinds([string]$TrName, $CondList) {
    foreach ($c in @($CondList)) {
        if ($null -eq $c) { continue }
        if ([string]$c.category -eq 'logic' -and $null -ne $c.data) {
            Collect-CondRebinds $TrName $c.data
            continue
        }
        if ([string]$c.type -eq 'triggerOnTrackedItem') {
            $tidC = if ($c.trackedItemID) { [string]$c.trackedItemID } elseif ($c.data -and $c.data.trackedItemID) { [string]$c.data.trackedItemID } else { "" }
            $tlabel = if ($tidC -and $tiById.ContainsKey($tidC)) { [string]$tiById[$tidC].name } elseif ($tidC) { $tidC } else { "<unknown>" }
            $rebindItems.Add([PSCustomObject]@{ Trigger = $TrName; Kind = 'triggerOnTrackedItem'; Target = $tlabel })
        }
    }
}

foreach ($tr in $triggers) {
    $tname = if ($tr.name) { [string]$tr.name } else { [string]$tr.id }
    Collect-CondRebinds $tname $tr.triggerConditions
    foreach ($cond in @($tr.triggerConditions)) {
        $ctype = [string]$cond.type
        if ($ctype -eq 'triggerOnCharacter') {
            foreach ($cid in @($cond.data)) {
                if (-not $charById.ContainsKey([string]$cid)) {
                    $errors.Add("[ID-JOIN] Trigger '$tname' references unknown characterId '$cid'.")
                }
            }
        } elseif ($ctype -eq 'triggerOnPawScript' -and ($cond.data -is [string])) {
            if ([regex]::IsMatch($cond.data, '(?<![=!<>])==(?!=)')) {
                $errors.Add("[PAWSCRIPT] Trigger '$tname' condition uses '=='; PawScript requires single '='.")
            }
        } elseif ($ctype -eq 'triggerOnEvent') {
            $warnings.Add("[TRIGGER-COST] Trigger '$tname' uses AI-billed triggerOnEvent; prefer deterministic triggerOnPawScript.")
        }
    }
    foreach ($eff in @($tr.triggerEffects)) {
        $etype = [string]$eff.type
        if ($etype -eq 'effectRunScript' -and ($eff.data -is [string])) {
            Check-PawScriptBlock "trigger[$tname]" $eff.data $tiVars
        } elseif ($etype -eq 'effectChangeFirstAction' -and ($eff.data -is [string])) {
            $openingTexts.Add([PSCustomObject]@{ Label = "trigger[$tname]"; Text = $eff.data })
            Check-PawScriptExprs "trigger[$tname].effectChangeFirstAction" $eff.data
            if ($tr.triggerOnStartOfGame -ne $true) {
                $errors.Add("[TRIGGER] '$tname' uses effectChangeFirstAction without triggerOnStartOfGame=true.")
            }
        } elseif ($etype -eq 'effectModifyTrackedItemDetails') {
            if (-not ($eff.data -is [PSCustomObject])) {
                $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectModifyTrackedItemDetails data must be a JSON object.")
            } else {
                $reqMtidKeys = @('trackedItemID','name','description','updateInstructions','autoUpdate','visibility','overrideName','overrideDescription','overrideUpdateInstructions','overrideAutoUpdate','overrideVisibility')
                $presentKeys = @($eff.data.PSObject.Properties.Name)
                $missingMtid = @($reqMtidKeys | Where-Object { $_ -notin $presentKeys })
                if ($missingMtid.Count -gt 0) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectModifyTrackedItemDetails data is missing required key(s): $($missingMtid -join ', ') (IW Save validation throws KeyError without all 11 keys).")
                }
            }
            $tid = if ($eff.trackedItemID) { [string]$eff.trackedItemID } elseif ($eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { "" }
            if ($tid -and -not $tiById.ContainsKey($tid)) {
                $errors.Add("[ID-JOIN] Trigger '$tname' effectModifyTrackedItemDetails references missing trackedItemID '$tid'.")
            }
            $tlabel = if ($tid -and $tiById.ContainsKey($tid)) { [string]$tiById[$tid].name } elseif ($tid) { $tid } else { "<unknown>" }
            $rebindItems.Add([PSCustomObject]@{ Trigger = $tname; Kind = 'effectModifyTrackedItemDetails'; Target = $tlabel })
        } elseif ($etype -eq 'effectSetTrackedItemValue') {
            $tid = if ($eff.trackedItemID) { [string]$eff.trackedItemID } elseif ($eff.data -and $eff.data.trackedItemID) { [string]$eff.data.trackedItemID } else { "" }
            if ($tid -and -not $tiById.ContainsKey($tid)) {
                $errors.Add("[ID-JOIN] Trigger '$tname' effectSetTrackedItemValue references missing trackedItemID '$tid'.")
            }
            $tlabel = if ($tid -and $tiById.ContainsKey($tid)) { [string]$tiById[$tid].name } elseif ($tid) { $tid } else { "<unknown>" }
            $rebindItems.Add([PSCustomObject]@{ Trigger = $tname; Kind = 'effectSetTrackedItemValue'; Target = $tlabel })
        } elseif ($etype -eq 'effectModifyInstructionBlock') {
            if (-not ($eff.data -is [PSCustomObject])) {
                $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectModifyInstructionBlock data must be a JSON object.")
            } else {
                $bid = if ($eff.data.instructionBlockID) { [string]$eff.data.instructionBlockID } elseif ($eff.data.id) { [string]$eff.data.id } else { "" }
                if (-not $bid) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectModifyInstructionBlock data is missing block id.")
                } elseif (-not $ibById.ContainsKey($bid)) {
                    $errors.Add("[ID-JOIN] Trigger '$tname' effectModifyInstructionBlock references missing block id '$bid'.")
                }
                if ('content' -notin @($eff.data.PSObject.Properties.Name)) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectModifyInstructionBlock data is missing content.")
                }
            }
        } elseif ($etype -eq 'effectPresentChoice') {
            if (-not ($eff.data -is [PSCustomObject])) {
                $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectPresentChoice data must be a JSON object.")
            } else {
                $presentKeys = @($eff.data.PSObject.Properties.Name)
                $reqChKeys = @('message','choices','valueDelimiter','selectionMode','updateMode','targetTrackedItemId')
                $missingCh = @($reqChKeys | Where-Object { $_ -notin $presentKeys })
                if ($missingCh.Count -gt 0) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectPresentChoice data is missing required key(s): $($missingCh -join ', ') (IW editor Save rejects incomplete effectPresentChoice triggers).")
                }
                if ('delimiter' -in $presentKeys) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectPresentChoice data uses invalid key 'delimiter'; remove it and set valueDelimiter to an enum name like 'newline'.")
                }
                if (('trackedItemID' -in $presentKeys) -and ('targetTrackedItemId' -notin $presentKeys)) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectPresentChoice data uses 'trackedItemID'; IW expects camelCase 'targetTrackedItemId'.")
                }
                if ('valueDelimiter' -in $presentKeys) {
                    $vd = $eff.data.valueDelimiter
                    if (-not ($vd -is [string]) -or ($vd -notin @('newline','comma','semicolon','space','tab'))) {
                        $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectPresentChoice valueDelimiter is '$vd'; expected an enum name such as 'newline' (not literal punctuation like ', ').")
                    }
                }
                if ('selectionMode' -in $presentKeys) {
                    $sm = $eff.data.selectionMode
                    if ($sm -notin @('single','multi','multiple')) {
                        $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectPresentChoice selectionMode is '$sm'; expected 'single' or 'multiple'.")
                    } elseif ($sm -eq 'single') {
                        if (($null -ne $eff.data.minSelections) -or ($null -ne $eff.data.maxSelections)) {
                            $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectPresentChoice has selectionMode 'single' with non-null minSelections/maxSelections; set both to null.")
                        }
                    }
                }
                if (('updateMode' -in $presentKeys) -and ((-not ($eff.data.updateMode -is [string])) -or [string]::IsNullOrWhiteSpace([string]$eff.data.updateMode))) {
                    $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectPresentChoice updateMode must be a non-empty string (e.g. 'replace').")
                }
                if (('choices' -in $presentKeys) -and ((-not ($eff.data.choices -is [string])) -or [string]::IsNullOrWhiteSpace([string]$eff.data.choices))) {
                    $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectPresentChoice choices must be a non-empty string.")
                }
                if (('path' -in $presentKeys) -and (-not ($eff.data.path -is [string]))) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectPresentChoice path must be a string (e.g. '').")
                }
                $tid = if ($eff.data.targetTrackedItemId) { [string]$eff.data.targetTrackedItemId } else { "" }
                if ($tid -and -not $tiById.ContainsKey($tid)) {
                    $errors.Add("[ID-JOIN] Trigger '$tname' effectPresentChoice references missing targetTrackedItemId '$tid'.")
                }
                $tlabel = if ($tid -and $tiById.ContainsKey($tid)) { [string]$tiById[$tid].name } elseif ($tid) { $tid } else { "<unknown>" }
                $rebindItems.Add([PSCustomObject]@{ Trigger = $tname; Kind = 'effectPresentChoice'; Target = $tlabel })
            }
        } elseif ($etype -eq 'effectRequestInput') {
            if (-not ($eff.data -is [PSCustomObject])) {
                $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectRequestInput data must be a JSON object.")
            } else {
                $presentKeys = @($eff.data.PSObject.Properties.Name)
                $reqInpKeys = @('requestText','inputMode','requiresInput','targetTrackedItemId')
                $missingInp = @($reqInpKeys | Where-Object { $_ -notin $presentKeys })
                if ($missingInp.Count -gt 0) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectRequestInput data is missing required key(s): $($missingInp -join ', ').")
                }
                if (('trackedItemID' -in $presentKeys) -and ('targetTrackedItemId' -notin $presentKeys)) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectRequestInput data uses 'trackedItemID'; IW expects camelCase 'targetTrackedItemId'.")
                }
                if (('inputMode' -in $presentKeys) -and ($eff.data.inputMode -notin @('single','multi'))) {
                    $errors.Add("[SCHEMA-VALUE] Trigger '$tname' effectRequestInput inputMode is '$($eff.data.inputMode)'; expected 'single' or 'multi'.")
                }
                if (('requiresInput' -in $presentKeys) -and (-not ($eff.data.requiresInput -is [bool]))) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectRequestInput requiresInput must be boolean (true/false).")
                }
                if (('path' -in $presentKeys) -and (-not ($eff.data.path -is [string]))) {
                    $errors.Add("[SCHEMA-TYPE] Trigger '$tname' effectRequestInput path must be a string (e.g. '').")
                }
                $tid = if ($eff.data.targetTrackedItemId) { [string]$eff.data.targetTrackedItemId } else { "" }
                if ($tid -and -not $tiById.ContainsKey($tid)) {
                    $errors.Add("[ID-JOIN] Trigger '$tname' effectRequestInput references missing targetTrackedItemId '$tid'.")
                }
                $tlabel = if ($tid -and $tiById.ContainsKey($tid)) { [string]$tiById[$tid].name } elseif ($tid) { $tid } else { "<unknown>" }
                $rebindItems.Add([PSCustomObject]@{ Trigger = $tname; Kind = 'effectRequestInput'; Target = $tlabel })
            }
        }
    }
}

$secretHeaders = ([regex]::Matches($secretInfoText, '(?m)^([A-Za-z0-9 &/_-]+):') | ForEach-Object { $_.Groups[1].Value }) -join "`n"
foreach ($kib in $loreEntries) {
    $kname = if ($kib.name) { [string]$kib.name } else { [string]$kib.id }
    $kws = if ($kib.keywords -is [System.Array]) {
        @($kib.keywords | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -ne '' })
    } else {
        $errors.Add("[SCHEMA-TYPE] KIB '$kname' keywords must be a JSON array of strings (e.g. [`"kw1`",`"kw2`"]), not a comma-separated string.")
        @(([string]$kib.keywords -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    }
    $kwRaw = $kws -join ', '
    $kcontent = [string]$kib.content
    if ($kwRaw -match '<<|>>') {
        $errors.Add("[KIB] '$kname' has PawScript '<<...>>' in keywords -- KIB keywords are literal text ONLY!")
    }
    Check-PawScriptExprs "KIB[$kname].content" $kcontent
    Check-MarkdownLeaks "KIB[$kname].content" $kcontent
    if ($kws.Count -eq 0) { $warnings.Add("[KIB] '$kname' has no keywords.") }
    foreach ($kw in $kws) {
        $pat = "(?i)(?<!\w)$([regex]::Escape($kw))(?!\w)"
        if ($secretHeaders -and [regex]::IsMatch($secretHeaders, $pat)) {
            $warnings.Add("[KIB-COLLISION] KIB '$kname' keyword '$kw' matches a fixed Secret Info header.")
        }
        foreach ($ot in $openingTexts) {
            if ($ot.Text -and [regex]::IsMatch($ot.Text, $pat)) {
                $warnings.Add("[KIB-OPENING] KIB '$kname' keyword '$kw' matches Turn-1 opening text in $($ot.Label).")
            }
        }
    }
}

$alwaysOnRaw = (@([string]$data.instructions, [string]$data.background) + ($instructionBlocks | ForEach-Object { [string]$_.content })) -join "`n"
$turnInstRaw = (@([string]$data.instructions, [string]$data.authorStyle, [string]$data.evaluationRequest, [string]$data.descriptionRequest) + ($instructionBlocks | ForEach-Object { [string]$_.content })) -join "`n"
$consumersRaw = (@([string]$data.evaluationRequest, [string]$data.descriptionRequest, [string]$data.summaryRequest)) -join "`n"
$aiTiList = @($trackedItems | Where-Object { $_.visibility -notin @('player_only', 'hidden') })
$aiTiRaw = ($aiTiList | ForEach-Object { "$($_.name)`n$($_.description)`n$($_.updateInstructions)`n$($_.formatExample)" }) -join "`n"
$yamlAiCount = @($aiTiList | Where-Object { $_.dataType -eq 'yaml' }).Count
$kibTotalChars = 0
foreach ($k in $loreEntries) { $kibTotalChars += (Strip-PawScript ([string]$k.content)).Length }

$aoRawW = Count-Words $alwaysOnRaw
$aoNoExpr = Count-Words (Strip-PawScript $alwaysOnRaw)
$consNoExpr = Count-Words (Strip-PawScript $consumersRaw)
$tiNoExpr = Count-Words (Strip-PawScript $aiTiRaw)
$totalNoExpr = $aoNoExpr + $consNoExpr + $tiNoExpr

$instCharsNoExpr = (Strip-PawScript $turnInstRaw).Length
$tiStaticCharsNoExpr = (Strip-PawScript $aiTiRaw).Length
$avgKibChars = [Math]::Min(10000, [int]($kibTotalChars * 0.18))

$complexity = if ($totalNoExpr -lt 5000 -and $aiBilled -le 5) { 'Light' } elseif ($totalNoExpr -lt 14000 -and $aiBilled -le 12) { 'Medium' } else { 'Heavy' }
$scalarCount = [Math]::Max(0, $aiBilled - $yamlAiCount)
$usesYaml = if ($aiBilled -gt 0) { $yamlAiCount -ge [Math]::Max(1, [int][Math]::Floor($aiBilled / 3)) } else { $true }
$imgCount = 2
$imgCr = $imgCount * 8.0

function Calc-EstCost([string]$Stage, [string]$TurnType, [string]$Model) {
    if ($Stage -eq 'Early') {
        $liveTi = ($yamlAiCount * 850) + ($scalarCount * 220)
        $stmMc = if ($complexity -eq 'Light') { 20 } elseif ($complexity -eq 'Medium') { 30 } else { 40 }
        $ltmMc = 0
        $othMc = if ($complexity -eq 'Light') { 45 } else { 70 }
    } else {
        $liveTi = ($yamlAiCount * 3800) + ($scalarCount * 300)
        $stmMc = if ($complexity -eq 'Light') { 50 } elseif ($complexity -eq 'Medium') { 75 } else { 100 }
        $ltmMc = if ($complexity -eq 'Light') { 55 } elseif ($complexity -eq 'Medium') { 85 } else { 110 }
        $othMc = if ($complexity -eq 'Light') { 55 } elseif ($complexity -eq 'Medium') { 70 } else { 82 }
    }
    $inMc = ($instCharsNoExpr / 1000.0 * 2.80) + ($avgKibChars / 1000.0 * 3.10) + (($tiStaticCharsNoExpr + $liveTi) / 1000.0 * 3.35) + $stmMc + $ltmMc + $othMc
    $visOutMc = if ($complexity -eq 'Light') { 115 } elseif ($complexity -eq 'Medium') { 175 } else { 245 }
    if ((-not $usesYaml) -and $aiBilled -ge 8) { $visOutMc += 75 }
    if ($TurnType -eq 'Spike') { $visOutMc += 80 }

    if ($Model -eq 'MassiveCat') {
        $thk = switch ($TurnType) {
            'Routine' { if ($complexity -eq 'Light') { 15 } elseif ($complexity -eq 'Medium') { 25 } else { 30 } }
            'Combat'  { if ($complexity -eq 'Light') { 45 } elseif ($complexity -eq 'Medium') { 75 } else { 105 } }
            'Spike'   { if ($complexity -eq 'Light') { 120 } elseif ($complexity -eq 'Medium') { 250 } else { 520 } }
        }
        return [int][Math]::Round($inMc + $visOutMc + $thk + $imgCr)
    } else {
        $thk = switch ($TurnType) {
            'Routine' { if ($complexity -eq 'Light') { 4 } elseif ($complexity -eq 'Medium') { 7 } else { 10 } }
            'Combat'  { if ($complexity -eq 'Light') { 14 } elseif ($complexity -eq 'Medium') { 28 } else { 48 } }
            'Spike'   { if ($complexity -eq 'Light') { 30 } elseif ($complexity -eq 'Medium') { 55 } else { 95 } }
        }
        $extraTiOut = if ($TurnType -ne 'Routine') { 10 } else { 0 }
        return [int][Math]::Round(($inMc * 0.255) + ($visOutMc * 0.11) + $extraTiOut + $thk + $imgCr)
    }
}

$c2Early = Calc-EstCost 'Early' 'Routine' 'Caracal2'
$c2Mat   = Calc-EstCost 'Mature' 'Routine' 'Caracal2'
$c2Cmbt  = Calc-EstCost 'Mature' 'Combat' 'Caracal2'
$c2Spike = Calc-EstCost 'Mature' 'Spike' 'Caracal2'
$mcEarly = Calc-EstCost 'Early' 'Routine' 'MassiveCat'
$mcMat   = Calc-EstCost 'Mature' 'Routine' 'MassiveCat'
$mcCmbt  = Calc-EstCost 'Mature' 'Combat' 'MassiveCat'
$mcSpike = Calc-EstCost 'Mature' 'Spike' 'MassiveCat'

Write-Output "=== Infinite Worlds Validation Report: $($data.title) ==="
Write-Output "Schema: $schemaVer | IBs: $($instructionBlocks.Count) | KIBs: $($loreEntries.Count) | Triggers: $($triggers.Count) | Characters: $($characters.Count)"
Write-Output "Tracked Items: $($trackedItems.Count) total ($aiBilled AI-billed, $zeroToken zero-token player_only/hidden)"
Write-Output "Baseline WC_NoExpr: $totalNoExpr words (Always-On=$aoNoExpr [raw $aoRawW], Consumers=$consNoExpr, AI-Trackers=$tiNoExpr)"
Write-Output "`n--- Estimated Per-Turn Play Cost ($complexity Weight Class, $imgCount images @ 8 cr) ---"
Write-Output "  NOTE: ROUGH ESTIMATE ONLY (+/-15-25% typical; varies by thinking length, active KIBs, STM cycle, & IW pricing)."
Write-Output "  Caracal 2 (Low-Mid)       : Early ~$c2Early cr | Mature Routine ~$c2Mat cr | Active/Combat ~$c2Cmbt cr | Spike ~$c2Spike+ cr"
Write-Output "  Massive Cat Thinking (Hi) : Early ~$mcEarly cr | Mature Routine ~$mcMat cr | Active/Combat ~$mcCmbt cr | Spike ~$mcSpike+ cr"
Write-Output "`nErrors: $($errors.Count) | Warnings: $($warnings.Count)"

if ($errors.Count -gt 0) {
    Write-Output "`n--- ERRORS (Must Fix Before Import) ---"
    foreach ($e in $errors) { Write-Output "  [ERR]  $e" }
}
if ($warnings.Count -gt 0) {
    Write-Output "`n--- WARNINGS (Review Before Import) ---"
    foreach ($w in $warnings) { Write-Output "  [WARN] $w" }
}
$hasNonNativeTid = (@($errors | Where-Object { $_ -like '[TRACKER-ID]*' }).Count -gt 0)
if ($rebindItems.Count -gt 0 -and $hasNonNativeTid) {
    Write-Output "`n--- Post-Import Trigger Re-Bind Checklist (Only If Importing Without 9-Char Native IDs) ---"
    Write-Output "  NOTE: Recompile with tools/build_iw_json (9-char base62 IDs) to avoid manual re-binding."
    Write-Output "  If you import as-is, IW will regenerate tracker IDs and you must re-pick these dropdown(s) once:"
    foreach ($rb in $rebindItems) {
        Write-Output "  [ ] Trigger '$($rb.Trigger)' -> $($rb.Kind) -> Target: '$($rb.Target)'"
    }
}

if ($errors.Count -gt 0) { exit 1 } else { exit 0 }
