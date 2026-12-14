# IWWB `v4` Modular Preset Catalog (`iwwb/presets/`)

> **Fast Index & Selection Guide Rails.** Read this catalog during Stage 1 (`01-premise-and-blueprint.md`), then open **only** the specific preset files you select for this world. The machine-readable manifest of all 26 official stock presets lives in **`iwwb/presets/manifest.json`** — run **`tools/list_modules.py`** (or **`tools/list_modules.ps1`**) to see both official presets and any user-installed modules in **`iwwb/presets/custom/`**.
>
> Want to add a custom module (adapted to fit presets or kept as-is) or export a shareable contribution file? See `iwwb/workflow/05-custom-modules-and-contributions.md` and `iwwb/presets/CONTRIBUTING.md`.

---

## 1. Base Engine Core (`tier: base` — Stock IW `2.6` Foundation)

Include all 5 by default (trim only for ultra-lightweight builds):

| ID | File | Genres | Token Cost | Solves | Guide Rail (Skip Only If...) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `core-runtime-consumers` | `engine-core/runtime-and-consumers.md` | `universal` | Medium | Preset-option Evaluation bypass, `Secret Info` rewrite loops, STM amnesia, blank native NPC profiles | Ultra-minimal micro-scenario needing no structured Eval/Secret Info |
| `core-yaml-sync-watchdogs` | `engine-core/yaml-sync-and-watchdogs.md` | `universal` | `0`-token | `10,000`-char rollbacks, frozen Turn-0 `<<...>>` views, list crashes, `True/False/Null` write-drops | World uses zero YAML Tracked Items |
| `core-turn0-character-ux` | `engine-core/turn0-and-character-ux.md` | `universal` | `0`-token | Blank `Customize character` UX, raw `[TEMPLATE]` leaks, generic `First Action`, mid-game intake clutter | Single fixed protagonist with no custom fields |
| `core-living-world-pacing` | `engine-core/living-world-and-pacing.md` | `universal` | Low | Dead/frozen sandboxes, softball enemies, omniscient NPC leaks, aimless scene stalling | Never skip entirely (condense in lightweight worlds) |
| `core-three-band-memory` | `engine-core/three-band-memory-ledger.md` | `universal` | Low | `STM`→`LTM` compression amnesia, bloated notes, raw `"Day 147"` counters in dialogue | Timeless single-scene micro-world |

---

## 2. Opt-In Modules (`tier: module` — Apply ONLY When Premise Justifies It)

