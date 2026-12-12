#!/usr/bin/env python3
"""Deterministic GUI Copy-Paste Installation Guide Exporter.

Pure Python 3 standard library. Reads a validated Infinite Worlds
schemaVersion 2.6 JSON file and writes a clean, editor-ordered Markdown
installation guide for creators who prefer manual GUI setup over JSON import.

Usage:
    python tools/export_gui_guide.py world/builds/my_world_v1.json [output.md]
"""

from __future__ import annotations

import json
import pathlib
import sys
from typing import Any


def fence_block(content: str, lang: str = "text") -> str:
    text = "" if content is None else str(content)
    # Choose a fence longer than any backtick run inside text
    fence = "````" if "```" in text else "```"
    return f"{fence}{lang}\n{text}\n{fence}"


def export_gui_guide(data: dict[str, Any]) -> str:
    out: list[str] = []
    title = data.get("title", "Untitled World")
    out.append(f"# GUI Installation Guide — {title}")
    out.append("")
    out.append(
        "> Generated deterministically from the canonical `schemaVersion: 2.6` JSON build. "
        "Paste each block verbatim into the matching Infinite Worlds web editor field."
    )
    out.append("")

    # 1. Core Setup & Public Fields
    out.append("## 1. Core World Setup & Storefront Fields")
    for label, key in [
        ("Title", "title"),
        ("Description (Storefront)", "description"),
        ("Background Story", "background"),
        ("First Action (Fallback)", "firstInput"),
        ("Objective", "objective"),
        ("Author Style", "authorStyle"),
        ("Design Notes (0-Token Editor Notes & Credits)", "designNotes"),
        ("Recommended AI Model", "recommendedAIModel"),
    ]:
        val = data.get(key)
        if val:
            out.append(f"### {label}")
            out.append(fence_block(str(val)))
            out.append("")

    for label, key in [
        ("Victory Condition", "victoryCondition"),
        ("Defeat Condition", "defeatCondition"),
    ]:
        val = data.get(key)
        if isinstance(val, dict):
            cond = str(val.get("condition") or "").strip()
            txt = str(val.get("text") or "").strip()
            if cond or txt:
                out.append(f"### {label}")
                if cond:
                    out.append("**Condition:**")
                    out.append(fence_block(cond))
                if txt:
                    out.append("**Ending Text:**")
                    out.append(fence_block(txt))
                out.append("")
        elif val:
            out.append(f"### {label}")
            out.append(fence_block(str(val)))
            out.append("")

    # Native Skill Suppression, Visual & Platform Flags
    out.append("### Platform & Visual Flags")
    out.append(f"- `hideSkillSystem`: `{data.get('hideSkillSystem')}`")
    out.append(f"- `allowChangeCharacterSkills`: `{data.get('allowChangeCharacterSkills')}`")
    out.append(f"- `enableAISpecificInstructionBlocks`: `{data.get('enableAISpecificInstructionBlocks')}`")
    out.append(f"- `skills`: `{json.dumps(data.get('skills', []))}`")
    out.append(f"- `imageModel`: `{data.get('imageModel', '')}`")
    out.append(f"- `imageStyle`: `{data.get('imageStyle', '')}`")
    out.append("")

    ipd = data.get("imagePromptDetails")
    if isinstance(ipd, dict) and any(str(v or "").strip() for v in ipd.values()):
        out.append("### Cover Image Prompt Details (`imagePromptDetails`)")
        out.append(fence_block(json.dumps(ipd, indent=2, ensure_ascii=False), lang="json"))
        out.append("")

    # 2. Main Instructions & Extra Instruction Blocks
    out.append("## 2. Main Instructions & Extra Instruction Blocks")
    out.append("### Main Instructions")
    out.append(fence_block(str(data.get("instructions") or "")))
    out.append("")

    for idx, ib in enumerate(data.get("instructionBlocks") or [], start=1):
        out.append(f"### Extra Instruction Block {idx}: {ib.get('name', 'Unnamed')} (`id: {ib.get('id', '')}`)")
        out.append(fence_block(str(ib.get("content") or "")))
        out.append("")

    # 3. Keyword Instruction Blocks
    kibs = data.get("loreBookEntries") or []
    out.append(f"## 3. Keyword Instruction Blocks ({len(kibs)})")
    for idx, kib in enumerate(kibs, start=1):
        out.append(f"### KIB {idx}: {kib.get('name', 'Unnamed')} (`id: {kib.get('id', '')}`)")
        raw_kws = kib.get("keywords")
        kw_str = ", ".join(str(k) for k in raw_kws) if isinstance(raw_kws, list) else str(raw_kws or "")
        out.append(f"**Keywords (literal text only):** `{kw_str}`")
        out.append(fence_block(str(kib.get("content") or "")))
        out.append("")

    # 4. Tracked Items
    tis = data.get("trackedItems") or []
    out.append(f"## 4. Tracked Items ({len(tis)})")
    for idx, ti in enumerate(tis, start=1):
        out.append(f"### Tracked Item {idx}: {ti.get('name', 'Unnamed')}")
        out.append(
            f"- **Variable Name:** `{ti.get('variableName', '')}` | **Data Type:** `{ti.get('dataType', '')}` | "
            f"**Visibility:** `{ti.get('visibility', '')}` | **Auto-Update:** `{ti.get('autoUpdate')}` | "
            f"**Initialize From:** `{ti.get('initialValueBasedOnPC', '')}`"
        )
        if ti.get("initialValue"):
            lang = "yaml" if ti.get("dataType") == "yaml" else "text"
            out.append("**Initial Value:**")
            out.append(fence_block(str(ti.get("initialValue")), lang=lang))
        if ti.get("description"):
            out.append("**Description:**")
            out.append(fence_block(str(ti.get("description"))))
        if ti.get("updateInstructions"):
            out.append("**Update Instructions:**")
            out.append(fence_block(str(ti.get("updateInstructions"))))
        if ti.get("formatExample"):
            out.append("**Format Example:**")
            out.append(fence_block(str(ti.get("formatExample"))))
        out.append("")

    # 5. Playable Characters
    chars = data.get("possibleCharacters") or []
    out.append(f"## 5. Playable Characters ({len(chars)})")
    for idx, ch in enumerate(chars, start=1):
        out.append(f"### Character {idx}: {ch.get('name', 'Unnamed')} (`characterId: {ch.get('characterId', '')}`)")
        if ch.get("description"):
            out.append("**ABOUT (`description`):**")
            out.append(fence_block(str(ch.get("description"))))
        ppd = ch.get("portraitPromptDetails")
        if isinstance(ppd, dict) and any(str(v or "").strip() for v in ppd.values()):
            out.append("**Portrait Prompt Details:**")
            out.append(fence_block(json.dumps(ppd, indent=2, ensure_ascii=False), lang="json"))
        elif isinstance(ppd, str) and ppd.strip():
            out.append("**Portrait Prompt Details:**")
            out.append(fence_block(ppd))
        pc_vals = ch.get("initialTrackedItemValues") or []
        if pc_vals:
            out.append("**Character-Specific Tracked Item Values:**")
            for pv in pc_vals:
                out.append(f"- **{pv.get('name', pv.get('id'))}:**")
                out.append(fence_block(str(pv.get("initialPCValue") or "")))
        out.append("")

    # 6. Specialist Instructions
    out.append("## 6. Specialist Instructions")
    for label, key in [
        ("Evaluation Instructions (`evaluationRequest`)", "evaluationRequest"),
        ("Description Instructions (`descriptionRequest`)", "descriptionRequest"),
        ("Summarisation Instructions (`summaryRequest`)", "summaryRequest"),
    ]:
        val = data.get(key)
        if val:
            out.append(f"### {label}")
            out.append(fence_block(str(val)))
            out.append("")

    # 7. Triggers
    trigs = data.get("triggerEvents") or []
    out.append(f"## 7. Trigger Events ({len(trigs)}) — Enter in Exact Order")
    for idx, tr in enumerate(trigs, start=1):
        out.append(f"### Trigger {idx}: {tr.get('name', 'Unnamed')}")
        out.append(
            f"- **Start of Game:** `{tr.get('triggerOnStartOfGame')}` | "
            f"**Mid-Game:** `{tr.get('triggerMidGame')}` | "
            f"**Repeatable:** `{tr.get('canTriggerMoreThanOnce')}` | "
            f"**Advanced Logic:** `{tr.get('advancedLogic')}`"
        )
        out.append("**Conditions:**")
        for c in tr.get("triggerConditions") or []:
            out.append(f"- `{c.get('type')}`: `{json.dumps(c.get('data'))}`")
        out.append("**Effects:**")
        for e in tr.get("triggerEffects") or []:
            etype = e.get("type")
            edata = e.get("data")
            out.append(f"- `{etype}`:")
            if isinstance(edata, str):
                out.append(fence_block(edata))
            else:
                out.append(fence_block(json.dumps(edata, indent=2), lang="json"))
        out.append("")

    return "\n".join(out)


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/export_gui_guide.py <path/to/world.json> [output.md]")
        return 2

    src = pathlib.Path(sys.argv[1])
    if not src.exists():
        print(f"ERROR: File not found: {src}")
        return 2

    data = json.loads(src.read_text(encoding="utf-8-sig"))
    md = export_gui_guide(data)
    dst = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else src.with_name(src.stem + "_GUI_Guide.md")
    dst.write_text(md, encoding="utf-8")
    print(f"GUI Installation Guide written to: {dst} ({len(md)} chars)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
