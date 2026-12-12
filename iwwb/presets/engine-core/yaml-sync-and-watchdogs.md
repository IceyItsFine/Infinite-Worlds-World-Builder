```yaml
id: core-yaml-sync-watchdogs
name: YAML Registries, Zero-Token Sheet Sync & Compaction Watchdogs
tier: base
genres: [universal]
solves: Tracker 10,000-char silent rollbacks, frozen Turn-0 <<...>> displays, AI list index crashes, True/False/Null write-drops, and wasted AI tokens on player displays.
when_to_apply: Include whenever a world has at least one YAML Tracked Item (recommended for virtually every world with inventory, abilities, NPCs, factions, quests, or structured notes).
when_to_skip: Skip only in pure-prose micro-worlds that use zero YAML Tracked Items.
token_cost: 0-token (PawScript)
requires: []
conflicts_with: []
pairs_well_with: [core-three-band-memory, mod-skills-inventory-reputation, mod-tiered-npc-rosters]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# YAML Registries, Zero-Token Sheet Sync & Compaction Watchdogs

## Design Intent & Guardrails
- **Non-Null Flat Keyed Maps:** Every empty YAML tracker starts with `_schema_version: 1` (never blank, never `{}`). Every entry uses a stable `lowercase_underscore_id` key (never an AI-updated YAML list `[]`).
- **Boolean-Prefix Ban:** Never start any Tracked Item display `name` with `True`, `False`, or `Null`.
- **Sparse Fields:** Tell the AI to omit zero, `false`, or unused optional keys; guard projections with `.exists()`.
- **Self-Zeroing `10,000`-Char Compaction Watchdog:** Evaluates to `""` (`0` tokens) until the tracker nears the hard `10,000`-char ceiling, then prints exact live length and commands space-freeing **first**.
- **Repeatable `0`-Token Sheet Projection Trigger:** One `triggerOnTurn: "1"` (`canTriggerMoreThanOnce: true`) `effectRunScript` trigger auto-prunes depleted stacks and refreshes every `player_only` Text sheet tracker after AI `stateVariablesUpdates`.

---

## Standard YAML Registry Initial Value

```yaml
_schema_version: 1
```

---

## Standard Live `10,000`-Char Compaction Watchdog (Paste into `updateInstructions`)

Replace `$my_tracker`, `My Tracker`, `30` (key cap), `7200` (warn char threshold), and `6500` (target char threshold) to fit the specific tracker:

```text
<<if(try($my_tracker.count(), 0) > 30 or try(("" & $my_tracker).characters().count(), 0) > 7200, "MANDATORY COMPACTION: My Tracker is at " & try(("" & $my_tracker).characters().count(), 0) & " / 10,000 chars! On this turn you MUST FIRST trim verbose summaries, omit zero/false/unused optional fields, or archive inactive entries below 6,500 chars BEFORE adding any new entry.\n\n", "")>>
```

---

## Standard Post-Turn `Sync Player Sheet Views` Trigger (`schemaVersion: 2.6`)

- **Flags:** `triggerOnStartOfGame: false`, `triggerMidGame: false`, `canTriggerMoreThanOnce: true`, `advancedLogic: false`
- **Condition:** `triggerOnTurn` with `data: "1"`
- **Effect (`effectRunScript` — customize to this world's active trackers):**

```text
# 1. Auto-prune depleted inventory stacks safely (guarded to avoid 0-match Debug notices)
if try($inventory.where(name.exists() and qty.exists() and qty <= 0).count(), 0) > 0
  $inventory.where(name.exists() and qty.exists() and qty <= 0).remove()

# 2. Refresh 0-token player_only sheet views from canonical ai_only YAML registries
$inventory_sheet = first_available($inventory.where(name.exists()).format_each('[{status}] {name}{if(qty.exists() and qty > 1, " x" & qty, "")} — {summary}').join("\n"), "None")
$abilities_sheet = first_available($ability_registry.where(name.exists()).format_each('[{name}{if(rank.exists(), " | " & rank, "")}] — {summary}').join("\n"), "None")
$reputation_sheet = first_available($reputation_registry.where(persona.exists()).format_each('{persona}{if(unlinked.exists() and unlinked, " [Alias]", "")} — {standing}: {basis}').join("\n\n"), "None established.")
```

*(Also place the matching `<<first_available(...)>>` expression inside each `player_only` sheet tracker's `initialValue` so Turn 0 displays cleanly before Turn 1's post-turn script runs.)*
