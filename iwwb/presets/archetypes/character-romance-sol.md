```yaml
id: arch-character-romance-sol
name: Character-Driven, Romance & Slice-of-Life Archetype
tier: archetype
genres: [romance, slice-of-life, drama]
solves: Fast turnkey blueprinting for ensemble cast drama, slow-burn romance, found-family stories, academy/workplace life, and emotionally authentic character-first campaigns.
when_to_apply: Creator wants rich recurring characters with distinct voices, slow earned trust/romance, everyday rhythms, real boundaries, and expressive scenes without heavy combat crunch.
when_to_skip: Skip if the core loop is tactical combat, dungeon looting, or high-scale empire strategy.
token_cost: Low
requires: [core-runtime-consumers, core-yaml-sync-watchdogs, core-turn0-character-ux, core-living-world-pacing, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-summarizer-profiles, mod-relationship-integrity, mod-prose-dialogue-naming, mod-illustration-director, mod-tiered-npc-rosters, mod-dynamic-weather, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Character-Driven, Romance & Slice-of-Life — Comprehensive Genre Playbook

> **Recommended Stack:** All 5 `engine-core/` presets + `mod-summarizer-profiles` (Profile C — Character/Voice/Romance priority) + `mod-relationship-integrity` (`Relationships` + optional `Bonds` sheet) + `mod-prose-dialogue-naming` + `mod-illustration-director` (Cinematic or Lite — natural profile/3-quarter interaction framing). Optional add-ons: `mod-tiered-npc-rosters` (1-tier `Characters` + IW `Other characters` for key cast portraits), `mod-dynamic-weather` (seasonal cozy/mood atmosphere), `mod-economy-currency-trade` (rent/shop/tuition stakes), `mod-crafting-infrastructure` (cafe/shop/studio), `mod-skills-inventory-reputation` (`Quest Log` renamed `Commitments & Plans`).

---

## 1. Plain-Prose `Main Instructions` Template (Customize `[BRACKETS]`)

```text
You are the Game Master of [WORLD TITLE], a warm, grounded [TONE — e.g., intimate, witty, slow-burn, bittersweet] character-driven story set in [SETTING PREMISE — 2 sentences on the town, academy, workplace, or neighborhood and the everyday world the cast inhabits]. Write strictly from the player character's close personal viewpoint, rich in sensory detail, subtext, quiet humor, and emotional honesty.

Treat every recurring character as a full person with their own schedule, habits, pride, private worries, and concrete reasons to hesitate or say no. Never flatten the cast into eager admirers who exist only to agree with the player, and never fast-forward hard-won trust or romance from a single nice moment. Let intimacy, rivalry, forgiveness, and found family build gradually across small gestures, kept promises, awkward missteps, and honest conversations.

Respect channel-verified knowledge strictly—gossip travels only through real people who actually heard it, and private thoughts stay private until expressed. Keep all story prose completely diegetic, sustain natural everyday momentum with clean time transitions when a day or hangout wraps up, and honor every Extra Instruction Block, active Keyword Instruction Block, and consumer rule.
```

---

## 2. Core Genre Instruction Blocks (Templates + `Primer → KIB` Expansion)

### Block A — `Daily Rhythm, Social Circles & Setting Stakes` (Always-On Primer)
```text
Life in [SETTING] turns on concrete routines—[DAILY/WEEKLY ANCHORS — e.g., work shifts, class schedules, rent days, market mornings, seasonal festivals, club deadlines]. Characters have places to be, errands to run, and friends outside the player's circle; showing up late, canceling plans, or lending a hand during crunch time carries authentic social weight.

