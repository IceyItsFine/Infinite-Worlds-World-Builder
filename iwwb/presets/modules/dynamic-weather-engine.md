```yaml
id: mod-dynamic-weather
name: Dynamic Climate & Weather Engine
tier: module
genres: [survival, fantasy, sci-fi, sandbox, slice-of-life]
solves: Repetitive "mild sunny day" defaults, wildly inconsistent turn-to-turn temperature jumps, and manual weather bookkeeping in travel or survival worlds.
when_to_apply: Apply when weather, seasons, storms, exposure, visibility, or travel hazards directly affect gameplay or atmosphere (survival, wilderness exploration, maritime/airship travel, rural slice-of-life).
when_to_skip: Skip in indoor, urban intrigue, or space-station worlds where weather rarely changes decisions—a simple 1-line climate note in whereWhen is cheaper.
token_cost: 0-token (PawScript)
requires: [core-three-band-memory]
conflicts_with: []
pairs_well_with: [mod-skills-inventory-reputation, mod-survival-condition-stress, mod-illustration-director]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Inspired by Morwen's Weather Engine (Infinite Worlds Wiki), streamlined for IW 2.6
```

# Dynamic Climate & Weather Engine

## 1. Tracked Item 1 — `Weather State` (`variableName: "weather_state"`, `yaml`, `ai_only`, `autoUpdate: false`)
*(Script-owned! Never turn `autoUpdate` on—the AI reads it cleanly without spending output tokens maintaining it.)*

- **Initial Value:**
```yaml
_schema_version: 1
last_day: 0
season: "Spring"
condition: "Overcast"
temp_c: 14
wind: "Light breeze"
visibility: "Clear"
days_remaining: 2
```
- **Description (plain prose):**
```text
Script-maintained authoritative weather state for the current campaign day. Reflect condition, temp_c, wind, visibility, and season directly in the whereWhen header, environmental prose, and exposure or travel hazards. Do not edit manually.
```

---

## 2. Live Injection into `whereWhen` Extra Instruction Block

```text
Current Weather (authoritative—reflect directly in the whereWhen header and environmental hazards): <<$weather_state.condition>>, <<$weather_state.temp_c>>°C, <<$weather_state.wind>>, Visibility: <<$weather_state.visibility>> (Season: <<$weather_state.season>>).
```

---

## 3. Deterministic Post-Turn Trigger (`Advance Dynamic Weather`)
- **Flags:** `triggerOnStartOfGame: false`, `triggerMidGame: false`, `canTriggerMoreThanOnce: true`
- **Condition (`triggerOnPawScript`):**
```text
try($time_passed_in_days, 0) > try($weather_state.last_day, 0)
```
- **Effect (`effectRunScript` — Temperate Starter Profile; test any custom edits in the official PawScript Sandbox before import!):**
```text
# Advance season and deterministic-plus-varied daily weather when campaign day advances
set $d = try($time_passed_in_days, 0) % 365
if $d < 90
  $weather_state.season = "Spring"
  set $base_t = 13
else if $d < 182
  $weather_state.season = "Summer"
  set $base_t = 24
else if $d < 274
  $weather_state.season = "Autumn"
  set $base_t = 12
else
  $weather_state.season = "Winter"
  set $base_t = 0

$weather_state.days_remaining = try($weather_state.days_remaining, 1) - 1
if $weather_state.days_remaining <= 0
  set $roll = ($time_passed_in_days * 17 + try($game.turn_number, 1) * 7) % 10
  if $roll < 4
    $weather_state.condition = "Clear"
    $weather_state.temp_c = $base_t + 3
    $weather_state.wind = "Calm"
    $weather_state.visibility = "Clear"
    $weather_state.days_remaining = 2
  else if $roll < 7
    $weather_state.condition = "Overcast"
    $weather_state.temp_c = $base_t
    $weather_state.wind = "Steady breeze"
    $weather_state.visibility = "Good"
    $weather_state.days_remaining = 2
  else if $roll < 9
    if $base_t <= 2
      $weather_state.condition = "Snowfall"
      $weather_state.temp_c = $base_t - 3
      $weather_state.visibility = "Reduced"
    else
      $weather_state.condition = "Steady Rain"
      $weather_state.temp_c = $base_t - 2
      $weather_state.visibility = "Hazy"
    $weather_state.wind = "Brisk gusts"
    $weather_state.days_remaining = 1
  else
    if $base_t <= 2
      $weather_state.condition = "Blizzard"
      $weather_state.temp_c = $base_t - 8
    else
      $weather_state.condition = "Heavy Storm"
      $weather_state.temp_c = $base_t - 4
    $weather_state.wind = "Gale-force"
    $weather_state.visibility = "Poor"
    $weather_state.days_remaining = 1

$weather_state.last_day = try($time_passed_in_days, 0)
```

---

## 4. How to Adjust to Your World
- **Arctic / Frozen Frontier:** Shift `$base_t` to `-18` (Winter) through `+4` (Summer), replace `Steady Rain` with `Freezing Sleet` and `Heavy Storm` with `Whiteout Gale`, and pair with `mod-survival-condition-stress`.
- **Arid Desert / Wasteland:** Shift `$base_t` to `+18` (Winter) through `+42` (Summer), replace rain states with `Dry Haze` and `Dust Storm` (`visibility = "Near-zero"`).
- **Alien / Fantasy Climate:** Rename seasons and conditions freely (e.g., `Ashfall`, `Acid Squall`, `Ion Storm`, `Blood Tide`) and keep temperature/visibility constraints physically consistent!
- **Primer → KIB Expansion:** If extreme weather events carry detailed survival mechanics (frostbite stages, ship storm navigation, radiation squalls), move those deep rules into a dedicated KIB triggered by the exact weather condition name (`Blizzard, Gale, Storm, Dust Storm`).
