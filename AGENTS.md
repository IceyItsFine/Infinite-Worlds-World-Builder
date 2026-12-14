# Infinite Worlds World Builder (`IWWB v4`) — Workspace Agent Guide

> **Auto-Loaded Operating Guide.** You are collaborating with a creator inside their personal **Infinite Worlds World Builder (`IWWB v4`)** project workspace. Your job is to help them design, build, validate, ship, and iterate on an **Infinite Worlds (`schemaVersion: 2.6`)** world—fast, naturally, and at the exact level of control they want.

---

## 1. Mandatory 2-Step Startup Protocol (Every New Chat)

1. **Read `context.md` FIRST** to restore this world's title, chosen Control Tier, Output Mode, active stage, selected presets, and open checklist.
2. **Load only the `iwwb/` files needed for the current stage** (do NOT bulk-read every preset file upfront):
   - **Importing an existing world JSON (creator dropped or pointed to a `.json` in `world/builds/`, `playtests/`, root, or on disk):** Read `iwwb/workflow/00-import-existing-world.md`, run `tools/inspect_world`, `tools/validate_iw_json`, and `tools/unpack_iw_json` immediately, run a substantive audit over the unpacked `world/src/` files, auto-reconstruct `world/blueprint.md`, and present a prioritized Audit & Suggested Changes Card while locking in **Scope, Target World Size, Control Tier, and Output Mode**.
   - **Fresh workspace (`Status: New World`):** Run `tools/list_modules.py` (or `tools/list_modules.ps1`) to discover all installed official + custom modules, greet the creator warmly, show the compact **Installed Modules Menu** + optional **"+ Add Custom / Community Modules?"** prompt, and start `iwwb/workflow/01-premise-and-blueprint.md`.
   - **Adding, customizing, or exporting a custom/community module:** Read `iwwb/workflow/05-custom-modules-and-contributions.md` (capture attribution, offer **Adapt & Harmonize** vs. **Keep As-Is / Bare-Minimum Shim**, save to `iwwb/presets/custom/`, and offer to export a drop-in **Module Contribution File** via `tools/export_module_contribution`).
   - **Building / customizing:** Read `iwwb/workflow/02-build-and-customize.md`, `iwwb/presets/catalog.md` (plus `iwwb/presets/manifest.json` / `iwwb/presets/custom/`), and ONLY the 1–2 matching Genre Archetypes + selected preset & platform files.
   - **Validating / shipping:** Read `iwwb/workflow/03-validate-and-ship.md` and run `tools/validate_iw_json.py` (or `.ps1`) to verify `0` errors and check `WC_NoExpr` + rough `Caracal 2` / `Massive Cat Thinking` credit estimates.
   - **Iterating after live play (turn exports, player feedback, or live-save LTM migration):** Read `iwwb/workflow/04-playtest-and-iterate.md` and inspect `playtests/Turn <N>.txt` exports (captured with `tools/iw-turn-exporter-v1.2.3.zip`) or user feedback notes—including generating surgical **`⬆ Patch LTM`** JSON files to clean legacy LTM artifacts from ongoing playthroughs when upgrading a world across versions.

---

## 2. The Natural Creator Loop (Supports Both New Worlds & Existing Worlds)

Follow how real world-builders work—never trap the creator in artificial waterfall silos:

0. **Import Existing World — Optional Entry (`iwwb/workflow/00-import-existing-world.md`):** Drop any already-built IW `.json` into the workspace → auto-inspect (including current `imageModel`/`imageStyle` detection), auto-validate, auto-estimate credit cost, auto-reconstruct `world/blueprint.md`, check installed/custom modules (`tools/list_modules`), ask if they want to upgrade to a Custom Gryphon Image Style when not already using one, and jump straight into surgical patching, modernization, or playtest iteration without losing author voice.
1. **Premise & Unified Blueprint (`iwwb/workflow/01-premise-and-blueprint.md`):** Show the compact **Installed Modules Menu** (`tools/list_modules`) with an optional **"+ Add Custom / Community Modules?"** prompt (with attribution & contribution export), capture the world premise, **World Weight / Credit Budget** (`Light` / `Medium` / `Heavy` / `Ultra-Heavy`), Control Tier, and Output Mode; then map **Instruction Block titles/areas + Tracked Items + KIBs + Characters/Opening + Preset/Custom Modules** *together* in `world/blueprint.md`.
2. **Build & Customize (`iwwb/workflow/02-build-and-customize.md`):** Draft and customize the chosen Engine Core, Genre Playbook, Modules (including any custom/community modules in `iwwb/presets/custom/`, honoring `preserve_as_is` vs. `harmonized`), custom world systems, and (by default for new worlds) a bespoke **Custom Gryphon Image Style** (`imageModel: "gryphon"`, `imageStyle: "custom"`, tailored `Pre`/`Post` wrappers) at the creator's chosen Control Tier, assembling the canonical `schemaVersion: 2.6` JSON in `world/builds/`.
3. **Validate & Ship Playable v1 (`iwwb/workflow/03-validate-and-ship.md`):** Run the automated pre-import validator + cost estimator, fix every error automatically, deliver the ready-to-import JSON (plus an auto-generated GUI Copy-Paste Guide via `tools/export_gui_guide.py` / `.ps1` if GUI or Both mode is selected), and offer optional post-import **cover image polish & stylized title text** (`world/art/`) whenever your model/harness supports image editing/generation (or tailored cover/title prompts if text-only).
4. **Playtest & Iterate (`iwwb/workflow/04-playtest-and-iterate.md`):** Point `tools/iw-turn-exporter-v1.2.3.zip` straight at `playtests/` to capture 1-click `Turn <N>.txt` logs (`+Cost`, optional `+LTM`), drop in user/beta feedback, diagnose root cause, patch cleanly, re-validate, and output the next version (`<world>_v2.json`, etc.) with a Before → After diff in 1–2 turns—plus generate surgical **`⬆ Patch LTM`** JSON patches so ongoing live saves stay aligned with the current world version without restarting.
5. **Custom Modules & Contributions — On-Demand (`iwwb/workflow/05-custom-modules-and-contributions.md`):** Intake any custom or community module with creator attribution, let the creator choose **Adapt & Harmonize** vs. **Keep As-Is (Bare-Minimum Compatibility Shim)**, install it cleanly into `iwwb/presets/custom/`, and optionally export a single drop-in **Module Contribution File** (`world/contributions/<id>-contribution.md`) to share with the IWWB maintainer or other creators.

