```yaml
id: core-three-band-memory
name: Three-Band Campaign Ledger & Diegetic World Clock
tier: base
genres: [universal]
solves: Sudden continuity loss across 6-turn STM→LTM compressions, V12 native Secrets eviction (~18 turns), bloated unsorted notes hitting 10,000 chars, and immersion-breaking raw day counters ("Day 147") leaking into dialogue.
when_to_apply: Include in any campaign expected to run beyond 10 turns or track dates, enduring secrets (>18 turns), promises, and multi-day timelines.
when_to_skip: Skip the diegetic calendar if the world is intentionally timeless or single-scene; keep a lightweight _sys_notes ledger for multi-session continuity and enduring secrets.
token_cost: Low
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [core-runtime-consumers, mod-summarizer-profiles, mod-dynamic-weather, mod-skills-inventory-reputation]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Three-Band Campaign Ledger & Diegetic World Clock

## Design Intent & Guardrails
- **Three-Band `_sys_notes` (`dataType: "yaml"`, `visibility: "ai_only_boring"`, `autoUpdate: true`):**
  - `core_*`: Permanent vows, **enduring hidden truths / conspiracies / secret identities** (mandatory because V12 LTM's native `Secrets` bucket evicts secrets after `~15` entries / `~18` turns!), world-altering grants, or active mechanical anomalies (never duplicate Backstory/Rosters).
  - `chronicle_d<day>_<slug>`: Permanent milestone spine; roll the oldest `8–10` milestones into one `chronicle_arc_<N>` key once live milestones exceed `12`.
  - `recent_t<turn>_<slug>`: Short-term continuity handoffs with a **mandatory `>=10`-turn survival floor** so every handoff safely clears Infinite Worlds' `8–9` turn async `STM`→`LTM` compression window (where `T1–T6` compress after Turn `8`, `T7–T12` after Turn `14`, leaving only the `2` newest turns in `STM`); prune in batches once `>=10` turns old.
- **Diegetic Calendar + Numeric Engine Clock:**
  - Store `Time passed in days` (`variableName: "time_passed_in_days"`, `dataType: "number"`, `visibility: "ai_only_boring"`, `initialValue: "0"`) for PawScript due-clock math and year/day derivation.
  - Render a clean `whereWhen` header in `outcomeDescription` using a real in-world calendar (`Month Day, Year`), while **explicitly banning internal counters (`"Day 147"`, `"D147"`) from narrative prose and NPC dialogue**.

---

## Tracked Item 1: `Time passed in days`
- **Type:** `number` | **Visibility:** `ai_only_boring` | **Auto-Update:** `true` | **Initial Value:** `0`
- **Update Instructions (plain prose):**
```text
Store only the whole number of full calendar days elapsed since Turn 1 (Day 0). Leave unchanged during same-day scenes; increment by the exact number of midnights crossed whenever sleep, travel, or a time skip advances the calendar.
```

---

## Tracked Item 2: `_sys_notes`
- **Type:** `yaml` | **Visibility:** `ai_only_boring` | **Auto-Update:** `true` | **Initial Value:** `_schema_version: 1`
- **Description (plain prose):**
```text
GM-only three-band continuity ledger keyed by stable snake_case IDs: core_* for permanent vows, secrets, or campaign-defining facts not already stored in other trackers; chronicle_d<day>_<slug> for major campaign milestones (rolling oldest 8-10 milestones into chronicle_arc_<N> when needed); and recent_t<turn>_<slug> for short-term continuity handoffs that must survive at least 10 full turns to bridge Short-Term Memory compression into Long-Term Memory.
```
- **Update Instructions (plain prose with live watchdogs):**
```text
<<if(try($sys_notes.count(), 0) > 24 or try(("" & $sys_notes).characters().count(), 0) > 6800, "MANDATORY _SYS_NOTES COMPACTION: _sys_notes is at " & try(("" & $sys_notes).characters().count(), 0) & " / 10,000 chars! On this turn you MUST FIRST bring it below 5,500 chars BEFORE adding new notes by deleting recent_t* keys at least 10 turns old, removing core_* keys that merely repeat Backstory or Rosters, and condensing the oldest 8 chronicle_d* keys into one chronicle_arc_<N> key if live chronicle keys exceed 12.\n\n", "")>>Current Turn is <<try($game.turn_number, 1)>>. Leave _sys_notes untouched on quiet turns with no lasting vow, milestone, or fragile handoff. Never delete any recent_t* entry younger than 10 turns. Keep every value under 25 words and preserve _schema_version: 1.
```

---

## Plain-Prose Template: `whereWhen` Extra Instruction Block (Customize Calendar Name & Start Year)

```text
Begin every outcomeDescription with a single-line header in the format: Location | Time of Day (HH:MM) | Weather & Temperature | Weekday, Month Day, Year [CUSTOMIZE CALENDAR ERA], followed by one blank line and ---.

Live Campaign Clock: Total Elapsed Days = <<$time_passed_in_days>> (Completed 365-Day Years = <<try(($time_passed_in_days - ($time_passed_in_days % 365)) / 365, 0)>>, Day-Offset Within Current Year = <<try($time_passed_in_days % 365, $time_passed_in_days)>>). Start Turn 1 at Day 0 on [CUSTOMIZE START DATE & YEAR] and advance smoothly forward from the previous turn's header according to elapsed hours or days. Never mention raw internal engine counters such as "Day 42" or "D42" inside story prose or NPC dialogue—characters speak only in diegetic dates, seasons, and ordinary time references.
```
