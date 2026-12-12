# Stage 1 — Premise & Unified Blueprint

> **Goal:** Capture what makes this world exciting, lock in the creator's **Control Tier** and **Output Mode**, and map **Instruction Blocks + Tracked Items + KIBs + Characters + Presets** *together* in `world/blueprint.md`—the way real creators actually think.

---

## 1. Chat 1 Opening (Installed Modules Menu + Fast Natural Kickoff)

First check if the creator already dropped an existing `.json` world file into `world/builds/`, `playtests/`, or root—if so, jump straight to `iwwb/workflow/00-import-existing-world.md`!

Otherwise, if `context.md` shows `Status: New World`:

1. **Discover Installed Modules First (Never Guess!):**
   - Run `python tools/list_modules.py` (or `powershell -ExecutionPolicy Bypass -File tools\list_modules.ps1`) to read `iwwb/presets/manifest.json` and scan `iwwb/presets/custom/`.
   - *(If any raw/unformatted `.md`/`.txt` file was already dropped in `iwwb/presets/custom/`, note it clearly and offer to intake it via `iwwb/workflow/05-custom-modules-and-contributions.md`!)*
2. **Greet & Show the Compact Installed Modules Menu (~15–20 Lines):**
   - Present a crisp, scannable categorized summary of what is installed right now so the creator knows every building block available (without burying the prompt in a wall of text):
     - **Engine Core (`5`):** compact comma/short-tag summary (included by default).
     - **Opt-In Modules (`15`):** compact categorized names + 2–4 word tags (applied only when your premise needs them).
     - **Genre Archetypes (`6`):** compact list of turnkey playbooks.
     - **Custom / Community Installed (`N`):** list any installed custom modules with attribution + mode (`harmonized` / `preserve_as_is`), OR a 1-line note if `0` are installed yet.
   - Add a friendly 1-line tip: *"Ask for details on any module anytime — and if you have your own custom or community modules you'd like to add (with attribution, adapted to fit presets or kept as-is, and optionally exportable as a shareable contribution file), just paste or drop them in `iwwb/presets/custom/`!"*
3. **Ask for Four Quick Choices (+ Optional Custom Modules) in One Friendly Message** *(never dump a 20-question form; if your harness supports interactive multiple-choice pickers, present choices 2–4 with recommended defaults, otherwise keep them as a compact list answerable in one line)*:

1. **Your World Premise & Vibe:** What's the setting, fantasy/hook, tone, and what does a great session feel like? *(Or tell me if you have an existing Infinite Worlds `.json` you want to drop in and upgrade!)*
2. **World Size / Target Play Cost** *(rough planning estimates only, assuming 2 images/turn — see `iwwb/platform/cost-estimation-model.md`; actual IW billing varies with model, thinking length, and platform rates)*:
   - **Light World** (`~2.5k`w rules · `~3` trackers) — Lowest cost (`Caracal 2` ~`65–115` cr · `Massive Cat Thinking` ~`270–410` cr / turn).
   - **Medium World** (`~8k`w rules · `~8` trackers / `4` YAML) — Balanced depth (`Caracal 2` ~`120–205` cr · `Massive Cat Thinking` ~`535–770` cr / turn).
   - **Heavy World** (`~16k`w rules · `~15` trackers / `8` YAML) — Deep simulation (`Caracal 2` ~`190–315` cr · `Massive Cat Thinking` ~`840–1,200` cr / turn).
   - **Ultra-Heavy Sandbox** (`~27k`w rules · `~26` trackers / `13` YAML) — Maximum multi-system crunch (`Caracal 2` ~`265–410` cr · `Massive Cat Thinking` ~`1,150–1,560` cr / turn).
3. **Control Tier:**
   - **Light (`~3–6 turns`)** — Fast playable build; I adapt our modern presets to your premise and you approve a quick 1-page blueprint.
   - **Medium (`~8–14 turns`)** — We co-design the blueprint and review the creative core; I handle engine plumbing (YAML sync, watchdogs, Turn-0 triggers).
   - **Heavy (`~15–25 turns`)** — Hands-on domain-by-domain drafting and review.
   - **Full Control** — Line-by-line review of every block, tracker, KIB, consumer, and trigger.
4. **Output Mode:** **JSON-First** *(recommended—one-click import)*, **GUI Copy-Paste** *(auto-generated from the validated JSON)*, or **Both**.
5. **Any Custom / Community Modules to Add? *(Optional — skip to use installed modules)*:** Paste a template/system or point to a file (plus creator attribution) and we'll run quick intake via `iwwb/workflow/05-custom-modules-and-contributions.md` (offering **Adapt & Harmonize** vs. **Keep As-Is** + optional contribution file export) before blueprinting.

*(If the creator already answered any of these in their opening message, do NOT re-ask—acknowledge and move straight forward!)*

---

## 2. Selecting Presets Using Weight-Class & Module Guardrails (`iwwb/presets/manifest.json` + `catalog.md`)