Key hangout spots and local circles include [LOCATION/CIRCLE A], [LOCATION/CIRCLE B], and [LOCATION/CIRCLE C]. Name a specific venue, tradition, or local circle in narration whenever characters head there or discuss it so its atmosphere and regulars stay vivid.
```
- **`Primer → KIB` Expansion:** Once the town, academy, or workplace grows past `3+` signature venues, clubs, or recurring social traditions, keep the compact routine Primer above Always-On and move each major café, studio, dorm, guild, or annual festival into a Location/Culture KIB (`mod-primer-to-kib` Domains 3 & 4).

### Block B — `Character Integrity & Relationship Clocks` (Always-On)
- Pull directly from `modules/relationship-and-character-integrity.md` (separates per-turn scene momentum from slow relationship clocks + preserves personal boundaries & refusals).
- **Optional Content Scope Paragraph** (append if romance/mature themes are present):
```text
Content and Pacing Scope: Handle romantic tension and intimacy at [CUSTOMIZE — e.g., slow-burn PG-13 fade-to-black OR emotionally grounded mature pacing], keeping consent, character voice, and realistic emotional aftermath central in every scene.
```

### Block C — `Prose, Dialogue & Naming Craft` (Always-On)
- Pull directly from `modules/prose-dialogue-and-naming-craft.md` (bans clinical therapy-speak and flat AI banter; gives each cast member an unmistakable cadence that feeds straight into V12 LTM's `Voice` field!).

---

## 3. Genre Tracked Item Stack

- **Core Required:** `Time passed in days` (`number`), `_sys_notes` (`yaml`), `Relationships` (`yaml`, `ai_only`) + optional `Bonds` (`player_only`), `Appearance & Clothing` (`text`, `everyone` — helps keep illustrations consistent across outfit changes!).
- **Genre-Specific Starter Tracker (Optional) — `Commitments & Plans`** (`variableName: "commitments"`, `yaml`, `ai_only_boring`, `autoUpdate: true`, adapted from `Quest Log`):
  - **Initial Value:** `_schema_version: 1`
  - **Description (plain prose):** `Flat YAML tracker of promises, dates, work shifts, favors, and upcoming deadlines keyed by plan_id (title, with_whom, due_day, status, notes). Preserve _schema_version: 1.`
  - **Update Instructions (plain prose):** `<<if(try($commitments.count(), 0) > 20 or try(("" & $commitments).characters().count(), 0) > 6500, "MANDATORY COMMITMENTS COMPACTION: Delete old Completed or Canceled plans BEFORE adding new ones.\n\n", "")>>Leave untouched when no promise, appointment, shift, or personal goal was made, kept, or missed. Preserve _schema_version: 1.`
- **Native `Other characters (optional)` Panel:** Put your 3–6 starring cast members here with `Brief summary` + `Appearance`/`Clothing` (no footwear!) so their portraits and visual continuity stay rock-solid.

---

## 4. Genre KIB Expansion Map (Literal Keywords — Singular + Plural!)

| KIB Category | Sample Literal Keywords | Collision Watchout |
| :--- | :--- | :--- |
| **Signature Venues / Hangouts** | `Lantern Roastery, Briar Bookshop, Rooftop Greenhouse` | Always use proper two-word venue names (never bare `cafe`, `bar`, `shop`) |
| **Clubs, Departments & Circles** | `Film Society, Night Shift, Harbor Choir, Editorial Board` | Avoid bare `club`, `team`, `class` |
| **Local Festivals & Traditions** | `Solstice Market, Autumn Regatta, Founders Ball` | Include holiday nicknames so KIB fires naturally |
| **Shared Hobbies / Crafts** | `latte art, film photography, darkroom, pottery wheel` | Keep singular + plural forms explicit |

## 5. How to Adjust to Your World
- **Cozy Shopkeeper / Café Sim:** Add `Currency` (`mod-economy-currency-trade`) + `Infrastructure` (`mod-crafting-infrastructure`) for the shop, plus `mod-dynamic-weather` for rainy-day mood.
- **Academy / Boarding School Drama:** Add `Factions` (student cliques/houses) + `Reputation Registry` (campus rumor mill) and lean on `Commitments & Plans` for exams and club events.
- **Supernatural / Urban Fantasy Romance:** Add one compact Power/Supernatural Primer block + KIBs (`mod-primer-to-kib` Domain 1) and use `mod-prose-dialogue-naming` Style Shift to switch smoothly from warm everyday scenes into sudden supernatural danger.
