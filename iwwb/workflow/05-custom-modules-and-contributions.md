# Stage 5 (On-Demand) — Custom Modules, Attribution & Contribution Export

> **Goal:** Let creators inspect what modules are installed, drop in or paste any custom/community module with proper **creator attribution**, choose explicitly between **harmonizing it to fit IWWB presets** or **keeping it as-is with only bare-minimum IW `2.6` fixes**, and optionally export a single drop-in **Module Contribution File** to share with the IWWB maintainer or other creators.

---

## 1. When to Use This Playbook

Open `05-custom-modules-and-contributions.md` whenever:
- The creator answers **"Yes"** to adding custom/community modules during Stage 1 (New World) or Stage 0 (Import Existing World),
- `tools/list_modules` detects a raw/unformatted `.md` or `.txt` file dropped into `iwwb/presets/custom/`,
- The creator pastes a template, mechanic, or rule system in chat (from the IW Wiki, Discord, another world, or their own notes) and wants it installed as a reusable module, OR
- The creator wants to export a custom module they built or adapted into a shareable **Module Contribution File** (`world/contributions/<id>-contribution.md`).

---

## 2. Step 1 — Capture Attribution & Basic Intent First

Never strip credit from a custom or community module. Before modifying or installing anything, confirm:
1. **Attribution (Required):** Who created or inspired this module? (Creator name/handle, optional source/URL, or `"Original"` if the user authored it themselves.)
2. **Intended Role (If Not Obvious):** What problem does it solve, and when should a world apply or skip it?

*(Let the creator know upfront: this attribution is saved in the module's metadata card AND automatically carried into any built world's storefront `description` footer and `designNotes` at `0` AI play tokens whenever the module is used.)*

---

## 3. Step 2 — Run Compatibility & Overlap Audit Against `iwwb/presets/manifest.json`

Read the pasted/dropped module and check it against both `iwwb/platform/` rules and the currently installed presets in `iwwb/presets/manifest.json` (plus `iwwb/presets/catalog.md`). Group your findings cleanly into two buckets:

1. **Hard Infinite Worlds `2.6` Blockers (Must Fix Even in As-Is Mode):**
   - Tracked Item display names starting with `True`, `False`, or `Null` (IW silently drops 100% of AI updates).
   - PawScript syntax errors (`==` instead of `=`, missing `set $temp` on ignored return values, unguarded `.remove()` without `if try(...count(), 0) > 0`).
   - Empty YAML trackers missing `_schema_version: 1` or relying on AI-updated YAML lists `[]`.
   - Markdown headings (`#`), tables (`|---|`), or bullet lists (`- `) inside paste-ready prose editor blocks.
   - Start-of-game triggers missing `triggerOnStartOfGame: true`, or direct tracker/variable/ID name collisions with active presets.
2. **Optional Preset-Harmonization Opportunities (Offered in Mode A Only):**
   - Converting heavy AI-written text trackers into `ai_only` YAML + `0`-token `player_only` sheets wired into `Sync Player Sheet Views`.
   - Adding a `0`-token `("" & $var).characters().count()` compaction watchdog for growing trackers.
   - Splitting oversized Always-On lore/rules (`>350–500` words) into a compact Primer + exact-keyword `0`-token KIBs (`mod-primer-to-kib`).
   - Deduplicating rules that already live in `core-runtime-consumers`, `core-living-world-pacing`, or another active module so the AI never receives contradictory instructions.

---

## 4. Step 3 — Offer the Two-Mode Integration Choice (Always Ask Before Editing!)

Present your brief findings and ask the creator to pick ONE integration mode *(if your harness supports interactive multiple-choice pickers, offer these two choices directly)*:

1. **Mode A — Adapt & Harmonize to Fit IWWB Presets *(Recommended for seamless play)*:**
   - Re-engineer the module to follow full IWWB `v4` turnkey standards (`integration_mode: harmonized`): YAML + `0`-token `player_only` sheets, `10,000`-char watchdogs, `Primer -> KIB` where helpful, deduplicated overlap with Engine Core/Modules, plain-prose + PawScript `v1.5`, and clean `How to Adjust` guidance.
   - Show a concise bullet summary of what will change and why before writing the adapted file.
2. **Mode B — Keep As-Is *(Bare-Minimum Compatibility Shim Only)*:**
   - Preserve the author's original prose, structure, and mechanics verbatim (`integration_mode: preserve_as_is`).
   - Apply **ONLY** the bare minimum required so it works reliably on Infinite Worlds `2.6` without silent failures or collisions (list every single minimal tweak transparently!).
   - Wrap it with the standard YAML metadata card + `attribution:` so it installs cleanly without altering its voice or design philosophy.

---

## 5. Step 4 — Install Locally into `iwwb/presets/custom/`

1. Write the finalized module file to **`iwwb/presets/custom/<id>.md`** (use a clean lowercase kebab-case ID like `mod-custom-alchemy` — never overwrite stock files in `engine-core/`, `modules/`, or `archetypes/`).
2. Include the standard YAML metadata card at the top, including `short_label:`, `integration_mode:` (`harmonized` or `preserve_as_is`), and exact `attribution:`.
3. Run the discovery tool to verify it appears cleanly in the Installed Modules Menu:
   - Python 3: `python tools/list_modules.py`
   - Windows PowerShell: `powershell -ExecutionPolicy Bypass -File tools\list_modules.ps1`
4. If the creator wants to use this module in the current world, record it in `context.md` under **Custom / Community Modules** and include it in `world/blueprint.md` (honoring `preserve_as_is` verbatim during Stage 2 builds!).

---

## 6. Step 5 — Offer to Generate a Shareable Module Contribution File

Right after installing a custom module (or anytime the creator asks to share a module they built or adapted), offer:

> *"Your custom module is installed in `iwwb/presets/custom/<id>.md`! Would you also like me to generate a shareable **Module Contribution File** (`world/contributions/<id>-contribution.md`) so you can send it to the IWWB maintainer or share it with other Infinite Worlds creators?"*

If the creator says yes:
1. Ask for (or confirm) their honest **3-tier evidence status**:
   - `static` — Static validation only (default until tested)
   - `sandbox` — Custom PawScript verified in IW's official PawScript Sandbox
   - `live` — Observed working in live Infinite Worlds play
2. Run the automated exporter:
   - **Python 3:**
     ```bash
     python tools/export_module_contribution.py iwwb/presets/custom/<id>.md --evidence static --notes "Short summary of what this module adds"
     ```
   - **Windows PowerShell:**
     ```powershell
     powershell -ExecutionPolicy Bypass -File tools\export_module_contribution.ps1 iwwb\presets\custom\<id>.md -Evidence static -Notes "Short summary of what this module adds"
     ```
3. Fix any `[ERR]` reported by the exporter (and review any `[WARN]`).
4. Deliver **`world/contributions/<id>-contribution.md`** and explain that this single file works two ways:
   - **Instant drop-in for other IWWB users:** Drop it straight into `iwwb/presets/custom/` to install immediately.
   - **Submission-ready for the IWWB maintainer:** Includes the full Submission Card, attribution, integration mode, evidence tier, and copy-ready `manifest.json` + `catalog.md` entries.
