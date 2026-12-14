# Stage 4 — Playtest & Iterate (Seamless Turn-Export & Feedback Engine)

> **Goal:** Turn real Infinite Worlds live play—captured via 1-click `Turn <N>.txt` exports (`tools/iw-turn-exporter-v1.2.3.zip`), player/beta feedback notes, or exported world JSONs—into surgical, verified patches (`_v2.json`, `_v3.json`, ...) in **1–2 turns**, and keep long-running saves aligned with updated world versions via selective **`⬆ Patch LTM`** JSON patches.

---

## 1. Fast Playtest Capture & Intake

*(If the creator dropped an already-built world `.json` that has not been onboarded into `context.md` / `world/blueprint.md` yet, run `iwwb/workflow/00-import-existing-world.md` first!)*

### Recommended 1-Click Capture & LTM Patch Setup (`tools/iw-turn-exporter-v1.2.3.zip`)
- Unzip `tools/iw-turn-exporter-v1.2.3.zip` and load it unpacked in Chrome/Edge/Brave (60 seconds—instructions inside its `README.md`).
- **Enable World Debug Tools in Infinite Worlds (Recommended):** Open Infinite Worlds' **World debug tools** (*"Here be dragons"*) menu and check all 6 options (**Instructions sent to the AI**, **Trigger status**, **AI thinking and evaluation**, **Long term memory**, **Include "Extra-hidden" tracked items in "Hidden tracked items" view**, and **PawScript**). The exporter still works without them (capturing narrative, Secret Info, standard trackers, and `+Cost`), but **Extra-hidden tracked items** is needed to capture `ai_only` YAML trackers and **Long term memory** is required for `+LTM` exports and **`⬆ Patch LTM`**.
- Click **`📁 Folder`** on Infinite Worlds' floating bar and select this workspace's **`playtests/`** folder.
- Click **`⬇ Export Turn`** (`☑ +Cost` on by default; check **`☑ +LTM`** whenever you want a full Long-Term Memory audit or live-save LTM migration patch). Every `Turn <N>.txt` lands straight in `playtests/`.
- Click **`⬆ Patch LTM`** anytime you want to apply an assistant-generated JSON patch to an existing save's Long Term Memory (see §5 below).

### Supported Feedback Inputs in `playtests/` (or Pasted in Chat)
- One or more **`Turn <N>.txt`** exports from `iw-turn-exporter`
- **Creator or beta-tester notes** (`playtests/feedback.md` or inline chat observations like *"Turn 4 combat felt too soft"*, *"Costs spiked to 600 cr"*, *"NPC knew something from another room"*)
- **Updated world JSON** exported back from Infinite Worlds (if the creator edited anything directly in the GUI)
- **Cover image or portrait files** dropped into `world/art/` (or pasted in chat) for post-import visual tweaks or stylized cover title overlays (see `iwwb/workflow/03-validate-and-ship.md` §5)

---

## 2. Systematic Audit Protocol for `Turn <N>.txt` Exports

When inspecting one or more `Turn <N>.txt` files in `playtests/`, read the five diagnostic layers in order:

1. **Narrative & `Secret Info`:**
   - Did a preset choice (`option1..3`) bypass `evaluationRequest`, and did `descriptionRequest`'s fallback hold?
   - Did `Secret Info` attempt an impossible retroactive prose rewrite instead of writing a `Next-Turn Correction Plan`?
   - Did any NPC leak omniscient knowledge without a channel, or did combat/pacing stall or pull punches?
2. **World Debug (`Evaluation`, `Thinking`, `Active Instructions / Triggered KIBs`, `Triggers`, `PawScript`):**
   - Which KIBs activated? Did any KIB misfire on an everyday word or `Secret Info` header, or fail to fire because a plural/variant keyword was missing?
   - Did `Thinking` spiral into a massive recalculation loop (check for contradictory rules or missing `Active Combat State` caching)?
   - Did any trigger fail to fire, fire out of order, or log a PawScript runtime error / 0-match `.remove()` Debug notice?