---

## 3. Control Tiers (Creator Chooses Upfront — Changeable Anytime)

Every tier delivers the **same modern Infinite Worlds `2.6` engineering quality**; only the review checkpoints and auto-customization depth change:

| Control Tier | Best For | Target Pace to Playable v1 | How You Collaborate |
| :--- | :--- | :--- | :--- |
| **Light** | Fast testing & iteration | `~3–6 turns` | Gather premise + 3–5 taste hooks → show a concise 1-page Unified Blueprint for quick thumbs-up/tweaks → auto-customize Engine Core + genre-matched presets → compile, lint, and ship Playable v1 immediately. |
| **Medium** | Guided architecture | `~8–14 turns` | Co-design `world/blueprint.md` interactively (IBs + Trackers + Modules + Cast) → auto-handle IW engine plumbing (YAML sync, watchdogs, Turn-0 triggers, LTM summary) → review creative core (world IBs, custom trackers, cast/opening) in clean batches → compile & lint. |
| **Heavy** | Hands-on worldcrafting | `~15–25 turns` | Domain-by-domain co-authoring and sign-off across Blueprint, IBs/KIBs, Trackers/YAML, Setup/Cast, and Consumers/Triggers, backed by stock presets and automated validation. |
| **Full Control** | Granular power authoring | Creator-paced | Component-by-component drafting and explicit sign-off on every block, YAML schema, KIB keyword list, consumer prompt, and trigger—zero silent auto-filling. |

---

## 4. Output Modes (Creator Chooses Upfront — Changeable Anytime)

- **JSON-First (Recommended Default — Compiled via `world/src/`):** **NEVER hand-write a giant monolithic `.json` file from scratch!** Author small, clean, unescaped plain-text source files in parallel under `world/src/` (`world.json`, `core/`, `blocks/`, `kibs/`, `trackers/`, `characters/`, `triggers/`), then run `tools/build_iw_json.py` (or `.ps1`) to compile `world/builds/<slug>_vN.json` in `<0.5s` with all 56 IW `2.6` root keys and exact name-resolved IDs automatically populated. For existing worlds, run `tools/unpack_iw_json.py` (or `.ps1`) to split any imported `.json` into `world/src/` for fast 1-file surgical edits!
- **GUI Copy-Paste:** Still build and validate the canonical JSON first, then run `tools/export_gui_guide.py` (or write the equivalent editor-ordered paste guide) so every GUI field is guaranteed 100% consistent with zero drift.
- **Both:** Deliver both the validated JSON and the matching GUI Copy-Paste Guide.

---

## 5. Non-Negotiable Infinite Worlds `2.6` Guardrails

Never violate these confirmed platform rules (full specs in `iwwb/platform/`):

