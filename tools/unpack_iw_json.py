#!/usr/bin/env python3
"""Infinite Worlds schemaVersion 2.6 JSON-to-Source Unpacker (Lossless).

Pure Python 3 standard library. Splits any existing Infinite Worlds JSON build
into clean, unescaped modular source files under `world/src/` so surgical edits
only touch one small plain-text file instead of a giant raw JSON blob.

Usage:
    python tools/unpack_iw_json.py world/builds/my_world.json [world/src]
"""

from __future__ import annotations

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


def safe_slug(name: str, fallback: str = "item") -> str:
    s = re.sub(r"[^a-zA-Z0-9]+", "_", (name or "").strip().lower()).strip("_")
    return (s[:48] or fallback)


def write_utf8(path: pathlib.Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def clean_managed_dir(path: pathlib.Path) -> None:
    path.mkdir(parents=True, exist_ok=True)
    for child in path.iterdir():
        if child.is_file() and child.suffix.lower() in {".txt", ".json"}:
            child.unlink()


def unpack_world(data: dict[str, Any], out_dir: pathlib.Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)

    # 1. Core text/consumer files
    core_dir = out_dir / "core"
    clean_managed_dir(core_dir)
    for field in CORE_TEXT_FIELDS:
        if field in data:
            write_utf8(core_dir / f"{field}.txt", str(data.get(field) or ""))

    # 2. Root world.json (preserves ALL remaining root keys losslessly)
    excluded = set(CORE_TEXT_FIELDS) | {
        "instructionBlocks",
        "loreBookEntries",
        "trackedItems",
        "possibleCharacters",
        "triggerEvents",
    }
    root_meta = {k: v for k, v in data.items() if k not in excluded}
    write_utf8(out_dir / "world.json", json.dumps(root_meta, indent=2, ensure_ascii=False) + "\n")

    # 3. Extra Instruction Blocks
    ib_dir = out_dir / "blocks"
    clean_managed_dir(ib_dir)
    for idx, ib in enumerate(data.get("instructionBlocks") or [], start=1):
        fname = f"{idx:02d}_{safe_slug(str(ib.get('name', 'block')), 'block')}.txt"
        body = (
            f"id: {ib.get('id', '')}\n"
            f"name: {ib.get('name', '')}\n"
            f"===content===\n"
            f"{ib.get('content') or ''}\n"
        )
        write_utf8(ib_dir / fname, body)

    # 4. Keyword Instruction Blocks
    kib_dir = out_dir / "kibs"
    clean_managed_dir(kib_dir)
    for idx, k in enumerate(data.get("loreBookEntries") or [], start=1):
        fname = f"{idx:02d}_{safe_slug(str(k.get('name', 'kib')), 'kib')}.txt"
        kw_val = k.get("keywords") or []
        kw_str = ", ".join(str(x) for x in kw_val) if isinstance(kw_val, list) else str(kw_val)
        body = (
            f"id: {k.get('id', '')}\n"
            f"name: {k.get('name', '')}\n"
            f"keywords: {kw_str}\n"
            f"===content===\n"
            f"{k.get('content') or ''}\n"
        )
        write_utf8(kib_dir / fname, body)

    # 5. Tracked Items
    ti_dir = out_dir / "trackers"
    clean_managed_dir(ti_dir)
    ti_id_to_name: dict[str, str] = {}
    for idx, ti in enumerate(data.get("trackedItems") or [], start=1):
        ti_id_to_name[str(ti.get("id", ""))] = str(ti.get("name", ""))
        fname = f"{idx:02d}_{safe_slug(str(ti.get('name', 'tracker')), 'tracker')}.txt"
        drift = "" if ti.get("driftAcknowledgedForName") is None else str(ti.get("driftAcknowledgedForName"))
        parts = [
            f"id: {ti.get('id', '')}",
            f"name: {ti.get('name', '')}",
            f"variableName: {ti.get('variableName', '')}",
            f"dataType: {ti.get('dataType', 'text')}",
            f"visibility: {ti.get('visibility', 'everyone')}",
            f"autoUpdate: {str(bool(ti.get('autoUpdate'))).lower()}",
            f"initialValueBasedOnPC: {ti.get('initialValueBasedOnPC', 'same')}",
            f"enforceFormat: {str(bool(ti.get('enforceFormat'))).lower()}",
            f"driftAcknowledgedForName: {drift}",
            f"positionInList: {ti.get('positionInList', idx - 1)}",
            "===initialValue===",
            str(ti.get("initialValue") or ""),
            "===description===",
            str(ti.get("description") or ""),
            "===updateInstructions===",
            str(ti.get("updateInstructions") or ""),
        ]
        if ti.get("formatExample"):
            parts.extend(["===formatExample===", str(ti.get("formatExample"))])
        if ti.get("formatSchema"):
            parts.extend(["===formatSchema===", str(ti.get("formatSchema"))])
        write_utf8(ti_dir / fname, "\n".join(parts) + "\n")

    # 6. Playable Characters
    ch_dir = out_dir / "characters"
    clean_managed_dir(ch_dir)
    for idx, ch in enumerate(data.get("possibleCharacters") or [], start=1):
        fname = f"{idx:02d}_{safe_slug(str(ch.get('name', 'char')), 'char')}.txt"
        pmeta = {
            "portrait": ch.get("portrait"),
            "fullSizePortrait": ch.get("fullSizePortrait"),
            "portraitOptions": ch.get("portraitOptions", []),
            "fullSizePortraitOptions": ch.get("fullSizePortraitOptions", []),
            "currentPortraitIndex": ch.get("currentPortraitIndex", 0),
        }
        ppd_raw = ch.get("portraitPromptDetails")
        ppd_str = (
            json.dumps(ppd_raw, ensure_ascii=False)
            if isinstance(ppd_raw, dict)
            else str(ppd_raw or "{}")
        )
        parts = [
            f"characterId: {ch.get('characterId', '')}",
            f"name: {ch.get('name', '')}",
            f"skills: {json.dumps(ch.get('skills', {}), ensure_ascii=False)}",
            f"portraitMeta: {json.dumps(pmeta, ensure_ascii=False)}",
            "===description===",
            str(ch.get("description") or ""),
            "===portraitPromptDetails===",
            ppd_str,
        ]
        for pv in ch.get("initialTrackedItemValues") or []:
            tname = ti_id_to_name.get(str(pv.get("id", "")), str(pv.get("name", pv.get("id", ""))))
            parts.extend([f"===pc:{tname}===", str(pv.get("initialPCValue") or "")])
        write_utf8(ch_dir / fname, "\n".join(parts) + "\n")

    # 7. Triggers (.txt for clean single script/first-action triggers, .json for multi-effect / structured triggers)
    tr_dir = out_dir / "triggers"
    clean_managed_dir(tr_dir)
    for idx, tr in enumerate(data.get("triggerEvents") or [], start=1):
        conds = tr.get("triggerConditions") or []
        effs = tr.get("triggerEffects") or []
        simple_txt = (
            len(conds) == 1
            and len(effs) == 1
            and effs[0].get("type") in {"effectRunScript", "effectChangeFirstAction"}
            and isinstance(effs[0].get("data"), str)
            and conds[0].get("type") in {"triggerOnTurn", "triggerOnPawScript", "triggerOnCharacter"}
        )
        stem = f"{idx:02d}_{safe_slug(str(tr.get('name', 'trigger')), 'trigger')}"
        if simple_txt:
            c = conds[0]
            e = effs[0]
            cdata_str = ",".join(str(x) for x in c["data"]) if isinstance(c.get("data"), list) else str(c.get("data") or "")
            parts = [
                f"id: {tr.get('id', '')}",
                f"name: {tr.get('name', '')}",
                f"advancedLogic: {str(bool(tr.get('advancedLogic'))).lower()}",
                f"triggerOnStartOfGame: {str(bool(tr.get('triggerOnStartOfGame'))).lower()}",
                f"triggerMidGame: {str(bool(tr.get('triggerMidGame'))).lower()}",
                f"canTriggerMoreThanOnce: {str(bool(tr.get('canTriggerMoreThanOnce'))).lower()}",
                f"conditionId: {c.get('id', '')}",
                f"condition: {c.get('type', '')} | {cdata_str}",
                f"effectId: {e.get('id', '')}",
                f"effectType: {e.get('type', '')}",
            ]
            if e.get("name"):
                parts.append(f"effectName: {e['name']}")
            parts.extend(["===script===", str(e.get("data") or "")])
            write_utf8(tr_dir / f"{stem}.txt", "\n".join(parts) + "\n")
        else:
            write_utf8(tr_dir / f"{stem}.json", json.dumps(tr, indent=2, ensure_ascii=False) + "\n")


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/unpack_iw_json.py <world.json> [world/src]")
        return 2
    src = pathlib.Path(sys.argv[1])
    if not src.exists():
        print(f"ERROR: File not found: {src}")
        return 2
    out_dir = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("world/src")
    data = json.loads(src.read_text(encoding="utf-8-sig"))
    unpack_world(data, out_dir)
    print(
        f"UNPACKED: {src} -> {out_dir} | "
        f"IBs={len(data.get('instructionBlocks') or [])} | KIBs={len(data.get('loreBookEntries') or [])} | "
        f"TIs={len(data.get('trackedItems') or [])} | Chars={len(data.get('possibleCharacters') or [])} | "
        f"Triggers={len(data.get('triggerEvents') or [])}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
