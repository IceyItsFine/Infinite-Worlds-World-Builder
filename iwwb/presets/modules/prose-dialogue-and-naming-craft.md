```yaml
id: mod-prose-dialogue-naming
name: Prose Craft, Dialogue Integrity, Naming Discipline & Style Shift
tier: module
genres: [universal, slice-of-life, mystery, political, romance, horror, fantasy, sci-fi]
solves: Generic AI-slop dialogue patterns, repetitive default NPC names, floaty abstract narration, and monotonous pacing tone across calm vs. high-tension scenes.
when_to_apply: Apply whenever literary voice, sharp dialogue, culturally grounded naming, or dynamic tone shifts (e.g., cozy Slice-of-Life shifting into Action/Horror) are high priorities.
when_to_skip: Trim or omit the Style Shift trigger if the world has one consistent tone throughout.
token_cost: Low
requires: []
conflicts_with: []
pairs_well_with: [core-living-world-pacing, mod-relationship-integrity, mod-illustration-director]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Obscure Idiolect's Narrative Improvement Templates and Jax Artis's Storytelling Style Shift (Infinite Worlds Wiki)
```

# Prose Craft, Dialogue Integrity, Naming Discipline & Style Shift

## Design Intent & Guardrails
- **Dialogue Integrity:** Eliminates trained-in AI dialogue crutches (characters announcing their own emotions, neat symmetrical banter, echoing the player's last phrase as a question, therapy-speak in historical/gritty settings, and overly dramatic breathy pauses).
- **Naming Discipline:** Prevents repetitive default LLM name pools (overused surnames/first names) by anchoring every new NPC's name to explicit regional, cultural, or class naming palettes defined for this world.
- **Concrete Prose Anchor:** Keeps narration anchored in sensory specifics, physical actions, and subtext rather than abstract emotional summaries.
- **Optional Dynamic Style Shift (`effectModifyInstructionBlock` / trigger-driven tone swap):** Pairs a default calm style (e.g., Slice-of-Life / Investigation) with an alternate high-energy style (e.g., Combat / Horror) toggled deterministically via PawScript or Situation State Machine when tension spikes!

---

## Plain-Prose Template: `Prose, Dialogue & Naming Craft` Extra Instruction Block

```text
Write concrete, sensory prose anchored in physical detail, gesture, cadence, and environment rather than abstract emotional summaries. Let tension and feeling surface through what characters do, withhold, interrupt, or refuse to look at.

Enforce strict dialogue integrity. Give each recurring character a distinct speech rhythm, vocabulary, and indirectness matching their station and background. Ban flattened AI dialogue defaults: never have characters clinically narrate their own feelings, echo the player's final words back as a rhetorical question, trade symmetrical witty quips during serious danger, or speak in modern therapeutic phrasing unless the setting is explicitly contemporary.

Enforce setting-grounded naming rules when introducing new NPCs, establishments, or streets. Draw names from this world's cultural palettes ([CUSTOMIZE 2-3 REGIONAL/CULTURAL NAMING PALETTES AND EXAMPLE PHONETICS]) and actively avoid overused generic placeholder names or near-duplicate names already present in the cast.
```

---

## Optional Style-Shift Pattern (Two Tones)
- **Default `authorStyle`:** Calm / grounded / atmospheric cadence (medium-to-long sentences, sensory texture, interiority).
- **Alternate Style Block (toggled via `triggerOnPawScript` or Situation State Machine during emergencies/fights/horror):** Crisp verbs, shorter punchy clauses, tight kinetic timing, zero meandering exposition—automatically switched back once the crisis clears.
