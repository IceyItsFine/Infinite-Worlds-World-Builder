#!/usr/bin/env python3
"""Infinite Worlds World Builder (IWWB v4) — Installed Modules Discovery & Menu Tool.

Pure Python 3 standard library. Reads `iwwb/presets/manifest.json` for all known
official presets and scans `iwwb/presets/` (including `iwwb/presets/custom/`) to
report every installed Official, Custom/Community, Unregistered, or Missing module.

Usage:
    python tools/list_modules.py
    python tools/list_modules.py --detailed
    python tools/list_modules.py --json
    python tools/list_modules.py --check
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys
from typing import Any

YAML_BLOCK_RE = re.compile(r"^\s*```yaml\r?\n(.*?)\r?\n```", re.DOTALL)
SKIP_FILES = {"catalog.md", "CONTRIBUTING.md", "README.md"}
OFFICIAL_DIRS = ("engine-core", "modules", "archetypes")


def parse_simple_yaml_card(text: str) -> dict[str, Any]:
    """Parse flat YAML key: value metadata cards without third-party PyYAML."""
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
        # Strip inline comments only outside brackets/quotes
        if val.startswith("[") and "]" in val:
            inner = val[1 : val.rfind("]")].strip()
            items = [x.strip().strip("\"'") for x in inner.split(",") if x.strip()]
            meta[key] = items
        else:
            if "  #" in val:
                val = val.split("  #", 1)[0].strip()
            if (val.startswith('"') and val.endswith('"')) or (
                val.startswith("'") and val.endswith("'")
            ):
                val = val[1:-1]
            meta[key] = val
    return meta


def default_presets_dir() -> pathlib.Path:
    script_root = pathlib.Path(__file__).resolve().parent.parent
    candidate = script_root / "iwwb" / "presets"
    if candidate.is_dir():
        return candidate
    cwd_candidate = pathlib.Path.cwd() / "iwwb" / "presets"
    return cwd_candidate


def discover_modules(presets_dir: pathlib.Path) -> dict[str, Any]:
    manifest_path = presets_dir / "manifest.json"
    if not manifest_path.is_file():
        raise FileNotFoundError(f"Manifest not found: {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8-sig"))
    official_entries: list[dict[str, Any]] = []
    manifest_files: set[str] = set()
    issues: list[str] = []

    for entry in manifest.get("modules", []):
        rel_file = str(entry.get("file", "")).replace("\\", "/")
        manifest_files.add(rel_file)
        full_path = presets_dir / rel_file
        exists = full_path.is_file()
        status = "installed" if exists else "missing"
        if not exists:
            issues.append(f"Official preset missing on disk: {rel_file} ({entry.get('id')})")
        else:
            meta = parse_simple_yaml_card(full_path.read_text(encoding="utf-8-sig"))
            file_id = meta.get("id")
            if file_id and file_id != entry.get("id"):
                issues.append(
                    f"Manifest ID mismatch for {rel_file}: manifest='{entry.get('id')}' vs file='{file_id}'"
                )
        item = dict(entry)
        item["status"] = status
        official_entries.append(item)

    custom_entries: list[dict[str, Any]] = []
    custom_dir_name = str(manifest.get("customDir", "custom"))
    custom_dir = presets_dir / custom_dir_name
    if custom_dir.is_dir():
        for path in sorted(custom_dir.rglob("*")):
            if not path.is_file():
                continue
            if path.name in SKIP_FILES or path.suffix.lower() not in (".md", ".txt"):
                continue
            rel = path.relative_to(presets_dir).as_posix()
            raw = path.read_text(encoding="utf-8-sig")
            meta = parse_simple_yaml_card(raw)
            has_card = bool(meta.get("id") and meta.get("name"))
            custom_entries.append(
                {
                    "id": meta.get("id") or path.stem,
                    "name": meta.get("name") or path.stem.replace("-", " ").replace("_", " ").title(),
                    "shortLabel": meta.get("short_label")
                    or (str(meta.get("solves", ""))[:72] if meta.get("solves") else "Raw custom module (ready for intake)"),
                    "tier": meta.get("tier") or "module",
                    "origin": "custom",
                    "file": rel,
                    "genres": meta.get("genres") if isinstance(meta.get("genres"), list) else [],
                    "tokenCost": meta.get("token_cost") or "Unset",
                    "attribution": meta.get("attribution") or "Unattributed (ask creator)",
                    "integrationMode": meta.get("integration_mode") or ("unformatted" if not has_card else "custom"),
                    "solves": meta.get("solves") or "",
                    "status": "installed" if has_card else "unformatted",
                }
            )

    unregistered_entries: list[dict[str, Any]] = []
    for sub in OFFICIAL_DIRS:
        sub_dir = presets_dir / sub
        if not sub_dir.is_dir():
            continue
        for path in sorted(sub_dir.glob("*.md")):
            if path.name in SKIP_FILES:
                continue
            rel = path.relative_to(presets_dir).as_posix()
            if rel in manifest_files:
                continue
            raw = path.read_text(encoding="utf-8-sig")
            meta = parse_simple_yaml_card(raw)
            issues.append(f"Unregistered preset file outside custom/: {rel}")
            unregistered_entries.append(
                {
                    "id": meta.get("id") or path.stem,
                    "name": meta.get("name") or path.stem,
                    "shortLabel": meta.get("short_label")
                    or (str(meta.get("solves", ""))[:72] if meta.get("solves") else "Unregistered local preset"),
                    "tier": meta.get("tier") or ("base" if sub == "engine-core" else ("archetype" if sub == "archetypes" else "module")),
                    "origin": "unregistered",
                    "file": rel,
                    "genres": meta.get("genres") if isinstance(meta.get("genres"), list) else [],
                    "tokenCost": meta.get("token_cost") or "Unset",
                    "attribution": meta.get("attribution") or "Unattributed",
                    "integrationMode": meta.get("integration_mode") or "unregistered",
                    "solves": meta.get("solves") or "",
                    "status": "unregistered",
                }
            )

    return {
        "manifestVersion": manifest.get("manifestVersion", "?"),
        "iwwbVersion": manifest.get("iwwbVersion", "4.0"),
        "iwSchemaVersion": manifest.get("iwSchemaVersion", "2.6"),
        "official": official_entries,
        "custom": custom_entries,
        "unregistered": unregistered_entries,
        "issues": issues,
    }


def format_compact(report: dict[str, Any]) -> str:
    official = report["official"]
    custom = report["custom"] + report["unregistered"]
    bases = [m for m in official if m.get("tier") == "base"]
    mods = [m for m in official if m.get("tier") == "module"]
    archs = [m for m in official if m.get("tier") == "archetype"]

    lines: list[str] = []
    lines.append(
        f"=== Installed IWWB v{report['iwwbVersion']} Modules "
        f"({len(official)} official, {len(custom)} custom) ==="
    )
    lines.append(
        f"Manifest v{report['manifestVersion']} | IW Schema {report['iwSchemaVersion']} "
        f"| Tip: ask for details on any module, or add your own!"
    )

    lines.append(f"\nEngine Core [{len(bases)}] (stock foundation — included by default):")
    for m in bases:
        flag = " [MISSING]" if m.get("status") != "installed" else ""
        lines.append(f"  - {m['name']} (`{m['id']}`) — {m.get('shortLabel', '')} [{m.get('tokenCost', '?')}]{flag}")

    lines.append(f"\nOpt-In Modules [{len(mods)}] (applied only when your premise needs them):")
    for m in mods:
        flag = " [MISSING]" if m.get("status") != "installed" else ""
        lines.append(f"  - {m['name']} (`{m['id']}`) — {m.get('shortLabel', '')} [{m.get('tokenCost', '?')}]{flag}")

    lines.append(f"\nGenre Archetypes [{len(archs)}] (turnkey starting playbooks):")
    for m in archs:
        flag = " [MISSING]" if m.get("status") != "installed" else ""
        lines.append(f"  - {m['name']} (`{m['id']}`) — {m.get('shortLabel', '')} [{m.get('tokenCost', '?')}]{flag}")

    lines.append(f"\nCustom / Community Installed [{len(custom)}]:")
    if not custom:
        lines.append(
            "  (None installed yet — drop .md/.txt files in iwwb/presets/custom/ "
            "or paste a custom module in chat to add it with attribution!)"
        )
    else:
        for m in custom:
            mode_tag = m.get("integrationMode", "custom")
            lines.append(
                f"  - {m['name']} (`{m['id']}`) — {m.get('shortLabel', '')} "
                f"[{m.get('tokenCost', '?')} | {mode_tag} | By: {m.get('attribution', 'Unattributed')}]"
            )

    if report["issues"]:
        lines.append(f"\nManifest / Discovery Warnings ({len(report['issues'])}):")
        for issue in report["issues"]:
            lines.append(f"  [WARN] {issue}")

    return "\n".join(lines)


def format_detailed(report: dict[str, Any]) -> str:
    lines: list[str] = [format_compact(report), "\n--- Detailed Attribution & File Paths ---"]
    for group_name, items in (
        ("Official Presets", report["official"]),
        ("Custom / Community Presets", report["custom"]),
        ("Unregistered Local Presets", report["unregistered"]),
    ):
        if not items:
            continue
        lines.append(f"\n[{group_name}]")
        for m in items:
            lines.append(
                f"  * {m['id']} ({m.get('tier', '?')}) -> iwwb/presets/{m['file']}\n"
                f"    Name       : {m['name']}\n"
                f"    Token Cost : {m.get('tokenCost', '?')} | Status: {m.get('status', '?')}\n"
                f"    Attribution: {m.get('attribution', 'Unattributed')}\n"
                f"    Solves     : {m.get('solves', '')}"
            )
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="List installed IWWB v4 official and custom modules.")
    parser.add_argument("presets_dir", nargs="?", default=None, help="Path to iwwb/presets directory")
    parser.add_argument("--detailed", action="store_true", help="Show file paths, full attribution, and solves text")
    parser.add_argument("--json", action="store_true", dest="as_json", help="Emit JSON output")
    parser.add_argument("--check", action="store_true", help="Exit with code 1 if any manifest/file sync issue is found")
    args = parser.parse_args()

    presets_dir = pathlib.Path(args.presets_dir) if args.presets_dir else default_presets_dir()
    try:
        report = discover_modules(presets_dir)
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2

    if args.as_json:
        print(json.dumps(report, indent=2, ensure_ascii=False))
    elif args.detailed:
        print(format_detailed(report))
    else:
        print(format_compact(report))

    if args.check and report["issues"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
