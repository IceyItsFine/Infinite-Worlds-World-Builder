# Stage 0 — Import an Existing World (Audit, Upgrade & Repackage)

> **Goal:** Load any already-built Infinite Worlds JSON export into this workspace in **one turn**, run a real structural + substantive diagnostic audit, preserve the author's voice and working systems untouched, lock in the creator's **Scope, Target World Size, Control Tier, and Output Mode**, and ship a cleaner, validated next version (`_v1.json`, `_v2.json`, ...) at the exact same speed and control as a fresh build.

---

## 1. When to Use This Playbook

Use `00-import-existing-world.md` whenever the creator:
- Drops an existing `.json` world export anywhere in the workspace (`world/builds/`, `playtests/`, or project root) or points you to one on disk,
- Says *"I already built a world—help me audit, trim, fix, modernize, or iterate on it,"* or
- Hands you an exported world JSON alongside `Turn <N>.txt` playtest logs (`iw-turn-exporter`) or player feedback.

---

## 2. Automatic Intake & Substantive Audit (Do This BEFORE Asking Questions!)

1. **Preserve an Immutable Baseline Copy:**
   - Copy the imported JSON to `world/builds/<slug>_v0_imported.json` (never overwrite or mutate the creator's original file!).
   - Also check `playtests/` for any `Turn <N>.txt` exports or feedback notes the creator already dropped in.
2. **Run the Architectural Inspector (Never Brute-Read a 300 KB Raw JSON!):**
   - Python: `python tools/inspect_world.py world/builds/<slug>_v0_imported.json`
   - Windows PowerShell: `powershell -ExecutionPolicy Bypass -File tools\inspect_world.ps1 world\builds\<slug>_v0_imported.json`
3. **Run the Pre-Import Validator & Cost Estimator:**
   - Python: `python tools/validate_iw_json.py world/builds/<slug>_v0_imported.json`
   - Windows PowerShell: `powershell -ExecutionPolicy Bypass -File tools\validate_iw_json.ps1 world\builds\<slug>_v0_imported.json`
   - Capture exact `[ERR]`/`[WARN]` counts, `WC_NoExpr`, tracker split (AI-billed vs. `0`-token `player_only`/`hidden`), and rough **`Caracal 2` / `Massive Cat Thinking`** per-turn credit estimates (`iwwb/platform/cost-estimation-model.md`).
4. **Unpack into `world/src/` for Fast Inspection & Lossless Patching:**
   - Python: `python tools/unpack_iw_json.py world/builds/<slug>_v0_imported.json world/src`
   - Windows PowerShell: `powershell -ExecutionPolicy Bypass -File tools\unpack_iw_json.ps1 world\builds\<slug>_v0_imported.json world\src`
   - Every core field, Instruction Block, KIB, Tracked Item, Character, and Trigger now lives in its own clean unescaped file under `world/src/`—preserving portraits, IDs, and untouched root keys losslessly.
   - Also run `tools/list_modules.py` (or `tools/list_modules.ps1`) silently to check what official + custom modules (`iwwb/presets/custom/`) are installed in this workspace.
5. **Run a Substantive Diagnostic Audit Over `world/src/`:**
   - Do **not** stop at word counts and syntax checks. Read the unpacked `world/src/core/*.txt`, `world/src/blocks/*.txt`, `world/src/trackers/*.txt`, and `world/src/triggers/*` in parallel (for ultra-large worlds with 20+ blocks, prioritize `core/`, the largest Always-On blocks, all AI-billed trackers, and triggers) to diagnose **what is broken, what is missing, and what is driving unnecessary cost or friction**:
     - **Broken / Risky Mechanics:** `True`/`False`/`Null` tracker prefixes, broken ID joins, Markdown leaks in prose fields, PawScript errors (`==`, missing `set $temp`, unguarded `.remove()`), missing `triggerOnStartOfGame: true`, missing `.characters().count()` compaction watchdogs on growing YAML trackers, KIB keyword collisions or missing singular/plural variants, or conflicting rules across blocks.
     - **Cost & Bloat Drivers:** Oversized Always-On Instruction Blocks full of conditional/regional/faction lore that should split into `0`-token KIBs (`mod-primer-to-kib`), heavy multi-entry `text` trackers forcing full rewrites every turn instead of `ai_only` YAML + `0`-token `player_only` sheets, bloated `updateInstructions` or redundant `formatExample` text, orphaned trackers/blocks never referenced in rules, or AI-billed `triggerOnEvent` triggers replaceable with `0`-token `triggerOnPawScript`.
     - **Missing Modern IW `2.6` Capabilities & Playability Gaps:** Preset-option fallback in `descriptionRequest` (preset choices bypass `evaluationRequest`), V12 LTM hygiene in `summaryRequest` (`"Campaign Lore Only"`, overwriting frozen NPC `One liner`/`Goals`/`Voice` headers, protecting enduring secrets past V12's `~18`-turn eviction), Custom Character `ABOUT` + `[TEMPLATE ...]` + Turn-0 cleanup, `hideSkillSystem` / native skill suppression when custom skills exist, anti-omniscience / channel-verified knowledge, pacing & agency rules, or `Secret Info` `Next-Turn Correction Plan` (never retroactive prose rewrites).
     - **Visual / Image Style Detection (`tools/inspect_world`):** Check `imageModel`, `imageStyle`, `imageStyleCharacterPre`/`Post`, `imageStyleNonCharacterPre`/`Post`, and `illustrationStyle*HighPriority`. Note whether the world already has an active Custom Gryphon Image Style (`imageModel: "gryphon"` + `imageStyle: "custom"` or `"user_..."` with tailored wrappers) OR is still using a legacy model (e.g. `"manticore"`), a generic stock preset, empty/boilerplate wrappers, or mismatched `HighPriority` tags.

---

## 3. Auto-Reconstruct `context.md` & `world/blueprint.md`

Without forcing the creator to re-explain their world from scratch:
1. Update **`context.md`**: fill in `World Title`, `World Slug`, `Status: Imported Existing World`, `Active Stage: Stage 0 — Import Existing World`, detected current weight class, `Current Build: world/builds/<slug>_v0_imported.json`, and baseline cost estimate.
2. Generate **`world/blueprint.md`** directly from the inspection & audit so future chats have a clean, readable map of every existing Instruction Block, Tracked Item, KIB, Character, Consumer, Trigger, and identified improvement opportunity.

---

## 4. Present the Audit & Suggested Changes Card + Lock In Settings

Reply concisely with:

1. **World Snapshot:** Title, schema version, IB/KIB/Tracker/Trigger/Character counts, `WC_NoExpr`, detected current Weight Class, and rough estimated play cost (`Caracal 2` vs. `Massive Cat Thinking` — clearly flagged as rough planning estimates only).
2. **Prioritized Audit & Suggested Changes Table:** Group concrete findings cleanly into:
   - **Critical Fixes (`[ERR]` / Broken Mechanics)**
   - **High-Leverage Cost & Clutter Cuts** *(if bloated or clunky)*
   - **Missing Systems & Modern IW `2.6` Upgrades** *(optional)*
   - Show the exact target file(s), what is wrong or missing, the proposed fix, and rough credit impact (`Saves ~X cr/turn`, `Neutral`, or `+~X cr/turn`).
3. **Lock In Scope, Size, Speed & Output Mode (One Concise Question Block — Skip Anything the Creator Already Stated!):**
   *(If your harness supports interactive multiple-choice pickers, present these choices with a recommended default; otherwise format them as a compact numbered list the creator can answer in one line, e.g. `Lane C, Medium, Light, JSON`.)*
   - **Scope / Lane:**
     - **Lane A — Targeted Surgical Patch:** Fix ONLY the specific issues or playtest feedback they came here for (touch nothing else).
     - **Lane B — Playtest-Driven Iteration:** Jump straight into `iwwb/workflow/04-playtest-and-iterate.md` using `Turn <N>.txt` exports and player notes.
     - **Lane C — Guided Modernization / Overhaul:** Apply approved fixes, cost/clutter cuts, and modern IW `2.6` upgrades while keeping 100% of their setting, tone, and author voice intact.
   - **Target World Size / Cost Budget** *(rough planning estimates, 2 images/turn — see `iwwb/platform/cost-estimation-model.md`)*:
     - **Keep Current Size** — preserve current scope/weight while fixing bugs and mechanics.
     - **Light World** (`~2.5k`w rules · `~3` trackers — `Caracal 2` ~`65–115` cr · `Massive Cat Thinking` ~`270–410` cr / turn).
     - **Medium World** (`~8k`w rules · `~8` trackers / `4` YAML — `Caracal 2` ~`120–205` cr · `Massive Cat Thinking` ~`535–770` cr / turn).
     - **Heavy World** (`~16k`w rules · `~15` trackers / `8` YAML — `Caracal 2` ~`190–315` cr · `Massive Cat Thinking` ~`840–1,200` cr / turn).
     - **Ultra-Heavy Sandbox** (`~27k`w rules · `~26` trackers / `13` YAML — `Caracal 2` ~`265–410` cr · `Massive Cat Thinking` ~`1,150–1,560` cr / turn).
     *(When trimming a bloated world down to a leaner target, aggressively move conditional lore into `0`-token KIBs, consolidate overlapping blocks/trackers, and convert heavy text blobs to sparse YAML + `player_only` sheets.)*
   - **Control Tier (Speed & Checkpoint Depth):**
     - **Light (`~3–6 turns`)** — Confirm which proposed changes to keep, then patch `world/src/`, compile, validate, and ship the upgraded build immediately.
     - **Medium (`~8–14 turns`)** — Auto-apply engine plumbing (YAML sync, watchdogs, Turn-0 triggers, LTM summary, KIB splits) and review creative/rule rewrites in 1–2 tight batches before compiling.
     - **Heavy (`~15–25 turns`)** — Domain-by-domain co-authoring and sign-off across blocks/KIBs, trackers, characters, consumers, and triggers.
     - **Full Control** — File-by-file drafting and explicit sign-off in `world/src/` with zero silent changes.
   - **Output Mode:** **JSON-First** *(recommended)*, **GUI Copy-Paste**, or **Both**.
   - **Installed / Custom Modules Check *(1 Compact Line)*:** Note the workspace's installed library count (e.g., *"26 official presets + `N` custom module(s) installed — say 'show modules' anytime to browse them, or drop/paste any custom module you'd like to add with attribution via `05-custom-modules-and-contributions.md`."*).
   - **Image Style Check *(Only ask if `tools/inspect_world` detected a non-Gryphon model, stock preset, empty/boilerplate wrappers, or mismatched `HighPriority` tags)*:** Show their detected current style (e.g., `manticore / colorful_fantasy_no_glitter`) and ask: *"Would you like to keep your current image style, or should I craft a bespoke **Custom Gryphon Image Style** (`imageModel: "gryphon"`, `imageStyle: "custom"`, plus genre-tailored character & scenery wrappers) at `0` extra prompt tokens?"* *(If the world already has a working Custom Gryphon Image Style, keep it untouched unless the creator asks to adjust it!)*

---

## 5. Execute Changes, Compile & Report Before → After Diff

Once the creator confirms their choices, update `context.md` with their **World Weight Target**, **Control Tier**, and **Output Mode**, then execute at their chosen pace:

1. **Edit Modularly in `world/src/` (Never Hand-Patch Giant Raw JSONs!):**
   - Modify ONLY the approved files under `world/src/` (and consult `iwwb/presets/catalog.md` + only the needed `engine-core/` or `modules/` presets when adding modern systems).
   - Preserve existing IDs (`trackedItems[].id`, `possibleCharacters[].characterId`, `instructionBlocks[].id`, portraits, and untouched root keys) whenever updating existing items so live saves and triggers stay compatible.
   - If trimming or consolidating trackers/blocks, check every trigger and character `===pc:...===` reference so zero orphan IDs remain.
   - **Carry Forward IWWB, Community & Custom Attribution:** Unless the creator asks to omit it, **append** (never overwrite existing author copy, and avoid duplicating if already present!) a short 1-line credit footer at the bottom of `world/src/core/description.txt` AND a matching entry in `designNotes` (`world/src/world.json`, `0` play tokens): `Built with Infinite Worlds World Builder (IWWB v4) — build better worlds or contribute presets on the Infinite Worlds Wiki & GitHub.` Whenever community-inspired IWWB presets OR custom/community modules from `iwwb/presets/custom/` are added or applied during modernization, append credits right after it naming **only** the specific contributors whose presets/modules were actually added (per each file's `attribution:` card).
2. **Compile Versioned Build (`<0.5s`):**
   - Bump `version` in `world/src/world.json` if appropriate, then run `tools/build_iw_json.py` (or `.ps1`) to output **`world/builds/<slug>_v1.json`** (never overwrite `_v0_imported.json`!).
3. **Validate & Verify (`0` Errors):**
   - Run `tools/validate_iw_json.py` (or `.ps1`) and fix every `[ERR]` (and review every `[WARN]`).
   - If Output Mode is `GUI Copy-Paste` or `Both`, run `tools/export_gui_guide.py` (or `.ps1`).
4. **Deliver a Crisp Before → After Report:**
   - Summarize what changed (`_v0_imported.json` → `_v1.json`), `WC_NoExpr` delta, AI-billed vs. `0`-token tracker shift, rough `Caracal 2` / `Massive Cat Thinking` credit delta, validation status (`0` errors — explicitly labeled **static pre-import validation**, not yet live-play verified), and a 3–5 item Turn 1–5 live smoke-test checklist.
   - Also ask if they'd like post-import **cover image polish or stylized cover title text** (see `iwwb/workflow/03-validate-and-ship.md` §5 — saving any cover assets to `world/art/` if your model/harness supports image editing/generation, or providing copy-ready cover & typography prompts if text-only).
   - Update `context.md` (`Active Stage: Stage 4 — Playtest & Iterate`, `Current Build`, `Last Est. Play Cost`, and Build Log).

---

## 6. Golden Rule for Imported Worlds

**Never rewrite the creator's lore, voice, or working systems unasked.** Even during a heavy modernization or cost-trimming pass, keep the world's premise, tone, characters, and signature hooks recognizable—cut mechanical bloat and engine friction, not soul.
