#!/usr/bin/env python3
"""Infinite Worlds schemaVersion 2.6 Modular Source-to-JSON Compiler.

Pure Python 3 standard library. Compiles clean, unescaped plain-text source files
from `world/src/` into a single valid, importable Infinite Worlds JSON build.
Eliminates slow, error-prone LLM hand-escaping of giant monolithic JSON files
and auto-resolves hard IDs by name.

Usage:
    python tools/build_iw_json.py [world/src] [world/builds/my_world_v1.json]
"""

from __future__ import annotations

import hashlib
import json
import pathlib
import re
import sys
from typing import Any

CORE_TEXT_FIELDS = (
    "description",
    "background",
    "firstInput",
    "authorStyle",
    "instructions",
    "evaluationRequest",
    "descriptionRequest",
    "summaryRequest",
)

DEFAULT_ROOT: dict[str, Any] = {
    "schemaVersion": 2.6,
    "title": "Untitled World",
    "version": "1.0",
    "autoAdvanceVersion": True,
    "favorite": False,
    "mature": False,
    "nsfw": False,
    "contentWarnings": "",
    "permissionsOnceShared": {"sharing": True, "editing": True},
    "recommendedAIModel": None,
    "description": "",
    "background": "",
    "firstInput": "",
    "objective": "",
    "victoryCondition": None,
    "defeatCondition": {
        "condition": "The player character has died",
        "text": "Your adventure ends here.\n\nGame over.",
        "alreadyFired": False,
    },
    "conditions": [],
    "authorStyle": "",
    "designNotes": "",
    "instructions": "",
    "evaluationRequest": "",
    "descriptionRequest": "",
    "summaryRequest": "",
    "hideSkillSystem": False,
    "allowChangeCharacterName": True,
    "allowChangeCharacterDescription": True,
    "allowChangeCharacterItemValues": True,
    "allowChangeCharacterPortrait": True,
    "allowChangeCharacterNewPortrait": True,
    "allowChangeCharacterSkills": True,
    "allowUnlimitedSkillPoints": False,
    "enableAISpecificInstructionBlocks": False,
    "skills": [],
    "imageModel": "gryphon",
    "imageStyle": "colorful_fantasy_no_glitter",
    "imagePromptDetails": {},
    "imageStyleFilters": [],
    "imageStylePromptRewriting": None,
    "imageStyleCharacterPre": "",
    "imageStyleCharacterPost": "",
    "imageStyleNonCharacterPre": "",
    "imageStyleNonCharacterPost": "",
    "illustrationStyleCharacterHighPriority": "",
    "illustrationStyleCharacterLowPriority": "",
    "illustrationStyleNonCharacterHighPriority": "",
    "illustrationStyleNonCharacterLowPriority": "",
    "previewImage": "",
    "fullSizePreviewImage": "",
    "previewImageOptions": [],
    "fullSizePreviewImageOptions": [],
    "currentPreviewImageIndex": 0,
    "instructionBlocks": [],
    "loreBookEntries": [],
    "trackedItems": [],
    "possibleCharacters": [],
    "triggerEvents": [],
}

SECTION_RE = re.compile(r"^===([^=\r\n]+)===\s*$")
IW_TRACKER_ID_RE = re.compile(r"^[A-Za-z0-9]{7,9}$")
BASE62_ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"


def stable_id(seed: str, length: int = 8) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:length]


def iw_native_id(seed: str, length: int = 9) -> str:
    """Deterministic 9-char mixed-case base62 ID matching Infinite Worlds' native tracker ID format.

    Infinite Worlds preserves ^[A-Za-z0-9]{7,9}$ trackedItems[].id verbatim on blank-world JSON import,
    whereas longer or underscore-containing IDs (e.g. `ti_setup_mode`) get regenerated without remapping
    triggerEvents[] references.
    """
    digest = hashlib.sha1(seed.encode("utf-8")).digest()
    n = int.from_bytes(digest[:8], "big")
    chars: list[str] = []
    for _ in range(length):
        chars.append(BASE62_ALPHABET[n % 62])
        n //= 62
    return "".join(chars)


def slug_var(name: str) -> str:
    s = re.sub(r"[^a-zA-Z0-9]+", "_", name.strip().lower()).strip("_")
    return s or "item"