3. **Tracked Items & Hidden Tracked Items:**
   - Did AI `stateVariablesUpdates` actually write every expected change (watch for `True`/`False`/`Null` tracker prefixes or `autoUpdate: false`)?
   - Are any YAML trackers approaching `7,000+` chars toward the hard `10,000`-char rollback ceiling?
   - Did `player_only` sheet displays refresh cleanly in sync with canonical `ai_only` YAML?
4. **`+Cost` Breakdown (When Captured):**
   - Compare actual billed credits (`Instructions`, `KIBs`, `Tracked Items`, `STM`, `LTM`, `Thinking`, `Visible Output`, `Images`) against `iwwb/platform/cost-estimation-model.md`.
   - Pinpoint the #1 credit driver (e.g., bloated Always-On block that should split via `mod-primer-to-kib`, expensive text-blob tracker rewrites that should become YAML, or Thinking spikes from unclear combat/math rules).
5. **`+LTM` Full Dump (When Captured):**
   - Audit **`Lore`** for leaked system rules (add/tighten `"Campaign Lore Only"` in `summaryRequest`).
   - Audit **`Characters`** for frozen `One liner`/`Goals` headers, sticky `"Not yet shown"` `Voice` slots, or exhausted `12`-Development / `25`-Fact caps.
   - Audit **`Secrets`** to verify enduring campaign truths (`>18` turns) are safely mirrored in `_sys_notes` `core_*` or confirmed `Facts`/`Lore` before V12's `~15`-secret rolling window evicts them.

---

## 3. Rapid Root-Cause Triage Matrix

| Observed Live Symptom | Most Likely Root Cause | Surgical Fix |
| :--- | :--- | :--- |
| AI never updates a YAML tracker (0 World Debug writes, credits still billed) | Tracker `name` starts with `True`/`False`/`Null`, `autoUpdate: false`, or `visibility` is `player_only`/`hidden` | Rename tracker away from boolean prefix (verify `variableName`), confirm `visibility: ai_only` + `autoUpdate: true` |
| *"Update was too large to store (up to 10000 characters)"* | Tracker exceeded hard `10,000`-char ceiling | Tighten sparse-field rules, lower `.characters().count()` watchdog threshold (`6,500–7,200`), or split into lifecycle tiers |
| `$set at 'foo.4' — index out of range` | AI-updated YAML list (`[]`) | Convert list to flat keyed map (`lowercase_underscore_id`) with `_schema_version: 1` |
| `player_only` sheet stays frozen at Turn 0 values | Missing or mis-ordered `Sync Player Sheet Views` `effectRunScript` trigger, or wrong `$variableName` | Check exact `variableName` and verify repeatable `triggerOnTurn: "1"` `effectRunScript` |
| KIB never activates (or fires every single turn) | Relying on Tracked Item text (not scanned!), missing plural/variant keyword, or keyword collides with `Secret Info` header | Add exact singular/plural keywords, add Always-On cold-turn pointer, or rename colliding `Secret Info` header |
| Math/combat/constraints skipped on some turns | Player clicked Preset Option 1–3, bypassing `evaluationRequest` | Strengthen compact preset-turn fallback inside `descriptionRequest` |
| Massive `Secret Info` / `Thinking` credit spike | Retroactive *"audit and rewrite prose"* command, model drafting full prose inside Thinking tokens, contradictory rules, or uncached multi-turn combat math | Use `Next-Turn Correction Plan`, add the ~45-word **No-Draft-Step** guard from `engine-core/runtime-and-consumers.md`, resolve rule conflicts, and cache `Active Combat State` in `Secret Info` |
| Sudden amnesia around Turn 9, 15, 21... | Async `6`-turn `STM`→`LTM` compression (post-T8, T14, T20...) dropped older turns out of `STM` (leaving only the `2` newest turns) and short-lived notes retired too early | Enforce `>=10`-turn survival floor on `recent_t*` ledger entries (safely clearing the `8–9` turn compression window) and sharpen `summaryRequest` |
| Long-running secret vanished after ~18–20 turns | Native V12 LTM `Secrets` evicts on a short rolling window (`~15` secrets / `~3` cycles) | Store enduring campaign secrets (`>18` turns) in `_sys_notes` `core_*` or a dedicated Tracked Item; treat native `Secrets` as a short-horizon buffer only |
| LTM `Lore` clogged with system rules or NPC cards stuck on old rank / `Voice: Not yet shown` | Missing `"Campaign Lore Only"` clause or V12 Frozen Header blind spot | Apply `modules/summarizer-profiles.md`: enforce `"Campaign Lore Only (No System Rules)"`, defer live stats to Tracked Items, and explicitly instruct `summaryRequest` to overwrite stale `One liner`/`Goals` and `"Not yet shown"` `Voice` slots |
| Per-turn credits higher than target weight class | Too much conditional lore in Always-On blocks, non-YAML multi-entry trackers, or redundant `formatExample` text | Split conditional lore into `0`-token KIBs (`mod-primer-to-kib`), convert multi-entry Text trackers to YAML + `player_only` sync, strip redundant `formatExample` |
| World feels dead/frozen or enemies pull punches | Brakes in procedure while accelerators live only in lore; structural accommodation | Apply `engine-core/living-world-and-pacing.md` fixes (PC-scoped escalation, `Continuing an Existing Course`, life-lived NPC competence) |
| NPCs quote off-screen conversations they couldn't hear | Omniscient narrator leak | Tighten Channel-Verified Knowledge rule in Main/Pacing block + `Secret Info` Three-Tier Knowledge Split |
| Custom Character saw raw `[TEMPLATE ...]` on Turn 1 | Turn-0 cleanup trigger missing `characterId` match or wrong `starts_with(...)` prefix | Fix `triggerOnCharacter` ID and exact prefix check in `Clean Untouched Templates` trigger |
| Images stare awkwardly at camera or look muddled | Missing orientation/back-to-camera rule or >200-word prompt bloat | Upgrade to `modules/illustration-director-pack.md` (Cinematic Director tier) |

