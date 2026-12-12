```yaml
id: mod-skills-inventory-reputation
name: Core YAML Registries Pack (Abilities, Inventory, Factions, Reputation, Gazetteer, Clocks)
tier: module
genres: [progression-rpg, political, survival, fantasy, sci-fi, mystery, sandbox]
solves: Messy text-blob inventories, lost faction columns, forgotten quests/world clocks, alias-bleeding reputation, and redundant AI token spend on player sheets.
when_to_apply: Cherry-pick ONLY the specific registries your world actually uses (e.g., Inventory + Gazetteer for Survival; Factions + Reputation + World Clocks for Political; Abilities + Inventory + Quests for RPG).
when_to_skip: Never blindly add all six registries to a world that doesn't need them—each unused AI-visible tracker adds static input tokens.
token_cost: Low
requires: [core-yaml-sync-watchdogs, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-tactical-combat, mod-tiered-npc-rosters, mod-procedural-encounters-loot, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Core YAML Registries Pack (Complete Turnkey Templates)

> **Cherry-Pick Rule:** Include ONLY the registries justified by `world/blueprint.md`. Every registry uses `dataType: "yaml"`, `initialValue: "_schema_version: 1"`, `autoUpdate: true`, flat snake_case keys, sparse optional fields, and a live `0`-token `("" & $var).characters().count()` watchdog.

---

## 1. Inventory (`inventory`, `ai_only`) + `Inventory & Equipment` (`inventory_sheet`, `player_only`)

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# steel_hunting_knife:
#   name: "Steel Hunting Knife"
#   status: "Equipped"
#   qty: 1
#   summary: "Balanced belt blade; holds a keen edge"
```
- **Description (plain prose):**
```text
Flat YAML registry of every item, weapon, armor piece, tool, or consumable stack owned by the player keyed by stable snake_case item_id. Each entry stores name, status (Equipped, Carried, or Stored at location), positive whole-number qty (omit or 1 for uniques), and concise mechanical summary under 18 words. Stack identical consumables under one key; split keys if part moves to storage. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($inventory.count(), 0) > 35 or try(("" & $inventory).characters().count(), 0) > 7200, "MANDATORY INVENTORY COMPACTION: Inventory is at " & try(("" & $inventory).characters().count(), 0) & " / 10,000 chars! Condense summaries under 14 words, merge identical stacks, and drop worthless junk BEFORE adding new items.\n\n", "")>>Leave Inventory untouched when nothing was acquired, equipped, moved, damaged, consumed, or lost. Add acquired items under stable snake_case keys, increment matching stacks, deduct exact consumed quantities (setting qty to 0 or removing exhausted entries), and update status when items move between Equipped, Carried, and Stored. Preserve unrelated entries and _schema_version: 1.
```
- **`player_only` Sheet `initialValue` & `Sync Player Sheet Views` line:**
```text
$inventory_sheet = first_available($inventory.where(name.exists()).format_each('[{status}] {name}{if(qty.exists() and qty > 1, " x" & qty, "")} — {summary}').join("\n"), "None")
```

---

## 2. Ability / Skill Registry (`skill_registry`, `ai_only`) + `Abilities` (`skills_sheet`, `player_only`)