def parse_bool(val: str | None, default: bool = False) -> bool:
    if val is None or val.strip() == "":
        return default
    return val.strip().lower() in {"true", "yes", "1"}


def parse_section_file(
    path: pathlib.Path,
    allowed_sections: set[str] | None = None,
    allow_pc_prefix: bool = False,
) -> tuple[dict[str, str], dict[str, str]]:
    """Parse header `key: value` lines plus known `===section===` raw text bodies.

    Restricting recognized section delimiters to known keys ensures author-authored
    visual dividers like `=== COMBAT RULES ===` inside imported world blocks are
    preserved verbatim instead of truncating the section.
    """
    raw = path.read_text(encoding="utf-8-sig").replace("\r\n", "\n")
    headers: dict[str, str] = {}
    sections: dict[str, list[str]] = {}
    current_sec: str | None = None

    for line in raw.split("\n"):
        m = SECTION_RE.match(line)
        if m:
            candidate = m.group(1).strip()
            is_known = (
                allowed_sections is None
                or candidate in allowed_sections
                or (allow_pc_prefix and candidate.startswith("pc:"))
            )
            if is_known:
                current_sec = candidate
                sections[current_sec] = []
                continue
        if current_sec is None:
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            if ":" in line:
                k, v = line.split(":", 1)
                headers[k.strip()] = v.strip()
        else:
            sections[current_sec].append(line)

    joined: dict[str, str] = {}
    for k, lines in sections.items():
        # Strip only a single trailing blank line added by editors at EOF
        text = "\n".join(lines)
        if text.endswith("\n"):
            text = text[:-1]
        joined[k] = text
    return headers, joined


