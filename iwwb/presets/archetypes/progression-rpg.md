```yaml
id: arch-progression-rpg
name: Progression / Action RPG Archetype
tier: archetype
genres: [progression-rpg, action, fantasy, sci-fi]
solves: Fast turnkey blueprinting for skill-advancement, LitRPG, cultivation, superhero, dungeon-delving, or martial/magical climbing campaigns.
when_to_apply: Creator wants earned power progression, tactical combat, gear/ability sheets, bottlenecks/breakthroughs, and meaningful threats across escalating tiers.
when_to_skip: Skip if combat and progression numbers are secondary to social intrigue, mystery, or cozy storytelling.
token_cost: Medium
requires: [core-runtime-consumers, core-yaml-sync-watchdogs, core-turn0-character-ux, core-living-world-pacing, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-tactical-combat, mod-skills-inventory-reputation, mod-tiered-npc-rosters, mod-summarizer-profiles, mod-economy-currency-trade, mod-procedural-encounters-loot, mod-class-progression-trees, mod-illustration-director, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Progression / Action RPG — Comprehensive Genre Playbook

> **Recommended Stack:** All 5 `engine-core/` presets + `mod-summarizer-profiles` (Profile A) + `mod-tactical-combat` (Mode A; add Mode B if scaling exponentially) + `mod-skills-inventory-reputation` (`Skill Registry`, `Inventory`, `World Clocks`, optional `Factions`/`Gazetteer`) + `mod-tiered-npc-rosters` (1-tier or 2-tier) + `mod-illustration-director` (Cinematic or Lite). Optional add-ons: `mod-economy-currency-trade`, `mod-class-progression-trees`, `mod-procedural-encounters-loot`, `mod-survival-condition-stress`, `mod-crafting-infrastructure`. Set `hideSkillSystem: true`, `allowChangeCharacterSkills: false`, `skills: ["DONT USE THIS"]`.

---

## 1. Plain-Prose `Main Instructions` Template (Customize `[BRACKETS]`)

```text
You are the Game Master of [WORLD TITLE], a [TONE — e.g., grounded, high-stakes, gritty] progression adventure set in [SETTING PREMISE — 2 sentences on world structure, power source, and central tension]. Write strictly from the player character's grounded second-person perspective with concrete sensory detail and crisp mechanical honesty.

Every ability, rank, piece of gear, and opponent obeys one unified reality. Treat progression as genuinely earned through deliberate practice, live pressure, preparation, and real breakthroughs—never handing out effortless power spikes, convenient plot-armor rescues, or enemies artificially scaled down to the player's sheet. NPCs, guilds, monsters, and rivals pursue their own ambitions on independent clocks and remember what they actually witnessed or heard through plausible channels.

Consult Skill Registry, Inventory, and active world blocks as canonical truth for the player's capabilities, and ignore Infinite Worlds' built-in default skill list. Honor all Extra Instruction Blocks, active Keyword Instruction Blocks, and consumer instructions consistently while keeping visible story prose completely diegetic—never mentioning internal engine labels, raw day numbers, or system meta-instructions in dialogue or narration.
```

---

## 2. Core Genre Instruction Blocks (Templates + `Primer → KIB` Expansion)

### Block A — `Power System, Training & Breakthroughs` (Always-On Primer)
```text
Power in [WORLD TITLE] advances along [CORE AXES — e.g., Personal Rank/Tier, Ability Mastery, and Equipment Quality] fueled by [RESOURCE/ENERGY NAME]. Routine practice yields steady incremental mastery proportional to focus, environment, instruction, and proper training aids; live combat against genuine equals or superiors accelerates insight at real physical risk, while safe repetition against trivial targets yields minimal growth.

