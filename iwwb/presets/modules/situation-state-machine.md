```yaml
id: mod-situation-state-machine
name: Data-Driven Situation State Machine
tier: module
genres: [mystery, political, progression-rpg, horror, sandbox]
solves: Flaky AI-billed triggerOnEvent triggers, one-shot plot milestones re-firing, cluttered AI context full of already-spent triggers, and hallucinated event IDs crashing scripts.
when_to_apply: Apply when your world has 3+ authored story milestones, secrets, reveals, unlocks, or repeatable state-driven triggers (e.g., mystery clue breakthroughs, faction coups, ritual awakenings, phase shifts) that should fire deterministically at 0 AI-trigger cost.
when_to_skip: Skip in purely emergent sandboxes with no authored milestone triggers, or if a single simple triggerOnPawScript already handles your only milestone.
token_cost: 0-token (PawScript)
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [core-living-world-pacing, mod-skills-inventory-reputation]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Morwen's Situation State Machine (Infinite Worlds Wiki), modernized for IW 2.6 flat-map YAML safety
```

# Data-Driven Situation State Machine

## Design Intent & Guardrails
- **How It Works (Two YAML Trackers + Deterministic Triggers + Cleanup Script):**
  1. **`Situations` (`situations`, `yaml`, `ai_only`, `autoUpdate: false`):** Read-only menu of currently available situations (`when` condition + `oneshot: true/false`). Because the cleanup script deletes fired one-shots automatically, the AI **only ever sees live, unfired situations**.
  2. **`Situation Buffer` (`situation_buffer`, `yaml`, `ai_only`, `autoUpdate: true`):** Flat keyed map (`_schema_version: 1`) where the AI writes `situation_id: true` ONLY on the turn that situation's `when` condition actually occurs in narrative. *(Using a flat keyed map instead of a YAML list prevents `$set` index-out-of-range crashes if two situations trigger on the same turn!)*
  3. **One Deterministic Trigger per Situation (`triggerOnPawScript`):** Checks `try($situation_buffer.item("vault_opened", false), false) = true` and fires its deterministic effects (modify Instruction Block, unlock KIB/message, run script, swap visibility).
  4. **Final Cleanup Trigger (MUST sit LAST in `triggerEvents[]`):** Repeatable `triggerOnTurn: "1"` `effectRunScript` that removes any fired `oneshot: true` entry from `$situations` and clears `$situation_buffer` back to `_schema_version: 1`—cleanly ignoring any hallucinated IDs.

---

## Tracked Item 1: `Situations` (`variableName: "situations"`, `yaml`, `ai_only`, `autoUpdate: false`)

```yaml
_schema_version: 1
vault_opened:
  when: "The player physically opens the sealed archive vault."
  oneshot: true
curfew_broken:
  when: "The player is spotted outside after dusk curfew by a watch patrol."
  oneshot: false
```

## Tracked Item 2: `Situation Buffer` (`variableName: "situation_buffer"`, `yaml`, `ai_only`, `autoUpdate: true`)

- **Initial Value:** `_schema_version: 1`
- **Update Instructions (plain prose):**
```text
Leave Situation Buffer untouched on turns when no entry in Situations occurred. Whenever the confirmed events of this turn satisfy the when condition of an exact key in Situations, add that exact key here with value true. Never invent keys that are not listed in Situations, and preserve _schema_version: 1.
```

## Final Cleanup Trigger (`effectRunScript` — Place LAST in `triggerEvents[]`)

```text
# Remove fired one-shot situations from catalog and reset buffer safely
if try($situation_buffer.keys().where(value() != "_schema_version").count(), 0) > 0
  if try($situations.where(oneshot.exists() and oneshot and $situation_buffer.contains(key())).count(), 0) > 0
    $situations.where(oneshot.exists() and oneshot and $situation_buffer.contains(key())).remove()
  $situation_buffer.where(key() != "_schema_version").remove()
```

*(Note: Verify any custom multi-trigger state machine script in Infinite Worlds' official PawScript Sandbox before live play.)*
