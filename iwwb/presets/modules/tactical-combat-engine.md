```yaml
id: mod-tactical-combat
name: Tactical Combat & Contest Resolution Engine
tier: module
genres: [progression-rpg, action, fantasy, sci-fi, survival, sandbox]
solves: Inconsistent combat math, "softball" enemies that fold on Turn 1, repetitive high-cost Thinking recalculations on Beat 2+, and power drops after tier-ups.
when_to_apply: Apply whenever combat, duels, tactical clashes, or contested physical/magical feats are a core appeal. Pick ONE of the 3 modes below (Grounded 6-Lane, Exponential Progression, or Narrative-Merit).
when_to_skip: Skip in pure slice-of-life, cozy romance, or non-violent mystery worlds where physical clashes are rare and simple narrative common sense suffices.
token_cost: Medium
requires: [core-runtime-consumers]
conflicts_with: []
pairs_well_with: [mod-tiered-npc-rosters, mod-skills-inventory-reputation, mod-illustration-director]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original (Narrative-Merit mode inspired by Obscure Idiolect's narrative evaluation pattern on the IW Wiki)
```

# Tactical Combat & Contest Resolution Engine

> **Select ONE mode in `world/blueprint.md` and include ONLY that mode in your world JSON.**

---

## Mode A — Grounded 6-Lane Base-100 Engine (Recommended for Tactical RPG / Action)

### Core Architecture
- Anchor an average trained baseline combatant at **Base Score 100** across **6 Combat Lanes**:
  1. **Sense (`S`):** Detection, feint reading, ambushes, spell/threat recognition.
  2. **Move (`M`):** Footwork, positioning, gap closing, evasion, flight/maneuver.
  3. **Body (`B`):** Physical resilience, poise, stamina, absorbing trauma.
  4. **Ward (`W`):** Shields, armor, barriers, counters, magical/tech defenses.
  5. **Strike (`Atk`):** Weapon, spell, ranged, or conceptual offense.
  6. **Cadence (`Cad`):** Tempo and multi-action budget per Combat Beat (`100% / 65% / 40% / 25%` diminishing rhythm for rapid chained actions).
- **Beat-Based Exchanges:** Resolve clashes beat by beat—comparing offensive `Strike` + `Move`/`Sense` against `Ward` + `Body` + positioning, tracking derived **Durability (`Dur #/#`)**, **Reserves (`Res #/#`)**, **Affliction Loads (`L`)**, and **Range/Cover**.
- **`Secret Info` State Caching (Major Credit Saver):** During an active multi-turn fight, carry the active combatants' 6-lane profiles, `Dur #/#`, `Res #/#`, active afflictions, range, and pre-woven setups inside `Secret Info`'s `Active Combat State` block so Beat 2+ reuses settled numbers instead of recomputing them from scratch (cuts Beat 2+ Thinking cost dramatically without bloating permanent Tracked Items).

### Plain-Prose Template (Mode A — Extra Instruction Block)

```text
Resolve physical and supernatural contests through concrete Beat-based exchanges using six comparative capability lanes anchored at 100 for a standard trained baseline combatant: Sense (detection and feint reading), Move (footwork, evasion, and range control), Body (toughness, poise, and stamina), Ward (armor, shields, counters, and defensive fields), Strike (offensive force and precision), and Cadence (action tempo using diminishing multi-action effectiveness of 100 percent, 65 percent, 40 percent, and 25 percent within a Beat).

Compare the active combatants' concrete abilities, gear, injuries, and positioning identically for the player and every NPC. Track derived Durability, Reserves, active Affliction Loads, Range, and Cover across Beats. During any ongoing multi-turn fight, cache the active 6-lane profiles and current Durability, Reserves, Afflictions, and Range inside secretInfo under Active Combat State so subsequent turns update from the settled state instead of recalculating from scratch. Narrate the decisive physical or conceptual interaction—where a guard breaks, which step clears a threat arc, or whose reserves fail first—without pulling punches when a hostile combatant intends real harm.
```

---

## Mode B — Exponential Progression Add-On (Progression Fantasy / Superhero / High-Scale Sci-Fi)

Append this plain-prose paragraph to Mode A ONLY when power scales across dramatic tiers (street → army → mountain → planetary):

```text
Across major progression tiers, scale baseline lane scores multiplicatively by tier [CUSTOMIZE MULTIPLIER, e.g., 3x or 10x per full Tier] and apply rarity, equipment, and specialization multipliers consistently. Enforce a No-Regression Tier-Up Floor: advancing to a higher tier or fusing abilities never reduces a combatant's effective output below 1.15x their peak output immediately prior to advancing, preserving mastered precision, speed, and range. Scale environmental collateral strictly to the force that escapes the clash and the durability of the local terrain.
```

---

## Mode C — Narrative-Merit Resolution (Story-First / Low-Crunch Worlds)

Use this instead of Mode A when you want crisp, consequential fights with zero numeric lane math:

```text
Resolve physical conflicts and tense contests strictly on fictional merit rather than numeric stat rolls: weigh preparation, leverage, equipment, terrain, surprise, injuries, and established competence equally for the player and every NPC. Outmatched or unprepared actors suffer real setbacks, wounds, capture, or forced retreat rather than plot-armor escapes, while clever positioning, preparation, or overwhelming advantage settles exchanges decisively without dragging into artificial back-and-forth turns.
```
