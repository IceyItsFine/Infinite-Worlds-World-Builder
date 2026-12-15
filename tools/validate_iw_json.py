#!/usr/bin/env python3
"""Infinite Worlds schemaVersion 2.6 Static Pre-Import Validator.

Pure Python 3 standard library — no third-party dependencies.
Validates an Infinite Worlds JSON export before importing into the platform:
  1. JSON syntax & schemaVersion 2.6 structure
  2. 100% hard-ID join integrity (characters, tracked items, triggers, IBs)
  3. Zero True/False/Null-prefixed tracked item names (boolean write-drop bug)
  4. Hard 10,000-char storage limit & YAML non-null root hygiene
  5. Zero Markdown leaks (# headers, tables, bullet lists) in prose-only fields
  6. KIB hygiene (no PawScript in keywords, collision checks vs. opening/Secret Info)
  7. PawScript hygiene (no `==` equality, no unguarded `.remove()` calls)
  8. Expression-stripped prompt budget (WC_NoExpr) & estimated per-turn credit cost
     for Caracal 2 (low-mid) and Massive Cat Thinking (high)

Usage:
    python tools/validate_iw_json.py world/builds/my_world_v1.json
"""

from __future__ import annotations

import json
import pathlib
import re
import sys
from typing import Any

TRACKER_CHAR_LIMIT = 10_000
BOOLEAN_PREFIX_RE = re.compile(r"^(?:true|false|null)\b", re.IGNORECASE)
PAWSCRIPT_EXPR_RE = re.compile(r"<<[\s\S]*?>>")
DOUBLE_EQUALS_RE = re.compile(r"(?<![=!<>])==(?!=)")
MD_HEADER_RE = re.compile(r"(?m)^\s*#{1,6}\s+\S")
MD_TABLE_RE = re.compile(r"(?m)^\s*\|[^\n]*\|\s*$")
MD_BULLET_RE = re.compile(r"(?m)^\s*[-*]\s+\S")
REMOVE_CALL_RE = re.compile(r"\.where\([^)]*\)\.remove\(\)")
SET_TEMP_RE = re.compile(r"^\s*set\s+\$([a-zA-Z_][a-zA-Z0-9_]*)\s*=", re.IGNORECASE)
BARE_ASSIGN_RE = re.compile(r"^\s*\$([a-zA-Z_][a-zA-Z0-9_]*)\s*=(?!=)")
IW_TRACKER_ID_RE = re.compile(r"^[A-Za-z0-9]{7,9}$")


def strip_pawscript(text: str) -> str:
    return PAWSCRIPT_EXPR_RE.sub("", text or "")


def word_count(text: str) -> int:
    return len(re.findall(r"\S+", text or ""))


def check_markdown_leaks(label: str, text: str, errors: list[str], warnings: list[str]) -> None:
    if not text:
        return
    if MD_HEADER_RE.search(text):
        errors.append(f"[MD-LEAK] {label}: contains Markdown heading (`# ...`). Use plain prose paragraphs.")
    if MD_TABLE_RE.search(text):
        errors.append(f"[MD-LEAK] {label}: contains Markdown table (`|...|`). Use plain prose paragraphs.")
    if MD_BULLET_RE.search(text):
        warnings.append(f"[MD-LEAK] {label}: contains Markdown bullet list (`- ` / `* `). Prefer plain prose paragraphs.")


def check_pawscript_expressions(label: str, text: str, errors: list[str]) -> None:
    if not text:
        return
    for m in PAWSCRIPT_EXPR_RE.finditer(text):
        expr = m.group(0)
        if DOUBLE_EQUALS_RE.search(expr):
            errors.append(f"[PAWSCRIPT] {label}: uses `==` inside `{expr[:60]}...`; PawScript requires single `=`.")


def check_pawscript_script(
    label: str,
    script: str,
    errors: list[str],
    warnings: list[str],
    known_vars: set[str] | None = None,
) -> None:
    if not script:
        return
    if DOUBLE_EQUALS_RE.search(script):
        errors.append(f"[PAWSCRIPT] {label}: uses `==` in script; PawScript requires single `=`.")
    lines = script.splitlines()
    declared_locals: set[str] = set()
    for idx, line in enumerate(lines):
        m_set = SET_TEMP_RE.match(line)
        if m_set:
            declared_locals.add(m_set.group(1))
        elif known_vars is not None:
            m_bare = BARE_ASSIGN_RE.match(line)
            if m_bare:
                vname = m_bare.group(1)
                if vname not in known_vars and vname not in declared_locals:
                    errors.append(
                        f"[PAWSCRIPT] {label} (line {idx + 1}): assigns `${vname} = ...` without `set`, "
                        f"and `{vname}` is not a tracked item variableName. Use `set ${vname} = ...` for temporary variables."
                    )
        if REMOVE_CALL_RE.search(line):
            prev_context = "\n".join(lines[max(0, idx - 3) : idx])
            if ".count()" not in prev_context and "if " not in prev_context:
                warnings.append(
                    f"[PAWSCRIPT] {label} (line {idx + 1}): `.where(...).remove()` without a preceding "
                    f"`if try(...count(), 0) > 0` guard will emit World Debug notices when 0 entries match."
                )


