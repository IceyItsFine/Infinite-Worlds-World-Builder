# Infinite Worlds Runtime Execution Pipeline & Memory Lifecycle (V12 LTM)

> Reference for `schemaVersion: 2.6` and Infinite Worlds V12 Long-Term Memory. Consult this when designing `evaluationRequest`, `descriptionRequest`, `Secret Info`, `summaryRequest`, and end-of-turn triggers.

---

## 1. Exact Per-Turn Execution Order

```mermaid
flowchart LR
    A["Turn 0: Start-of-Game Triggers\n(triggerOnStartOfGame: true)"] --> B["Player Input"]
    B --> C{"Custom Input\nor Preset Option 1–3?"}
    C -- "Custom Input" --> D["evaluationRequest\n(freeform thinking guide;\nno hard output parser)"]
    C -- "Preset Option 1–3\n(BYPASSES Evaluation!)" --> E["descriptionRequest\n→ outcomeDescription"]
    D --> E
    E --> F["secretInfo\n+ stateVariablesUpdates\n(AI Tracked Item writes)"]
    F --> G["Normal triggerEvents\n(list order, deterministic,\n0 AI tokens)"]
    G --> H["Every 6 Turns:\nsummaryRequest → V12 LTM\n+ FULL STM Wipe"]
```

---

## 2. Critical Turn-Pipeline Rules

1. **Turn 0 (`triggerOnStartOfGame: true`):** Fires after `Play as <Name>` and **before** `firstInput` reaches the Storytelling AI. Unlocks `effectChangeFirstAction`, background overrides, other-character overrides, and Turn-0 cleanup scripts (`effectRunScript`).
2. **Preset Choices (`option1..3`) Bypass `evaluationRequest` Completely:** `evaluationRequest` runs before `descriptionRequest` **only on custom player input** and has no hard-coded output parser. Clicking one of the 3 preset choices jumps **straight to `descriptionRequest`**. Therefore, `descriptionRequest` MUST include a compact preset-turn fallback so critical math, combat state, and continuity checks are never silently skipped.
3. **`outcomeDescription` Is Generated BEFORE `secretInfo` and `stateVariablesUpdates`:** Never instruct `Secret Info` to *"audit and rewrite the narrative before outputting"*—that impossible retroactive command triggers huge token-burning recalculation spirals. Instead:
   - Put pre-narrative math/verdicts in `evaluationRequest` (with a compact preset-turn fallback in `descriptionRequest`).
   - Have `Secret Info` commit true authoritative values immediately to Tracked Items even if narrative prose slipped.
   - Write a `Next-Turn Correction Plan` slot inside `Secret Info` that next turn's `evaluationRequest` and `descriptionRequest` read to reconcile smoothly in-fiction.
4. **End-of-Turn `triggerEvents[]` Run AFTER AI Tracked Item Writes in List Order:** Deterministic, `0` AI tokens. Lower triggers see values written by both AI `stateVariablesUpdates` and any `effectRunScript` positioned above them.
5. **State Caching in `Secret Info` Saves Thinking Credits:** Carrying active multi-turn tactical profiles (combat lanes, durability/reserves, affliction loads, range) in `Secret Info` significantly lowers Beat 2+ Thinking credit usage without bloating permanent Tracked Items.

---

## 3. Strict `6`-Turn `STM` Wipe & V12 LTM Mechanics

Infinite Worlds keeps up to **`6` live turns** verbatim in Short-Term Memory (`STM`). Strictly **every `6` turns** (`T6, T12, T18, ...`), IW runs `summaryRequest` to update its structured **V12 Long-Term Memory** (`7` buckets + `Current situation`), and then **wipes `STM` completely**:

1. **`Story` (Base-6 Pyramid `6 → 36`):** Each `6`-turn cycle appends a Level `(1)` paragraph; every six `(1)` paragraphs (`36` turns) fold into one Level `(2)` paragraph.
2. **`Current situation`:** Single overwritten live snapshot.
3. **`Key moments` (Never Pruned by Age):** Star-rated (`★` / `★★` / `★★★`) exact-turn beats retained all the way back to Turn `1`. Keep `Key moments` selective so 200+ turn saves stay high-signal.
4. **`Characters` (Native 4-Tier Database + Hard Caps + Auto-Compaction):**
   - Tiers: `player`, `major`, `recurring`, `minor`.
   - Hard per-character ceilings: **`12` `Developments`** and **`25` `Facts`**. Condense routine repetitions rather than burning slots on minor errands.
   - Absent `minor` NPCs (`~54+` turns idle or confirmed deceased) automatically shed `Personality`/`Voice`/`Appearance`/`Location`/`Goals`/`Background`/`Clothing` via **`Compact: True`**, keeping only core identity + `0–3` `Facts`.
5. **`Plot threads`:** Active multi-scene arcs, each carrying `2–3` retrieval `Keywords`.
6. **`Secrets` (Short-Horizon Rolling Eviction Buffer — NOT Permanent!):**
   - IW evicts older secrets on a short rolling window (**`~15` surviving secrets / last `~3` summarization cycles / `~18` turns**).
   - **Mandatory Rule:** Never trust native LTM `Secrets` for multi-arc conspiracies, hidden identities, secret vows, or long mysteries! Store enduring secrets (`>18` turns) in a persistent AI Tracked Item (e.g., `_sys_notes` `core_*`) or reinforce them into `Facts`/`Lore`. Use native `Secrets` as a short-horizon dramatic-irony buffer tagged with `[known to <actor(s)>]`.
7. **`Lore` (Keyword-Indexed Campaign Worldbuilding):** Every `Lore` item carries `1–3` `[keywords: ...]` tags used for selective retrieval. Always include a **`"Campaign Lore Only (No System Rules)"`** clause in `summaryRequest` so always-on game mechanics do not crowd out genuine campaign worldbuilding.
8. **`Future notes`:** Upcoming dates, deadlines, and pending hooks.

### Additional V12 Engine Properties
- **Selective Per-Turn Retrieval:** IW V12 does **not** inject the entire stored LTM every turn—it injects roughly **`~15%–25%`** via keyword matching (`Lore`, `Plot threads`) and scene relevance, keeping long-campaign LTM prompt costs bounded even past 200 turns.
- **The "Frozen Header" Blind Spot:** V12 excels at *appending* dated `Facts` and `Developments`, but is sticky about *overwriting* top-of-card headers (`One liner`, `Goals`, `Background`, `Location`) and early-initialized `"Not yet shown"` `Voice` slots. Never treat LTM `One liner`/`Goals` as authoritative for live stats—defer to Tracked Items, and explicitly instruct `summaryRequest` to overwrite stale headers on major rank/arc shifts and replace `"Not yet shown"` `Voice` slots once a character speaks in play.
- **Mandatory `>=10`-Turn Survival Floor for Temporary Handoff Notes:** Because `STM` wipes strictly every `6` turns, keeping `recent_t*` handoff notes alive for **`>=10` turns** guarantees every handoff crosses at least one full `6`-turn summarization cycle + `STM` wipe with a `4`-turn safety margin.
