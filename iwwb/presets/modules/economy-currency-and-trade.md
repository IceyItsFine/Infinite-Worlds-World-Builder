```yaml
id: mod-economy-currency-trade
name: Currency, Economy, Contracts & Debt Engine
tier: module
genres: [progression-rpg, political, survival, fantasy, sci-fi, sandbox]
solves: Meaningless infinite money, wild inconsistent item pricing ("sword costs 5 gold, bread costs 20 gold"), forgotten IOUs/leases/contracts, and broken merchant haggling.
when_to_apply: Apply whenever money, trade, stipends, bounties, smuggling, debt, rent, or binding contracts drive real player choices.
when_to_skip: Skip in stories where finances are abstracted away (military-issued gear only, pure survival barter with no currency, or cozy slice-of-life without budget tension).
token_cost: Low
requires: [core-yaml-sync-watchdogs, core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-skills-inventory-reputation, mod-crafting-infrastructure, mod-primer-to-kib]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: IWWB Original
```

# Currency, Economy, Contracts & Debt Engine

## 1. Plain-Prose Instruction Block Template (`Economy, Trade & Contracts`)

```text
Maintain a grounded, consistent economy denominated in [CURRENCY LADDER — e.g., Copper (cp), Silver (sp = 100 cp), Gold (gp = 100 sp), or Credits (cr)]. Anchor everyday costs firmly: a basic meal costs [MEAL PRICE], a night's safe lodging costs [LODGING PRICE], a laborer earns [DAILY WAGE], serviceable starter gear costs [STARTER GEAR PRICE], and rare or restricted masterwork items cost [RARE PRICE RANGE] plus reputation or brokerage access.

Merchants, brokers, and guild houses operate on real margins, stock limits, and local supply. Haggling yields modest adjustments grounded in leverage, bulk, or relationships—never absurd discounts or unlimited gold reserves in small settlements. Every loan, lease, bounty, employment stipend, or binding contract specifies exact parties, payment or delivery terms, collateral or penalties, and a numeric due day tracked in Currency & Contracts so deadlines never evaporate across time skips.
```

---

## 2. Tracked Item 1 — `Currency` (`variableName: "currency"`, `text`, `everyone`, `autoUpdate: true`)
*Use a compact Text tracker for liquid funds + credit lines when you want players to see exact balances immediately with minimal YAML overhead.*

- **Initial Value:** `[STARTING LIQUID FUNDS — e.g., 45 Silver | Banked: 0 | Active Debts: None]`
- **Description (plain prose):**
```text
Tracks the player character's liquid currency on hand, banked or vaulted reserves, and brief summary of recurring stipends or debts. Always preserve exact denominations and never invent un-earned windfalls.
```
- **Update Instructions (plain prose):**
```text
Leave Currency untouched on turns with no confirmed purchase, sale, wage payout, theft, fee, or loan change. Whenever money changes hands in the confirmed narrative, apply exact arithmetic to the matching pocket or bank balance immediately, recording exact denominations and updating recurring stipends or active debt balances cleanly.
```

---

## 3. Tracked Item 2 (Optional for Trade/Politics) — `Contracts & Ledgers` (`variableName: "contracts_ledger"`, `yaml`, `ai_only`, `autoUpdate: true`)
- **Initial Value:** `_schema_version: 1`
- **Example Entry Shape:**
```yaml
_schema_version: 1
# harbor_warehouse_lease:
#   title: "Pier 4 Storage Lease"
#   counterparty: "Dockmasters Guild"
#   terms: "20 Silver due every 30 days; forfeiture after 5 days late"
#   due_day: 30
#   status: "Active"
```
- **Description (plain prose):**
```text
Flat YAML registry of active commercial contracts, bounties, loans, leases, and trade obligations keyed by stable snake_case contract_id. Each entry stores title, counterparty, concise terms, numeric due_day against Time passed in days (omit if open-ended), and status (Active, Fulfilled, Defaulted). Preserve _schema_version: 1.
```
- **Update Instructions (plain prose with `10k`-char watchdog):**
```text
<<if(try($contracts_ledger.count(), 0) > 24 or try(("" & $contracts_ledger).characters().count(), 0) > 6800, "MANDATORY CONTRACTS COMPACTION: Contracts & Ledgers is at " & try(("" & $contracts_ledger).characters().count(), 0) & " / 10,000 chars! On this turn you MUST FIRST delete old Fulfilled or Defaulted contracts (summarizing any lasting consequence in _sys_notes) below 5,500 chars BEFORE adding a new contract.\n\n", "")>>Leave Contracts & Ledgers untouched on turns with no signed, modified, paid, or breached agreement. Add a keyed entry whenever a binding contract, bounty, debt, or lease is established, using exact numeric due_day calculated from Time passed in days. Mark completed or broken agreements clearly and remove settled low-stakes entries once resolved. Preserve _schema_version: 1.
```
- **Zero-Token Due-Contract Watchdog (optional, paste into `evaluationRequest`):**
```text
<<if($contracts_ledger.where(due_day.exists() and status = "Active" and due_day > 0 and due_day <= $time_passed_in_days).count() > 0, "DUE CONTRACTS/DEBTS (Day " & $time_passed_in_days & "): " & $contracts_ledger.where(due_day.exists() and status = "Active" and due_day > 0 and due_day <= $time_passed_in_days).format_each('{title} w/ {counterparty} [Day {due_day}]').join("; ") & ".", "")>>
```

---

## 4. Primer → KIB Expansion Path
- When the world adds `3+` distinct trade hubs, black markets, or guild monopolies, keep the price anchor paragraph above as the Always-On **Primer** and split each major Exchange House, Syndicate Market, or Regional Tariff Zone into a dedicated **KIB** (`keywords`: exchange name, broker title, contraband term).

## 5. How to Adjust to Your World
- **Sci-Fi / Cyberpunk:** Replace coinage with single-unit Credits (`cr`), add digital escrow / corporate scrip / account freeze mechanics, and include street-cred or corporate-clearance tiers.
- **Post-Apocalyptic / Survival:** Replace coin with standardized barter units (shells, water chits, fuel canisters, ration stamps) and tie prices tightly to seasonal scarcity.
- **Low-Complexity Worlds:** Keep only `Currency` (`text`, `everyone`) and skip `Contracts & Ledgers` (fold single bounties into `Quest Log`).