def validate_world(data: dict[str, Any]) -> tuple[list[str], list[str], dict[str, Any]]:
    errors: list[str] = []
    warnings: list[str] = []

    raw_schema_ver = data.get("schemaVersion")
    schema_ver = str(raw_schema_ver if raw_schema_ver is not None else "")
    if isinstance(raw_schema_ver, bool) or not isinstance(raw_schema_ver, (int, float)):
        errors.append(
            f"[SCHEMA-TYPE] schemaVersion is {type(raw_schema_ver).__name__} ({raw_schema_ver!r}); "
            f"Infinite Worlds expects a JSON number (2.6), not a string."
        )
    elif abs(float(raw_schema_ver) - 2.6) > 1e-9:
        warnings.append(f"[SCHEMA] schemaVersion is {raw_schema_ver!r}; expected 2.6.")

    if "version" in data and not isinstance(data.get("version"), str):
        errors.append(
            f"[SCHEMA-TYPE] version is {type(data.get('version')).__name__} ({data.get('version')!r}); "
            f"expected a string (e.g. '1.0')."
        )

    if "contentWarnings" in data and not isinstance(data.get("contentWarnings"), str):
        errors.append(
            f"[SCHEMA-TYPE] contentWarnings is {type(data.get('contentWarnings')).__name__}; "
            f"expected a string (e.g. '' or semicolon-separated text), not an array."
        )

    if "permissionsOnceShared" in data and not isinstance(data.get("permissionsOnceShared"), dict):
        errors.append(
            f"[SCHEMA-TYPE] permissionsOnceShared is {type(data.get('permissionsOnceShared')).__name__}; "
            f"expected an object like {{\"sharing\": true, \"editing\": true}} (passing a string crashes IW import with AttributeError)."
        )

    for cond_key in ("defeatCondition", "victoryCondition"):
        cv = data.get(cond_key)
        if cv is not None and not isinstance(cv, dict):
            errors.append(
                f"[SCHEMA-TYPE] {cond_key} is {type(cv).__name__}; expected null or an object "
                f"{{\"condition\": ..., \"text\": ..., \"alreadyFired\": false}} (passing a string crashes IW import with AttributeError)."
            )

    ipd = data.get("imagePromptDetails")
    if ipd is not None and not isinstance(ipd, dict):
        errors.append(
            f"[SCHEMA-TYPE] imagePromptDetails is {type(ipd).__name__}; expected a JSON object "
            f"(illustrClothes/illustrSetting/illustrSubject/illustrAppearance/illustrIsCharacter/illustrExpressionPosition) or {{}} "
            f"(passing a string crashes IW import with AttributeError)."
        )

    ispr = data.get("imageStylePromptRewriting")
    if ispr is not None and not isinstance(ispr, str):
        errors.append(
            f"[SCHEMA-TYPE] imageStylePromptRewriting is {type(ispr).__name__}; expected null (or string), not boolean/object."
        )

    if not str(data.get("imageModel") or "").strip():
        errors.append(
            "[SCHEMA-VALUE] imageModel is empty (''); Infinite Worlds throws `KeyError: ''` when generating cover/character images. Set a valid model ID (e.g. 'gryphon')."
        )
    if not str(data.get("imageStyle") or "").strip():
        errors.append(
            "[SCHEMA-VALUE] imageStyle is empty (''); Infinite Worlds throws `KeyError: ''` when generating cover/character images. Set a valid style ID (e.g. 'colorful_fantasy_no_glitter' or 'custom')."
        )

    for required in ("title", "instructions", "trackedItems", "loreBookEntries", "triggerEvents"):
        if required not in data:
            errors.append(f"[SCHEMA] Missing required root key: {required!r}.")

    tracked_items = data.get("trackedItems") or []
    instruction_blocks = data.get("instructionBlocks") or []
    lore_entries = data.get("loreBookEntries") or []
    triggers = data.get("triggerEvents") or []
    characters = data.get("possibleCharacters") or []

    ti_by_id: dict[str, dict[str, Any]] = {}
    ti_var_names: set[str] = set()
    ib_by_id: dict[str, dict[str, Any]] = {str(b.get("id")): b for b in instruction_blocks if b.get("id")}
    char_by_id: dict[str, dict[str, Any]] = {
        str(c.get("characterId")): c for c in characters if c.get("characterId")
    }

    # --- 1. Tracked Items ---
    ai_billed_ti = 0
    zero_token_ti = 0
    for idx, ti in enumerate(tracked_items):
        tid = str(ti.get("id", ""))
        name = str(ti.get("name", ""))
        var_name = str(ti.get("variableName", ""))
        dtype = str(ti.get("dataType", ""))
        vis = str(ti.get("visibility", ""))
        init_val = str(ti.get("initialValue") or "")
        upd = str(ti.get("updateInstructions") or "")
        desc = str(ti.get("description") or "")

        if not tid:
            errors.append(f"[TRACKER] trackedItems[{idx}] ({name!r}) is missing `id`.")
        elif tid in ti_by_id:
            errors.append(f"[TRACKER] Duplicate tracked item id {tid!r} on {name!r}.")
        else:
            ti_by_id[tid] = ti
            if not IW_TRACKER_ID_RE.match(tid):
                errors.append(
                    f"[TRACKER-ID] Tracked item {name!r} uses non-native id {tid!r} (must be 7-9 alphanumeric chars "
                    f"like 'k5AXALFAw'). Infinite Worlds regenerates non-native tracker IDs on blank-world import without "
                    f"remapping triggers — recompile via `tools/build_iw_json` to auto-generate IW-native 9-char IDs."
                )

        if var_name:
            if var_name in ti_var_names:
                errors.append(f"[TRACKER] Duplicate variableName {var_name!r} on {name!r}.")
            ti_var_names.add(var_name)
        else:
            warnings.append(f"[TRACKER] {name!r} has empty `variableName`.")

        if BOOLEAN_PREFIX_RE.match(name.strip()):
            errors.append(
                f"[TRACKER-NAME] {name!r} starts with True/False/Null — IW boolean normalization "
                f"will silently drop 100% of AI updates!"
            )

        if dtype not in {"text", "number", "yaml"}:
            errors.append(f"[TRACKER-TYPE] {name!r} uses invalid dataType {dtype!r} (expected text/number/yaml).")

        if vis in {"player_only", "hidden"}:
            zero_token_ti += 1
            if ti.get("autoUpdate") is True:
                warnings.append(f"[TRACKER] {name!r} has visibility={vis!r} with autoUpdate=true (platform disables AI updates).")
        else:
            ai_billed_ti += 1

        if len(init_val) > TRACKER_CHAR_LIMIT:
            errors.append(f"[CHAR-LIMIT] {name!r} initialValue is {len(init_val)} chars (hard limit {TRACKER_CHAR_LIMIT}).")

        if dtype == "yaml":
            stripped = init_val.strip()
            if not stripped:
                errors.append(f"[YAML-ROOT] {name!r} has empty YAML initialValue (evaluates to null). Use `_schema_version: 1`.")
            elif stripped.endswith(": {}") or stripped.endswith(":"):
                warnings.append(f"[YAML-ROOT] {name!r} YAML initialValue looks like an empty/null mapping (`{stripped}`). Use `_schema_version: 1`.")
            if "<#" in init_val or "#>" in init_val:
                errors.append(f"[YAML-SYNTAX] {name!r} uses `<# ... #>` inside YAML value; use `#` comments only.")
            if ti.get("autoUpdate") and (".characters().count()" not in upd) and len(upd) > 200:
                warnings.append(
                    f"[YAML-GUARD] AI-updated YAML tracker {name!r} has no `.characters().count()` compaction watchdog."
                )

        check_pawscript_expressions(f"trackedItem[{name}].description", desc, errors)
        check_pawscript_expressions(f"trackedItem[{name}].updateInstructions", upd, errors)

    # --- 2. Prose-Only Checks & PawScript Checks on Instructions / Consumers ---
    prose_fields = [
        ("instructions", str(data.get("instructions") or "")),
        ("evaluationRequest", str(data.get("evaluationRequest") or "")),
        ("descriptionRequest", str(data.get("descriptionRequest") or "")),
        ("summaryRequest", str(data.get("summaryRequest") or "")),
    ]
    for label, text in prose_fields:
        check_markdown_leaks(label, text, errors, warnings)
        check_pawscript_expressions(label, text, errors)

    secret_info_text = ""
    for ib in instruction_blocks:
        bname = str(ib.get("name", ib.get("id", "unnamed")))
        bcontent = str(ib.get("content") or "")
        check_markdown_leaks(f"instructionBlock[{bname}]", bcontent, errors, warnings)
        check_pawscript_expressions(f"instructionBlock[{bname}]", bcontent, errors)
        if "secret" in bname.lower():
            secret_info_text += "\n" + bcontent

    # --- 3. Playable Characters Hard-ID Joins, Types & Char Limits ---
    for ch in characters:
        cname = str(ch.get("name", "unnamed"))
        if not ch.get("characterId"):
            warnings.append(f"[CHARACTER] {cname!r} has empty `characterId` (cannot be targeted by triggerOnCharacter).")
        if "skills" in ch and not isinstance(ch.get("skills"), dict):
            errors.append(
                f"[SCHEMA-TYPE] Character {cname!r} `skills` is {type(ch.get('skills')).__name__}; "
                f"expected a JSON object mapping skill names to numbers (e.g. {{\"DONT USE THIS\": 3}} or {{}}), not an array."
            )
        ppd = ch.get("portraitPromptDetails")
        if ppd is not None and not isinstance(ppd, dict):
            errors.append(
                f"[SCHEMA-TYPE] Character {cname!r} `portraitPromptDetails` is {type(ppd).__name__}; "
                f"expected a JSON object (illustrClothes/illustrSetting/illustrAppearance/illustrExpressionPosition) or {{}} "
                f"(passing a string crashes IW import with AttributeError)."
            )
        for item in ch.get("initialTrackedItemValues") or []:
            iid = str(item.get("id", ""))
            iname = str(item.get("name", ""))
            ival = str(item.get("initialPCValue") or "")
            if iid not in ti_by_id:
                errors.append(f"[ID-JOIN] Character {cname!r} initialTrackedItemValues references missing tracker id {iid!r} ({iname!r}).")
            if len(ival) > TRACKER_CHAR_LIMIT:
                errors.append(f"[CHAR-LIMIT] Character {cname!r} -> {iname!r} initialPCValue is {len(ival)} chars (> {TRACKER_CHAR_LIMIT}).")

    # --- 4. Triggers Hard-ID Joins & PawScript Checks ---
    opening_texts: list[tuple[str, str]] = [
        ("firstInput", str(data.get("firstInput") or "")),
        ("objective", str(data.get("objective") or "")),
    ]
    rebind_items: list[tuple[str, str, str]] = []

    def _collect_cond_rebinds(tname_cur: str, cond_list: list[Any]) -> None:
        for c in cond_list or []:
            if not isinstance(c, dict):
                continue
            if c.get("category") == "logic" and isinstance(c.get("data"), list):
                _collect_cond_rebinds(tname_cur, c["data"])
                continue
            if str(c.get("type", "")) == "triggerOnTrackedItem":
                cdata_c = c.get("data")
                tid_c = str(c.get("trackedItemID") or (cdata_c.get("trackedItemID") if isinstance(cdata_c, dict) else "") or "")
                tlabel = str(ti_by_id[tid_c].get("name", tid_c)) if tid_c in ti_by_id else (tid_c or "<unknown>")
                rebind_items.append((tname_cur, "triggerOnTrackedItem", tlabel))

    for trig in triggers:
        tname = str(trig.get("name", trig.get("id", "unnamed")))
        _collect_cond_rebinds(tname, trig.get("triggerConditions") or [])
        for cond in trig.get("triggerConditions") or []:
            ctype = str(cond.get("type", ""))
            cdata = cond.get("data")
            if ctype == "triggerOnCharacter" and isinstance(cdata, list):
                for cid in cdata:
                    if str(cid) not in char_by_id:
                        errors.append(f"[ID-JOIN] Trigger {tname!r} references unknown characterId {cid!r}.")
            elif ctype == "triggerOnPawScript" and isinstance(cdata, str):
                if DOUBLE_EQUALS_RE.search(cdata):
                    errors.append(f"[PAWSCRIPT] Trigger {tname!r} condition uses `==`; PawScript requires single `=`.")
            elif ctype == "triggerOnEvent":
                warnings.append(f"[TRIGGER-COST] Trigger {tname!r} uses AI-billed `triggerOnEvent`; prefer deterministic `triggerOnPawScript` if possible.")

        for eff in trig.get("triggerEffects") or []:
            etype = str(eff.get("type", ""))
            edata = eff.get("data")
            if etype == "effectRunScript" and isinstance(edata, str):
                check_pawscript_script(f"trigger[{tname}]", edata, errors, warnings, known_vars=ti_var_names)
            elif etype == "effectChangeFirstAction" and isinstance(edata, str):
                opening_texts.append((f"trigger[{tname}]", edata))
                check_pawscript_expressions(f"trigger[{tname}].effectChangeFirstAction", edata, errors)
                if not trig.get("triggerOnStartOfGame"):
                    errors.append(f"[TRIGGER] {tname!r} uses `effectChangeFirstAction` without `triggerOnStartOfGame: true`.")
            elif etype == "effectModifyTrackedItemDetails":
                if not isinstance(edata, dict):
                    errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectModifyTrackedItemDetails `data` must be a JSON object.")
                else:
                    req_mtid_keys = (
                        "trackedItemID",
                        "name",
                        "description",
                        "updateInstructions",
                        "autoUpdate",
                        "visibility",
                        "overrideName",
                        "overrideDescription",
                        "overrideUpdateInstructions",
                        "overrideAutoUpdate",
                        "overrideVisibility",
                    )
                    missing_mtid = [k for k in req_mtid_keys if k not in edata]
                    if missing_mtid:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectModifyTrackedItemDetails `data` is missing required key(s): "
                            f"{', '.join(missing_mtid)} (IW Save validation throws KeyError without all 11 keys)."
                        )
                tid = str(eff.get("trackedItemID") or (edata.get("trackedItemID") if isinstance(edata, dict) else ""))
                if tid and tid not in ti_by_id:
                    errors.append(f"[ID-JOIN] Trigger {tname!r} effectModifyTrackedItemDetails references missing trackedItemID {tid!r}.")
                rebind_items.append((tname, "effectModifyTrackedItemDetails", str(ti_by_id[tid].get("name", tid)) if tid in ti_by_id else (tid or "<unknown>")))
            elif etype == "effectSetTrackedItemValue":
                tid = str(eff.get("trackedItemID") or (edata.get("trackedItemID") if isinstance(edata, dict) else ""))
                if tid and tid not in ti_by_id:
                    errors.append(f"[ID-JOIN] Trigger {tname!r} effectSetTrackedItemValue references missing trackedItemID {tid!r}.")
                rebind_items.append((tname, "effectSetTrackedItemValue", str(ti_by_id[tid].get("name", tid)) if tid in ti_by_id else (tid or "<unknown>")))
            elif etype == "effectModifyInstructionBlock":
                if not isinstance(edata, dict):
                    errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectModifyInstructionBlock `data` must be a JSON object.")
                else:
                    bid = str(edata.get("instructionBlockID") or edata.get("id") or "")
                    if not bid:
                        errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectModifyInstructionBlock `data` is missing block `id`.")
                    elif bid not in ib_by_id:
                        errors.append(f"[ID-JOIN] Trigger {tname!r} effectModifyInstructionBlock references missing block id {bid!r}.")
                    if "content" not in edata:
                        errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectModifyInstructionBlock `data` is missing `content`.")
            elif etype == "effectPresentChoice":
                if not isinstance(edata, dict):
                    errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectPresentChoice `data` must be a JSON object.")
                else:
                    req_choice_keys = (
                        "message",
                        "choices",
                        "valueDelimiter",
                        "selectionMode",
                        "updateMode",
                        "targetTrackedItemId",
                    )
                    missing_ch = [k for k in req_choice_keys if k not in edata]
                    if missing_ch:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectPresentChoice `data` is missing required key(s): "
                            f"{', '.join(missing_ch)} (IW editor Save rejects incomplete effectPresentChoice triggers)."
                        )
                    if "delimiter" in edata:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectPresentChoice `data` uses invalid key `delimiter`; "
                            f"remove `delimiter` and set `valueDelimiter` to an enum name like 'newline'."
                        )
                    if "trackedItemID" in edata and "targetTrackedItemId" not in edata:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectPresentChoice `data` uses `trackedItemID`; "
                            f"IW expects camelCase `targetTrackedItemId`."
                        )
                    vdelim = edata.get("valueDelimiter")
                    if "valueDelimiter" in edata:
                        if not isinstance(vdelim, str) or vdelim not in {"newline", "comma", "semicolon", "space", "tab"}:
                            errors.append(
                                f"[SCHEMA-VALUE] Trigger {tname!r} effectPresentChoice `valueDelimiter` is {vdelim!r}; "
                                f"expected an enum name such as 'newline' (not literal punctuation like ', ')."
                            )
                    smode = edata.get("selectionMode")
                    if "selectionMode" in edata:
                        if smode not in {"single", "multi", "multiple"}:
                            errors.append(
                                f"[SCHEMA-VALUE] Trigger {tname!r} effectPresentChoice `selectionMode` is {smode!r}; "
                                f"expected 'single' or 'multiple'."
                            )
                        elif smode == "single":
                            if edata.get("minSelections") is not None or edata.get("maxSelections") is not None:
                                errors.append(
                                    f"[SCHEMA-VALUE] Trigger {tname!r} effectPresentChoice has `selectionMode: 'single'` "
                                    f"with non-null `minSelections`/`maxSelections`; set both to `null`."
                                )
                    if "updateMode" in edata and (not isinstance(edata.get("updateMode"), str) or not str(edata.get("updateMode")).strip()):
                        errors.append(f"[SCHEMA-VALUE] Trigger {tname!r} effectPresentChoice `updateMode` must be a non-empty string (e.g. 'replace').")
                    if "choices" in edata and (not isinstance(edata.get("choices"), str) or not str(edata.get("choices")).strip()):
                        errors.append(f"[SCHEMA-VALUE] Trigger {tname!r} effectPresentChoice `choices` must be a non-empty string.")
                    if "path" in edata and not isinstance(edata.get("path"), str):
                        errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectPresentChoice `path` must be a string (e.g. '').")
                    tid = str(edata.get("targetTrackedItemId") or "")
                    if tid and tid not in ti_by_id:
                        errors.append(f"[ID-JOIN] Trigger {tname!r} effectPresentChoice references missing targetTrackedItemId {tid!r}.")
                    rebind_items.append((tname, "effectPresentChoice", str(ti_by_id[tid].get("name", tid)) if tid in ti_by_id else (tid or "<unknown>")))
            elif etype == "effectRequestInput":
                if not isinstance(edata, dict):
                    errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectRequestInput `data` must be a JSON object.")
                else:
                    req_inp_keys = ("requestText", "inputMode", "requiresInput", "targetTrackedItemId")
                    missing_inp = [k for k in req_inp_keys if k not in edata]
                    if missing_inp:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectRequestInput `data` is missing required key(s): "
                            f"{', '.join(missing_inp)}."
                        )
                    if "trackedItemID" in edata and "targetTrackedItemId" not in edata:
                        errors.append(
                            f"[SCHEMA-TYPE] Trigger {tname!r} effectRequestInput `data` uses `trackedItemID`; "
                            f"IW expects camelCase `targetTrackedItemId`."
                        )
                    if "inputMode" in edata and edata.get("inputMode") not in {"single", "multi"}:
                        errors.append(
                            f"[SCHEMA-VALUE] Trigger {tname!r} effectRequestInput `inputMode` is {edata.get('inputMode')!r}; expected 'single' or 'multi'."
                        )
                    if "requiresInput" in edata and not isinstance(edata.get("requiresInput"), bool):
                        errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectRequestInput `requiresInput` must be boolean (true/false).")
                    if "path" in edata and not isinstance(edata.get("path"), str):
                        errors.append(f"[SCHEMA-TYPE] Trigger {tname!r} effectRequestInput `path` must be a string (e.g. '').")
                    tid = str(edata.get("targetTrackedItemId") or "")
                    if tid and tid not in ti_by_id:
                        errors.append(f"[ID-JOIN] Trigger {tname!r} effectRequestInput references missing targetTrackedItemId {tid!r}.")
                    rebind_items.append((tname, "effectRequestInput", str(ti_by_id[tid].get("name", tid)) if tid in ti_by_id else (tid or "<unknown>")))

    # --- 5. KIB (loreBookEntries) Hygiene & Collision Linting ---
    secret_headers = "\n".join(re.findall(r"(?m)^([A-Za-z0-9 &/_-]+):", secret_info_text))
    for kib in lore_entries:
        kname = str(kib.get("name", kib.get("id", "unnamed")))
        kw_field = kib.get("keywords")
        if isinstance(kw_field, list):
            keywords = [str(k).strip() for k in kw_field if str(k).strip()]
            kw_raw = ", ".join(keywords)
        else:
            errors.append(
                f"[SCHEMA-TYPE] KIB {kname!r} `keywords` is {type(kw_field).__name__}; "
                f"Infinite Worlds requires a JSON array of strings (e.g. [\"kw1\", \"kw2\"]), not a comma-separated string."
            )
            kw_raw = str(kw_field or "")
            keywords = [k.strip() for k in kw_raw.split(",") if k.strip()]
        kcontent = str(kib.get("content") or "")

        if "<<" in kw_raw or ">>" in kw_raw:
            errors.append(f"[KIB] {kname!r} has PawScript `<<...>>` in `keywords` — KIB keywords are literal text ONLY!")

        check_pawscript_expressions(f"KIB[{kname}].content", kcontent, errors)
        check_markdown_leaks(f"KIB[{kname}].content", kcontent, errors, warnings)

        if not keywords:
            warnings.append(f"[KIB] {kname!r} has no keywords.")

        for kw in keywords:
            pat = re.compile(r"(?<!\w)" + re.escape(kw) + r"(?!\w)", re.IGNORECASE)
            if secret_headers and pat.search(secret_headers):
                warnings.append(
                    f"[KIB-COLLISION] KIB {kname!r} keyword {kw!r} matches a fixed Secret Info header (may fire every turn!)."
                )
            for src_label, otext in opening_texts:
                if otext and pat.search(otext):
                    warnings.append(
                        f"[KIB-OPENING] KIB {kname!r} keyword {kw!r} matches Turn-1 opening text in {src_label}."
                    )

    # --- 6. Prompt Budget Metrics (WC_NoExpr) & Play-Cost Estimation ---
    always_on_raw = "\n".join(
        [
            str(data.get("instructions") or ""),
            str(data.get("background") or ""),
            *(str(b.get("content") or "") for b in instruction_blocks),
        ]
    )
    turn_inst_raw = "\n".join(
        [
            str(data.get("instructions") or ""),
            str(data.get("authorStyle") or ""),
            str(data.get("evaluationRequest") or ""),
            str(data.get("descriptionRequest") or ""),
            *(str(b.get("content") or "") for b in instruction_blocks),
        ]
    )
    consumers_raw = "\n".join(
        [
            str(data.get("evaluationRequest") or ""),
            str(data.get("descriptionRequest") or ""),
            str(data.get("summaryRequest") or ""),
        ]
    )
    ai_ti_list = [
        ti
        for ti in tracked_items
        if str(ti.get("visibility", "")) not in {"player_only", "hidden"}
    ]
    ai_ti_raw = "\n".join(
        f"{ti.get('name') or ''}\n{ti.get('description') or ''}\n{ti.get('updateInstructions') or ''}\n{ti.get('formatExample') or ''}"
        for ti in ai_ti_list
    )
    yaml_ai_count = sum(1 for ti in ai_ti_list if str(ti.get("dataType", "")) == "yaml")
    kib_total_chars = sum(len(strip_pawscript(str(k.get("content") or ""))) for k in lore_entries)

    inst_chars_noexpr = len(strip_pawscript(turn_inst_raw))
    ti_static_chars_noexpr = len(strip_pawscript(ai_ti_raw))
    avg_kib_chars = min(10_000, int(kib_total_chars * 0.18))

    stats = {
        "title": data.get("title", "(untitled)"),
        "schemaVersion": schema_ver,
        "instructionBlocks": len(instruction_blocks),
        "loreBookEntries": len(lore_entries),
        "trackedItems_total": len(tracked_items),
        "trackedItems_ai_billed": ai_billed_ti,
        "trackedItems_yaml_ai": yaml_ai_count,
        "trackedItems_zero_token": zero_token_ti,
        "triggerEvents": len(triggers),
        "possibleCharacters": len(characters),
        "always_on_words_raw": word_count(always_on_raw),
        "always_on_words_noexpr": word_count(strip_pawscript(always_on_raw)),
        "consumers_words_noexpr": word_count(strip_pawscript(consumers_raw)),
        "ai_trackers_words_noexpr": word_count(strip_pawscript(ai_ti_raw)),
        "inst_chars_noexpr": inst_chars_noexpr,
        "ti_static_chars_noexpr": ti_static_chars_noexpr,
        "avg_kib_chars": avg_kib_chars,
        "rebind_items": rebind_items,
    }
    stats["baseline_total_wc_noexpr"] = (
        stats["always_on_words_noexpr"]
        + stats["consumers_words_noexpr"]
        + stats["ai_trackers_words_noexpr"]
    )
    stats["cost_estimates"] = estimate_play_costs(
        inst_chars=inst_chars_noexpr,
        static_ti_chars=ti_static_chars_noexpr,
        ai_ti_count=ai_billed_ti,
        yaml_map_count=yaml_ai_count,
        avg_kib_chars=avg_kib_chars,
        baseline_wc=stats["baseline_total_wc_noexpr"],
    )
    return errors, warnings, stats


