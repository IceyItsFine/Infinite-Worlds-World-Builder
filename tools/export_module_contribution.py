#!/usr/bin/env python3
"""Infinite Worlds World Builder (IWWB v4) — Module Contribution File Exporter.

Pure Python 3 standard library. Validates a custom module file (YAML metadata card,
attribution, balanced Markdown fences, manifest ID collision check, and IW 2.6
hazard advisories) and writes a self-contained, drop-in Module Contribution File
to `world/contributions/<id>-contribution.md`.

The exported file works TWO ways:
  1. Drop-in install: another IWWB user can copy it directly into `iwwb/presets/custom/`.
  2. Maintainer submission: includes a clean Submission Card footer with attribution,
     integration mode, evidence tier, and copy-ready `manifest.json` + `catalog.md` entries.

Usage:
    python tools/export_module_contribution.py iwwb/presets/custom/my-module.md
    python tools/export_module_contribution.py iwwb/presets/custom/my-module.md --evidence sandbox --notes "Tested in 12-turn fantasy run"
    python tools/export_module_contribution.py iwwb/presets/custom/my-module.md --out world/contributions/custom-name.md
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import pathlib
import re
import sys
from typing import Any

YAML_BLOCK_RE = re.compile(r"^\s*```yaml\r?\n(.*?)\r?\n```", re.DOTALL)
FOOTER_MARKER = "<!-- IWWB-CONTRIBUTION-FOOTER-START -->"
REQUIRED_KEYS = (
    "id",
    "name",
    "tier",
    "genres",
    "solves",
    "when_to_apply",
    "when_to_skip",
    "token_cost",
    "iw_schema_version",
    "attribution",
)
VALID_TIERS = {"base", "module", "archetype"}
EVIDENCE_LABELS = {
    "static": "Static validation only (not yet Sandbox or live-play tested)",
    "sandbox": "IW PawScript Sandbox checked (not yet live-play verified)",
    "live": "Observed in live Infinite Worlds play",
}
TIER_DIR_MAP = {
    "base": "engine-core",
    "module": "modules",
    "archetype": "archetypes",
}


def parse_simple_yaml_card(text: str) -> dict[str, Any]:
    m = YAML_BLOCK_RE.match(text)
    if not m:
        return {}
    meta: dict[str, Any] = {}
    for raw_line in m.group(1).splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or ":" not in line:
            continue
        key, val = line.split(":", 1)
        key = key.strip()
        val = val.strip()
        if val.startswith("[") and "]" in val:
            inner = val[1 : val.rfind("]")].strip()
            meta[key] = [x.strip().strip("\"'") for x in inner.split(",") if x.strip()]
        else:
            if "  #" in val:
                val = val.split("  #", 1)[0].strip()
            if (val.startswith('"') and val.endswith('"')) or (
                val.startswith("'") and val.endswith("'")
            ):
                val = val[1:-1]
            meta[key] = val
    return meta


def strip_existing_footer(text: str) -> str:
    idx = text.find(FOOTER_MARKER)
    if idx != -1:
        return text[:idx].rstrip() + "\n"
    return text.rstrip() + "\n"


def validate_module(
    raw_body: str,
    meta: dict[str, Any],
    official_ids: set[str],
    allow_override: bool,
) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []

    if not meta:
        errors.append("Missing top ```yaml ... ``` metadata card.")
        return errors, warnings

    for key in REQUIRED_KEYS:
        val = meta.get(key)
        if val is None or (isinstance(val, str) and not val.strip()) or (isinstance(val, list) and not val):
            errors.append(f"Missing or empty required YAML metadata key: '{key}'")

    mod_id = str(meta.get("id", "")).strip()
    if mod_id and not re.match(r"^[a-z0-9][a-z0-9-]*$", mod_id):
        errors.append(f"Module id '{mod_id}' should be lowercase kebab-case (a-z, 0-9, hyphens).")

    tier = str(meta.get("tier", "")).strip()
    if tier and tier not in VALID_TIERS:
        errors.append(f"Invalid tier '{tier}'; must be one of: base, module, archetype.")

    attr = str(meta.get("attribution", "")).strip()
    if attr and ("your name" in attr.lower() or "placeholder" in attr.lower() or attr.lower() in ("tbd", "todo", "none")):
        errors.append(f"Attribution looks like an unfilled placeholder: '{attr}'. Add the creator name/handle or 'Original'.")

    if mod_id and mod_id in official_ids and not allow_override:
        errors.append(
            f"Module id '{mod_id}' collides with an official preset in iwwb/presets/manifest.json. "
            "Use a unique custom id or pass --allow-override if proposing a revision."
        )

    fences = len(re.findall(r"(?m)^```", raw_body))
    if fences % 2 != 0:
        errors.append(f"Unbalanced Markdown code fences ({fences} fence markers found).")

    if not meta.get("integration_mode"):
        warnings.append(
            "Optional 'integration_mode:' key not set (recommended: 'harmonized' or 'preserve_as_is'). Defaulting to 'harmonized' in submission card."
        )
    if not meta.get("short_label"):
        warnings.append("Optional 'short_label:' key not set; using truncated 'solves' text for manifest snippet.")

    # Advisory IW 2.6 hazard checks on module body
    if re.search(r"(?im)^\s*(?:name:\s*|##\s+.*?`)(?:True|False|Null)\b", raw_body):
        warnings.append(
            "Detected a possible Tracked Item display name starting with True/False/Null — IW drops AI updates on such names."
        )

    paw_blocks = re.findall(r"<<[\s\S]*?>>", raw_body) + re.findall(
        r"```(?:pawscript|text|script)\r?\n([\s\S]*?)```", raw_body, re.IGNORECASE
    )
    for snippet in paw_blocks:
        if "==" in snippet:
            warnings.append("Detected '==' inside a PawScript/script snippet — PawScript uses single '=' equality.")
            break
    for snippet in paw_blocks:
        if ".remove(" in snippet and "count()" not in snippet:
            warnings.append(
                "Detected '.remove(' in a PawScript snippet without a visible '.count()' guard — verify empty-list safety."
            )
            break

    return errors, warnings


def build_submission_footer(
    meta: dict[str, Any],
    evidence: str,
    notes: str,
    warnings: list[str],
) -> str:
    mod_id = str(meta["id"]).strip()
    name = str(meta["name"]).strip()
    tier = str(meta["tier"]).strip()
    genres = meta.get("genres") if isinstance(meta.get("genres"), list) else [str(meta.get("genres", "universal"))]
    token_cost = str(meta.get("token_cost", "Low")).strip()
    attribution = str(meta["attribution"]).strip()
    solves = str(meta["solves"]).strip()
    when_apply = str(meta["when_to_apply"]).strip()
    when_skip = str(meta["when_to_skip"]).strip()
    integration_mode = str(meta.get("integration_mode") or "harmonized").strip()
    short_label = str(meta.get("short_label") or (solves[:68].rstrip() + ("..." if len(solves) > 68 else ""))).strip()
    requires = meta.get("requires") if isinstance(meta.get("requires"), list) else []
    conflicts = meta.get("conflicts_with") if isinstance(meta.get("conflicts_with"), list) else []
    pairs = meta.get("pairs_well_with") if isinstance(meta.get("pairs_well_with"), list) else []

    suggested_subdir = TIER_DIR_MAP.get(tier, "modules")
    suggested_slug = re.sub(r"^(?:core|mod|arch)-", "", mod_id) + ".md"
    suggested_rel_file = f"{suggested_subdir}/{suggested_slug}"

    manifest_entry = {
        "id": mod_id,
        "name": name,
        "shortLabel": short_label,
        "tier": tier,
        "origin": "official",
        "file": suggested_rel_file,
        "genres": genres,
        "tokenCost": token_cost,
        "requires": requires,
        "conflictsWith": conflicts,
        "pairsWellWith": pairs,
        "attribution": attribution,
        "solves": solves,
    }

    genres_md = ", ".join(f"`{g}`" for g in genres)
    if tier == "archetype":
        catalog_row = f"| `{mod_id}` | `{suggested_rel_file}` | {short_label} | {token_cost} |"
    elif tier == "base":
        catalog_row = f"| `{mod_id}` | `{suggested_rel_file}` | {genres_md} | {token_cost} | {solves} | {when_skip} |"
    else:
        catalog_row = (
            f"| `{mod_id}` | `{suggested_rel_file}` | {genres_md} | {token_cost} | {solves} | {when_apply} | {when_skip} |"
        )

    today = dt.date.today().isoformat()
    warn_line = f"`0` errors, `{len(warnings)}` warning(s)"
    notes_clean = notes.strip() if notes and notes.strip() else "None provided."
    evidence_desc = EVIDENCE_LABELS.get(evidence, EVIDENCE_LABELS["static"])

    lines = [
        "",
        FOOTER_MARKER,
        "",
        "---",
        "",
        "## Module Contribution Submission Card",
        "",
        "> **How to Share or Install This File:**",
        "> - **For Other Creators (Instant Install):** Drop this file directly into `iwwb/presets/custom/` in any `IWWB v4` workspace — it will appear automatically in your Installed Modules Menu with attribution preserved.",
        "> - **For Community Contribution:** Share this file with the IWWB maintainer or the Infinite Worlds community to propose adding it to the official preset library.",
        "",
        "| Field | Value |",
        "| :--- | :--- |",
        f"| **Module ID** | `{mod_id}` |",
        f"| **Module Name** | {name} |",
        f"| **Tier** | `{tier}` |",
        f"| **Integration Mode** | `{integration_mode}` |",
        f"| **Attribution** | {attribution} |",
        f"| **Evidence / Test Tier** | {evidence_desc} |",
        f"| **Static Export Check** | {warn_line} |",
        f"| **Exported Date** | `{today}` |",
        f"| **Contributor Notes** | {notes_clean} |",
    ]

    if warnings:
        lines.append("")
        lines.append("### Static Advisories to Review Before Official Merge")
        for w in warnings:
            lines.append(f"- {w}")

    lines.extend(
        [
            "",
            "### Ready-to-Merge `iwwb/presets/manifest.json` Entry",
            "",
            "```json",
            json.dumps(manifest_entry, indent=2, ensure_ascii=False),
            "```",
            "",
            "### Ready-to-Merge `iwwb/presets/catalog.md` Row",
            "",
            "```markdown",
            catalog_row,
            "```",
            "",
        ]
    )
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate and export a shareable IWWB v4 Module Contribution File.")
    parser.add_argument("source", help="Path to the custom module Markdown file (e.g. iwwb/presets/custom/my-mod.md)")
    parser.add_argument("--out", default=None, help="Output path (default: world/contributions/<id>-contribution.md)")
    parser.add_argument(
        "--evidence",
        choices=("static", "sandbox", "live"),
        default="static",
        help="Honest 3-tier evidence status for this module",
    )
    parser.add_argument("--notes", default="", help="Optional contributor notes or changelog context")
    parser.add_argument(
        "--allow-override",
        action="store_true",
        help="Allow exporting a module whose id matches an existing official preset (for proposing revisions)",
    )
    args = parser.parse_args()

    src_path = pathlib.Path(args.source)
    if not src_path.is_file():
        print(f"ERROR: Module file not found: {src_path}", file=sys.stderr)
        return 2

    workspace_root = pathlib.Path(__file__).resolve().parent.parent
    manifest_path = workspace_root / "iwwb" / "presets" / "manifest.json"
    official_ids: set[str] = set()
    if manifest_path.is_file():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8-sig"))
        official_ids = {str(m.get("id", "")).strip() for m in manifest.get("modules", [])}

    raw_text = src_path.read_text(encoding="utf-8-sig")
    clean_body = strip_existing_footer(raw_text)
    meta = parse_simple_yaml_card(clean_body)
    errors, warnings = validate_module(clean_body, meta, official_ids, args.allow_override)

    print(f"=== IWWB v4 Module Contribution Check: {src_path} ===")
    for e in errors:
        print(f"  [ERR]  {e}")
    for w in warnings:
        print(f"  [WARN] {w}")

    if errors:
        print(f"\nEXPORT BLOCKED: Fix {len(errors)} error(s) above before exporting.")
        return 1

    mod_id = str(meta["id"]).strip()
    if args.out:
        out_path = pathlib.Path(args.out)
    else:
        out_path = workspace_root / "world" / "contributions" / f"{mod_id}-contribution.md"

    out_path.parent.mkdir(parents=True, exist_ok=True)
    footer = build_submission_footer(meta, args.evidence, args.notes, warnings)
    out_path.write_text(clean_body + footer, encoding="utf-8")

    print(f"\nEXPORT SUCCEEDED: {out_path}")
    print(f"  Validation : 0 errors, {len(warnings)} warning(s)")
    print(f"  Attribution: {meta['attribution']}")
    print(f"  Mode       : {meta.get('integration_mode', 'harmonized')}")
    print(f"  Evidence   : {EVIDENCE_LABELS[args.evidence]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
