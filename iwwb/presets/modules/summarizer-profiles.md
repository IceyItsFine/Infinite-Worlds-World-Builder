```yaml
id: mod-summarizer-profiles
name: V12 LTM Genre-Tuned Summarizer Instruction Profiles
tier: module
genres: [universal, progression-rpg, political, mystery, romance, slice-of-life, survival, sandbox]
solves: V12 LTM Lore rule-bloat, ~18-turn Secrets eviction losing multi-arc mysteries, frozen NPC One-liner/Goals/Voice headers, exhausted 12-Development/25-Fact character caps, and noisy non-pruned Key moments in 100+ turn saves.
when_to_apply: Apply when you want `summaryRequest` specifically tuned to your genre's long-campaign memory priorities (select ONE of the 4 profiles below to replace or specialize the base summaryRequest in core-runtime-consumers).
when_to_skip: Skip if the base summaryRequest in core-runtime-consumers already fits your world without genre-specific LTM tuning.
token_cost: Low
requires: [core-runtime-consumers]
conflicts_with: []
pairs_well_with: [core-three-band-memory, mod-tiered-npc-rosters, mod-relationship-integrity, mod-situation-state-machine]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original (Engineered from empirical IW V12 LTM 200+ turn memory audits)
```

# V12 LTM Genre-Tuned Summarizer Instruction Profiles

> **Pick ONE profile below in `world/blueprint.md`** to populate `summaryRequest` (runs asynchronously every `6` turns after Turns `8, 14, 20...`, compressing the oldest `6` turns into LTM while keeping the `2` newest turns in `STM`).
>
> **Empirical V12 LTM Realities All 4 Profiles Respect:**
> - Strict **`6`-turn** batching (`T1–T6`, `T7–T12`, `T13–T18`, ..., triggered asynchronously after Turns `8, 14, 20...` while keeping a `2`-turn `STM` tail) feeding a base-6 `Story` pyramid (`6 → 36`) and selective keyword-filtered retrieval (`~19%` injected per turn).
> - **`Secrets` is a short-horizon rolling buffer (`~15` surviving / `~18` turns)** — enduring secrets MUST also live in persistent Tracked Items (`_sys_notes` `core_*`) or confirmed `Facts`/`Lore`.
> - **`Characters` enforces hard caps of `12` `Developments` and `25` `Facts`**, auto-compacts idle/dead `minor` NPCs via `Compact: True`, and suffers from **Frozen Header staleness** (`One liner`, `Goals`, `Background`, `Location`, and early `"Not yet shown"` `Voice` slots resist overwriting unless explicitly instructed).
> - **`Key moments` is never pruned by age**, so strict selectivity keeps 200+ turn campaigns crisp.
> - **`"Campaign Lore Only (No System Rules)"`** achieves ~98.5% compliance and protects keyword-indexed `Lore` retrieval slots.

---

## Profile A — Long-Campaign RPG / Open Sandbox Summarizer
*Best for `arch-progression-rpg`, `arch-survival-exploration`, and 100+ turn sandboxes with mechanical trackers.*

```text
Preserve what a future Game Master needs to run a long-form sandbox cleanly across Infinite Worlds' Story, Current situation, Key moments, Characters, Plot threads, Secrets, Lore, and Future notes buckets. Condense repetitive training, travel, shopping, and routine skirmishes into single concise developments so character Development (12-item cap) and Fact (25-item cap) slots remain available for true milestones. Reserve Key moments strictly for major breakthroughs, decisive battles, vows, discoveries, and irreversible world shifts—never minor errands.

Campaign Lore Only (No System Rules): Populate Lore strictly with campaign-created worldbuilding—settlements, factions, regional politics, trade prices, local customs, hazards, and discovered history—using specific retrieval keywords. Never copy general game rules, combat math, progression tables, or Always-On instruction mechanics into Lore.

Characters and Tracker Authority: Use established names and link aliases once confirmed. Populate blank Personality slots with concise behavioral cues once shown, and overwrite any blank or "Not yet shown" Voice slot with speech cadence and a representative phrase as soon as a character speaks in play. Whenever a character achieves a major rank jump, shifts allegiance, relocates permanently, or changes primary objective, explicitly overwrite their One liner, Goals, and Location rather than leaving early-campaign headers frozen. Mark confirmed dead NPCs clearly as deceased in One liner so they retire cleanly. Date historical progression feats by campaign day, and defer to dedicated mechanical Tracked Items as authoritative for present stats, abilities, gear, and inventory.

Clocks, Secrets, and Canonical Integrity: Record exact campaign days and deadlines in Plot threads and Future notes using clear retrieval keywords. Tag active short-horizon Secrets with [known to ...] attribution; never rely on native Secrets alone for permanent campaign truths, which belong in confirmed Facts, Lore, or persistent Tracked Items. Never promote un-narrated Secret Info drafts or speculative plans into canonical Story, Facts, or Lore.
```

