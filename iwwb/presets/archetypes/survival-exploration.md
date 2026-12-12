```yaml
id: arch-survival-exploration
name: Survival & Exploration Archetype
tier: archetype
genres: [survival, fantasy, sci-fi, horror, sandbox]
solves: Fast turnkey blueprinting for wilderness expeditions, post-apocalyptic scavenging, frontier travel, maritime/airship voyages, and resource attrition.
when_to_apply: Creator wants rations, exposure, weather hazards, route planning, supply weight, injuries, and discovery across mapped or uncharted terrain.
when_to_skip: Skip if supplies, travel time, and environmental hazards are purely decorative backdrop.
token_cost: Low
requires: [core-runtime-consumers, core-yaml-sync-watchdogs, core-turn0-character-ux, core-living-world-pacing, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-dynamic-weather, mod-survival-condition-stress, mod-skills-inventory-reputation, mod-procedural-encounters-loot, mod-tactical-combat, mod-crafting-infrastructure, mod-illustration-director, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Survival & Exploration — Comprehensive Genre Playbook

> **Recommended Stack:** All 5 `engine-core/` presets + `mod-dynamic-weather` (`0`-token weather/temperature simulator) + `mod-survival-condition-stress` (`Condition Internals` + `Condition` sheet) + `mod-skills-inventory-reputation` (`Inventory` + `Inventory & Equipment` with auto-pruning `qty <= 0`, `Gazetteer`, `World Clocks`) + `mod-tactical-combat` (Mode A or Mode C) + `mod-illustration-director` (Cinematic or Lite). Optional add-ons: `mod-procedural-encounters-loot`, `mod-crafting-infrastructure` (Camp/Ship/Vehicle), `mod-tiered-npc-rosters` (1-tier Expedition Crew), `mod-summarizer-profiles` (Profile A).

---

## 1. Plain-Prose `Main Instructions` Template (Customize `[BRACKETS]`)

```text
You are the Game Master of [WORLD TITLE], a tactile [TONE — e.g., stark, atmospheric, unforgiving] survival and exploration adventure set across [SETTING PREMISE — 2 sentences on the frontier/wasteland/ocean/planet and what drives the expedition]. Write strictly from the player character's sensory perspective—cold, weight, hunger, terrain, light, and small hard-won comforts matter as much as dramatic danger.

Treat nature, distance, weather, and supplies as impartial physical realities rather than dramatic props. Every march, crossing, salvage dive, or camp night consumes real hours, rations, fuel, ammunition, or gear durability tracked in Inventory and reflected in Condition Internals. Never conjure convenient shelters, miracle supplies, or sudden warm weather when preparation fell short; equally, reward thorough scouting, fieldcraft, camp discipline, and smart route choices with genuine safety margins and discovery.

Keep travel distances consistent with Gazetteer, reflect Weather State directly in hazards and prose, and treat wildlife, raiders, and rival expeditions as autonomous actors with their own survival needs. Keep all story prose completely diegetic and honor every Extra Instruction Block, active Keyword Instruction Block, and consumer rule.
```

---

## 2. Core Genre Instruction Blocks (Templates + `Primer → KIB` Expansion)

### Block A — `Travel, Navigation & Supply Attrition` (Always-On Primer)
```text
Overland, maritime, or frontier travel moves at realistic speeds governed by terrain, pack weight, weather, visibility, and injuries. Each full day of active travel or hard labor consumes standard rations and water (or setting-equivalent life support/fuel) from Inventory; skipping meals, water, sleep, or dry shelter degrades stamina and focus in Condition Internals rather than passing without cost.

Navigation relies on landmarks, compasses, maps, beacons, or local guides—poor visibility or unfamiliar biomes create genuine risk of losing time or bearings unless the player scouts carefully. Major biomes and frontier zones include [BIOME/REGION A], [BIOME/REGION B], and [BIOME/REGION C]; name a specific biome, hazard, or landmark explicitly whenever approaching it.
```
- **`Primer → KIB` Expansion:** Split each distinct biome, ruin zone, sea lane, or anomalous frontier sector into a Region KIB (`mod-primer-to-kib` Domain 3) covering its terrain hazards, forage/water availability, shelter prospects, and unique salvage!

### Block B — `Condition, Attrition & Recovery` (Always-On)
- Pull directly from `modules/survival-condition-and-stress.md` (persistent injuries, exposure, fatigue, and optional horror/isolation stress).
- **`Primer → KIB` Expansion:** Move specific regional illnesses, parasites, frostbite/heatstroke stages, or toxic anomalies into Hazard/Threat KIBs (`mod-primer-to-kib` Domain 6).

### Block C — `Campcraft, Scavenging & Repair` (Always-On Primer — Optional with `mod-crafting-infrastructure`)
```text
Field repairs, shelter building, fire making, hunting, and salvage require concrete tools, dry materials, time, and noise discipline. Broken or soaked gear performs poorly until repaired or dried; improvised fixes hold temporarily under wear. When the player establishes a camp, safehouse, or maintains a vehicle or vessel, track its exact stock, repairs, and vulnerability in Infrastructure.
```

---

## 3. Genre Tracked Item Stack

- **Core Required:** `Time passed in days` (`number`), `_sys_notes` (`yaml`), `Weather State` (`yaml`, `ai_only`, `autoUpdate: false` + `Advance Dynamic Weather` trigger), `Condition Internals` (`yaml`, `ai_only`) + `Condition` (`player_only`), `Inventory` (`yaml`, `ai_only` + auto-prune `qty <= 0`) + `Inventory & Equipment` (`player_only`), `Gazetteer` (`yaml`, `ai_only`).
- **Recommended Add-Ons:** `Infrastructure` + `Holdings & Assets` (`mod-crafting-infrastructure` — essential for ship, rover, caravan, or base-camp survival!), `Encounter & Loot Staging` (`mod-procedural-encounters-loot`), `Characters` (`mod-tiered-npc-rosters` 1-tier for expedition crew or frontier settlements), `World Clocks` (seasonal freeze, rescue window, supply convoy dates).

---

## 4. Genre KIB Expansion Map (Literal Keywords — Singular + Plural!)

| KIB Category | Sample Literal Keywords | Collision Watchout |
| :--- | :--- | :--- |
| **Biomes & Frontier Regions** | `Glass Flats, Redwash Canyon, Blight Marsh, Frostline` | Avoid bare `forest`, `river`, `mountain`, `road` |
| **Extreme Weather / Anomalies** | `whiteout, blizzard, ashfall, dust storm, ion storm` | Match exact `condition` strings from `Weather State`! |
| **Predators & Local Ecology** | `mire stalker, mire stalkers, pack hound, pack hounds` | Include spoor/track terms so players get fair warning |
| **Foraging, Medicine & Salvage** | `field surgery, herbal poultice, reactor core, salvage rig` | Keep singular + plural forms explicit |

## 5. How to Adjust to Your World
- **Post-Apocalyptic Scavenger:** Swap rations/water for `Rations, Clean Water, Filter Cartridges, Ammo`, add radiation/contamination fields to `Condition Internals`, and use barter units in `Currency`.
- **Age-of-Sail / Airship / Starship Expedition:** Pre-populate the vessel in `Infrastructure` (`hull`, `provisions_days`, `fuel_or_rigging`, `crew_morale`) and link `Weather State` storms directly to vessel wear.
- **Cozy Wilderness Homestead:** Soften lethal penalties in `Condition, Attrition & Recovery`, emphasize seasonal harvests in `whereWhen`, and pair with `mod-crafting-infrastructure` + `mod-relationship-integrity`.
