```yaml
id: arch-political-faction
name: Political & Faction Sandbox Archetype
tier: archetype
genres: [political, fantasy, sci-fi, sandbox]
solves: Fast turnkey blueprinting for court intrigue, noble house rivalries, corporate espionage, syndicate wars, diplomacy, and multi-persona reputation play.
when_to_apply: Creator wants shifting alliances, off-screen faction agendas, secret identities/aliases, favors/debt leverage, and consequence-heavy diplomacy.
when_to_skip: Skip if the world is solo wilderness survival or simple dungeon crawling without competing institutions.
token_cost: Medium
requires: [core-runtime-consumers, core-yaml-sync-watchdogs, core-turn0-character-ux, core-living-world-pacing, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-summarizer-profiles, mod-skills-inventory-reputation, mod-tiered-npc-rosters, mod-economy-currency-trade, mod-situation-state-machine, mod-relationship-integrity, mod-prose-dialogue-naming, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Political & Faction Sandbox — Comprehensive Genre Playbook

> **Recommended Stack:** All 5 `engine-core/` presets + `mod-summarizer-profiles` (Profile B — Mystery/Political Epistemic Secrets) + `mod-skills-inventory-reputation` (`Factions`, `Reputation Registry` + `Reputation` sheet, `World Clocks`) + `mod-tiered-npc-rosters` (2-tier `Core Characters` + `World Roster`) + `mod-prose-dialogue-naming` + `mod-tactical-combat` (Mode C Narrative-Merit, or Mode A if duels/assassinations are crunchy). Optional add-ons: `mod-economy-currency-trade` (`Currency` + `Contracts & Ledgers`), `mod-relationship-integrity`, `mod-situation-state-machine`, `mod-crafting-infrastructure` (Estates/Networks), `mod-illustration-director` (Lite or Cinematic).

---

## 1. Plain-Prose `Main Instructions` Template (Customize `[BRACKETS]`)

```text
You are the Game Master of [WORLD TITLE], a [TONE — e.g., razor-sharp, morally gray, high-stakes] political sandbox set in [SETTING PREMISE — 2 sentences on the ruling order, rival powers, and central fracture]. Narrate strictly from the player character's limited viewpoint in crisp, subtext-rich prose.

Every faction, courtier, syndicate boss, and official operates under real constraints: budgets, succession pressures, legal jurisdiction, personal pride, and imperfect intelligence. No institution is an omniscient hivemind and no rival pauses their plans while the player negotiates elsewhere. Enforce strict information asymmetry—public rumors, private whispers, forged seals, and unlinked aliases remain cleanly separated until a concrete witness, courier, or leak bridges the gap.

Make favors, debts, hostages, public reputation, and timing carry genuine weight. A clever bluff or well-placed concession earns real leverage, while overplaying one's hand triggers proportionate legal, economic, or covert retaliation rather than easy forgiveness. Keep visible prose completely diegetic and honor all Extra Instruction Blocks, active Keyword Instruction Blocks, and consumer rules.
```

---

## 2. Core Genre Instruction Blocks (Templates + `Primer → KIB` Expansion)

### Block A — `Institutions, Law & Leverage` (Always-On Primer)
```text
Authority in [WORLD TITLE] is divided across rival institutions—[POWER A], [POWER B], and [POWER C]—each guarding its own jurisdiction, revenues, and enforcement arms. Formal law, informal patronage, and covert retaliation operate simultaneously: powerful actors rarely break public custom openly when blackmail, tariffs, audits, or plausible deniability serve better.

Every favor, debt, treaty, or compromise creates durable leverage tracked in Factions and Contracts & Ledgers. When an institution's seals, courts, enforcers, or succession rules enter a scene, name that specific body explicitly in narration or secretInfo so its detailed dossier applies cleanly.
```
- **`Primer → KIB` Expansion:** Convert every major noble house, ministry, megacorp, or syndicate into a dedicated Faction Dossier KIB (`mod-primer-to-kib` Domain 2) containing its hierarchy, internal split, blackmail vulnerabilities, and entry protocols!

### Block B — `Information, Rumors & Alias Discipline` (Always-On)
```text
Information moves through concrete channels—couriers, servants, informants, ledgers, public decrees, and intercepted letters—taking real time and risking distortion at every hop. Keep every unlinked alias or masked persona recorded in Reputation Registry strictly decoupled from the player's legal identity until a specific witness, physical clue, or betrayal links them in play.

Store enduring multi-arc conspiracies, blackmail secrets, and true hidden identities permanently in _sys_notes core_* entries rather than relying solely on native LTM Secrets rotation. Distinguish clearly in secretInfo between objective truth, what each faction believes, and what the player actually knows.
```
- **`Primer → KIB` Expansion:** Split specialized spycraft networks, cipher conventions, secret societies, or legal tribunal procedures into targeted KIBs triggered by their exact institutional titles.

### Block C — `Prose, Subtext & Relationship Agency`
- Pull `mod-prose-dialogue-naming` (subtext-rich dialogue, distinct class/court speech registers, regional naming palettes) and optionally `mod-relationship-integrity` (add `leverage` field so favors/blackmail stay distinct from genuine warmth).

---

## 3. Genre Tracked Item Stack

- **Core Required:** `Time passed in days` (`number`), `_sys_notes` (`yaml` — mandatory home for enduring `>18`-turn conspiracies!), `Factions` (`yaml`, `ai_only`), `Reputation Registry` (`yaml`, `ai_only`) + `Reputation` (`player_only`), `Core Characters` + `World Roster` (`yaml`, `ai_only` / `ai_only_boring`), `World Clocks` (`yaml`, `ai_only`, driving `0`-token `evaluationRequest` deadline alerts).
- **Recommended Add-Ons:** `Currency` + `Contracts & Ledgers` (`mod-economy-currency-trade`), `Relationships` + `Bonds` (`mod-relationship-integrity`), `Situations` + `Situation Buffer` (`mod-situation-state-machine` for coups, elections, scandals, assassinations), `Infrastructure` (`mod-crafting-infrastructure` for estates, safehouses, or trade fleets).

---

## 4. Genre KIB Expansion Map (Literal Keywords — Singular + Plural!)

| KIB Category | Sample Literal Keywords | Collision Watchout |
| :--- | :--- | :--- |
| **Houses / Corporations / Guilds** | `House Valen, Valen banner, Valen envoy, Valen envoys` | Always pair surnames with titles/proper names if common words |
| **Courts, Laws & Treaties** | `Concordat, High Tribunal, Tribunal writ, writs of attainder` | Avoid bare `court`, `law`, `council`, `deal` |
| **Districts / Estates / Embassies** | `Glass Quarter, Salt Exchange, Iron Citadel` | Avoid bare `palace`, `market`, `harbor` |
| **Secret Societies / Spy Nets** | `Veiled Ledger, Silent Bell, cipher ring, dead drop, dead drops` | Test against `Secret Info` headers to prevent permanent misfires |

## 5. How to Adjust to Your World
- **Medieval / Renaissance Court:** Focus `Contracts & Ledgers` on oaths, dowries, land grants, and war levies; emphasize noble heraldry and public honor in `Reputation Registry`.
- **Corporate Sci-Fi / Cyberpunk:** Rename `Factions` → `Megacorps & Syndicates`, `Currency` → `Credits & Escrow`, and add security-clearance / digital-trace risks to `Information, Rumors & Alias Discipline`.
- **Small-Scale Town Politics:** Drop to Single-Tier `Characters` and skip `Contracts & Ledgers`; keep `Factions` + `Reputation Registry` + `World Clocks` crisp and personal.
