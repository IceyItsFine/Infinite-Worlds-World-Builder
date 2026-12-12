```yaml
id: mod-primer-to-kib
name: Primer-to-KIB Expansion Pack (6 Domain Blueprints)
tier: module
genres: [universal, fantasy, sci-fi, progression-rpg, political, survival, mystery, sandbox]
solves: Bloated Always-On instruction blocks burning credits every turn, KIBs that never fire because authors relied on Tracked Items or missing plurals, and broken cold-turn rules.
when_to_apply: Apply whenever any world system (Magic/Powers, Factions, Regions, Species/Cultures, Economy/Crafting, Bestiary/Hazards) grows past ~350–500 words or holds specific named lore/subsystems that are only needed in certain scenes.
when_to_skip: Skip in small micro-worlds whose entire Always-On prompt stays compact (<3,000 words) with no specialized sub-regions or deep lore catalogs.
token_cost: Low
requires: []
conflicts_with: []
pairs_well_with: [core-living-world-pacing, mod-skills-inventory-reputation, mod-economy-currency-trade, mod-crafting-infrastructure]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Primer-to-KIB Expansion Pack (6 Domain Blueprints)

## Core Split Rule (How `Primer → KIB` Actually Works on Infinite Worlds `2.6`)

Because Infinite Worlds scans **ONLY `playerAction`** (same-turn activation, 3 turns) and **recent `outcomeDescription` / `secretInfo`** (next-turn activation, 3 turns)—and **NEVER** Tracked Items or Instruction Blocks—with **case-insensitive exact whole-word matching and NO stemming**:

1. **Always-On Primer (`~120–280` words in an Extra Instruction Block):** Holds **cold-turn fundamentals** (rules that must apply *before* the player types a keyword) + **named anchor vocabulary** so the GM naturally writes exact KIB trigger words into `outcomeDescription` or `secretInfo` when a topic approaches (warming up the KIB for the next turn!).
2. **On-Demand KIBs (`loreBookEntries[]`, `~150–450` words each):** Hold deep sub-system rules, specific factions, regional customs, rare hazards, ritual recipes, or species lore.
3. **When to Split:** Keep a domain inside one Always-On block while it is under `~350` words. The moment you add `3+` distinct sub-factions, regions, schools of magic, species, or deep sub-mechanics, convert the Always-On block into a lean **Primer** and split each specific branch into its own **KIB**.
4. **Keyword Hygiene Rule:** Every KIB `keywords` field MUST be literal text only (zero `<<...>>`), explicitly list **singular, plural, and phrase variants**, and avoid colliding with fixed `Secret Info` headers, Turn-1 opening text, or everyday prose homonyms (`bank`, `ring`, `ward`, `mark`, `order`).

---

## Domain 1 — Magic / Power / Tech System (`Primer → School/Discipline KIBs`)

### Always-On Primer Template (Plain Prose)
```text
[POWER SYSTEM NAME] operates through [CORE RESOURCE OR COST] and obeys three universal cold-turn laws: [LAW 1 — source/fuel], [LAW 2 — hard limit or backlash], and [LAW 3 — how unpracticed attempts fail]. Established disciplines include [DISCIPLINE A], [DISCIPLINE B], and [DISCIPLINE C]. When a scene involves a specific discipline, technique school, or forbidden art, name that discipline explicitly in narration or secretInfo so its detailed mechanics apply cleanly.
```

### Expansion KIB Template (One KIB per School / Discipline / Subsystem)
- **Keywords pattern:** `[discipline_name], [discipline_plural], [signature_term_1], [signature_term_2], [practitioner_title], [practitioner_titles]`
- **Plain-Prose Content Template:**
```text
[DISCIPLINE NAME] governs [EXACT SCOPE]. Practitioners cast or activate it by [REQUIRED MEANS/MEDIUM] at a concrete cost of [COST/STRAIN/COOLDOWN]. Standard applications include [2-3 CONCRETE CAPABILITIES WITH RANGE/LIMITS]. Hard counters and failure states: [WHAT BLOCKS IT AND WHAT BACKLASH OCCURS WHEN OVEREXTENDED]. Social or legal standing: [HOW LOCALS REACT WHEN THEY WITNESS IT].
```

---

## Domain 2 — Factions & Institutions (`Primer → Faction Dossier KIBs`)

### Always-On Primer Template (Plain Prose)
```text
Power in [SETTING] flows through competing institutions whose members act on their own calendars and loyalties. Major active powers include [FACTION A — 1-line role], [FACTION B — 1-line role], and [FACTION C — 1-line role]. Treat faction members as pragmatic actors bound by rank, budgets, and jurisdiction rather than omniscient monoliths; name the relevant institution explicitly whenever its agents, seals, debts, or territory enter play.
```

### Expansion KIB Template (One KIB per Major Faction)
- **Keywords pattern:** `[Faction Full Name], [Faction Short Name], [Member Title], [Member Titles], [HQ Name], [Distinct Emblem/Term]`
- **Plain-Prose Content Template:**
```text
[FACTION NAME] is headquartered at [HQ] and controls [JURISDICTION/ASSETS]. Its internal structure runs from [LOW RANK] to [LEADERSHIP], with current public agenda [PUBLIC GOAL] and private leverage or vulnerability [HIDDEN PRESSURE]. Entry, patronage, and contracts follow [EXACT PROTOCOL/FEES]. Outsiders who cross [FACTION NAME] face [GRADUATED RESPONSE — from fines/blacklisting to armed enforcement], while allies earn [CONCRETE PRIVILEGES]. Key figures and customs: [1-2 SIGNATURE HABITS OR CODE PHRASES].
```

---

## Domain 3 — Regions, Cities & Locations (`Primer → Location KIBs`)

### Always-On Primer Template (Plain Prose)
```text
[WORLD/SECTOR NAME] spans distinct regions with concrete travel distances and local law: [REGION A — climate/tone], [REGION B — climate/tone], and [REGION C — climate/tone]. Travel consumes real time, supplies, and risk proportional to route security. Name the specific settlement, district, or border landmark whenever the player plans travel toward it or arrives there.
```

### Expansion KIB Template (One KIB per Major City / Region / Landmark)
- **Keywords pattern:** `[Place Name], [Demonym], [Demonyms], [Key Landmark], [District Name]` *(avoid bare common nouns like "Harbor" or "Citadel" without a proper qualifier!)*
- **Plain-Prose Content Template:**
```text
[PLACE NAME] sits at [GEOGRAPHIC POSITION AND TRAVEL LINKS TO NEIGHBORS] under the authority of [RULING POWER]. Visual and sensory signature: [ARCHITECTURAL MATERIALS, LIGHTING, SOUNDS, SMELLS]. Local economy and prices: [EXPORTS, SHORTAGES, PRICE SKEWS]. Law, customs, and hazards: [LOCAL TABOOS, CHECKPOINTS, CURFEWS, OR ENVIRONMENTAL DANGERS]. Notable districts or hubs: [2-4 NAMED LOCATIONS WITH ROLES].
```

---

## Domain 4 — Species, Ancestries & Cultures (`Primer → Ancestry/Culture KIBs`)

### Always-On Primer Template (Plain Prose)
```text
Inhabitants of [SETTING] include [ANCESTRY A], [ANCESTRY B], and [ANCESTRY C], each shaped by real physiology, lifespan, and cultural customs rather than cosmetic labels. Describe non-human anatomy clearly in concrete visual terms and reflect cultural norms around hospitality, honor, trade, and kinship whenever members of a people appear.
```

### Expansion KIB Template (One KIB per Ancestry / Culture)
- **Keywords pattern:** `[Ancestry Singular], [Ancestry Plural], [Culture Adjective], [Homeland Name]`
- **Plain-Prose Content Template:**
```text
[ANCESTRY/CULTURE] physical traits and lifespan: [CONCRETE VISUAL ANATOMY FOR PROSE AND ILLUSTRATION, AVERAGE LIFESPAN, SENSORY OR PHYSICAL STRENGTHS AND VULNERABILITIES]. Cultural norms and speech: [NAMING CONVENTIONS, COURTESY/TABOOS, ATTITUDE TOWARD OUTSIDERS]. Social structure and craft specialties: [TYPICAL OCCUPATIONS, SIGNATURE GEAR OR TRADITIONS].
```

---

## Domain 5 — Economy, Crafting & Rare Materials (`Primer → Craft/Material KIBs`)

### Always-On Primer Template (Plain Prose)
```text
Everyday commerce uses [CURRENCY UNITS] with realistic scarcity: ordinary meals, lodging, and standard tools remain modest, while specialized gear, restricted reagents, and masterwork services require reputation, permits, or rare materials. Crafting and repair require real time, workspace access, tools, and consumed stock. Name specialized crafts or rare materials explicitly when sourcing or forging them.
```

### Expansion KIB Template (One KIB per Craft Discipline or Rare Material Tier)
- **Keywords pattern:** `[Craft Name], [Artisan Singular], [Artisan Plural], [Key Material], [Key Materials]`
- **Plain-Prose Content Template:**
```text
[CRAFT OR MATERIAL] requires [WORKSHOP/TOOLING REQUIREMENTS], [INPUT MATERIALS], and [REALISTIC TIMEFRAME]. Quality tiers and failure risks: [WHAT SEPARATES PASSABLE WORK FROM MASTERWORK, AND WHAT RUINS A BATCH]. Market value and legality: [TYPICAL PRICE BANDS, GUILD MONOPOLIES, OR CONTRABAND RESTRICTIONS].
```

---

## Domain 6 — Bestiary, Threats & Environmental Hazards (`Primer → Threat KIBs`)

### Always-On Primer Template (Plain Prose)
```text
Wilderness and frontier zones harbor genuine ecological and supernatural hazards scaled to territory rather than the player's current strength. Predators, anomalies, and hostile groups fight according to their instincts, pack tactics, or survival needs, fleeing or pressing advantage realistically. Name a specific creature class or hazard anomaly as soon as tracks, rumors, or warning signs appear.
```

### Expansion KIB Template (One KIB per Threat Family / Anomaly)
- **Keywords pattern:** `[Creature Singular], [Creature Plural], [Variant Name], [Hazard Term]`
- **Plain-Prose Content Template:**
```text
[THREAT NAME] inhabits [TERRITORY/CONDITIONS] and announces its presence through [TRACKS, SOUNDS, OR ENVIRONMENTAL SIGNS]. Combat behavior and capability baseline: [TYPICAL STRENGTH/LANE PROFILE, SIGNATURE ATTACKS, PACK OR AMBUSH TACTICS]. Exploitable weaknesses and deterrents: [CONCRETE COUNTERS, REPELLENTS, OR ESCAPE CONDITIONS]. Salvage or aftermath: [USEFUL MATERIALS, CONTAMINATION, OR BOUNTIES].
```

---

## How to Adjust to Your World
- **Light Mode:** Start with `2–3` Primers and `3–6` highest-value KIBs (only the regions, factions, or power schools relevant to Act 1). Add more KIBs during Stage 4 iteration as the player explores new regions!
- **Medium / Heavy / Full Control:** Build Primers during Blueprint, then split any block exceeding `~400` words into targeted KIBs. Always run `tools/validate_iw_json.py` (or `.ps1`) afterward to verify zero `Secret Info` or Turn-1 opening keyword collisions.
