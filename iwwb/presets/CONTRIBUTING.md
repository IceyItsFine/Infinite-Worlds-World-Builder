# Contributing & Customizing IWWB `v4` Presets

IWWB's preset library (`iwwb/presets/`) is intentionally modular so creators and community members can add, remix, or swap presets without touching the workflow engine.

---

## 1. Where to Put New Presets & How Discovery Works

- **`iwwb/presets/manifest.json`:** Machine-readable manifest of all **26 official stock presets** (`engine-core/`, `modules/`, `archetypes/`). Run `tools/list_modules.py` (or `tools/list_modules.ps1`) anytime to view your live **Installed Modules Menu** (Official + Custom/Community).
- **`iwwb/presets/custom/` (Recommended for User & Community Modules):** Drop any custom or shared `.md` / `.txt` module here! It is auto-discovered by `tools/list_modules` without modifying stock folders, so future IWWB updates never overwrite your custom modules.
- **Official Stock Folders (For Maintainer Merges):**
  - **`iwwb/presets/engine-core/`** (`tier: base`): Universal Infinite Worlds `2.6` plumbing meant for almost every world.
  - **`iwwb/presets/modules/`** (`tier: module`): Opt-in mechanical, narrative, world-sim, or visual systems for specific genres or playstyles.
  - **`iwwb/presets/archetypes/`** (`tier: archetype`): Genre recipes that combine a curated subset of `base` + `module` IDs for fast Light/Medium blueprinting.

*(Need guided intake—including choosing between **Adapt & Harmonize** vs. **Keep As-Is (Bare-Minimum Compatibility Shim)** and exporting a shareable contribution file? See `iwwb/workflow/05-custom-modules-and-contributions.md`.)*

---

## 2. Required Preset Metadata Card (Top of Every Preset File)

Start every preset Markdown file with this exact YAML metadata block so any AI agent (and future tooling) can select it accurately without bloating unrelated worlds:

```yaml
id: mod-my-custom-system            # Unique lowercase kebab-case ID (core-*, mod-*, or arch-*)
name: Human-Readable Preset Name
short_label: Crisp 3-6 word menu tagline for the Installed Modules Menu
tier: module                        # base | module | archetype
integration_mode: harmonized        # harmonized (fits IWWB presets) | preserve_as_is (bare-min shim only)
genres: [fantasy, survival]         # Use [universal] or specific genre tags
solves: One-sentence description of the exact Infinite Worlds problem this fixes.
when_to_apply: Clear guide rail telling the assistant WHEN to add this preset.
when_to_skip: Clear guide rail telling the assistant WHEN NOT to bloat a world with this.
token_cost: 0-token (PawScript)     # 0-token (PawScript) | Low | Medium | High
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: []
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Your Name / Handle (or "Inspired by <Author>'s <Template>, adapted for IW 2.6")
```

---

## 3. Required 4-Part Turnkey Anatomy (No Bare Summaries!)

Every preset must be immediately usable during Light/Medium builds without forcing the assistant to invent missing boilerplate. Include all four sections:

1. **Metadata Card** (exact YAML block above with clear `when_to_apply` / `when_to_skip` guide rails).
2. **Complete Copy-Ready Templates:**
   - For **Archetypes**: full plain-prose `Main Instructions` template, core genre Instruction Block templates, recommended Tracker stack (+ any genre-specific starter tracker), and KIB expansion map.
   - For **Tracker Modules**: exact JSON settings (`variableName`, `dataType`, `visibility`, `autoUpdate`), YAML `initialValue` + commented entry shape, complete plain-prose `description`, complete plain-prose `updateInstructions` (with `0`-token `("" & $var).characters().count()` watchdog), and matching `player_only` projection + `Sync Player Sheet Views` line if player-facing.
   - For **Instruction / Consumer / Trigger Modules**: complete plain-prose block templates and/or working PawScript `v1.5` snippets.
3. **`Primer → KIB` Expansion Path** (whenever a domain can grow beyond ~350 words or `3+` sub-branches, state what stays in the compact Always-On Primer and what splits into exact-keyword KIBs).
4. **`How to Adjust to Your World`:** Concrete adaptation bullets showing what to rename, add, or strip for different subgenres (e.g., Fantasy vs. Sci-Fi vs. Modern vs. Cozy).

---

## 4. Mandatory Quality & Platform Checklist for Any Contributed Preset

1. **Plain-prose templates only:** Every paste-ready instruction, KIB, or consumer snippet must be plain prose paragraphs—zero `#` headings, zero Markdown tables (`|---|`), zero `- ` bullet lists.
2. **IW `schemaVersion: 2.6` & PawScript `v1.5` compliant:**
   - Zero Tracked Item names starting with `True`, `False`, or `Null`.
   - Every empty YAML registry starts with `_schema_version: 1` (flat keyed maps, never AI-updated lists `[]`).
   - Every AI-updated YAML tracker includes a `0`-token `("" & $var).characters().count()` compaction watchdog.
   - PawScript uses single `=` equality (never `==`) and guards `.where(...).remove()` with `if try(...count(), 0) > 0`.
   - KIB `keywords` use literal text only (zero `<<...>>`) and include explicit singular + plural variants.
3. **Verify in Sandbox & Validator:** Test custom PawScript snippets in Infinite Worlds' official PawScript Sandbox (`infiniteworlds.app/pawscript-sandbox`), and run `tools/validate_iw_json.py` (or `.ps1`) on a test build using your preset.
4. **Generate a Shareable Module Contribution File (1 Command):**
   - **Python 3:** `python tools/export_module_contribution.py iwwb/presets/custom/<id>.md --evidence static --notes "Short summary"`
   - **Windows PowerShell:** `powershell -ExecutionPolicy Bypass -File tools\export_module_contribution.ps1 iwwb\presets\custom\<id>.md -Evidence static -Notes "Short summary"`
   - This validates your metadata card and writes a single self-contained file to **`world/contributions/<id>-contribution.md`** that other IWWB users can drop straight into `iwwb/presets/custom/` AND that includes ready-to-merge **`manifest.json`** and **`catalog.md`** entries for the IWWB maintainer.
5. **For Official Maintainer Merges:** Copy the approved preset into its target folder (`engine-core/`, `modules/`, or `archetypes/`), paste the generated entries into `iwwb/presets/manifest.json` and `iwwb/presets/catalog.md`, and run `tools/list_modules.py --check` (or `tools/list_modules.ps1 -Check`) to verify zero drift.
