# Modern Triggers, Editor Surfaces & Formatting Rules (`schemaVersion: 2.6`)

> Reference for triggers, Start-of-Game hooks, `Customize character` UX, `Other characters`, `Video prompt instructions`, and plain-prose editor rules.

---

## 1. Zero-Token Deterministic Triggers (`triggerEvents[]`)

Triggers execute in list order at **`0` AI tokens** after AI `stateVariablesUpdates` (or at Turn 0 before Turn 1 when `triggerOnStartOfGame: true`). Prefer deterministic triggers over AI-billed `triggerOnEvent`:

| Capability | Serialized Type (`schemaVersion: 2.6`) | Typical Use |
| :--- | :--- | :--- |
| **PawScript Condition** | `triggerOnPawScript` (`category: "condition"`) | Auto-blank a one-shot intro Instruction Block the exact turn a milestone appears in YAML—permanently saving input credits at `0` AI evaluation cost. |
| **Start-of-Game (Turn 0)** | `triggerOnStartOfGame: true`, `triggerMidGame: false` | Fires after `Play as <Name>` before `firstInput`. Unlocks `effectChangeFirstAction`, background changes, and Turn-0 template cleanup scripts. |
| **Per-PC & Custom Openings** | `triggerOnCharacter` / `triggerOnPawScript` → `effectChangeFirstAction` | Gives every premade character a bespoke Turn-1 opening, plus lets Custom Characters override Turn 1 via a `0`-token `player_only` `Opening Action` field (`<<$opening_action.trim()>>`). |
| **Repeatable Post-Turn Script** | `triggerOnTurn: "1"` (`canTriggerMoreThanOnce: true`) → `effectRunScript` | Auto-prunes depleted `qty <= 0` stacks, refreshes all `player_only` sheet displays, and retires Turn-1 intake strings once imported. |
| **Visibility Switching** | `effectModifyTrackedItemDetails` (`overrideVisibility: true`, `visibility: "hidden"`) | Hides Turn-1 setup intake boxes (`Starting Skills`, `Starting Gear`, `Opening Action`) cleanly at Turn 2. |
| **Blocking Player Prompts** | `effectPresentChoice` (*Present choice to player*) / `effectRequestInput` (*Request player input*) | Pauses turn flow until the player selects or types an answer and writes directly to `targetTrackedItemId` (note camelCase `Id`). For `effectPresentChoice`, always include `message`, `choices`, `valueDelimiter` (`"newline"`), `selectionMode` (`"single"`), `minSelections` (`null` for single), `maxSelections` (`null` for single), `updateMode` (`"replace"`), `targetTrackedItemId`, and `path` (`""`). For `effectRequestInput`, include `requestText`, `inputMode` (`"single"`/`"multi"`), `requiresInput` (`true`/`false`), `targetTrackedItemId`, and `path` (`""`). |

> **Native Tracked-Item ID Rule (`7–9` Char Alphanumeric):** When importing a world via **Misc advanced features → Show raw JSON → Import JSON**, Infinite Worlds preserves `^[A-Za-z0-9]{7,9}$` `trackedItems[].id` values verbatim (e.g., `k5AXALFAw`), but regenerates underscore or >9-char IDs (like `ti_setup_mode`) without remapping `triggerEvents[]` (`<Invalid value>`). Always compile builds via `tools/build_iw_json`, which automatically converts friendly source `id:` aliases into deterministic 9-char base62 IDs and rewrites every character and trigger reference so blank-world imports bind cleanly on the first try. Prefer `$variableName` scripts (`effectRunScript` / `triggerOnPawScript`) over `effectSetTrackedItemValue` / `triggerOnTrackedItem` whenever practical.

---

## 2. `Customize character` UX Pattern

- The `Customize character` panel displays **only** each character-initialized Tracked Item's **field label (`name`)** and **`initialPCValue`**—it does **NOT** display the Tracked Item's `description` beside the input box.
- **Required Pattern:**
  1. Put overall custom-character instructions inside `Custom Character`'s **`ABOUT` (`description`)** field.
  2. Pre-fill each `"character"`-initialized field's `initialPCValue` with clear `[TEMPLATE ...]` text (e.g., `"[TEMPLATE - replace or leave untouched to improvise on Turn 1] ..."`).
  3. Attach a Turn-0 `triggerOnStartOfGame: true` + `triggerOnCharacter: ["<CustomCharID>"]` + `effectRunScript` trigger that clears untouched `[TEMPLATE` boxes cleanly before Turn 1 reaches the AI.

---

## 3. Additional Editor Surfaces

- **`Other characters (optional)`:** Lazy-loaded authored NPCs—only `Brief summary` is sent to the AI until the turn *after* the character (or their max-2-word `Location`) is mentioned. Includes a dedicated Image AI toggle (`Appearance`, `Clothing`—**avoid mentioning footwear**, as IW warns it forces full-body shots). **Important:** Unchosen entries in `Player Characters` do **NOT** exist in the world unless also added to `Other characters` or seeded into world state.
- **`Video prompt instructions`:** 4th specialist slot; unbilled on normal turns, runs only when a player generates video on a turn illustration; supports `<<$videoDuration>>` and `<<$videoStyle>>`.
- **`Misc advanced features`:**
  - *Show the PawScript Expression Editor button:* Shows exactly which editor boxes accept live `<<...>>`.
  - *Enable AI-specific instruction blocks (`enableAISpecificInstructionBlocks`):* Gates individual Extra Instruction Blocks by AI model.
  - *Show raw JSON:* Direct JSON inspection and import/edit inside the editor.

---

## 4. Strict Prose-Only Editor Constraint

- Infinite Worlds instruction blocks and specialist consumer slots (`instructions`, `instructionBlocks[]`, `evaluationRequest`, `descriptionRequest`, `summaryRequest`, KIB `content`) expect **plain prose paragraphs only**.
- **NEVER** emit Markdown `#` headings, Markdown tables (`|---|`), or `- ` bullet lists inside paste-ready instruction/consumer fields. Reserve Markdown strictly for `world/blueprint.md`, `context.md`, and author notes.