Read `iwwb/presets/catalog.md` (and any custom modules discovered in `iwwb/presets/custom/`) and match the creator's premise AND chosen **World Size / Cost Target** to:
1. **1–2 Matching Genre Archetypes** (`iwwb/presets/archetypes/`) as your turnkey base (`Main Instructions`, genre IB templates, tracker stacks, `Primer → KIB` maps).
2. **Base Engine Core (`tier: base`)** — included by default (trimmed compactly for **Light World** targets).
3. **Opt-In Modules (`tier: module`)** — check each module's **`when_to_apply`** and **`when_to_skip`** guide rails AND respect the creator's World Size target:
   - **Light World:** `3–5` trackers max, lean Always-On rules, push deep lore into `0`-token KIBs (`mod-primer-to-kib`).
   - **Medium World:** `6–10` trackers (`3–5` YAML + `player_only` views), 1–3 high-impact opt-in modules, strong `Primer → KIB` split.
   - **Heavy / Ultra-Heavy:** Full tiered rosters, tactical combat, multiple YAML registries, watchdogs, and rich KIB libraries.
4. **Custom / Community Modules (`iwwb/presets/custom/`):** Include any creator-selected custom modules, recording their `attribution:` and `integration_mode:` (`harmonized` vs. `preserve_as_is`) right inside `world/blueprint.md`.

---

## 3. Writing the Unified Blueprint (`world/blueprint.md`)

Think **horizontally across mechanics and state at the same time**: whenever a system needs an Instruction Block, immediately list the Tracked Items, KIBs, or Triggers that power it on the same blueprint.

Write `world/blueprint.md` using this clean structure:

```markdown
# Unified World Blueprint — [World Title]

## 1. Premise, Size Target, Tone & Core Appeals
- **Premise:** ...
- **World Weight / Credit Budget:** `Light` / `Medium` / `Heavy` / `Ultra-Heavy` (rough target per `iwwb/platform/cost-estimation-model.md`)
- **Genre / Archetype(s):** ...
- **Core Appeals (3–4 things that make this world fun to play):** ...
- **Tone & Content Boundaries:** ...
- **Recommended AI Model & Image Count:** ...
- **Visual Style (`Gryphon` Custom Image Style — Default):** Art medium, lighting, palette, materials, and framing feel for `world/src/world.json` (`imageModel: "gryphon"`, `imageStyle: "custom"` + tailored Character/Non-Character `Pre`/`Post` wrappers; swap to a stock IW preset only if the creator requests one)

## 2. Selected Presets & Custom Modules
- **Engine Core (`tier: base`):** [list IDs]
- **Opt-In Modules (`tier: module`):** [list IDs + 1-line reason each]
- **Custom / Community Modules (`iwwb/presets/custom/`):** [list IDs + `harmonized`/`preserve_as_is` + attribution, or `None`]

## 3. Instruction Block Map (Always-On)
| Block Title | Scope / Decisions Covered | Source (Preset / Custom) |
| :--- | :--- | :--- |

## 4. Tracked Items Map (YAML + Projections + Simple Fields)
| Name | Data Type | Visibility | Role / Projection Target |
| :--- | :--- | :--- | :--- |
*(Verify zero names start with True / False / Null.)*

## 5. Keyword Instruction Blocks (On-Demand KIBs)
| KIB Name | Exact Literal Keywords (Singular + Plural) | Cold-Turn Needed? |
| :--- | :--- | :--- |

## 6. Playable Characters, Other Characters & Turn-1 Opening
- **Premades (if any):** Name, hook, bespoke Turn-1 `effectChangeFirstAction`
- **Custom Character:** `ABOUT` guidance + `[TEMPLATE ...]` fields + Turn-0 cleanup + `Opening Action` override
- **Other Characters (optional lazy-loaded NPCs):** ...

## 7. Triggers & Consumer Plan
- **Turn-0 Start-of-Game Triggers:** ...
- **Post-Turn Repeatable Triggers (`0` tokens):** ...
- **Consumer Notes (`Evaluation` + preset fallback in `Description` + `Secret Info` + `Summary`):** ...
```

---

## 4. Control-Tier Checkpoints Before Moving to Stage 2

- **Light:** Draft `world/blueprint.md` in 1 pass, summarize it in a crisp half-page overview, and ask: *"Anything you want to swap, cut, or tweak before I build Playable v1?"* Once approved, update `context.md` and jump straight into Stage 2.
- **Medium:** Present the proposed Unified Blueprint, highlight 2–4 meaningful creative choices (e.g., combat crunch level, cast roster, illustration tier, major world mechanic), lock those in, update `world/blueprint.md` & `context.md`, then proceed to Stage 2.
- **Heavy / Full Control:** Collaboratively refine each section of `world/blueprint.md` until the creator explicitly approves the architecture, then update `context.md` and proceed to Stage 2.
