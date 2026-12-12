```yaml
id: core-turn0-character-ux
name: Turn-0 Setup, Modern Custom Character UX & Per-PC Openings
tier: base
genres: [universal]
solves: Blank/confusing Customize Character screens, raw [TEMPLATE] placeholders leaking into Turn 1, generic one-size-fits-all First Actions, mid-game intake-box clutter, and native skill list interference.
when_to_apply: Include in every world that offers a Custom Character slot, multiple premade characters, or custom tracked abilities.
when_to_skip: Skip custom-character template cleanup only if the world has a single fixed protagonist with no customizable character fields.
token_cost: 0-token (PawScript)
requires: []
conflicts_with: []
pairs_well_with: [core-yaml-sync-watchdogs, mod-skills-inventory-reputation]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Turn-0 Setup, Modern Custom Character UX & Per-PC Openings

## Design Intent & Guardrails
- Because Infinite Worlds' `Customize character` panel shows **only** each field's label (`name`) and `initialPCValue` (not `description`), put overarching character-creation instructions inside `Custom Character`'s **`ABOUT` (`description`)** field and clear `[TEMPLATE ...]` prompts inside each `"character"`-initialized field's `initialPCValue`.
- Wipe untouched `[TEMPLATE ...]` fields cleanly at **Turn 0** (`triggerOnStartOfGame: true`) via `effectRunScript` so raw placeholder instructions never reach Turn 1.
- Give each premade character a tailored **`effectChangeFirstAction`** Turn-0 trigger, and give Custom Characters (or edited premades) a `0`-token `player_only` **`Opening Action`** intake box + `Custom Opening Action Override` trigger.
- Hide one-shot intake boxes (`Starting Abilities`, `Starting Gear`, `Opening Action`) automatically at Turn 2 via `effectModifyTrackedItemDetails` (`visibility: "hidden"`).
- Suppress native IW skills when using custom tracked abilities (`hideSkillSystem: true`, `allowChangeCharacterSkills: false`, `skills: ["DONT USE THIS"]`).

---

## Custom Character `initialPCValue` Pattern

```text
Backstory:
[TEMPLATE - replace or leave untouched to improvise on Turn 1] Origins, ties, occupation, and what brings you to your opening scene.

Opening Action (visibility: player_only):
[TEMPLATE - optional custom opening scene or action; leave untouched to use the default world opening]
```

---

## Trigger 1: `Clean Untouched Custom Character Templates` (Turn 0)
- **Flags:** `triggerOnStartOfGame: true`, `triggerMidGame: false`, `canTriggerMoreThanOnce: false`
- **Condition:** `triggerOnCharacter` with `data: ["<CUSTOM_CHAR_ID>"]`
- **Effect (`effectRunScript`):**
```text
if try($backstory.starts_with("[TEMPLATE"), false)
  $backstory = ""
if try($appearance_and_clothing.starts_with("[TEMPLATE"), false)
  $appearance_and_clothing = ""
if try($starting_gear.starts_with("None - [TEMPLATE"), false)
  $starting_gear = "None"
if try($opening_action.starts_with("[TEMPLATE"), false)
  $opening_action = ""
```

## Trigger 2: `Custom Opening Action Override` (Turn 0)
- **Flags:** `triggerOnStartOfGame: true`, `triggerMidGame: false`, `canTriggerMoreThanOnce: false`
- **Condition (`triggerOnPawScript`):**
```text
try($opening_action.trim(), "") != "" and not try($opening_action.starts_with("[TEMPLATE"), false)
```
- **Effect (`effectChangeFirstAction`):**
```text
<<$opening_action.trim()>>
```

## Trigger 3: `Hide Starting Intake Boxes` (Turn 2)
- **Flags:** `triggerOnStartOfGame: false`, `triggerMidGame: false`, `canTriggerMoreThanOnce: false`
- **Condition:** `triggerOnTurn` with `data: "2"`
- **Effects:** One `effectModifyTrackedItemDetails` per intake box. Always include **all 11 keys** inside `data` (omitting `overrideName` or other override flags causes an IW Save validation `KeyError`; `tools/build_iw_json` also auto-fills missing keys when compiling `.json` triggers):

```json
{
  "id": "eff_hide_opening_action",
  "type": "effectModifyTrackedItemDetails",
  "trackedItemID": "ti_opening_action",
  "data": {
    "trackedItemID": "ti_opening_action",
    "name": "Opening Action",
    "description": "",
    "updateInstructions": "",
    "autoUpdate": false,
    "visibility": "hidden",
    "overrideName": false,
    "overrideDescription": false,
    "overrideUpdateInstructions": false,
    "overrideAutoUpdate": false,
    "overrideVisibility": true
  }
}
```
