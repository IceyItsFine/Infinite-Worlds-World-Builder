```yaml
id: mod-tiered-npc-rosters
name: Tiered YAML NPC Rosters, Dual Clocks & Single-Home Watchdog
tier: module
genres: [progression-rpg, political, fantasy, sci-fi, mystery, romance, sandbox]
solves: NPC trackers hitting the 10,000-char limit in long campaigns, off-screen NPC clocks resetting when characters are merely talked about, duplicate NPC keys across split trackers, vague GM placeholders ("Extensive skills"), and prose duplication with IW's native Character Database.
when_to_apply: Apply in any multi-session world with 8+ recurring NPCs. Use Single-Tier (1 tracker) for small/medium casts (<25 NPCs), Two-Tier (Core + World) for medium campaigns, or Four-Tier (Core / Major / Minor / Background) for sprawling 100+ turn sandboxes.
when_to_skip: Skip in small cast worlds (<6 NPCs) where IW's native Character Database + Other Characters panel already holds everyone cleanly.
token_cost: Low
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [core-living-world-pacing, mod-tactical-combat, mod-relationship-integrity, mod-summarizer-profiles]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Tiered YAML NPC Rosters, Dual Clocks & Single-Home Watchdog

## 1. Choose the Right Roster Depth for Your Campaign

| Campaign Scale | Trackers to Create | Combined Capacity | When to Choose |
| :--- | :--- | :---: | :--- |
| **Single-Tier (`<25` NPCs)** | `Characters` (`$characters`, `ai_only`) | `10,000` chars | Focused mystery, small town, tight crew, or Light-mode fast start |
| **Two-Tier (`25–60` NPCs)** | `Core Characters` (`$characters`, `ai_only`) + `World Roster` (`$world_roster`, `ai_only_boring`) | `20,000` chars | Political intrigue, regional sandbox, multi-arc RPG |
| **Four-Tier (`60–120+` NPCs)** | `Core Characters` (`$characters`), `Major Characters` (`$major_characters`), `Minor Characters` (`$world_roster`), `Background Roster` (`$background_roster`, `ai_only_boring`) | `40,000` chars | Epic 200+ turn open-world sandboxes |

---

## 2. Core Roster YAML Schema & Complete `description` Template

- **Initial Value:** `_schema_version: 1`
- **Example Entry Shape:**
```yaml
_schema_version: 1
# captain_mira_vance:
#   profile: "Mira Vance | CORE | Harbor Watch Captain | Age 34 | M:T12 S:D8"
#   build: "Veteran duelist, Ward-heavy sabre style, harbor patrol command (Known)"
#   agenda: "Audit customs smuggling ring before solstice tariff vote"
#   status: "Alive, Harbor Precinct; cautious respect toward PC"
```
- **Description (plain prose):**
```text
Canonical GM-only mechanical and simulation roster of active core NPCs keyed by stable snake_case npc_id. Each entry stores compact fields under 22 words: profile (Name | TIER | Role | Age | M:T# last mentioned turn | S:D# last mechanically simulated day), build (concrete mechanical capabilities, gear, or influence tagged Known, Rumored, or Hidden to the player), agenda (current active objective or secret), and status (alive/injured/dead, location, attitude). Do not duplicate long prose biographies or static appearance descriptions already maintained by Infinite Worlds' native Character Database. Preserve _schema_version: 1.
```

---

## 3. Complete `updateInstructions` Template (Two-Tier Example with Exact Compaction & Single-Home Watchdog)

*(For Single-Tier, delete the second `<<if(...SINGLE-HOME DUPLICATE...)>>` block and remove references to `World Roster`. For Four-Tier, extend `.contains(value())` across `$major_characters`, `$world_roster`, and `$background_roster`.)*

```text
<<if(try($characters.where(profile.exists()).count(), 0) > 14 or try(("" & $characters).characters().count(), 0) > 7200, "MANDATORY CORE CHARACTERS COMPACTION: Core Characters is at " & try(("" & $characters).characters().count(), 0) & " / 10,000 chars (" & $characters.where(profile.exists()).count() & " keys, cap 14)! On this turn you MUST FIRST trim verbose fields under 22 words and demote inactive off-stage NPCs to World Roster (deleting their key here in the same update) BEFORE adding or promoting anyone.\n\n", "")>><<if(try($characters.keys().where(value() != "_schema_version" and $world_roster.contains(value())).count(), 0) > 0, "MANDATORY SINGLE-HOME DUPLICATE REPAIR: Duplicate npc_id keys detected across Core Characters and World Roster (" & try($characters.keys().where(value() != "_schema_version" and $world_roster.contains(value())).join(", "), "none") & "). On this turn you MUST remove each stale duplicate so every NPC lives in exactly one roster tracker.\n\n", "")>>Leave Core Characters completely untouched on turns where no core NPC changes location, condition, build, agenda, or relationship. Commit concrete mechanical capabilities and motives here rather than vague placeholders, tagging what the player knows (Known, Rumored, or Hidden) separately. Update M:T# when mentioned and S:D# only when mechanically simulated across elapsed days so talking about an absent rival never resets their off-screen clock. Never copy prose biographies or static appearance descriptions already held by the native Character Database. When promoting or demoting an NPC between tiers, copy the full record to the destination tier and delete the old key in the same turn. Preserve _schema_version: 1.
```

---

## 4. Secondary Tier (`World Roster`, `variableName: "world_roster"`, `yaml`, `ai_only_boring`, `autoUpdate: true`)
- **Description (plain prose):**
```text
Compact GM-only roster for secondary, regional, off-stage, or archived NPCs keyed by stable snake_case npc_id. Store single-line or 2-key records (profile and notes under 20 words total) with concrete capability baseline, allegiance, M:T# / S:D# clocks, and current location or deceased tag. Every NPC lives in strictly one roster tracker. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose):**
```text
<<if(try($world_roster.count(), 0) > 36 or try(("" & $world_roster).characters().count(), 0) > 7200, "MANDATORY WORLD ROSTER COMPACTION: World Roster is at " & try(("" & $world_roster).characters().count(), 0) & " / 10,000 chars! Trim records under 16 words and drop unnamed incidental extras BEFORE adding new entries.\n\n", "")>>Leave World Roster untouched on turns where no secondary NPC was introduced, changed state, promoted, or demoted. Keep entries ultra-compact and never duplicate an npc_id already present in Core Characters. Preserve _schema_version: 1.
```

---

## 5. Native `Other characters (optional)` Integration & How to Adjust to Your World
- **Pre-Authored Key Cast:** Add major starting NPCs—and any **unchosen `Player Characters`** you want to exist in the world!—to IW's `Other characters` panel (lazy-loaded via `Brief summary` + optional Image AI `Appearance`/`Clothing`, omitting footwear).
- **Mystery / Investigation:** Replace `build` with `alibi_and_secret` (concrete truth tagged `Hidden` vs. public claim tagged `Known`).
- **Romance / Slice-of-Life:** Replace `build` with `quirks_and_schedule` (daily routine, hobbies, speech hook) and pair with `mod-relationship-integrity`.
- **Primer → KIB Expansion:** Never create individual KIBs for dynamic runtime NPCs (KIB `keywords` cannot use PawScript). Keep NPCs in native `Characters` + YAML rosters; reserve KIBs for their *factions, families, or institutions*.