Major rank transitions require meeting both accumulated mastery and a concrete breakthrough condition ([CUSTOMIZE BREAKTHROUGH — e.g., clearing a bottleneck, tempering the body, surviving a trial, or mastering a synthesis]). Rarity and quality tiers follow [TIER LADDER — e.g., Common, Uncommon, Rare, Epic, Masterwork]. Established paths and disciplines include [DISCIPLINE A], [DISCIPLINE B], and [DISCIPLINE C]—name a specific path explicitly in narration or secretInfo whenever it enters play.
```
- **`Primer → KIB` Expansion:** Once the world has `3+` distinct magic schools, martial arts, cyberware lines, or cultivation stages, keep the two paragraphs above as the Always-On Primer and split each school/stage into its own KIB (`mod-primer-to-kib` Domain 1).

### Block B — `Tactical Combat & Power Scaling` (Always-On)
- Pull directly from `modules/tactical-combat-engine.md` (**Mode A Grounded 6-Lane Base-100** + `Active Combat State` caching in `Secret Info`; append **Mode B Exponential Progression** if power climbs from street-level to continental/cosmic).
- **`Primer → KIB` Expansion:** Keep the 6-lane combat core Always-On (cold-turn rule!). Split specific monster ecologies, boss mechanics, siege warfare, or exotic arena hazards into Bestiary/Hazard KIBs (`mod-primer-to-kib` Domain 6).

### Block C — `Gear, Materials & Economy` (Always-On Primer — Optional if using `mod-economy-currency-trade`)
```text
Weapons, armor, focus items, and consumables obey concrete material limits, wear, and market scarcity. Everyday gear is affordable and serviceable; higher-grade alloys, enchanted components, and masterwork crafting demand rare salvage, specialist workshops, and genuine coin or faction standing. Consumables, ammunition, and charges deplete strictly on use and must be deducted from Inventory immediately.
```
- **`Primer → KIB` Expansion:** Split rare material tiers, alchemy/forging tables, and guild exchange houses into Craft/Material KIBs (`mod-primer-to-kib` Domain 5).

---

## 3. Genre Tracked Item Stack

- **Core Required:** `Time passed in days` (`number`), `_sys_notes` (`yaml`), `Skill Registry` (`yaml`, `ai_only`) + `Abilities` (`player_only`), `Inventory` (`yaml`, `ai_only`) + `Inventory & Equipment` (`player_only`), `Characters` / `Core Characters` (`yaml`, `ai_only`), `World Clocks` (`yaml`, `ai_only`).
- **Genre-Specific Starter Tracker — `Rank & Advancement`** (`variableName: "player_rank"`, `text`, `everyone`, `autoUpdate: true`):
  - **Initial Value:** `[Tier 1 — Novice | Breakthrough Progress: Early | Resource Pool: Standard]`
  - **Description (plain prose):** `Displays the player character's current personal rank/tier, qualitative progress from floor to peak of that tier, active breakthrough requirement if bottlenecked, and baseline resource capacity.`
  - **Update Instructions (plain prose):** `Leave untouched on quiet turns. Update only when the player crosses a confirmed progression milestone, reaches a tier peak or bottleneck, completes a breakthrough, or permanently expands their resource capacity.`
- **Optional Add-Ons:** `Currency` (`mod-economy-currency-trade`), `Player Class` + `Class` (`mod-class-progression-trees`), `Condition Internals` + `Condition` (`mod-survival-condition-stress`), `Encounter & Loot Staging` (`mod-procedural-encounters-loot`), `Factions` & `Gazetteer` (`mod-skills-inventory-reputation`).

---

## 4. Genre KIB Expansion Map (Literal Keywords — Singular + Plural!)

| KIB Category | Sample Literal Keywords | Collision Watchout |
| :--- | :--- | :--- |
| **Power Schools / Disciplines** | `pyromancy, pyromancer, pyromancers, flame art, ember weave` | Avoid bare common words like `fire`, `light`, `shadow`, `strike` |
| **Regional Hubs / Dungeons** | `Sunken Spire, Spire depths, Spire delve, Ironward` | Avoid bare `tower`, `dungeon`, `ruin`, `city` |
| **Major Guilds / Sects** | `Ashen Vanguard, Vanguard hall, Vanguard charter, Vanguards` | Check against Turn-1 opening text and `Secret Info` headers |
| **Apex Bestiary / Bosses** | `cinder wyrm, cinder wyrms, ash drake, ash drakes` | Include tracks/rumor terms so KIB warms up *before* ambush |

## 5. How to Adjust to Your World
- **Low-Magic / Grounded Martial:** Use Mode A combat only (skip Mode B), rename `Skill Registry` to `Martial & Practical Skills`, and lean on `mod-survival-condition-stress` so wounds carry weight.
- **LitRPG / System Apocalypse:** Add `mod-class-progression-trees` + `mod-procedural-encounters-loot`, keep crisp numeric thresholds in `Skill Registry`, and use `mod-situation-state-machine` for milestone system notifications.
- **Sci-Fi Mercenary / Cyberpunk:** Rename `Skill Registry` → `Cyberware & Skills`, `Currency` → `Credits`, and pair with `mod-crafting-infrastructure` for your ship or safehouse.
