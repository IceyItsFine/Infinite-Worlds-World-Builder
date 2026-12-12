#!/usr/bin/env python3
"""Infinite Worlds JSON Architectural Inspector (Existing-World Onboarding Helper).

Pure Python 3 standard library. Reads any Infinite Worlds JSON export and prints
a compact architectural manifest (root flags, Instruction Blocks with word counts,
Tracked Items with type/visibility/sizes, KIBs with keyword counts, Characters,
Specialist Consumers, and Triggers) so an agent or creator can understand an
imported world in seconds without brute-reading raw multi-hundred-KB JSON.

Usage:
    python tools/inspect_world.py world/builds/imported_world.json
    python tools/inspect_world.py world/builds/imported_world.json --dump-ib "Combat Block"
"""

from __future__ import annotations

import json
import pathlib
import re
import sys
from typing import Any

PAWSCRIPT_RE = re.compile(r"<<[\s\S]*?>>")


def wc_noexpr(text: str) -> int:
    return len(re.findall(r"\S+", PAWSCRIPT_RE.sub("", text or "")))


def inspect_world(data: dict[str, Any]) -> str:
    lines: list[str] = []
    title = data.get("title", "(untitled)")
    lines.append(f"=== Infinite Worlds Architectural Manifest: {title} ===")
    lines.append(
        f"schemaVersion: {data.get('schemaVersion', '?')} | version: {data.get('version', '?')} | "
        f"recommendedAIModel: {data.get('recommendedAIModel', '(unset)')}"
    )
    lines.append(
        f"hideSkillSystem: {data.get('hideSkillSystem')} | "
        f"allowChangeCharacterSkills: {data.get('allowChangeCharacterSkills')} | "
        f"enableAISpecificInstructionBlocks: {data.get('enableAISpecificInstructionBlocks')}"
    )

    img_model = str(data.get("imageModel") or "").strip()
    img_style = str(data.get("imageStyle") or "").strip()
    c_pre = str(data.get("imageStyleCharacterPre") or "").strip()
    c_post = str(data.get("imageStyleCharacterPost") or "").strip()
    nc_pre = str(data.get("imageStyleNonCharacterPre") or "").strip()
    nc_post = str(data.get("imageStyleNonCharacterPost") or "").strip()
    has_wrappers = bool(c_pre or c_post or nc_pre or nc_post)
    is_custom_style = img_style.lower() == "custom" or img_style.lower().startswith("user_")
    if img_model.lower() == "gryphon" and is_custom_style and has_wrappers:
        style_status = "CUSTOM GRYPHON ACTIVE"
    elif is_custom_style and has_wrappers:
        style_status = f"CUSTOM STYLE (model={img_model or 'unset'})"
    elif img_model.lower() != "gryphon":
        style_status = f"NON-GRYPHON / STOCK ({img_model or 'unset'} / {img_style or 'unset'})"
    else:
        style_status = f"STOCK PRESET ({img_style or 'unset'})"
    lines.append("\n--- Visual / Image Style ---")
    lines.append(f"  imageModel: {img_model or '(empty)'} | imageStyle: {img_style or '(empty)'} | status: {style_status}")
    lines.append(
        f"  wrappers  : CharPre={len(c_pre)}c, CharPost={len(c_post)}c, "
        f"NonCharPre={len(nc_pre)}c, NonCharPost={len(nc_post)}c"
    )
    hp_c = str(data.get("illustrationStyleCharacterHighPriority") or "").strip()
    hp_nc = str(data.get("illustrationStyleNonCharacterHighPriority") or "").strip()
    if hp_c or hp_nc:
        lines.append(f"  highPrio  : Char='{hp_c}' | NonChar='{hp_nc}' (verify these match the world's genre!)")

    lines.append("\n--- Core Text & Specialist Consumers (WC_NoExpr) ---")
    for key in ("description", "background", "firstInput", "authorStyle", "instructions", "evaluationRequest", "descriptionRequest", "summaryRequest"):
        val = str(data.get(key) or "")
        lines.append(f"  {key:<20} : {wc_noexpr(val):>5}w ({len(val):>6} chars)")

    ibs = data.get("instructionBlocks") or []
    lines.append(f"\n--- Extra Instruction Blocks ({len(ibs)}) ---")
    for i, b in enumerate(ibs, start=1):
        c = str(b.get("content") or "")
        lines.append(f"  {i:>2}. [{b.get('id', '')}] {b.get('name', '(unnamed)')} — {wc_noexpr(c)}w ({len(c)} chars)")

    tis = data.get("trackedItems") or []
    lines.append(f"\n--- Tracked Items ({len(tis)}) ---")
    for i, ti in enumerate(tis, start=1):
        iv = str(ti.get("initialValue") or "")
        up = str(ti.get("updateInstructions") or "")
        lines.append(
            f"  {i:>2}. [{ti.get('id', '')}] {ti.get('name', '')} (${ti.get('variableName', '')}) | "
            f"{ti.get('dataType', '?')} | {ti.get('visibility', '?')} | auto={ti.get('autoUpdate')} | "
            f"init={len(iv)}c | upd={wc_noexpr(up)}w"
        )

    kibs = data.get("loreBookEntries") or []
    lines.append(f"\n--- Keyword Instruction Blocks ({len(kibs)}) ---")
    for i, k in enumerate(kibs, start=1):
        kw_val = k.get("keywords") or []
        kws = [str(x).strip() for x in kw_val if str(x).strip()] if isinstance(kw_val, list) else [x.strip() for x in str(kw_val).split(",") if x.strip()]
        c = str(k.get("content") or "")
        sample = ", ".join(kws[:4]) + ("..." if len(kws) > 4 else "")
        lines.append(f"  {i:>2}. [{k.get('id', '')}] {k.get('name', '')} — {wc_noexpr(c)}w | {len(kws)} kw ({sample})")

    chars = data.get("possibleCharacters") or []
    lines.append(f"\n--- Playable Characters ({len(chars)}) ---")
    for i, ch in enumerate(chars, start=1):
        pcv = ch.get("initialTrackedItemValues") or []
        lines.append(
            f"  {i:>2}. [{ch.get('characterId', '')}] {ch.get('name', '')} | "
            f"ABOUT={wc_noexpr(str(ch.get('description') or ''))}w | pcValues={len(pcv)}"
        )

    trigs = data.get("triggerEvents") or []
    lines.append(f"\n--- Trigger Events ({len(trigs)}) ---")
    for i, tr in enumerate(trigs, start=1):
        conds = ",".join(str(c.get("type", "?")) for c in (tr.get("triggerConditions") or []))
        effs = ",".join(str(e.get("type", "?")) for e in (tr.get("triggerEffects") or []))
        lines.append(
            f"  {i:>2}. [{tr.get('id', '')}] {tr.get('name', '')} | start={tr.get('triggerOnStartOfGame')} "
            f"repeat={tr.get('canTriggerMoreThanOnce')} | IF({conds}) -> DO({effs})"
        )

    return "\n".join(lines)


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/inspect_world.py <world.json> [--dump-ib <name> | --dump-ti <name>]")
        return 2
    target = pathlib.Path(sys.argv[1])
    if not target.exists():
        print(f"ERROR: File not found: {target}")
        return 2
    data = json.loads(target.read_text(encoding="utf-8-sig"))

    if len(sys.argv) >= 4 and sys.argv[2] == "--dump-ib":
        needle = sys.argv[3].lower()
        for b in data.get("instructionBlocks") or []:
            if needle in str(b.get("name", "")).lower():
                print(f"=== IB: {b.get('name')} ({b.get('id')}) ===\n{b.get('content', '')}\n")
        return 0

    if len(sys.argv) >= 4 and sys.argv[2] == "--dump-ti":
        needle = sys.argv[3].lower()
        for ti in data.get("trackedItems") or []:
            if needle in str(ti.get("name", "")).lower():
                print(json.dumps(ti, indent=2, ensure_ascii=False))
        return 0

    print(inspect_world(data))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
