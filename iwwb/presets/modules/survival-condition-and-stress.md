```yaml
id: mod-survival-condition-stress
name: Physical Condition, Wounds, Survival Needs & Stress/Sanity
tier: module
genres: [survival, horror, progression-rpg, action, sci-fi, fantasy]
solves: Miraculously vanishing injuries between scenes, ignored hunger/hypothermia/exhaustion in survival play, and flat fear/trauma in horror or gritty campaigns.
when_to_apply: Apply when physical injuries, recovery time, exposure, fatigue, hunger/thirst, radiation/infection, or psychological stress/sanity should have real mechanical persistence across turns.
when_to_skip: Skip in lighthearted slice-of-life, fast heroic pulp, or political/social worlds where physical attrition is rarely tracked.
token_cost: Low
requires: [core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [mod-dynamic-weather, mod-tactical-combat, mod-skills-inventory-reputation]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Physical Condition, Wounds, Survival Needs & Stress/Sanity

## 1. Plain-Prose Instruction Block Template (`Condition, Attrition & Recovery`)

```text
Track bodily wear, injury, and psychological strain realistically through Condition Internals rather than letting wounds or exhaustion vanish after a scene break. Injuries impose concrete physical penalties matching their location and severity until genuinely treated and given realistic recovery time. [OPTIONAL SURVIVAL CLAUSE: Prolonged exertion, missed meals, dehydration, sleeplessness, or unmitigated weather exposure degrade stamina, focus, and fine motor control progressively until addressed with food, water, shelter, or rest.] [OPTIONAL HORROR/STRESS CLAUSE: Sustained terror, isolation, or eldritch exposure raises Stress and introduces grounded behavioral tells or compulsions rather than cartoonish instant madness; recovery requires genuine safety, rest, or grounding rituals.]
```

---

## 2. Tracked Item 1 — `Condition Internals` (`variableName: "condition_internals"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:**
```yaml
_schema_version: 1
vitality:
  status: "Healthy"
  stamina: "Fresh"
  needs: "Fed, rested, warm"
  stress: "Steady"
```
- **Example Active Injury Entry (added alongside `vitality` only when active; delete key once fully healed!):**
```yaml
# left_rib_bruise:
#   type: "Injury"
#   severity: "Moderate"
#   effect: "Sharp pain on torso twist; slows heavy swings and sprinting"
#   treatment: "Wrapped; needs 4 days light duty"
```
- **Description (plain prose):**
```text
Canonical GM-only YAML tracker of the player character's physical health, stamina, survival needs, psychological stress, and active injuries or afflictions. Keep permanent key vitality for baseline state (status, stamina, needs, stress) and add one snake_case key per active wound, illness, poison, or trauma (type, severity, effect, treatment), deleting keys once fully healed. Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try($condition_internals.count(), 0) > 16 or try(("" & $condition_internals).characters().count(), 0) > 6500, "MANDATORY CONDITION COMPACTION: Condition Internals is at " & try(("" & $condition_internals).characters().count(), 0) & " / 10,000 chars! Remove resolved injuries/afflictions and trim descriptions under 18 words BEFORE adding new entries.\n\n", "")>>Leave Condition Internals untouched on brief turns where health, stamina, needs, stress, and injuries did not meaningfully change. Add a specific injury or affliction key whenever the player sustains a lasting wound, illness, exposure effect, or trauma; update treatment and recovery across days; and remove healed keys cleanly once recovered. Omit unused optional fields and preserve _schema_version: 1 and vitality.
```

---

## 3. Tracked Item 2 — `Condition` (`variableName: "condition_sheet"`, `text`, `player_only`, `autoUpdate: false`)
- **Initial Value:**
```text
<<$condition_internals.vitality.status>> | Stamina: <<$condition_internals.vitality.stamina>> | Needs: <<$condition_internals.vitality.needs>> | Stress: <<$condition_internals.vitality.stress>><<if(try($condition_internals.where(type.exists()).count(), 0) > 0, "\nActive Conditions:\n" & $condition_internals.where(type.exists()).format_each('[{type} - {severity}] {effect} ({treatment})').join("\n"), "")>>
```
- **Add to `Sync Player Sheet Views` (`effectRunScript`):**
```text
$condition_sheet = $condition_internals.vitality.status & " | Stamina: " & $condition_internals.vitality.stamina & " | Needs: " & $condition_internals.vitality.needs & " | Stress: " & $condition_internals.vitality.stress & if(try($condition_internals.where(type.exists()).count(), 0) > 0, "\nActive Conditions:\n" & $condition_internals.where(type.exists()).format_each('[{type} - {severity}] {effect} ({treatment})').join("\n"), "")
```

---

## 4. Primer → KIB Expansion Path
- Keep baseline attrition and wound healing inside the compact Always-On block above. If your world features complex medical systems, diseases, cybernetic rejection, or eldritch corruption stages, move each specific affliction family into an on-demand **KIB** (`keywords`: disease/toxin/corruption singular & plural names).

## 5. How to Adjust to Your World
- **Action RPG (no hunger/sanity):** Remove `needs` and `stress` from `vitality` and keep only `status`, `stamina`, and active injuries/afflictions.
- **Cosmic / Psychological Horror:** Expand `stress` into explicit tiers (`Steady → Rattled → Frayed → Breaking`) and add a `0`-token `evaluationRequest` watchdog whenever `stress = "Frayed"` or `"Breaking"`.
- **Sci-Fi / Space Survival:** Rename `needs` to `life_support` (`O2`, suit seal, radiation load, hydration).