> **Naming Rule:** NEVER name this tracker `"True Skills"`—always use `"Skill Registry"`, `"Ability Registry"`, `"Spellbook"`, or `"Cyberware & Skills"`.

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# field_medicine:
#   name: "Field Medicine"
#   rank: "Journeyman"
#   summary: "Stops heavy bleeding, sets splints, and diagnoses common toxins."
#   visuals: "Steady hands, neat linen wraps"
```
- **Description (plain prose):**
```text
Canonical GM-only YAML registry of the player character's skills, spells, perks, or techniques keyed by stable snake_case skill_id. Each entry stores name, rank (or tier/level), concise mechanics summary under 30 words, and optional visuals (under 12 words). Omit zero, false, or unused optional fields such as progress, target, cooldown, suppressed, or bottlenecked. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try(("" & $skill_registry).characters().count(), 0) > 6800, "MANDATORY SKILL REGISTRY COMPACTION: Skill Registry is at " & try(("" & $skill_registry).characters().count(), 0) & " / 10,000 chars! Never delete earned abilities—trim all summaries under 25 words, visuals under 10 words, and omit all zero/false/empty optional fields.\n\n", "")>>Leave Skill Registry untouched on turns with no confirmed skill gain, advancement, training credit, bottleneck, or suppression change. Update only the specific abilities affected by confirmed turn events, keeping rules event-agnostic (record outcomes established by world instructions without inventing new progression rules here). Omit zero/false optional keys and preserve _schema_version: 1.
```
- **`player_only` Sheet `Sync Player Sheet Views` line:**
```text
$skills_sheet = first_available($skill_registry.where(name.exists()).format_each('[{name}{if(rank.exists(), " | " & rank, "")}]{if(suppressed.exists() and suppressed, " (suppressed)", "")} — {summary}').join("\n"), "None")
```
- **Zero-Token Active Constraint Watchdog (optional, paste into `evaluationRequest`):**
```text
<<if(try($skill_registry.where(name.exists() and ((bottlenecked.exists() and bottlenecked) or (suppressed.exists() and suppressed))).count(), 0) > 0, "ACTIVE ABILITY CONSTRAINTS: " & $skill_registry.where(name.exists() and ((bottlenecked.exists() and bottlenecked) or (suppressed.exists() and suppressed))).format_each('{name} ({if(bottlenecked.exists() and bottlenecked, "BOTTLENECKED ", "")}{if(suppressed.exists() and suppressed, "SUPPRESSED", "")})').join("; ") & ".", "")>>
```

---

## 3. Factions (`factions`, `ai_only`)

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# iron_lantern_guild:
#   name: "Iron Lantern Guild"
#   hq: "East Wharf Foundry"
#   reach: "Regional (coastal ports)"
#   agenda: "Monopolize salvage rights before winter storms"
#   standing: "Neutral; cautious interest"
#   last_day: 4
```
- **Description (plain prose):**
```text
Flat YAML registry of active factions, guilds, houses, corporations, or institutions keyed by stable faction_id. Each entry stores name, hq, reach, active agenda (under 18 words), standing with the player, and numeric last_day of direct contact. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($factions.count(), 0) > 28 or try(("" & $factions).characters().count(), 0) > 7000, "MANDATORY FACTIONS COMPACTION: Factions is at " & try(("" & $factions).characters().count(), 0) & " / 10,000 chars! Trim agendas under 15 words and remove defunct or irrelevant minor groups BEFORE adding new factions.\n\n", "")>>Leave Factions untouched when no faction changes standing, territory, agenda, or contact state. Update only changed fields without overwriting hq or reach with dates or prose. Preserve _schema_version: 1.
```

---

## 4. Reputation Registry (`reputation_registry`, `ai_only`) + `Reputation` (`reputation_sheet`, `player_only`)

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# public_name:
#   persona: "Corin Vale"
#   standing: "Reliable courier"
#   public_reach: "Harbor District"
#   circle_reach: "Dockworkers, minor customs clerks"
#   basis: "Delivered storm-bound cargo intact without opening seals"
```
- **Description (plain prose):**
```text
Flat YAML registry tracking how different publics, circles, or factions perceive the player character—and any separate unlinked aliases or masks—keyed by persona_id. Each entry stores persona, optional unlinked: true (omit when false), standing, public_reach, circle_reach, and basis (concrete feats or rumors driving reputation). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($reputation_registry.count(), 0) > 16 or try(("" & $reputation_registry).characters().count(), 0) > 6500, "MANDATORY REPUTATION COMPACTION: Reputation Registry is at " & try(("" & $reputation_registry).characters().count(), 0) & " / 10,000 chars! Merge overlapping local rumors and trim basis strings under 20 words BEFORE adding new personas.\n\n", "")>>Leave Reputation Registry untouched when no public deed, rumor spread, scandal, or alias exposure changed how groups view the player. Keep unlinked aliases strictly separated until a plausible information channel exposes the connection in play. Preserve _schema_version: 1.
```
- **`player_only` Sheet `Sync Player Sheet Views` line:**
```text
$reputation_sheet = first_available($reputation_registry.where(persona.exists()).format_each('{persona}{if(unlinked.exists() and unlinked, " [Unlinked Alias]", "")} — {standing}\nPublic: {public_reach} | Circles: {circle_reach}\nKnown For: {basis}').join("\n\n"), "None established.")
```

---

## 5. Gazetteer (`gazetteer`, `ai_only`)

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# oakhaven_port:
#   name: "Oakhaven"
#   region: "South Coast"
#   links: "2d north to Redpass; 4d sea east to Saltspire"
#   control: "Merchant Council"
#   notable: "Tidal drydocks, strict contraband checks after dusk"
```
- **Description (plain prose):**
```text
Flat YAML spatial reference of visited or established settlements, regions, stations, and landmarks keyed by place_id. Each entry stores name, region, concrete travel links (distances or days to neighbors), control, and notable features (under 18 words). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($gazetteer.count(), 0) > 32 or try(("" & $gazetteer).characters().count(), 0) > 7000, "MANDATORY GAZETTEER COMPACTION: Gazetteer is at " & try(("" & $gazetteer).characters().count(), 0) & " / 10,000 chars! Merge minor rooms into their parent district and trim notable strings under 15 words BEFORE adding new locations.\n\n", "")>>Leave Gazetteer untouched unless a new meaningful settlement, route, border shift, or control change was established in play. Preserve established travel times so geography never contradicts itself. Preserve _schema_version: 1.
```