---

## Profile B — Mystery, Political Intrigue & Epistemic Secrets Summarizer
*Best for `arch-mystery-investigation` and `arch-political-faction`, where who-knows-what and multi-arc conspiracies are the entire game.*

```text
Preserve exact investigative and political continuity across Infinite Worlds' Story, Current situation, Key moments, Characters, Plot threads, Secrets, Lore, and Future notes buckets. Record exact timelines, alibis, physical evidence, forged documents, promises, favors, and faction deadlines cleanly so contradictions can be caught across dozens of turns. Reserve Key moments strictly for verified clues, betrayals, exposures, treaties, and decisive confrontations.

Campaign Lore Only (No System Rules): Record only campaign-established institutions, laws, jurisdictions, family ties, rumors, and verified case facts in Lore with crisp retrieval keywords (names, places, organizations). Never copy general system rules or Always-On procedures into Lore.

Strict Epistemic Attribution and Enduring Secrets: In every Secrets entry, explicitly tag who knows, suspects, or remains ignorant using [known to ...] phrasing, distinguishing firsthand witness from inference or rumor. Because native Secrets retains only recent cycles, immediately graduate confirmed long-running secrets, verified alibis, exposed lies, and enduring hidden identities into durable Character Facts, Lore (clearly tagged with who knows), or persistent GM Tracked Items so multi-arc conspiracies never vanish after eighteen turns. Never promote un-narrated Secret Info hypotheses, unused red herrings, or private GM brainstorms into canonical Story or Facts.

Characters and Shifting Agendas: Populate Personality and overwrite any blank or "Not yet shown" Voice slot with speech cadence and a representative phrase once a character speaks. Whenever a suspect, patron, or rival changes faction loyalty, public cover, or active goal, explicitly overwrite their One liner and Goals rather than leaving early cover identities frozen. Mark confirmed dead or imprisoned characters cleanly in One liner, and defer to dedicated Faction, Reputation, and Roster Tracked Items for live standings and aliases.
```

---

## Profile C — Character-First, Romance & Ensemble Drama Summarizer
*Best for `arch-character-romance-sol` and emotionally rich cast-driven campaigns.*

```text
Preserve emotional truth, interpersonal history, and distinct character voices across Infinite Worlds' Story, Current situation, Key moments, Characters, Plot threads, Secrets, Lore, and Future notes buckets. Give priority to promises, boundaries crossed or respected, quiet confessions, misunderstandings, and earned trust shifts, while condensing repetitive daily routines into compact summaries so each character's 12 Development and 25 Fact slots remain rich and uncluttered. Reserve Key moments for genuine emotional turning points, defining conversations, and major life changes.

Voice and Personality Priority: Capture each recurring character's distinct temperament in Personality as soon as demonstrated. Whenever any recurring character speaks in play and their Voice slot is still blank or stuck on "Not yet shown", explicitly overwrite Voice with their exact speech cadence, verbal tics, and a short representative phrase spoken in play. Whenever a character's relationship to the player, living situation, or core personal goal shifts meaningfully, overwrite One liner, Goals, and Relationship to me rather than leaving stale first-impression headers behind. Preserve each character's established boundaries and reasons to hesitate or refuse alongside earned warmth.

Campaign Lore Only and Emotional Privacy: Store only campaign-established places, social circles, shared traditions, and local setting details in Lore with clean retrieval keywords—never system rules. Tag private feelings, concealed motives, and unspoken secrets in Secrets with [known to ...], and preserve lasting private history inside Character Facts or persistent Tracked Items once established so it survives beyond short-term secret rotation. Never treat un-narrated Secret Info drafts as things the player or other characters actually witnessed.
```

---

## Profile D — Lean / Low-Noise Micro-Campaign Summarizer
*Best for `arch-lightweight-narrative` or short, fast-moving worlds minimizing LTM noise.*

```text
Maintain lean, high-signal campaign memory across Infinite Worlds' Story, Current situation, Key moments, Characters, Plot threads, Secrets, Lore, and Future notes buckets. Keep every entry concise and factual: record only lasting decisions, major discoveries, promises, and active hooks, skipping routine transitions and flavor chatter. Reserve Key moments strictly for truly pivotal scenes.

Record only campaign-created places, people, and customs in Lore (never system rules). Populate Personality and replace any blank or "Not yet shown" Voice slot with brief cadence and a sample phrase once a recurring character speaks, overwriting stale One liner or Goals after major turns. Tag active Secrets with [known to ...], rely on Tracked Items for live mechanical state and enduring secrets, and never promote un-narrated Secret Info plans into canonical Story or Facts.
```
