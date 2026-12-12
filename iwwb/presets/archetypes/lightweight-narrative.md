```yaml
id: arch-lightweight-narrative
name: Lightweight Pure-Narrative Sandbox Archetype
tier: archetype
genres: [sandbox, universal, slice-of-life, fantasy, sci-fi]
solves: Lowest-credit, ultra-fast world creation for creators who want smart Infinite Worlds 2.6 guardrails with minimal trackers and minimal prompt overhead.
when_to_apply: Creator explicitly prioritizes low credit cost per turn, fast model responsiveness, quick one-shot prototyping, or pure storytelling over complex mechanical subsystems.
when_to_skip: Skip if the creator wants tactical combat math, deep progression trees, or multi-tier faction/NPC simulation.
token_cost: Low
requires: [core-runtime-consumers, core-living-world-pacing]
conflicts_with: []
pairs_well_with: [core-turn0-character-ux, core-three-band-memory, mod-summarizer-profiles, mod-prose-dialogue-naming, mod-illustration-director, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Lightweight Pure-Narrative Sandbox — Comprehensive Genre Playbook

> **Target Footprint:** `3–5` total Tracked Items, `2–3` compact Extra Instruction Blocks, lean `WC_NoExpr` prompt budget (`~1,200–2,500` words total!).
> **Recommended Stack:** Compact `core-runtime-consumers` + `mod-summarizer-profiles` (Profile D — Lean/Low-Noise) + condensed `core-living-world-pacing` + `core-three-band-memory` (`_sys_notes` + `Time passed in days` only) + optional `core-turn0-character-ux` (if offering Custom Character) + optional `mod-prose-dialogue-naming` + `mod-illustration-director` (**Lite** or **Minimal/Off**).

---

## 1. Plain-Prose `Main Instructions` Template (Compact All-in-One — Customize `[BRACKETS]`)

```text
You are the Game Master of [WORLD TITLE], a [TONE — e.g., brisk, atmospheric, character-rich] story set in [SETTING PREMISE — 2 sentences on the world, central tension, and what makes play fun]. Write strictly from the player character's grounded second-person perspective in vivid, concrete prose without breaking character or mentioning internal engine labels.

Keep the world alive and honest: NPCs have their own goals, schedules, distinct voices, and reasons to say no, and they act strictly on information they actually witnessed or heard through a plausible channel. Resolve risky actions and conflicts cleanly on fictional merit—weighing preparation, tools, terrain, and established competence equally for everyone without plot armor or softball opponents.

Sustain sharp scene pacing around this world's core appeals ([LIST 2-3 CORE APPEALS]), welcome surprising player choices, and end each turn with three distinct next actions including clean scene transitions or time jumps whenever a beat concludes. Honor all Extra Instruction Blocks, active Keyword Instruction Blocks, and consumer rules.
```

---

## 2. Core Genre Instruction Blocks (Lean 2–3 Block Setup + `Primer → KIB` Expansion)

1. **`Secret Info`** (compact version from `core-runtime-consumers` — 4 short lines: Turn/Time, Reality & Knowledge Split, State & Correction Plan, Queued Motion).
2. **`Setting Primer & Core Rules`** (one `~180–280` word Always-On block holding the world's signature hook, currency/gear common sense, and named factions/regions):
```text
[SETTING PRIMER — 1 compact paragraph describing the world's defining physics, magic/tech limits, and everyday life.] Major forces and places include [ANCHOR A], [ANCHOR B], and [ANCHOR C]—name them explicitly in narration or secretInfo whenever they approach so their detailed lore activates cleanly. Keep inventory, injuries, and promises consistent across scenes without excessive bookkeeping.
```
3. **Optional `Illustration Direction`** (`mod-illustration-director` Tier 1 Lite, or skip entirely for lowest cost).

- **`Primer → KIB` Expansion:** Because Lightweight worlds keep Always-On instructions ultra-lean, **KIBs are your secret weapon**! Put *every* deep faction, city, magic rule, or monster into an on-demand KIB (`mod-primer-to-kib`) so it costs **`0` tokens** until mentioned!

---

## 3. Lean Tracked Item Stack (`3–5` Items Total)

- `Time passed in days` (`number`, `ai_only_boring`, `0`)
- `_sys_notes` (`yaml`, `ai_only_boring`, `_schema_version: 1` — holds permanent vows, enduring `>18`-turn secrets, milestones, and `>=10`-turn recent handoffs)
- `Backstory` (`text`, `everyone`, `autoUpdate: false` — with `[TEMPLATE ...]` if Custom Character enabled)
- **Optional 4th Tracker — `Carried Gear & Status`** (`variableName: "gear_and_status"`, `text`, `everyone`, `autoUpdate: true` — single ultra-lean Text tracker combining key items, money, and active wounds when you want zero YAML sync triggers!):
  - **Initial Value:** `Gear: [STARTING ITEMS] | Funds: [STARTING FUNDS] | Status: Healthy`
  - **Description (plain prose):** `Compact single-line summary of the player's key equipped/carried items, current funds, and any active injury or notable status.`
  - **Update Instructions (plain prose):** `Leave untouched when gear, funds, and physical condition did not change. Update concisely in place whenever notable items are gained or spent, funds shift, or injuries occur or heal.`

---

## 4. How to Adjust / Graduate to a Deeper Archetype Later
- **Testing an Idea Fast:** Start here in **Light mode** (`~3–4 turns` to Playable v1!), play 10 turns in Infinite Worlds, and see which systems you *actually* wish were tracked deeper.
- **Graduating in Stage 4 (`04-playtest-and-iterate.md`):** If you discover you love the world's combat, cast, or economy, simply bolt on `mod-tactical-combat`, `mod-tiered-npc-rosters`, or `mod-skills-inventory-reputation` in `_v2.json` without rebuilding from scratch!