def estimate_play_costs(
    inst_chars: int,
    static_ti_chars: int,
    ai_ti_count: int,
    yaml_map_count: int,
    avg_kib_chars: int,
    baseline_wc: int,
    images: int = 2,
) -> dict[str, Any]:
    """Empirical per-turn credit estimator (Caracal 2 low-mid vs. Massive Cat Thinking high).

    See iwwb/platform/cost-estimation-model.md for rate calibration and caveats.
    """
    if baseline_wc < 5_000 and ai_ti_count <= 5:
        complexity = "Light"
    elif baseline_wc < 14_000 and ai_ti_count <= 12:
        complexity = "Medium"
    else:
        complexity = "Heavy"

    scalar_count = max(0, ai_ti_count - yaml_map_count)
    uses_yaml = yaml_map_count >= max(1, ai_ti_count // 3) if ai_ti_count > 0 else True
    img_cr = images * 8.0

    def _calc(stage: str, turn_type: str, model: str) -> int:
        if stage == "Early":
            live_ti = yaml_map_count * 850 + scalar_count * 220
            stm_mc = {"Light": 20, "Medium": 30, "Heavy": 40}[complexity]
            ltm_mc = 0
            oth_mc = 45 if complexity == "Light" else 70
        else:
            live_ti = yaml_map_count * 3_800 + scalar_count * 300
            stm_mc = {"Light": 50, "Medium": 75, "Heavy": 100}[complexity]
            ltm_mc = {"Light": 55, "Medium": 85, "Heavy": 110}[complexity]
            oth_mc = {"Light": 55, "Medium": 70, "Heavy": 82}[complexity]

        in_mc = (
            (inst_chars / 1000.0) * 2.80
            + (avg_kib_chars / 1000.0) * 3.10
            + ((static_ti_chars + live_ti) / 1000.0) * 3.35
            + stm_mc
            + ltm_mc
            + oth_mc
        )
        vis_out_mc = {"Light": 115, "Medium": 175, "Heavy": 245}[complexity]
        if (not uses_yaml) and ai_ti_count >= 8:
            vis_out_mc += 75
        if turn_type == "Spike":
            vis_out_mc += 80

        if model == "MassiveCat":
            thk = {
                "Routine": {"Light": 15, "Medium": 25, "Heavy": 30},
                "Combat": {"Light": 45, "Medium": 75, "Heavy": 105},
                "Spike": {"Light": 120, "Medium": 250, "Heavy": 520},
            }[turn_type][complexity]
            return round(in_mc + vis_out_mc + thk + img_cr)
        else:
            thk = {
                "Routine": {"Light": 4, "Medium": 7, "Heavy": 10},
                "Combat": {"Light": 14, "Medium": 28, "Heavy": 48},
                "Spike": {"Light": 30, "Medium": 55, "Heavy": 95},
            }[turn_type][complexity]
            extra_ti_out = 10 if turn_type != "Routine" else 0
            return round(in_mc * 0.255 + vis_out_mc * 0.11 + extra_ti_out + thk + img_cr)

    return {
        "complexity": complexity,
        "images": images,
        "caracal2": {
            "early_routine": _calc("Early", "Routine", "Caracal2"),
            "mature_routine": _calc("Mature", "Routine", "Caracal2"),
            "mature_combat": _calc("Mature", "Combat", "Caracal2"),
            "spike": _calc("Mature", "Spike", "Caracal2"),
        },
        "massive_cat": {
            "early_routine": _calc("Early", "Routine", "MassiveCat"),
            "mature_routine": _calc("Mature", "Routine", "MassiveCat"),
            "mature_combat": _calc("Mature", "Combat", "MassiveCat"),
            "spike": _calc("Mature", "Spike", "MassiveCat"),
        },
    }


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/validate_iw_json.py <path/to/world.json>")
        return 2

    target = pathlib.Path(sys.argv[1])
    if not target.exists():
        print(f"ERROR: File not found: {target}")
        return 2

    try:
        data = json.loads(target.read_text(encoding="utf-8-sig"))
    except Exception as exc:
        print(f"ERROR: Invalid JSON in {target}: {exc}")
        return 1

    errors, warnings, stats = validate_world(data)

    print(f"=== Infinite Worlds Validation Report: {stats['title']} ===")
    print(f"Schema: {stats['schemaVersion']} | IBs: {stats['instructionBlocks']} | KIBs: {stats['loreBookEntries']} | Triggers: {stats['triggerEvents']} | Characters: {stats['possibleCharacters']}")
    print(
        f"Tracked Items: {stats['trackedItems_total']} total "
        f"({stats['trackedItems_ai_billed']} AI-billed, {stats['trackedItems_zero_token']} zero-token player_only/hidden)"
    )
    print(
        f"Baseline WC_NoExpr: {stats['baseline_total_wc_noexpr']} words "
        f"(Always-On={stats['always_on_words_noexpr']} [raw {stats['always_on_words_raw']}], "
        f"Consumers={stats['consumers_words_noexpr']}, AI-Trackers={stats['ai_trackers_words_noexpr']})"
    )
    ce = stats["cost_estimates"]
    c2 = ce["caracal2"]
    mc = ce["massive_cat"]
    print(f"\n--- Estimated Per-Turn Play Cost ({ce['complexity']} Weight Class, {ce['images']} images @ 8 cr) ---")
    print("  NOTE: ROUGH ESTIMATE ONLY (+/-15-25% typical; varies by thinking length, active KIBs, STM cycle, & IW pricing).")
    print(
        f"  Caracal 2 (Low-Mid)       : Early ~{c2['early_routine']} cr | "
        f"Mature Routine ~{c2['mature_routine']} cr | Active/Combat ~{c2['mature_combat']} cr | Spike ~{c2['spike']}+ cr"
    )
    print(
        f"  Massive Cat Thinking (Hi) : Early ~{mc['early_routine']} cr | "
        f"Mature Routine ~{mc['mature_routine']} cr | Active/Combat ~{mc['mature_combat']} cr | Spike ~{mc['spike']}+ cr"
    )
    print(f"\nErrors: {len(errors)} | Warnings: {len(warnings)}")

    if errors:
        print("\n--- ERRORS (Must Fix Before Import) ---")
        for e in errors:
            print(f"  [ERR]  {e}")
    if warnings:
        print("\n--- WARNINGS (Review Before Import) ---")
        for w in warnings:
            print(f"  [WARN] {w}")
    rebinds = stats.get("rebind_items") or []
    has_non_native_tid = any(e.startswith("[TRACKER-ID]") for e in errors)
    if rebinds and has_non_native_tid:
        print("\n--- Post-Import Trigger Re-Bind Checklist (Only If Importing Without 9-Char Native IDs) ---")
        print(
            "  NOTE: Recompile with `tools/build_iw_json` (9-char base62 IDs) to avoid manual re-binding."
        )
        print(
            "  If you import as-is, IW will regenerate tracker IDs and you must re-pick these dropdown(s) once:"
        )
        for tr_n, kind, target_n in rebinds:
            print(f"  [ ] Trigger {tr_n!r} -> {kind} -> Target: {target_n!r}")

    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