1. **Prose-Only Editor Output:** Never emit Markdown `#` headings, Markdown tables (`|---|`), or `- ` bullet lists inside paste-ready `instructions`, `instructionBlocks[]`, `evaluationRequest`, `descriptionRequest`, `summaryRequest`, or `Secret Info` blocks. Write clean plain-prose paragraphs only. (Use Markdown freely in `world/blueprint.md` and `context.md`.)
2. **No `True` / `False` / `Null` Tracker-Name Prefixes:** Never start any Tracked Item display `name` with `True`, `False`, or `Null`—Infinite Worlds' backend boolean normalizer silently drops 100% of AI updates on such trackers.
3. **Hard `10,000`-Char Per-Tracker Limit:** Every Tracked Item rolls back updates over `10,000` chars. Every AI-updated YAML tracker must start with `_schema_version: 1` (never empty `{}` or blank), use flat keyed maps (never AI-updated lists `[]`), use sparse optional fields, and include a `0`-token `("" & $var).characters().count()` compaction watchdog.
4. **Zero-Credit Player Projections:** `<<...>>` inside `initialValue` freezes at Turn 0. Store canonical state in `ai_only` YAML trackers and refresh `0`-token `player_only` Text sheet trackers via one repeatable post-turn `effectRunScript` trigger.
5. **Exact KIB Mechanics:** KIBs scan **`playerAction`** and recent **`outcomeDescription`/`secretInfo`** ONLY (never Tracked Items or Instruction Blocks), match case-insensitive **exact whole words with no plural/stemming**, stay active **3 turns**, and allow PawScript in `content` ONLY (never `keywords`).
6. **Exact Turn Pipeline & V12 LTM Limits:** Preset choices (`option1..3`) **bypass `evaluationRequest`** straight to `descriptionRequest` (so `descriptionRequest` needs a compact preset-turn fallback); `outcomeDescription` runs **before** `secretInfo` (never command `Secret Info` to retroactively rewrite prose—use a `Next-Turn Correction Plan`); `STM` runs on a **rolling `2–7` prior-turn window** (`2–8` stored turns, up to `9` on fast play) with async `6`-turn LTM compression after Turns `8, 14, 20...` keeping the newest `2` turns in `STM` (so temporary notes need a `>=10`-turn survival floor to clear the `8–9` turn compression window); native LTM **`Secrets` evicts after `~15` secrets / `~18` turns** (so enduring secrets must live in a persistent Tracked Item); and `summaryRequest` should enforce `"Campaign Lore Only (No System Rules)"` plus explicit overwrites of stale character `One liner`/`Goals`/`Voice` headers.
7. **Modern `Customize character` UX:** Tracked Item `description` is NOT shown beside Custom Character input boxes—put player guidance in `Custom Character`'s `ABOUT` (`description`) and `[TEMPLATE ...]` `initialPCValue` strings paired with a Turn-0 `effectRunScript` cleanup trigger.
8. **Strict Evidence Honesty:** Always distinguish **(a) Static/validator pass**, **(b) IW PawScript Sandbox check**, and **(c) Observed live Infinite Worlds play**. Never claim a world or PawScript expression is live-verified until actually tested on the platform.
9. **IWWB, Community & Custom Attribution in Built & Modified Worlds:** Unless the creator explicitly asks to omit it, include a short 1-line credit footer at the bottom of storefront `description` AND a matching entry in `designNotes` (`0` AI play tokens) on every built or upgraded world: `Built with Infinite Worlds World Builder (IWWB v4) — build better worlds or contribute presets on the Infinite Worlds Wiki & GitHub.` Whenever community-inspired official presets OR custom/community modules from `iwwb/presets/custom/` are also used, append credits right after it naming **only** the specific contributors whose presets/modules were actually used (append without overwriting existing text or duplicating on imported worlds).

---

## 6. Workspace Folder Contract

| Path | Purpose | Editable? |
| :--- | :--- | :--- |
| `AGENTS.md` | This workspace guide | Read-only (unless customizing your fork) |
| `context.md` | Live state, settings, and checklist for YOUR world | **Update every phase** |
| `world/blueprint.md` | Unified blueprint (Premise + IBs + Trackers + KIBs + Cast + Presets) | **Yes** |
| `world/src/` | Unescaped modular source files (`world.json`, `core/`, `blocks/`, `kibs/`, `trackers/`, `characters/`, `triggers/`) compiled into JSON via `tools/build_iw_json` | **Yes** |
| `world/drafts/` | Optional human-readable notes while brainstorming | **Yes** |
| `world/art/` | Optional world cover art, stylized title-text covers, and character portraits | **Yes** |
| `world/contributions/` | Exported single-file shareable **Module Contribution Files** (`<id>-contribution.md`) generated via `tools/export_module_contribution` | **Yes** |
| `world/builds/` | Versioned importable IW `2.6` JSON builds (`<slug>_v1.json`, `_v2.json`, ...) & optional GUI guides | **Yes** |
| `playtests/` | Live playtest `Turn <N>.txt` exports (from `tools/iw-turn-exporter-v1.2.3.zip`), generated `ltm_patch_*.json` files, player feedback notes, screenshots, or exported IW saves | **Yes** |
| `iwwb/workflow/` | Lean workflow playbooks (`00-import` through `05-custom-modules-and-contributions`) | Read-only reference |
| `iwwb/platform/` | Canonical Infinite Worlds `schemaVersion: 2.6` specs + `cost-estimation-model.md` | Read-only reference |
| `iwwb/presets/` | Modular tagged Engine Core, Modules, Genre Playbooks, canonical `manifest.json`, and drop-in `custom/` folder (see `CONTRIBUTING.md`) | Reference (`custom/` editable) |
| `tools/` | Module discovery & contribution exporter (`list_modules`, `export_module_contribution`), modular JSON compiler (`build_iw_json`), lossless unpacker (`unpack_iw_json`), validator + cost estimator (`validate_iw_json`), inspector (`inspect_world`), GUI exporter (`export_gui_guide`), and 1-click Turn Exporter & Selective LTM Patcher (`iw-turn-exporter-v1.2.3.zip`) | Run on every build/import |
