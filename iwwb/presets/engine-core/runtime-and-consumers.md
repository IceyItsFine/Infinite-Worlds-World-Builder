```yaml
id: core-runtime-consumers
name: Runtime Pipeline & Specialist Consumers Core
tier: base
genres: [universal]
solves: Preset-option Evaluation bypasses, Thinking-token prose-redrafting spikes, Secret Info retroactive rewrite spirals, STM-compression amnesia, V12 LTM Lore rule-bloat, sticky blank NPC Voice/One-liner headers, and short-horizon Secrets eviction.
when_to_apply: Include in almost every world. Adapt the domain checks inside Evaluation and Description to match the world's active modules, and layer mod-summarizer-profiles if you want genre-tuned V12 summaryRequest steering.
when_to_skip: Only trim heavily in ultra-minimal 2-block micro-scenarios where no mechanical evaluation or structured Secret Info is needed.
token_cost: Medium
requires: []
conflicts_with: []
pairs_well_with: [core-living-world-pacing, core-three-band-memory, mod-tactical-combat, mod-summarizer-profiles]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original (Summary Secret-Info-fact guard inspired by TheFred's Creative Director; No-Draft-Step anti-overthinking guard inspired by Plucky Sweet Peach's Caracal Experience, with feedback from Waganga, on the IW Wiki)
```

# Runtime Pipeline & Specialist Consumers Core

## Design Intent & Guardrails
- **`evaluationRequest` (Custom Input Only):** Resolves action plausibility, active mechanical checks, world/quest deadlines (via `0`-token PawScript watchdogs), and scene pacing *before* narrative prose is drafted.
- **`descriptionRequest` (All Turns — Including Preset-Option Fallback):** Explicitly checks whether `evaluationRequest` ran; when a player clicks Preset Option 1–3 (bypassing Evaluation), runs a compact fallback check against prior `Secret Info` (`Active Tactical State`, `Next-Turn Correction Plan`, `Queued Motion`) so no critical rule is silently skipped.
- **`Secret Info` Instruction Block:** Runs *after* `outcomeDescription`. Never commands retroactive prose rewrites. Enforces the **Three-Tier Knowledge Split** (objective reality / actor beliefs / PC knowledge), stamps `<<try($game.turn_number, 1)>>`, commits true tracker updates immediately, and writes a **`Next-Turn Correction Plan`** if prose slipped.
- **`summaryRequest` (V12 LTM-Tuned Base):** Runs asynchronously every `6` turns (after Turns `8, 14, 20...`), compressing the oldest `6` turns (`T1–T6`, `T7–T12`, ...) into LTM while keeping the `2` newest turns in `STM`. Targets all 7 native V12 LTM buckets (`Story`, `Key moments`, `Characters` [capped at `12` Developments / `25` Facts], `Plot threads`, `Secrets` [rolling `~18`-turn window], `Lore` [keyword-indexed], `Future notes`), enforces **`"Campaign Lore Only (No System Rules)"`**, explicitly instructs overwriting frozen `One liner`/`Goals`/`Location` and sticky `"Not yet shown"` `Voice` slots, marks deceased NPCs clearly in `One liner`, tags active secrets with `[known to ...]`, and forbids promoting un-narrated `Secret Info` plans into canonical fact. *(For deeper genre-specific LTM steering—e.g. Mystery/Intrigue or Romance/Ensemble—pair with `modules/summarizer-profiles.md`.)*
- **Anti-Overthinking "No-Draft-Step" Guard (All Thinking Models — ~45 words):** Thinking/reasoning models (Caracal, Dolphin, Massive Cat Thinking, Smilodon Thinking, etc.) frequently waste hundreds of billed Thinking credits and turn latency writing full rough drafts of `outcomeDescription`, `secretInfo`, or `illustr*` inside internal reasoning and then rewriting them again in output. Place the short plain-prose paragraph below at the start of `instructions` (applies cleanly across all thinking models; or wrap in an AI-specific Instruction Block / `<<if($game.ai_model = "...", "...")>>` if you only want it on specific models).

---

## Plain-Prose Template: Anti-Overthinking "No-Draft-Step" Guard (Top of `instructions` or AI-Specific Block)

```text
Make confident, concise rulings in reasoning using the fewest words needed to settle the outcome. There is no draft step: never compose rough prose for outcomeDescription, secretInfo, or illustration fields inside reasoning and then write them a second time. Settle only the brief mechanical and story decisions, then write each output field once directly in the final output.
```

---

## Plain-Prose Template: `evaluationRequest` (Customize Bracketed Clauses)