---

## 4. Batch Feedback → Patch Proposal → Verified Bump (`_v(N+1).json`)

When processing multiple turn exports or mixed player feedback:

1. **Synthesize a Crisp Patch Proposal Table** before editing (or apply immediately in **Light** mode if the creator asked for direct fixes):
   `| # | Severity | Evidence (Turn / Note) | Root Cause | Exact Target Field(s) | Est. Cost Impact |`
2. **Apply Surgical Edits in `world/src/` (Never Hand-Patch Giant Raw JSONs!):** If `world/src/` isn't populated yet, run `tools/unpack_iw_json.py` (or `.ps1`) on the current build first. Edit ONLY the specific 1–2 `.txt`/`.json` files under `world/src/` that need patching—preserving every existing `id`, `characterId`, portrait, and untouched block!
3. **Compile Versioned Build:** Run `tools/build_iw_json.py` (or `.ps1`) to compile **`world/builds/<slug>_v(N+1).json`** in `<0.5s` (never overwrite `_vN.json`, keeping full rollback history!).
4. **Re-Validate & Report Before → After Diff:**
   - Run `tools/validate_iw_json.py` (or `.ps1`) and confirm `0` errors. If GUI mode is enabled, re-run `tools/export_gui_guide.py` (or `.ps1`).
   - Report a concise **Before → After** summary: bugs fixed, `WC_NoExpr` change, estimated `Caracal 2` / `Massive Cat` credit shift, and 2–3 exact things to verify on the next exported turn!
5. **Update `context.md`:** Increment `Current Build`, update `Last Est. Play Cost`, and add a 1-line entry to the Build & Iteration Log.

---

## 5. Migrating & Cleaning Existing Saves' Long Term Memory (`⬆ Patch LTM`)

### Why This Exists
When you iterate continuously on a world (`_v1.json` → `_v2.json` → `_v3.json`...) while continuing a **single live playthrough**, Infinite Worlds' Long Term Memory (LTM) carries forward artifacts from earlier versions of the world—superseded rules or terminology leaked into `Lore`, outdated tier/rank names, obsolete mechanics, frozen NPC `One liner`/`Goals`/`Voice` headers, or corrupted `Key moments`. Even after you import the upgraded world JSON, those old LTM entries keep getting retrieved and pulling the AI back toward earlier-version behavior.

