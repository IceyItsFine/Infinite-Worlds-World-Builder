# Stage 2 — Build & Customize (`schemaVersion: 2.6`)

> **Goal:** Turn `world/blueprint.md` + selected `iwwb/presets/` into a clean, cohesive, directly importable Infinite Worlds `schemaVersion: 2.6` JSON build in `world/builds/<slug>_v1.json`.

---

## 1. Load Only What This World Needs

Before drafting, read:
- `world/blueprint.md`
- `iwwb/platform/json-schema-2.6.md` and `iwwb/platform/yaml-and-pawscript.md`
- **ONLY the `1–2` matching Genre Archetype playbooks** (`iwwb/presets/archetypes/`) — use their `Main Instructions` template, genre Instruction Block templates, tracker stacks, and `Primer → KIB` expansion maps as your turnkey base!
- **ONLY** the specific `engine-core/`, `modules/`, and `custom/` preset files listed in `world/blueprint.md` (keep context lean and focused—never load unrelated genres!)

---

## 2. Fast Modular Authoring (`world/src/` → `tools/build_iw_json`)

**CRITICAL SPEED RULE:** **NEVER hand-write a giant escaped `.json` file from scratch!** Hand-escaping 50–100 KB of prose, YAML, PawScript, and 56 boilerplate root keys burns huge thinking time and invites syntax errors. Instead, write small, clean, unescaped plain-text source files in parallel under `world/src/` and let `tools/build_iw_json` compile them in `<0.5s`:

- `world/src/world.json` — Tiny ~15–30 line JSON (`title`, `version`, `recommendedAIModel`, `hideSkillSystem`, `allowChangeCharacterSkills`, `skills`, `imageModel: "gryphon"`, `imageStyle: "custom"`, plus bespoke `imageStyleCharacterPre`/`Post`, `imageStyleNonCharacterPre`/`Post`, and cover `imagePromptDetails`). Compiler auto-fills all 56 IW `2.6` defaults!
- `world/src/core/*.txt` — Raw unescaped prose files: `description.txt`, `background.txt`, `firstInput.txt`, `authorStyle.txt`, `instructions.txt`, `evaluationRequest.txt`, `descriptionRequest.txt`, `summaryRequest.txt`.
- `world/src/blocks/<NN>_<slug>.txt` — `name: <Block Name>` (+ optional `id:`) followed by `===content===` and raw plain prose.
- `world/src/kibs/<NN>_<slug>.txt` — `name:`, `keywords: kw1, kw2, kw3` (compiler converts to IW `2.6` string array!) followed by `===content===` and raw plain prose.
- `world/src/trackers/<NN>_<slug>.txt` — Header lines (`name:`, `variableName:`, `dataType:`, `visibility:`, `autoUpdate:`, `initialValueBasedOnPC:`) + `===initialValue===`, `===description===`, `===updateInstructions===` (+ optional `===formatExample===`). `positionInList` auto-indexes from filename sort order!
- `world/src/characters/<NN>_<slug>.txt` — `name:`, `characterId:` + `===description===` (`ABOUT`) + `===pc:<Exact Tracker Name>===` (compiler auto-resolves exact tracker `id` & `visibility` by name—zero orphan IDs!).
- `world/src/triggers/<NN>_<slug>.txt` (for `effectRunScript` / `effectChangeFirstAction` with raw unescaped PawScript under `===script===`; supports `condition: triggerOnCharacter | <Character Name>` auto-resolution!) OR `.json` (for multi-effect triggers like `effectModifyTrackedItemDetails` / `effectModifyInstructionBlock`).

Compile with:
- Python: `python tools/build_iw_json.py world/src world/builds/<slug>_v1.json`
- Windows PowerShell: `powershell -ExecutionPolicy Bypass -File tools\build_iw_json.ps1 world\src world\builds\<slug>_v1.json`

## 3. How Each Control Tier Builds

| Control Tier | Drafting & Review Rhythm |
| :--- | :--- |
| **Light** | Customize selected Engine Core + Genre Playbook + Module presets directly into parallel `world/src/` files in 1–2 fast batches, run `tools/build_iw_json` → `world/builds/<slug>_v1.json`, and jump immediately to Stage 3 validation. |
| **Medium** | Write engine plumbing files (`world/src/trackers/`, `triggers/`, `core/summaryRequest.txt`) automatically. Review the creative core (`instructions.txt`, custom `blocks/`, `kibs/`, `characters/`) in 2 tight batches, then compile with `tools/build_iw_json`. |
| **Heavy** | Author and review `world/src/` domain-by-domain (`core/` & `blocks/` & `kibs/` → `trackers/` → `characters/` → `triggers/`), then compile with `tools/build_iw_json`. |
| **Full Control** | Author and obtain explicit creator approval file-by-file inside `world/src/` before compiling `world/builds/<slug>_v1.json`. |