```text
Evaluate the player's declared action before narrative prose is written. Identify the intended outcome, the means used, and any obstacle, counter-action, or constraint that can stop or complicate it. Resolve routine unopposed actions immediately. For contested or risky actions, apply identical world rules to the player and every NPC without softening legitimate hazards or letting unestablished abilities succeed.

Check active constraints, active encounters, and due world clocks before settling the outcome. [INSERT OPTIONAL PAWSCRIPT WATCHDOGS HERE — e.g. active constraints, due world clocks, due quest deadlines.] Review the previous secretInfo for any Next-Turn Correction Plan, carried tactical state, and Queued Motion; honor valid corrections cleanly in-fiction and adapt scene plans naturally to whatever the player actually chose.

Settle four compact notes for Description: Verdict (exact mechanical and physical outcome, plus costs spent or consequences incurred), Active State & Ledger Deltas (what changed in inventory, resources, skills, relationships, or clocks), World & NPC Motion (what autonomous actors or due clocks advanced off-screen or in-scene without breaking information channels), and Scene Pacing (current beat rhythm and whether this turn should deepen the scene or offer clean transition options).
```

---

## Plain-Prose Template: `descriptionRequest` (Customize Bracketed Clauses)

```text
Write outcomeDescription in clean, grounded prose faithful to the world's Author Style and the player character's perspective. [OPTIONAL: Begin with the single-line whereWhen header followed by a blank line and ---.]

Incorporate playerAction and—when Evaluation ran—its settled Verdict, Active State & Ledger Deltas, World & NPC Motion, and Scene Pacing fully. When a preset option bypassed Evaluation, first check the previous secretInfo for Next-Turn Correction Plan, carried tactical or scene state, active constraints, and Queued Motion, and resolve the contested outcome cleanly under the world's rules before narrating.

Show concrete causes, physical or social friction, and clear consequences rather than summarizing outcomes abstractly. Never break fourth-wall perspective, never mention internal engine labels or raw day counters in dialogue or prose, and never let an NPC act on information they lacked a plausible channel to obtain. End with three materially distinct player options reflecting genuine tactical, social, or pacing choices—including a clean time skip or scene transition whenever a beat naturally concludes.
```

---

## Plain-Prose Template: `Secret Info` Extra Instruction Block

```text
Write secretInfo after outcomeDescription as a concise Game Master ledger—never attempt to rewrite or retroactively audit the already-written narrative. Format secretInfo in four compact labeled sections using plain prose.

Time & Turn: Turn <<try($game.turn_number, 1)>> | [elapsed hours/minutes or days this turn, plus exact date shift if applicable].

Reality & Three-Tier Knowledge Split: Record (1) objective off-screen reality and private NPC preparations or motives, (2) what key present or relevant actors currently believe or suspect, and (3) what concrete facts reached the player character and through which channel. A hidden note grants nobody knowledge of the player.

State & Correction Plan: Confirm the authoritative tracker updates committed this turn in stateVariablesUpdates (even if narrative phrasing slipped). If narrative prose slightly contradicted a settled rule or number, write a brief Next-Turn Correction Plan so next turn's Evaluation and Description reconcile smoothly in-fiction. [OPTIONAL: Include Active Tactical State cache here during multi-turn fights.]

Pacing & Queued Motion: State the current scene beat (Turn X of ~Y), active Core Appeal served, and Queued Motion (one or two grounded off-screen or in-scene developments ready to advance next turn, plus clean transition options if the scene is wrapping up). Never treat planned beats as unchangeable rails—adapt immediately to the player's actual choices.
```

---

## Plain-Prose Template: `summaryRequest`

```text
Preserve what a future Game Master needs to continue this campaign faithfully across Infinite Worlds' Story, Current situation, Key moments, Characters, Plot threads, Secrets, Lore, and Future notes buckets. Give lasting space to decisions, promises, discoveries, setbacks, and relationship shifts that alter future play, while condensing routine repetitions into concise developments so character Development and Fact slots stay high-signal. Reserve Key moments strictly for genuinely consequential turning points rather than minor routine beats.

Campaign Lore Only (No System Rules): Record only campaign-established worldbuilding in Lore—specific institutions, settlements, local customs, prices, laws, geography, and discovered history—using crisp retrieval keywords. Never copy general game rules, mechanics tables, or Always-On instruction rules into Lore.

Characters and Header Freshness: Use each person's established name and link aliases once confirmed. Populate blank Personality slots with a concise behavioral summary once shown in play. Whenever a character speaks in play and their Voice slot is still blank or stuck on a placeholder such as "Not yet shown", overwrite Voice with their speech cadence and a representative phrase from play. Whenever a recurring character undergoes a major shift in station, allegiance, goals, or home location, overwrite their One liner, Goals, and Location rather than leaving outdated early-campaign headers frozen. Mark confirmed deceased characters clearly as deceased in One liner so they close cleanly. Treat dedicated mechanical Tracked Items as authoritative for present stats, rank, gear, and inventory rather than duplicating live sheets here.

Knowledge, Secrets, and Canonical Integrity: Preserve who witnessed, learned, inferred, or only heard rumor of consequential truths, tagging active Secrets with explicit [known to ...] attribution. Because native Secrets holds only recent developments, record enduring campaign-defining truths in established Facts or Lore once confirmed in play (while keeping GM-only permanent secrets in dedicated Tracked Items). Never promote un-narrated Secret Info drafts, hypothetical plans, or off-screen brainstorms into canonical Story, Facts, or Lore unless they actually occurred in the narrative.
```