Instead of abandoning a long-running playtest save or hand-editing dozens of LTM boxes in the browser, `tools/iw-turn-exporter-v1.2.3.zip` includes **`⬆ Patch LTM`** (requires **Long term memory** enabled in Infinite Worlds → **World debug tools**) so you can export your live save's LTM, let your IWWB assistant diff it against the **current** version of your world, and surgically patch **only** the stale/legacy fields—leaving every valid story memory 100% untouched.

### Fast 4-Step LTM Patch Loop
1. **Export Full LTM from Your Live Save:** On the active turn in Infinite Worlds, check **`☑ +LTM`** on the floating exporter bar and click **`⬇ Export Turn`** so `playtests/Turn <N>.txt` captures the full LTM tree.
2. **Ask Your Assistant to Audit & Generate a Patch:** Tell your assistant *"Audit my latest `+LTM` export against the current world version and generate an LTM patch JSON."*
3. **Generate a Surgical Patch JSON (`playtests/ltm_patch_v<N>.json` + Copy-Ready Chat Block):**
   - Compare every exported LTM section (`Story`, `Current situation`, `Key moments`, `Characters`, `Plot threads`, `Secrets`, `Lore`, `Future notes`) against the current `world/src/` / `world/builds/<slug>_vN.json` rules, terminology, and live tracked state.
   - Present a short summary table of every stale artifact found and why it conflicts with the current world version.
   - Write a minimal JSON file (e.g. `playtests/ltm_patch_v<N>.json`) using `iw-turn-exporter-v1.2.3`'s exact `"edits"` format:
     - Each edit specifies `"path"` (case- and underscore-insensitive, e.g., `["current_situation"]`, `["lore"]`, `["key_moments"]`, `["story"]`, `["plot_threads"]`, `["secrets"]`, `["future_notes"]`, or `["characters", "<Exact Character Name>", "one_liner" | "goals" | "voice" | "facts" | "developments" | "secrets"]`) plus ONE action: `"set"`, `"find"` + `"replace"`, or `"delete": true`.
     - For list fields (`story`, `key_moments`, `lore`, `secrets`, `plot_threads`, or character `facts`/`developments`/`secrets`), target entries with `"match"` (a unique substring; add `"all": true` only when intentionally targeting every matching item) or 0-based `"index"`.
     - **Strict Safety Guardrails:**
       - Never target read-only character `Names` (skipped automatically by the extension).
       - Never overwrite or delete valid campaign events, choices, or canon history—patch **only** stale earlier-version artifacts, leaked system rules, broken terminology, or frozen headers.
       - Keep `"match"` substrings specific enough to hit the exact intended item (verify uniqueness against the exported LTM dump before emitting!).

   ```json
   {
     "edits": [
       {
         "path": ["lore"],
         "match": "Legacy rule text from v1 that no longer applies",
         "delete": true
       },
       {
         "path": ["current_situation"],
         "find": "Old Term",
         "replace": "Updated Term"
       },
       {
         "path": ["characters", "Captain Mira Vance", "one_liner"],
         "set": "Harbor Watch captain investigating the solstice smuggling ring; cautious ally."
       }
     ]
   }
   ```

4. **Preview, Back Up & Apply in Infinite Worlds:**
   - Click **`⬆ Patch LTM`** on the floating bar, click **`📂 Load .json File`** to select `playtests/ltm_patch_v<N>.json` (or paste the JSON directly), and click **`🔍 Preview Diff Against Live LTM`**.
   - Keep **`☑ Save LTM JSON backup first`** checked (on by default) so a timestamped safety backup is saved automatically before any edit touches the page.
   - Click **`✓ Apply & Review (Manual Save)`** *(recommended default so you can inspect the staged edits in IW's LTM editor and click IW's own `Save changes` button)*, or **`⚡ Apply & Save Changes`** to stage all clean edits and request a save automatically (verify IW confirms the save).