---

## 4. Non-Negotiable Build Quality Checklist (Apply While Writing)

1. **Customize Presets—Never Paste Generic Boilerplate (And Honor Custom `preserve_as_is` Modules):** Replace all `[BRACKETED]` placeholders, align vocabulary and examples to the world's genre/setting, and trim any preset paragraphs that do not apply to this world. For any custom module in `iwwb/presets/custom/` tagged `integration_mode: preserve_as_is`, preserve its original wording and structure verbatim (applying only the approved bare-minimum IW `2.6` compatibility fixes).
2. **Strict Plain-Prose Output:** Write `instructions`, `instructionBlocks[]`, `loreBookEntries[].content`, `evaluationRequest`, `descriptionRequest`, and `summaryRequest` as **clean plain-prose paragraphs only**—zero `#` headings, zero Markdown tables (`|---|`), zero `- ` bullet lists.
3. **Hard-ID Consistency:** Generate clean unique IDs for every Tracked Item, Instruction Block, KIB, Character (`characterId`), and Trigger. Verify every `possibleCharacters[].initialTrackedItemValues[].id`, `triggerOnCharacter`, `effectModifyTrackedItemDetails`, and `effectModifyInstructionBlock` matches an exact ID.
4. **YAML & PawScript Safety:**
   - Zero Tracked Item names starting with `True`, `False`, or `Null`.
   - Every empty YAML registry starts with `_schema_version: 1` (never blank or `{}`).
   - Every AI-updated YAML tracker includes sparse-field guidance and a `0`-token `("" & $var).characters().count()` compaction watchdog.
   - Single `=` equality everywhere in PawScript; guard every `.where(...).remove()` with `if try(...count(), 0) > 0`.
   - Pair every `ai_only` player-relevant YAML registry with a `0`-token `player_only` projection refreshed by the repeatable post-turn `Sync Player Sheet Views` script.
5. **KIB Precision:** Enumerate singular + plural + phrase variants in literal `keywords` (zero `<<...>>`), check against `Secret Info` headers and Turn-1 opening text, and ensure cold-turn rules have an Always-On pointer.
6. **Preset-Option Safety, Custom Gryphon Visuals & Modern Character UX:**
   - Ensure `descriptionRequest` includes a compact preset-turn fallback when `evaluationRequest` is bypassed.
   - **Default Custom Gryphon Image Style (New Worlds):** Unless the creator requested a specific stock IW preset or disabled illustrations, configure `world/src/world.json` with `"imageModel": "gryphon"`, `"imageStyle": "custom"`, and cohesive, genre-authentic `imageStyleCharacterPre`, `imageStyleCharacterPost`, `imageStyleNonCharacterPre`, and `imageStyleNonCharacterPost` wrappers (plus a matching cover `imagePromptDetails` object and clean `illustrationStyle*HighPriority: ""`—see `iwwb/presets/modules/illustration-director-pack.md` §0).
   - Populate `Custom Character`'s `ABOUT` (`description`) + `[TEMPLATE ...]` `initialPCValue` strings + Turn-0 cleanup trigger.
   - Set `hideSkillSystem: true`, `allowChangeCharacterSkills: false`, and `skills: ["DONT USE THIS"]` whenever using custom tracked skills.
   - Include a transparent storefront `description` noting recommended AI model and credit expectations, plus a clean **IWWB, Community & Custom Attribution Footer** (unless the creator asks to omit it) at the bottom of `world/src/core/description.txt` AND a matching **`designNotes`** credit entry in `world/src/world.json` (`0` AI play tokens): start with `Built with Infinite Worlds World Builder (IWWB v4) — build better worlds or contribute presets on the Infinite Worlds Wiki & GitHub.` and, whenever community-inspired presets or custom modules were used, append credits naming **only** the specific contributors whose presets/modules were actually applied (per each file's `attribution:` card — e.g., `Built with Infinite Worlds World Builder (IWWB v4) — build better worlds or contribute presets on the Infinite Worlds Wiki & GitHub. Systems inspired by TWNT (Storymaster), Morwen (Weather Engine), and Plucky Sweet Peach (No-Draft-Step) via the Infinite Worlds Wiki.`).

---

## 5. Stage Exit

Once `world/builds/<slug>_v1.json` is written, update `context.md` (`Active Stage: Stage 3 — Validate & Ship`, `Current Build: world/builds/<slug>_v1.json`) and proceed directly to `iwwb/workflow/03-validate-and-ship.md`.
