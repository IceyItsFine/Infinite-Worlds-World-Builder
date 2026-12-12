```yaml
id: mod-procedural-encounters-loot
name: Procedural Encounter & Loot Table Generators
tier: module
genres: [progression-rpg, survival, fantasy, sci-fi, sandbox]
solves: Predictable AI-invented encounters, repetitive "mysterious glowing dagger" loot, and uncalibrated reward/threat scaling in dungeon-crawl or wilderness worlds.
when_to_apply: Apply in dungeon-delving, frontier exploration, monster-hunting, or tabletop-style RPG worlds where randomized encounters or tiered loot drops are a major joy.
when_to_skip: Skip in tightly authored narrative, political, mystery, or slice-of-life worlds where encounters and items should always be hand-driven by plot logic.
token_cost: 0-token (PawScript)
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [mod-tactical-combat, mod-skills-inventory-reputation, mod-dynamic-weather, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Morwen's Encounter Generator & Loot Generator (Infinite Worlds Wiki), adapted for IW 2.6 hidden-config PawScript workflows
```

# Procedural Encounter & Loot Table Generators

## 1. Plain-Prose Instruction Block Snippet (Add to Exploration / Combat Block)

```text
When the player triggers a wilderness travel hazard, enters an unexplored ruin or sector, or searches a defeated threat or cache, draw from Encounter & Loot Staging when a fitting pre-rolled entry is present, grounding its exact behavior, appearance, and market value in the local setting before removing the consumed staging key. Never invent uncalibrated mythic artifacts out of thin air when the staging cache or local economy dictates ordinary salvage.
```

---

## 2. Tracked Item 1 — `Encounter & Loot Staging` (`variableName: "encounter_staging"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:**
```yaml
_schema_version: 1
next_encounter:
  kind: "Encounter"
  tier: "Low-Moderate"
  summary: "3 scavengers disputing a stalled supply cart; nervous, lightly armed"
next_loot:
  kind: "Loot"
  rarity: "Common"
  summary: "Weathered brass compass, 2 days dried rations, serviceable iron knife"
```
- **Description (plain prose):**
```text
Compact GM-only staging queue holding 1-2 pre-calibrated encounter hooks and salvage/loot drops keyed by snake_case slot IDs. Consume a matching entry when play triggers a random encounter or search, then delete that consumed key so the post-turn script refills a fresh calibrated entry at zero token cost. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try($encounter_staging.count(), 0) > 8 or try(("" & $encounter_staging).characters().count(), 0) > 3000, "MANDATORY STAGING COMPACTION: Encounter & Loot Staging has excess entries! Keep only 1-2 active staging hooks and delete all consumed keys.\n\n", "")>>Leave Encounter & Loot Staging untouched when no random encounter or loot search occurred. Whenever a staged encounter or loot entry is introduced into play, delete its key from Encounter & Loot Staging in the same turn so the automated trigger can stage a fresh entry. Preserve _schema_version: 1.
```

---

## 3. Zero-Token Refill Trigger (`Refill Encounter & Loot Staging`)
- **Flags:** `triggerOnStartOfGame: false`, `triggerMidGame: false`, `canTriggerMoreThanOnce: true`
- **Condition (`triggerOnPawScript`):**
```text
not try($encounter_staging.next_encounter.exists(), false) or not try($encounter_staging.next_loot.exists(), false)
```
- **Effect (`effectRunScript` — customize entries to your setting's biomes & rarity economy; test in PawScript Sandbox before import!):**
```text
set $seed = (try($game.turn_number, 1) * 13 + try($time_passed_in_days, 0) * 7) % 4
if not try($encounter_staging.next_encounter.exists(), false)
  if $seed = 0
    $encounter_staging.next_encounter = {kind: "Encounter", tier: "Low", summary: "Stranded courier repairing a snapped axle; wary of bandits"}
  else if $seed = 1
    $encounter_staging.next_encounter = {kind: "Encounter", tier: "Moderate", summary: "2 territorial apex predators stalking fresh tracks along the ridge"}
  else if $seed = 2
    $encounter_staging.next_encounter = {kind: "Encounter", tier: "Moderate", summary: "Rival salvage crew claiming first-find rights over a half-buried cache"}
  else
    $encounter_staging.next_encounter = {kind: "Encounter", tier: "High", summary: "Armed patrol or regional hazard moving on an independent schedule"}

if not try($encounter_staging.next_loot.exists(), false)
  if $seed = 0
    $encounter_staging.next_loot = {kind: "Loot", rarity: "Common", summary: "Serviceable tool kit, coil of hemp rope, modest local coin"}
  else if $seed = 1
    $encounter_staging.next_loot = {kind: "Loot", rarity: "Uncommon", summary: "Reinforced craftsman component, sealed reagent vial, region map scrap"}
  else if $seed = 2
    $encounter_staging.next_loot = {kind: "Loot", rarity: "Common", summary: "Clean medical wraps, preserved rations, tradeable pelts or scrap"}
  else
    $encounter_staging.next_loot = {kind: "Loot", rarity: "Rare", summary: "Marked guild heirloom or precision weapon bearing an identifiable crest"}
```

---

## 4. Primer → KIB Expansion & How to Adjust to Your World
- **Primer → KIB:** Keep staging summaries `<=18` words; include exact KIB creature/material names in those summaries so the moment an encounter appears in narration, its matching Bestiary or Material **KIB** activates cleanly!
- **Sci-Fi Salvage / Space:** Swap road encounters for derelict beacons, customs sweeps, pirate cutters, and salvageable hull modules / encrypted data cores.
- **High-Scale Progression RPG:** Branch the refill script on `$player_tier` or region danger level so starter zones never drop endgame relics and deep hazard zones stay lethal.
