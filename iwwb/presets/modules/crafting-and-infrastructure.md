```yaml
id: mod-crafting-infrastructure
name: Crafting, Holdings, Bases & Infrastructure Engine
tier: module
genres: [progression-rpg, survival, political, sci-fi, fantasy, sandbox]
solves: Forgotten base upgrades, vanished ship repairs, arbitrary free crafting without materials/time, and disappearing staff or workshop upkeep.
when_to_apply: Apply when the player owns, builds, upgrades, or manages workshops, strongholds, starships, taverns, estates, trade posts, or specialized crafting operations.
when_to_skip: Skip in nomadic, short-arc, or character-focused stories where the player never builds or manages fixed holdings, vehicles, or crafting pipelines.
token_cost: Low
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [mod-economy-currency-trade, mod-skills-inventory-reputation, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Crafting, Holdings, Bases & Infrastructure Engine

## 1. Plain-Prose Instruction Block Template (`Crafting, Holdings & Infrastructure`)

```text
Treat workshops, vehicles, estates, outposts, and crafting projects as tangible assets governed by materials, skilled labor, time, and upkeep. Crafting or modifying meaningful equipment requires appropriate workspace access, tools, consumed stock from Inventory, and realistic working hours or days—never conjuring complex gear instantaneously from vague salvage. Owned holdings and vehicles recorded in Infrastructure retain their exact condition, crew or staff, storage capacity, defenses, upgrades, and recurring upkeep costs across scenes and time skips.
```

---

## 2. Tracked Item 1 — `Infrastructure` (`variableName: "infrastructure"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:** `_schema_version: 1`
- **Example Entry Shape:**
```yaml
_schema_version: 1
# ashford_smithy:
#   name: "Ashford Lane Smithy"
#   kind: "Workshop"
#   location: "Lower Ward, Oakhaven"
#   condition: "Operational; bellows patched"
#   staff: "1 apprentice (Tomas)"
#   capabilities: "Iron/steel forging, armor repair; lacks crucible for alloy work"
#   upkeep: "12 Silver/month (next due Day 30)"
```
- **Description (plain prose):**
```text
Flat YAML registry of player-owned or controlled holdings, bases, workshops, ships, vehicles, and long-term construction/crafting projects keyed by stable snake_case asset_id. Each entry stores name, kind, location, condition, capabilities, and optional staff, upkeep, or project_progress (omit unused optional keys). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try($infrastructure.count(), 0) > 20 or try(("" & $infrastructure).characters().count(), 0) > 7000, "MANDATORY INFRASTRUCTURE COMPACTION: Infrastructure is at " & try(("" & $infrastructure).characters().count(), 0) & " / 10,000 chars! Trim field summaries under 20 words and remove sold, destroyed, or abandoned assets BEFORE adding new entries.\n\n", "")>>Leave Infrastructure untouched on turns where no holding, vehicle, staff assignment, upgrade, damage, or crafting project changed. Record acquisitions, repairs, upgrades, damage, and active multi-day project progress accurately under stable keys, omitting unused optional fields and preserving _schema_version: 1.
```

---

## 3. Tracked Item 2 (Optional) — `Holdings & Assets` (`variableName: "holdings_sheet"`, `text`, `player_only`, `autoUpdate: false`)
- **Initial Value:**
```text
<<first_available($infrastructure.where(name.exists()).format_each('[{kind}] {name} ({location}) — {condition} | {capabilities}{if(upkeep.exists(), " | Upkeep: " & upkeep, "")}').join("\n"), "None")>>
```
- **Add to `Sync Player Sheet Views` (`effectRunScript`):**
```text
$holdings_sheet = first_available($infrastructure.where(name.exists()).format_each('[{kind}] {name} ({location}) — {condition} | {capabilities}{if(upkeep.exists(), " | Upkeep: " & upkeep, "")}').join("\n"), "None")
```

---

## 4. Primer → KIB Expansion Path
- Keep general crafting and upkeep logic in the compact Always-On block above. Move deep **Crafting Recipes, Ship Class Specs, Alchemy Tables, or Settlement District Upgrades** into dedicated on-demand **KIBs** (`keywords`: discipline name, ship class, workshop type, material names).

## 5. How to Adjust to Your World
- **Starship / Sci-Fi Crew:** Pre-populate the starter ship in `initialValue` with `hull`, `fuel`, `modules`, `crew`, and `damage` keys so every jump or battle leaves persistent wear.
- **Cozy Shopkeeper / Tavern:** Focus fields on `reputation_hook`, `menu_or_stock`, `staff`, `upgrades`, and `monthly_rent`.
- **Kingdom / Domain Play:** Add `garrison`, `income`, and `morale` fields and pair with `mod-economy-currency-trade` and `Factions`.