| ID | File | Genres | Token Cost | Solves | Apply When... | Skip When... |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `mod-tactical-combat` | `modules/tactical-combat-engine.md` | `progression-rpg`, `action`, `fantasy`, `sci-fi`, `survival`, `sandbox` | Medium | Inconsistent combat math, softball fights, Beat 2+ Thinking credit bloat | Combat/contests are a core appeal (pick Mode A 6-Lane, +Mode B Exponential, or Mode C Narrative-Merit) | Pure slice-of-life, cozy romance, or non-violent mystery |
| `mod-tiered-npc-rosters` | `modules/tiered-npc-rosters.md` | `progression-rpg`, `political`, `fantasy`, `sci-fi`, `mystery`, `romance`, `sandbox` | Low | `10,000`-char NPC overflow, wiped off-screen clocks, duplicate keys, vague GM placeholders | `8+` recurring NPCs (scale 1-tier → 2-tier → 4-tier to actual cast size) | Small cast (`<6` NPCs) handled by native Character DB + `Other characters` |
| `mod-skills-inventory-reputation` | `modules/skills-inventory-reputation.md` | `progression-rpg`, `political`, `survival`, `fantasy`, `sci-fi`, `mystery`, `sandbox` | Low | Messy text inventories, lost faction columns, missed deadlines, alias leaks | Cherry-pick ONLY needed registries (`Inventory`, `Skill Registry`, `Factions`, `Reputation`, `Gazetteer`, `World Clocks`) | Never bolt on unused registries |
| `mod-situation-state-machine` | `modules/situation-state-machine.md` | `mystery`, `political`, `progression-rpg`, `horror`, `sandbox` | `0`-token | Flaky AI-billed triggers, re-firing one-shots, spent-trigger context clutter | `3+` authored plot milestones, reveals, or repeatable state triggers | Emergent sandbox with `0–1` authored milestone triggers |
| `mod-dynamic-weather` | `modules/dynamic-weather-engine.md` | `survival`, `fantasy`, `sci-fi`, `sandbox`, `slice-of-life` | `0`-token | Repetitive sunny days, inconsistent temperatures, manual weather tracking | Weather/seasons/exposure affect travel, survival, or mood | Indoor, urban intrigue, or space-station settings |
| `mod-procedural-encounters-loot` | `modules/procedural-encounters-and-loot.md` | `progression-rpg`, `survival`, `fantasy`, `sci-fi`, `sandbox` | `0`-token | Predictable encounters, repetitive magic-item loot, uncalibrated drops | Dungeon-crawling, wilderness hazards, or tabletop loot tables | Plot-authored political, mystery, or slice-of-life worlds |
| `mod-class-progression-trees` | `modules/class-and-progression-trees.md` | `progression-rpg`, `fantasy`, `sci-fi` | `0`-token | Drifting class prerequisites and forgotten evolution branches | LitRPG, job-system, or branching class/frame evolution trees | Classless, freeform skill, or non-RPG worlds |
| `mod-relationship-integrity` | `modules/relationship-and-character-integrity.md` | `romance`, `slice-of-life`, `political`, `mystery`, `sandbox` | Low | Instant unearned romance/loyalty speedruns, sycophantic NPCs | Earned trust, romance, personal boundaries, and NPC agency are central | Solo survival or combat-only dungeon runs |
| `mod-prose-dialogue-naming` | `modules/prose-dialogue-and-naming-craft.md` | `universal`, `slice-of-life`, `mystery`, `political`, `romance`, `horror`, `fantasy`, `sci-fi` | Low | Generic AI dialogue slop, default-name pollution, flat narration, monotone pacing | Sharp voice, cultural naming, or dynamic Style Shifting (Slice-of-Life ↔ Action/Horror) matters | Ultra-minimalist token budget where only core mechanics matter |
| `mod-illustration-director` | `modules/illustration-director-pack.md` | `universal` | Low | Camera-staring portraits, >200-word broken image prompts, anachronisms, awkward framing | Pick ONE tier (`Lite`, `Cinematic Director`, or `Minimal/Off`) + optional `Video prompt instructions` | Illustrations turned off or default IW style preferred |
| `mod-summarizer-profiles` | `modules/summarizer-profiles.md` | `universal`, `progression-rpg`, `political`, `mystery`, `romance`, `slice-of-life`, `survival`, `sandbox` | Low | V12 LTM `Lore` rule-bloat, `~18`-turn `Secrets` eviction, frozen NPC `One liner`/`Voice` headers, `12`/`25` cap churn, noisy `Key moments` | Pick ONE genre-tuned `summaryRequest` profile (Long-Campaign RPG, Mystery/Intrigue, Character/Romance, or Lean) | Base `summaryRequest` in `core-runtime-consumers` already fits without genre specialization |
| `mod-primer-to-kib` | `modules/primer-to-kib-expansion.md` | `universal`, `fantasy`, `sci-fi`, `progression-rpg`, `political`, `survival`, `mystery`, `sandbox` | Low | Bloated Always-On blocks, silent KIB misfires, broken cold-turn rules when scaling lore/subsystems | Any domain (`Magic`, `Factions`, `Regions`, `Species`, `Crafting`, `Bestiary`) exceeds `~350–500` words or `3+` named branches | Small micro-world whose full Always-On prompt stays compact (`<3,000` words) |
| `mod-economy-currency-trade` | `modules/economy-currency-and-trade.md` | `progression-rpg`, `political`, `survival`, `fantasy`, `sci-fi`, `sandbox` | Low | Infinite money, inconsistent pricing, forgotten debts/leases/contracts, broken haggling | Money, wages, stipends, bounties, debt, rent, or binding contracts drive real player decisions | Finances abstracted away (issued gear only or pure barter with no currency) |
| `mod-survival-condition-stress` | `modules/survival-condition-and-stress.md` | `survival`, `horror`, `progression-rpg`, `action`, `sci-fi`, `fantasy` | Low | Vanishing injuries between scenes, ignored hunger/exposure/fatigue, flat fear/trauma | Persistent wounds, recovery time, survival needs, radiation/infection, or stress/sanity matter | Lighthearted slice-of-life, fast heroic pulp, or non-attrition social worlds |
| `mod-crafting-infrastructure` | `modules/crafting-and-infrastructure.md` | `progression-rpg`, `survival`, `political`, `sci-fi`, `fantasy`, `sandbox` | Low | Forgotten base upgrades, vanished ship repairs, arbitrary free crafting, disappearing staff/upkeep | Player owns, upgrades, or manages workshops, bases, ships, vehicles, estates, or crafting projects | Nomadic or character-focused world with no fixed holdings, vehicles, or crafting pipelines |

---

## 3. Comprehensive Genre Archetypes (`tier: archetype` — Load ONLY the 1–2 Matching Your World!)

Each Archetype is a complete turnkey playbook containing a plain-prose **`Main Instructions` template**, **genre-specific Instruction Block templates**, **Tracker stacks**, **`Primer → KIB` expansion maps**, and **`How to Adjust`** guides:

| ID | File | Best For | Target Credit Profile |
| :--- | :--- | :--- | :--- |
| `arch-progression-rpg` | `archetypes/progression-rpg.md` | LitRPG, fantasy/sci-fi progression, action, dungeon-delving | Medium |
| `arch-political-faction` | `archetypes/political-faction.md` | Court intrigue, syndicates, espionage, faction diplomacy | Medium |
| `arch-survival-exploration` | `archetypes/survival-exploration.md` | Wilderness expeditions, scavenging, frontier/maritime/starship survival | Low |
| `arch-character-romance-sol` | `archetypes/character-romance-sol.md` | Ensemble drama, slow-burn romance, academy/workplace slice-of-life | Low |
| `arch-mystery-investigation` | `archetypes/mystery-investigation.md` | Detective noir, whodunits, conspiracies, eldritch mysteries, thrillers | Low |
| `arch-lightweight-narrative` | `archetypes/lightweight-narrative.md` | Pure narrative sandboxes, fast prototyping, lowest credit cost | Low (Minimal) |

---

## 4. Community Inspiration & Attributions

Every preset file records its exact `attribution:` metadata at the top of the file. Community-inspired modules modernize and re-engineer ideas from creators on the [Infinite Worlds Wiki (`Advanced_Templates`)](https://infiniteworlds.mywikis.wiki/wiki/Advanced_Templates) — including **TWNT**, **Morwen**, **Xyphrax**, **Thyr**, **TheFred**, **Obscure Idiolect**, **Jax Artis**, **Plucky Sweet Peach** (with **Waganga**), and **Uncanary** — updated for `schemaVersion: 2.6`, PawScript `v1.5`, and plain-prose editor rules.