def build_world(src_dir: pathlib.Path) -> dict[str, Any]:
    world: dict[str, Any] = json.loads(json.dumps(DEFAULT_ROOT))

    # 1. Root world.json metadata
    meta_path = src_dir / "world.json"
    meta: dict[str, Any] = {}
    if meta_path.exists():
        meta = json.loads(meta_path.read_text(encoding="utf-8-sig"))
        world.update(meta)

    # Guard against common IW 2.6 import-crashing root type mismatches
    if isinstance(world.get("schemaVersion"), str):
        try:
            world["schemaVersion"] = float(world["schemaVersion"])
        except ValueError:
            world["schemaVersion"] = 2.6
    if world.get("version") is not None and not isinstance(world.get("version"), str):
        world["version"] = str(world["version"])
    if isinstance(world.get("contentWarnings"), list):
        world["contentWarnings"] = "; ".join(str(x) for x in world["contentWarnings"] if str(x).strip())
    if not isinstance(world.get("permissionsOnceShared"), dict):
        world["permissionsOnceShared"] = {"sharing": True, "editing": True}
    for cond_key in ("defeatCondition", "victoryCondition"):
        cv = world.get(cond_key)
        if isinstance(cv, str):
            world[cond_key] = (
                {"condition": cv.strip(), "text": "Your adventure ends here.\n\nGame over.", "alreadyFired": False}
                if cv.strip()
                else None
            )
    if isinstance(world.get("imagePromptDetails"), str):
        ipd_txt = world["imagePromptDetails"].strip()
        world["imagePromptDetails"] = (
            {
                "illustrClothes": "",
                "illustrSetting": ipd_txt,
                "illustrSubject": "",
                "illustrAppearance": ipd_txt,
                "illustrIsCharacter": False,
                "illustrExpressionPosition": "",
            }
            if ipd_txt
            else {}
        )
    if isinstance(world.get("imageStylePromptRewriting"), bool):
        world["imageStylePromptRewriting"] = None
    if world.get("recommendedAIModel") == "":
        world["recommendedAIModel"] = None
    if not str(world.get("imageModel") or "").strip():
        world["imageModel"] = "gryphon"
    has_custom_wrappers = any(
        str(world.get(k) or "").strip()
        for k in (
            "imageStyleCharacterPre",
            "imageStyleCharacterPost",
            "imageStyleNonCharacterPre",
            "imageStyleNonCharacterPost",
        )
    )
    has_explicit_style = "imageStyle" in meta and bool(str(meta.get("imageStyle") or "").strip())
    if not has_explicit_style:
        world["imageStyle"] = "custom" if has_custom_wrappers else "colorful_fantasy_no_glitter"
    elif not str(world.get("imageStyle") or "").strip():
        world["imageStyle"] = "custom" if has_custom_wrappers else "colorful_fantasy_no_glitter"

    # 2. Core prose & consumer fields
    core_dir = src_dir / "core"
    if core_dir.exists():
        for field in CORE_TEXT_FIELDS:
            p = core_dir / f"{field}.txt"
            if p.exists():
                world[field] = p.read_text(encoding="utf-8-sig").replace("\r\n", "\n").rstrip("\n")

    # 3. Extra Instruction Blocks
    ib_dir = src_dir / "blocks"
    ibs: list[dict[str, Any]] = []
    ib_by_name: dict[str, str] = {}
    if ib_dir.exists():
        for p in sorted(ib_dir.glob("*.txt")):
            hdr, secs = parse_section_file(p, allowed_sections={"content"})
            name = hdr.get("name", p.stem)
            bid = hdr.get("id") or stable_id(f"ib:{p.name}:{name}")
            ibs.append({"id": bid, "name": name, "content": secs.get("content", "")})
            ib_by_name[name] = bid
    if ibs or ib_dir.exists():
        world["instructionBlocks"] = ibs

    # 4. Keyword Instruction Blocks (KIBs)
    kib_dir = src_dir / "kibs"
    kibs: list[dict[str, Any]] = []
    if kib_dir.exists():
        for p in sorted(kib_dir.glob("*.txt")):
            hdr, secs = parse_section_file(p, allowed_sections={"content"})
            name = hdr.get("name", p.stem)
            kid = hdr.get("id") or stable_id(f"kib:{p.name}:{name}")
            kw_raw = hdr.get("keywords", "")
            if kw_raw.startswith("["):
                kw_list = json.loads(kw_raw)
            else:
                kw_list = [x.strip() for x in kw_raw.split(",") if x.strip()]
            kibs.append(
                {
                    "id": kid,
                    "name": name,
                    "keywords": kw_list,
                    "content": secs.get("content", ""),
                }
            )
    if kibs or kib_dir.exists():
        world["loreBookEntries"] = kibs

    # 5. Tracked Items
    ti_dir = src_dir / "trackers"
    tis: list[dict[str, Any]] = []
    ti_by_name: dict[str, dict[str, Any]] = {}
    ti_by_id: dict[str, dict[str, Any]] = {}
    if ti_dir.exists():
        for idx, p in enumerate(sorted(ti_dir.glob("*.txt"))):
            hdr, secs = parse_section_file(
                p,
                allowed_sections={
                    "initialValue",
                    "description",
                    "updateInstructions",
                    "formatExample",
                    "formatSchema",
                },
            )
            name = hdr.get("name", p.stem)
            raw_tid = hdr.get("id", "").strip()
            if raw_tid and IW_TRACKER_ID_RE.match(raw_tid):
                tid = raw_tid
            else:
                tid = iw_native_id(f"ti:{raw_tid or p.name}:{name}", 9)
            vname = hdr.get("variableName") or slug_var(name)
            drift_raw = hdr.get("driftAcknowledgedForName", "")
            drift_val = None if drift_raw in {"", "null", "None"} else drift_raw
            ti: dict[str, Any] = {
                "id": tid,
                "name": name,
                "variableName": vname,
                "dataType": hdr.get("dataType", "text"),
                "visibility": hdr.get("visibility", "everyone"),
                "autoUpdate": parse_bool(hdr.get("autoUpdate"), default=True),
                "initialValueBasedOnPC": hdr.get("initialValueBasedOnPC", "same"),
                "initialValue": secs.get("initialValue", ""),
                "description": secs.get("description", ""),
                "updateInstructions": secs.get("updateInstructions", ""),
                "formatExample": secs.get("formatExample", ""),
                "formatSchema": secs.get("formatSchema", ""),
                "enforceFormat": parse_bool(hdr.get("enforceFormat"), default=False),
                "driftAcknowledgedForName": drift_val,
                "positionInList": int(hdr["positionInList"]) if hdr.get("positionInList", "").isdigit() else idx,
            }
            tis.append(ti)
            ti_by_name[name] = ti
            ti_by_id[tid] = ti
            if raw_tid and raw_tid != tid:
                ti_by_id[raw_tid] = ti
    if tis or ti_dir.exists():
        world["trackedItems"] = tis

    # 6. Playable Characters (auto-resolves `===pc:<Tracker Name or ID>===`)
    ch_dir = src_dir / "characters"
    chars: list[dict[str, Any]] = []
    char_by_name: dict[str, str] = {}
    if ch_dir.exists():
        for p in sorted(ch_dir.glob("*.txt")):
            hdr, secs = parse_section_file(
                p,
                allowed_sections={"description", "portraitPromptDetails"},
                allow_pc_prefix=True,
            )
            name = hdr.get("name", p.stem)
            cid = hdr.get("characterId") or stable_id(f"ch:{p.name}:{name}")
            skills_raw = json.loads(hdr["skills"]) if hdr.get("skills") else None
            if isinstance(skills_raw, dict):
                skills: dict[str, Any] = skills_raw
            else:
                base_skills = skills_raw if isinstance(skills_raw, list) else (world.get("skills") or [])
                skills = {str(sk): 3 for sk in base_skills if str(sk)}
            pmeta = json.loads(hdr["portraitMeta"]) if hdr.get("portraitMeta") else {}

            ppd_sec = secs.get("portraitPromptDetails", "").strip()
            if ppd_sec.startswith("{"):
                ppd_val: dict[str, Any] = json.loads(ppd_sec)
            elif ppd_sec:
                ppd_val = {
                    "illustrClothes": "",
                    "illustrSetting": "",
                    "illustrAppearance": ppd_sec,
                    "illustrExpressionPosition": "",
                }
            elif isinstance(pmeta.get("portraitPromptDetails"), dict):
                ppd_val = pmeta["portraitPromptDetails"]
            else:
                ppd_val = {}

            pc_vals: list[dict[str, Any]] = []
            for skey, sval in secs.items():
                if skey.startswith("pc:"):
                    target_ref = skey[3:].strip()
                    matched_ti = ti_by_name.get(target_ref) or ti_by_id.get(target_ref)
                    if matched_ti is None:
                        raise ValueError(
                            f"Character {name!r} ({p.name}) references unknown tracker {target_ref!r} in `===pc:{target_ref}===`"
                        )
                    pc_vals.append(
                        {
                            "id": matched_ti["id"],
                            "name": matched_ti["name"],
                            "visibility": matched_ti["visibility"],
                            "initialValueBasedOnPC": "character",
                            "initialPCValue": sval,
                        }
                    )

            ch_obj: dict[str, Any] = {
                "characterId": cid,
                "name": name,
                "description": secs.get("description", ""),
                "skills": skills,
                "portrait": pmeta.get("portrait") if "portrait" in pmeta else None,
                "fullSizePortrait": pmeta.get("fullSizePortrait") if "fullSizePortrait" in pmeta else None,
                "portraitOptions": pmeta.get("portraitOptions", [None]),
                "fullSizePortraitOptions": pmeta.get("fullSizePortraitOptions", [None]),
                "currentPortraitIndex": pmeta.get("currentPortraitIndex", 0),
                "portraitPromptDetails": ppd_val,
                "initialTrackedItemValues": pc_vals,
            }
            chars.append(ch_obj)
            char_by_name[name] = cid
    if chars or ch_dir.exists():
        world["possibleCharacters"] = chars

    # 7. Triggers (supports both clean unescaped `.txt` and exact `.json` files)
    tr_dir = src_dir / "triggers"
    trigs: list[dict[str, Any]] = []
    if tr_dir.exists():
        tr_files = sorted(
            [p for p in tr_dir.iterdir() if p.is_file() and p.suffix.lower() in {".txt", ".json"}],
            key=lambda x: x.name,
        )
        for p in tr_files:
            if p.suffix.lower() == ".json":
                tr_loaded = json.loads(p.read_text(encoding="utf-8-sig"))

                def _remap_conds(cond_list: list[Any]) -> None:
                    for c in cond_list or []:
                        if not isinstance(c, dict):
                            continue
                        if c.get("category") == "logic" and isinstance(c.get("data"), list):
                            _remap_conds(c["data"])
                            continue
                        if c.get("type") == "triggerOnTrackedItem":
                            cd = c.get("data")
                            raw_cid = str(c.get("trackedItemID") or (cd.get("trackedItemID") if isinstance(cd, dict) else "") or "").strip()
                            mti = ti_by_id.get(raw_cid) or ti_by_name.get(raw_cid)
                            if mti:
                                if "trackedItemID" in c:
                                    c["trackedItemID"] = mti["id"]
                                if isinstance(cd, dict) and "trackedItemID" in cd:
                                    cd["trackedItemID"] = mti["id"]

                _remap_conds(tr_loaded.get("triggerConditions") or [])
                for eff in tr_loaded.get("triggerEffects") or []:
                    if isinstance(eff, dict) and eff.get("type") == "effectModifyTrackedItemDetails":
                        edata = eff.get("data")
                        if not isinstance(edata, dict):
                            edata = {}
                            eff["data"] = edata
                        raw_tid = str(eff.get("trackedItemID") or edata.get("trackedItemID") or "").strip()
                        matched_ti = ti_by_id.get(raw_tid) or ti_by_name.get(raw_tid)
                        resolved_tid = matched_ti["id"] if matched_ti else raw_tid
                        if resolved_tid:
                            eff["trackedItemID"] = resolved_tid
                            edata["trackedItemID"] = resolved_tid
                        defaults = {
                            "description": "",
                            "autoUpdate": False,
                            "overrideUpdateInstructions": False,
                            "name": matched_ti["name"] if matched_ti else "",
                            "overrideVisibility": False,
                            "overrideName": False,
                            "overrideAutoUpdate": False,
                            "overrideDescription": False,
                            "updateInstructions": "",
                            "visibility": matched_ti["visibility"] if matched_ti else "hidden",
                            "trackedItemID": resolved_tid,
                        }
                        for dk, dv in defaults.items():
                            if dk not in edata:
                                edata[dk] = dv
                    elif isinstance(eff, dict) and eff.get("type") == "effectPresentChoice":
                        edata = eff.get("data")
                        if not isinstance(edata, dict):
                            edata = {}
                            eff["data"] = edata
                        raw_tid = str(edata.get("targetTrackedItemId") or edata.get("trackedItemID") or "").strip()
                        matched_ti = ti_by_id.get(raw_tid) or ti_by_name.get(raw_tid)
                        resolved_tid = matched_ti["id"] if matched_ti else raw_tid
                        if resolved_tid:
                            edata["targetTrackedItemId"] = resolved_tid
                        edata.pop("trackedItemID", None)
                        bogus_delim = edata.pop("delimiter", None)
                        valid_delims = {"newline", "comma", "semicolon", "space", "tab"}
                        cur_vdelim = edata.get("valueDelimiter")
                        if not isinstance(cur_vdelim, str) or cur_vdelim not in valid_delims:
                            if isinstance(bogus_delim, str) and bogus_delim in valid_delims:
                                edata["valueDelimiter"] = bogus_delim
                            else:
                                edata["valueDelimiter"] = "newline"
                        if edata.get("selectionMode") not in {"single", "multi", "multiple"}:
                            edata["selectionMode"] = "single"
                        if edata["selectionMode"] == "single":
                            edata["minSelections"] = None
                            edata["maxSelections"] = None
                        else:
                            edata.setdefault("minSelections", None)
                            edata.setdefault("maxSelections", None)
                        if not isinstance(edata.get("updateMode"), str) or not str(edata.get("updateMode")).strip():
                            edata["updateMode"] = "replace"
                        edata.setdefault("path", "")
                    elif isinstance(eff, dict) and eff.get("type") == "effectRequestInput":
                        edata = eff.get("data")
                        if not isinstance(edata, dict):
                            edata = {}
                            eff["data"] = edata
                        raw_tid = str(edata.get("targetTrackedItemId") or edata.get("trackedItemID") or "").strip()
                        matched_ti = ti_by_id.get(raw_tid) or ti_by_name.get(raw_tid)
                        resolved_tid = matched_ti["id"] if matched_ti else raw_tid
                        if resolved_tid:
                            edata["targetTrackedItemId"] = resolved_tid
                        edata.pop("trackedItemID", None)
                        if edata.get("inputMode") not in {"single", "multi"}:
                            edata["inputMode"] = "single"
                        if not isinstance(edata.get("requiresInput"), bool):
                            edata["requiresInput"] = True
                        edata.setdefault("path", "")
                    elif isinstance(eff, dict) and eff.get("type") == "effectSetTrackedItemValue":
                        edata = eff.get("data")
                        raw_tid = str(eff.get("trackedItemID") or (edata.get("trackedItemID") if isinstance(edata, dict) else "") or "").strip()
                        matched_ti = ti_by_id.get(raw_tid) or ti_by_name.get(raw_tid)
                        if matched_ti:
                            if "trackedItemID" in eff:
                                eff["trackedItemID"] = matched_ti["id"]
                            if isinstance(edata, dict) and "trackedItemID" in edata:
                                edata["trackedItemID"] = matched_ti["id"]
                trigs.append(tr_loaded)
                continue
            hdr, secs = parse_section_file(p, allowed_sections={"script", "data"})
            name = hdr.get("name", p.stem)
            tid = hdr.get("id") or stable_id(f"tr:{p.name}:{name}")

            # Parse condition: `type | data`
            conds: list[dict[str, Any]] = []
            cond_spec = hdr.get("condition", "")
            if cond_spec:
                ctype, cdata_raw = (cond_spec.split("|", 1) + [""])[:2]
                ctype = ctype.strip()
                cdata_raw = cdata_raw.strip()
                cdata: Any = cdata_raw
                if ctype == "triggerOnCharacter":
                    parts = [c.strip() for c in cdata_raw.split(",") if c.strip()]
                    cdata = [char_by_name.get(c, c) for c in parts]
                conds.append(
                    {
                        "id": hdr.get("conditionId") or stable_id(f"cond:{tid}:{ctype}", 16),
                        "category": "condition",
                        "type": ctype,
                        "data": cdata,
                    }
                )

            etype = hdr.get("effectType", "effectRunScript")
            edata = secs.get("script", secs.get("data", ""))
            eff_obj: dict[str, Any] = {
                "id": hdr.get("effectId") or stable_id(f"eff:{tid}:{etype}", 16),
                "type": etype,
                "data": edata,
            }
            if hdr.get("effectName"):
                eff_obj["name"] = hdr["effectName"]

            tr_obj: dict[str, Any] = {
                "id": tid,
                "name": name,
                "advancedLogic": parse_bool(hdr.get("advancedLogic"), default=False),
                "triggerOnStartOfGame": parse_bool(hdr.get("triggerOnStartOfGame"), default=False),
                "triggerMidGame": parse_bool(hdr.get("triggerMidGame"), default=False),
                "canTriggerMoreThanOnce": parse_bool(hdr.get("canTriggerMoreThanOnce"), default=False),
                "triggerConditions": conds,
                "triggerEffects": [eff_obj],
            }
            trigs.append(tr_obj)
    if trigs or tr_dir.exists():
        world["triggerEvents"] = trigs

    return world


def main() -> int:
    src_dir = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("world/src")
    if not src_dir.exists():
        print(f"ERROR: Source directory not found: {src_dir}")
        return 2

    world = build_world(src_dir)
    if len(sys.argv) > 2:
        out_path = pathlib.Path(sys.argv[2])
    else:
        slug = slug_var(str(world.get("title", "world")))
        ver = re.sub(r"[^a-zA-Z0-9._-]+", "_", str(world.get("version", "1.0")))
        out_path = pathlib.Path("world/builds") / f"{slug}_v{ver}.json"

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_text = json.dumps(world, indent=2, ensure_ascii=False)
    out_path.write_text(out_text, encoding="utf-8")
    print(
        f"BUILT: {out_path} ({len(out_text):,} chars) | "
        f"IBs={len(world.get('instructionBlocks', []))} | KIBs={len(world.get('loreBookEntries', []))} | "
        f"TIs={len(world.get('trackedItems', []))} | Chars={len(world.get('possibleCharacters', []))} | "
        f"Triggers={len(world.get('triggerEvents', []))}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
