```yaml
id: mod-class-progression-trees
name: Class & Evolution Progression Trees
tier: module
genres: [progression-rpg, fantasy, sci-fi]
solves: Drifting class prerequisites, forgotten evolution branches, and inconsistent perk inheritance when players unlock or advance character classes.
when_to_apply: Apply in LitRPG, job-system, mech-frame, or branching-archetype worlds where characters choose a class and evolve along structured trees.
when_to_skip: Skip in freeform skill-only, classless, slice-of-life, or grounded non-RPG worlds.
token_cost: 0-token (PawScript)
requires: [core-yaml-sync-watchdogs, mod-skills-inventory-reputation]
conflicts_with: []
pairs_well_with: [mod-tactical-combat, mod-situation-state-machine, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Morwen's Class Tree System (Infinite Worlds Wiki), adapted for IW 2.6 hidden-config YAML trees
```

# Class & Evolution Progression Trees

## 1. Plain-Prose Instruction Block Snippet (Add to Progression / Power System Block)

```text
Character classes follow the structured progression tree recorded in Player Class. Never grant an evolution, prestige class, or class perk that bypasses established prerequisites or recorded feats. When the player reaches an evolution threshold in play, offer only valid next branches from their current class (plus at most one earned rare variant justified directly by recorded campaign feats), and update Player Class cleanly once the player commits to a choice.
```

---

## 2. Tracked Item 1 (Optional Reference Tree) — `Class Config` (`variableName: "class_config"`, `yaml`, `hidden`, `autoUpdate: false`)
*(Stores the full evolution catalog at **`0` AI tokens** for deterministic PawScript lookups or evolution scripts!)*

```yaml
_schema_version: 1
vanguard:
  label: "Vanguard"
  tier: 1
  summary: "Frontline breaker focused on poise and intercepting strikes."
  evolutions: "bulwark_warden, siege_breaker"
bulwark_warden:
  label: "Bulwark Warden"
  tier: 2
  summary: "Anchored shield specialist projecting defensive perimeter wards."
  evolutions: "citadel_knight"
```

---

## 3. Tracked Item 2 — `Player Class` (`variableName: "player_class"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:**
```yaml
_schema_version: 1
active:
  label: "Unclassed Initiate"
  tier: 0
  level: 1
  perks: "Adaptable baseline; eligible for Tier 1 Class Selection at Level 5"
  next_branches: "Vanguard, Ranger, Arcanist (or earned feat variant)"
```
- **Description (plain prose):**
```text
Canonical GM-only YAML record of the player character's current class, tier, level, active class perks, and valid next evolution branches under permanent key active (plus optional prior_classes history). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try(("" & $player_class).characters().count(), 0) > 6500, "MANDATORY CLASS COMPACTION: Player Class is at " & try(("" & $player_class).characters().count(), 0) & " / 10,000 chars! Condense superseded lower-tier perks into concise summaries BEFORE adding new upgrades.\n\n", "")>>Leave Player Class untouched on turns with no confirmed level-up, perk unlock, or class evolution. Update only when a class milestone is earned under world rules, carrying forward permanent inherited traits and updating next_branches accurately. Preserve _schema_version: 1 and active.
```

---

## 4. Tracked Item 3 — `Class` (`variableName: "player_class_sheet"`, `text`, `player_only`, `autoUpdate: false`)
- **Initial Value:**
```text
<<$player_class.active.label>> (Tier <<$player_class.active.tier>> | Lv <<$player_class.active.level>>)
Perks: <<$player_class.active.perks>>
Next Paths: <<$player_class.active.next_branches>>
```
- **Add to `Sync Player Sheet Views` (`effectRunScript`):**
```text
$player_class_sheet = $player_class.active.label & " (Tier " & $player_class.active.tier & " | Lv " & $player_class.active.level & ")\nPerks: " & $player_class.active.perks & "\nNext Paths: " & $player_class.active.next_branches
```

---

## 5. Primer → KIB Expansion & How to Adjust to Your World
- **Primer → KIB:** Keep the active class inside `Player Class` and general rules in the Always-On Primer; move deep class-hall lore, secret evolution rituals, or extensive perk lists for each major branch (`Vanguard`, `Arcanist`, `Technomancer`) into dedicated **KIBs** triggered by the exact class name!
- **Sci-Fi Mech / Ship Frame:** Rename `Player Class` → `Chassis Frame` (`tier` → `Mark`, `perks` → `Hardpoints`, `next_branches` → `Retrofit Specs`).
- **Dual-Class / Multiclass Worlds:** Add a second key (`secondary:`) alongside `active:` and project both cleanly in `Sync Player Sheet Views`.