---

## 6. World Clocks (`world_clocks`, `ai_only`) & Quest Log (`quest_log`, `ai_only_boring`)

- **YAML Initial Value & Entry Shape:**
```yaml
_schema_version: 1
# tariff_vote:
#   title: "Solstice Harbor Tariff Vote"
#   owner: "Merchant Council"
#   status: "Active"
#   clock_day: 14
#   stakes: "Doubles foreign cargo fees if smuggling ring isn't exposed"
```
- **Description (plain prose — adapt for either `World Clocks` or `Quest Log`):**
```text
Flat YAML registry of active off-screen timelines, faction deadlines, or player commitments keyed by stable clock_id. Each entry stores title, owner, status (Active, Resolved, Expired), numeric clock_day (or due_day) matched against Time passed in days, and stakes (under 18 words). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($world_clocks.count(), 0) > 22 or try(("" & $world_clocks).characters().count(), 0) > 6800, "MANDATORY CLOCKS COMPACTION: World Clocks is at " & try(("" & $world_clocks).characters().count(), 0) & " / 10,000 chars! Delete Resolved or Expired clocks (logging lasting outcomes in _sys_notes) BEFORE adding new clocks.\n\n", "")>>Leave World Clocks untouched when no timeline started, shifted, or resolved. Advance autonomous third-party clocks naturally on their clock_day even if the player ignores them. Preserve _schema_version: 1.
```
- **Zero-Token Due-Clock & Deadline Watchdogs (paste into `evaluationRequest`):**
```text
<<if($world_clocks.where(clock_day.exists() and status = "Active" and clock_day > 0 and clock_day <= $time_passed_in_days).count() > 0, "DUE WORLD CLOCKS (Day " & $time_passed_in_days & "): " & $world_clocks.where(clock_day.exists() and status = "Active" and clock_day > 0 and clock_day <= $time_passed_in_days).format_each('{title} [Day {clock_day}]').join("; ") & ".", "")>>
<<if($quest_log.where(due_day.exists() and status = "Active" and due_day > 0 and due_day <= $time_passed_in_days).count() > 0, "DUE QUEST DEADLINES (Day " & $time_passed_in_days & "): " & $quest_log.where(due_day.exists() and status = "Active" and due_day > 0 and due_day <= $time_passed_in_days).format_each('{title} [Day {due_day}]').join("; ") & ".", "")>>
```

---

## How to Adjust to Your World
- **Mystery / Noir:** Rename `Inventory` or add a compact `Evidence Board` YAML tracker (`clue_id`: `item`, `found_at`, `links_to`, `verified`) projected to a `player_only` `Case File` sheet!
- **Sci-Fi / Space:** Rename `Gazetteer` to `Star Chart` (`links` in light-years / jump fuel days) and `Skill Registry` to `Augments & Proficiencies`.
- **Cozy / Slice-of-Life:** Keep only `Quest Log` (renamed `Commitments & Plans`) and skip `Factions`, `Reputation`, and `Skill Registry`.
- **Primer → KIB Expansion:** Keep these trackers lean (`<=20` words per summary); move rich backstory for any major faction, city, or magic school into dedicated KIBs using `modules/primer-to-kib-expansion.md`.
