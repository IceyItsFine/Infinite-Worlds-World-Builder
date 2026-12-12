```yaml
id: mod-relationship-integrity
name: Relationship Clocks & Character Integrity Engine
tier: module
genres: [romance, slice-of-life, political, mystery, sandbox]
solves: Instant unearned romance/loyalty speedruns ("one nice conversation = soulmates"), sycophantic NPCs who never say no, and personality flattening over 50+ turns.
when_to_apply: Apply in romance, relationship-driven drama, ensemble cast, political court, or companion-focused worlds where earned trust, personal boundaries, and distinct NPC agency matter across long play.
when_to_skip: Skip in short solo survival or combat-only dungeon runs where deep multi-turn NPC relationships are not a core appeal.
token_cost: Low
requires: [core-runtime-consumers, core-yaml-sync-watchdogs]
conflicts_with: []
pairs_well_with: [core-living-world-pacing, mod-prose-dialogue-naming, mod-tiered-npc-rosters, mod-summarizer-profiles]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Obscure Idiolect's Dating-Sim System v1 (Infinite Worlds Wiki), generalized for both SFW relationship drama and mature/romance worlds
```

# Relationship Clocks & Character Integrity Engine

## 1. Plain-Prose Instruction Block Template (`Character Integrity & Relationship Clocks`)

```text
Maintain strict character integrity across long play. Every recurring NPC acts from their own temperament, loyalties, pride, habits, and concrete reasons to say no—never softening into an unconditionally compliant partner simply because the player persists or flatters them.

Separate immediate scene momentum from lasting relationship progression. Evaluation settles whether an approach lands well, falls flat, or crosses a boundary this turn, while Relationships advances on a slow, earned clock: a single impressive favor or charged conversation may warm the immediate mood or nudge trust modestly, but never fast-forwards across multiple relationship tiers at once. Respect each character's recorded boundaries; pushing past a boundary produces real friction, cooling trust, or refusal until trust is genuinely rebuilt through consistent action over time.
```

---

## 2. Tracked Item 1 — `Relationships` (`variableName: "relationships"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:** `_schema_version: 1` *(or pre-seed starting cast members here!)*
- **Example Entry Shape:**
```yaml
_schema_version: 1
# elena_cross:
#   name: "Elena Cross"
#   tier: "Guarded Colleague (2/6)"
#   trust: 35
#   tension: 20
#   boundary: "Refuses favors risking her archive license; dislikes flattery"
#   last_shift: "Respected PC keeping her source anonymous (T9)"
```
- **Description (plain prose):**
```text
Flat YAML registry tracking slow-clock relationship standing and personal boundaries for key recurring NPCs keyed by stable snake_case npc_id. Each entry stores name, tier (named stage along a 6-step ladder), trust (0-100), optional tension or friction (0-100), concrete boundary (reasons to say no or push back), and last_shift (under 18 words). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try($relationships.count(), 0) > 20 or try(("" & $relationships).characters().count(), 0) > 6800, "MANDATORY RELATIONSHIPS COMPACTION: Relationships is at " & try(("" & $relationships).characters().count(), 0) & " / 10,000 chars! Trim boundary and last_shift fields under 16 words and archive minor distant acquaintances BEFORE adding new entries.\n\n", "")>>Leave Relationships untouched on turns with no meaningful trust shift, boundary test, promise kept or broken, or emotional turning point. Advance trust and tier slowly across multiple earned scenes—never jump more than one tier from a single conversation or gift. Lower trust and raise tension when boundaries are crossed or promises are broken. Preserve _schema_version: 1.
```

---

## 3. Tracked Item 2 (Optional) — `Bonds` (`variableName: "bonds_sheet"`, `text`, `player_only`, `autoUpdate: false`)
*(Use if you want the player to see high-level bond tiers without exposing hidden GM-only `boundary` or secret tension numbers!)*
- **Initial Value:**
```text
<<first_available($relationships.where(name.exists()).format_each('{name} — {tier} ({last_shift})').join("\n"), "No close bonds established yet.")>>
```
- **Add to `Sync Player Sheet Views` (`effectRunScript`):**
```text
$bonds_sheet = first_available($relationships.where(name.exists()).format_each('{name} — {tier} ({last_shift})').join("\n"), "No close bonds established yet.")
```

---

## 4. How to Adjust to Your World
- **SFW Ensemble / Crew Loyalty:** Customize the 6-step ladder to `Hostile (0/6) → Wary (1/6) → Cordial (2/6) → Trusted (3/6) → Steadfast Ally (4/6) → Ride-or-Die (5/6)` and rename `tension` to `friction`.
- **Slow-Burn Romance:** Customize the ladder to `Stranger (0/6) → Guarded (1/6) → Warm (2/6) → Charged (3/6) → Confiding (4/6) → Devoted (5/6)` and pair with `mod-summarizer-profiles` Profile C.
- **Mature / Adult Worlds:** Add a concise plain-prose Content Scope paragraph inside Main Instructions clarifying pacing, consent norms, and fade-to-black vs. explicit style cleanly.
- **Political Court Intrigue:** Add a `leverage` field (`what they owe you / what they hold over you`) so favors and blackmail stay distinct from genuine warmth.
