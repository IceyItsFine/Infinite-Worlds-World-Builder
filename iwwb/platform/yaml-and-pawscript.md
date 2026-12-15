# YAML Tracked Items & PawScript (`v1.5`) Reference

> Reference for `schemaVersion: 2.6`. YAML Tracked Items paired with deterministic PawScript scripts and watchdogs are the core engine for scalable, low-cost Infinite Worlds builds.

---

## 1. Hard Platform Limits & Pitfalls

1. **NEVER Start a Tracked Item `name` with `True`, `False`, or `Null`:** Infinite Worlds' backend boolean normalizer rewrites those prefixes to lowercase (`"True Skills"` → `"true Skills"`), silently dropping **100%** of AI writes while still billing output credits.
2. **Hard `10,000`-Character Storage Limit Per Tracked Item:** Exceeding `10,000` characters rolls back the entire update and freezes the tracker until space is freed:
   > `The update to "<Name>" was too large to store, so the item was kept as it was. A tracked item can hold up to 10000 characters.`
3. **Exact Live YAML Character-Count Formula:** PawScript has **no** `.length()`, `length()`, `.len()`, `.size()`, `.to_string()`, or `.to_yaml()`, and `.count()` works only on Lists and Records (not Text). Measure any YAML tracker's exact serialized length via **`("" & $record).characters().count()`**:
   ```text
   <<if(try($roster.count(), 0) > 36 or try(("" & $roster).characters().count(), 0) > 7200, "MANDATORY COMPACTION: Roster is at " & try(("" & $roster).characters().count(), 0) & " / 10,000 chars! On this turn you MUST FIRST trim or shelve entries below 6,500 chars BEFORE adding any new entry.", "")>>
   ```
   Costs **`0` tokens** when below threshold and guarantees self-healing even on near-full saves.

---

## 2. Proven YAML Architecture

- **Flat Keyed Maps with `_schema_version: 1`:** Never leave YAML `initialValue` blank (`null`) or use empty braces (`items: {}`, which the editor strips to `items:` = `null`). Always start empty registries with `_schema_version: 1`, and filter real records via `.where(name.exists())` (or another required field).
- **Avoid AI-Updated YAML Lists (`[]`):** IW's `$set` updater throws index-out-of-range crashes when appending multiple items in one turn. Use flat keyed maps (`lowercase_underscore_id`) instead.
- **YAML Syntax Rules:** Use `#` for comments (never `<# ... #>`); always include a space after `:`; quote numeric-looking IDs (`"00127"`), strings containing `: `, and boolean-like strings (`"false"`, `"true"`).
- **Sparse YAML:** Instruct the AI to omit zero, `false`, or empty optional fields and guard projections with `.exists()` (e.g., `{if(charges.exists() and charges > 0, " (" & charges & ")", "")}`). Saves ~100+ chars per record.
- **Real Serialized Sizing:** Real YAML records serialize ~`1.7×–2.2×` larger than rough paper estimates. Calibrate caps conservatively, and omit `formatExample` on simple 1-level maps whose schema is already in `description` to save static prompt tokens.

---

## 3. Zero-Credit `player_only` Projections

- `<<...>>` inside a Tracked Item's **`initialValue`** evaluates **ONLY ONCE at Turn 0** and freezes as static plain text. (`<<...>>` stays live every turn in Instruction Blocks, Background, KIB `content`, `description`, `updateInstructions`, `evaluationRequest`, `descriptionRequest`, `summaryRequest`, and trigger messages.)
- **Standard Pattern:**
  1. Store canonical machine data in an **`ai_only`** (or `ai_only_boring`) YAML tracker (`autoUpdate: true`).
  2. Create player-readable **`player_only`** (`0` AI tokens, `autoUpdate: false`) Text trackers for the character sheet. Put the initial `<<...>>` expression in `initialValue` for Turn 0.
  3. Refresh all `player_only` displays deterministically at **`0` credits** after every turn using **one** repeatable `triggerOnTurn: "1"` (`canTriggerMoreThanOnce: true`) + `effectRunScript` trigger:
     ```text
     if try($inventory.where(name.exists() and qty.exists() and qty <= 0).count(), 0) > 0
       $inventory.where(name.exists() and qty.exists() and qty <= 0).remove()

     $inventory_sheet = first_available($inventory.where(name.exists()).format_each('[{status}] {name}{if(qty > 1, " x" & qty, "")} — {summary}').join("\n"), "None")
     ```

---

## 4. Verified PawScript `v1.5` Syntax & Methods

- **Equality:** Single `=` ONLY (`==` is rejected). Inequality: `!=`. Concatenation: `&`.
- **Temporary Local Variables:** Bare `$x = ...` works **only** for existing Tracked Item `$variableName` handles. Always declare temporary local variables with **`set $x = ...`** (otherwise PawScript stops the script with `There's no tracked item or variable called '$x'. To make a temporary variable, write 'set $x = …'.`).
- **Quoting:** Alternate `'...'` and `"..."`. Backslash quote escaping (`\"`) is **not supported**. Inside `.format_each(...)`, the template must be one literal string (no `&` outside `{if(...)}`).
- **Infix vs. Dot-Methods:**
  - Inside `.where(...)`, `.any(...)`, `.every(...)`, `.none(...)`: use **infix** operators (`tags contains "Unique"`).
  - In standalone expressions or script `if` statements: use case-sensitive **dot-methods**: `.starts_with(text)` / `.ends_with(text)` on **Strings**, and `.contains(key)` on **Maps/Collections** (`.contains(...)` is NOT a String method—use `.starts_with(...)`, `.ends_with(...)`, or exact `=` on Text values).
- **Turn Number:** Use **`$game.turn_number`** (`1` on opening turn).
- **Guarded `.remove()`:** Wrap `$map.where(...).remove()` in `if try($map.where(...).count(), 0) > 0` to suppress World Debug notices when 0 entries match.
- **`try(expr, fallback)`:** Catches runtime errors only—invalid function/method names still fail at parse time.
- **Variable Handles:** Renaming a Tracked Item's `name` does not auto-update `variableName`; verify exact handles in JSON or via the editor `(i)` button.
- **Verified String methods:** `characters()`, `ends_with(text)`, `lines()`, `lower()`, `replace(old, new)`, `split(sep)`, `starts_with(text)`, `title_case()`, `trim()`, `truncate(length[, suffix])`, `upper()`, `words()`.
- **Verified Record methods:** `exists()`, `item(key[, fallback])`, `key()`, `keys()`, `value()`, `values()`.
- **Verified Collection methods:** `where(...)`, `any(...)`, `every(...)`, `none(...)`, `count()`, `format_each(...)`, `join(...)`, `remove()`, plus `first_available(expr, fallback)`.
