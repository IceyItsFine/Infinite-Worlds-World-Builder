# Infinite Worlds Per-Turn Credit Cost Estimation Model (`schemaVersion: 2.6`)

> **IMPORTANT — ESTIMATE ONLY:** Infinite Worlds bills dynamically by exact token count, AI model provider pricing, reasoning/thinking length, active Keyword Instruction Blocks (`KIBs`), Short-Term Memory (`STM`) cycle position (`2–7` prior turns in steady state, up to `8–9` on fast play before async LTM lands), Long-Term Memory (`LTM`) retrieval, and generated images. **Platform credit rates and model mappings can change at any time.** Treat all numbers from this model (and from `tools/validate_iw_json.py` / `.ps1`) as **rough planning estimates (`±15–25%` on typical turns; complex turns can spike `2×+`)**, never a guaranteed price quote.

---

## 1. Two Model Anchors (`1,000` Credits = `\$1.00` USD)

Running `tools/validate_iw_json.py` or `tools/validate_iw_json.ps1` automatically estimates per-turn credit costs for two practical reference tiers:
- **`Caracal 2` (Low–Mid Thinking Anchor):** Roughly **`~0.255×`** the input cost and **`~0.11×`** the visible output cost of Massive Cat Thinking, with moderate-to-long Thinking chains on rules-heavy turns and the same fixed image cost.
- **`Massive Cat Thinking` (High-End Thinking Anchor):** Full frontier reasoning tier—highest mechanical adherence on dense multi-system worlds, highest per-turn credit cost.

| Cost Surface | **`Caracal 2`** *(Low–Mid)* | **`Massive Cat Thinking`** *(High)* | Notes |
| :--- | :---: | :---: | :--- |
| **Input — Always-On Instructions** | `~0.71` cr / `1k` chars (`~4.8` cr/1kw) | `~2.80` cr / `1k` chars (`~18.9` cr/1kw) | Expression-stripped (`<<...>>` removed). Uncached every turn. |
| **Input — Triggered `KIBs`** | `~0.79` cr / `1k` chars (`~5.5` cr/1kw) | `~3.10` cr / `1k` chars (`~21.7` cr/1kw) | `0.0` cr when inactive; stays active `3` turns on keyword match. |
| **Input — AI-Visible Tracked Items** *(static schema + live values)* | `~0.86` cr / `1k` chars (`~6.2` cr/1kw) | `~3.35` cr / `1k` chars (`~24.3` cr/1kw) | `player_only` and `hidden` trackers cost **`0.0` cr**. YAML punctuation tokenizes denser than prose. |
| **Output — Visible Text** (`Main`, `Secret info`, `Eval`, `TI_Out`) | `~1.75` cr / `1k` chars (`~11.5` cr/1kw) | `~16.20` cr / `1k` chars (`~105` cr/1kw) | Caracal 2 visible output is roughly `~9×` cheaper per word than Massive Cat. |
| **Output — `Thinking` Chain** | Routine `4–15` · Active `25–55` · Spike `60–110+` cr | Routine `15–35` · Active `45–130` · Spike `120–550+` cr | Largest swing factor on both models. |
| **Images** *(fixed, model-independent)* | `8.0` cr / image (`16.0` cr for `2`) | `8.0` cr / image (`16.0` cr for `2`) | Set to `0` or `1` image if building an ultra-budget world. |

---

## 2. Reference Cost Bands by World Weight Class (`2` Images / Turn)

| World Archetype | Typical Static Footprint | **`Caracal 2`** *(Low–Mid Est.)* | **`Massive Cat Thinking`** *(High Est.)* |
| :--- | :--- | :---: | :---: |
| **Light World** | `~2.5k`w Inst · `3` TIs (`0` YAML) | Early **`~65–75` cr** · Mature **`~90–115` cr** (`\$0.09–\$0.12`) | Early **`~270–290` cr** · Mature **`~370–410` cr** (`\$0.37–\$0.41`) |
| **Medium World** | `~8k`w Inst · `8` TIs (`4` YAML) | Early **`~120–135` cr** · Mature **`~165–205` cr** (`\$0.17–\$0.21`) | Early **`~535–560` cr** · Mature **`~710–770` cr** (`\$0.71–\$0.77`) |
| **Heavy World** | `~16k`w Inst · `15` TIs (`8` YAML) | Early **`~190–210` cr** · Mature **`~260–315` cr** (`\$0.26–\$0.32`) | Early **`~840–870` cr** · Mature **`~1,100–1,200` cr** (`\$1.10–\$1.20`) |
| **Ultra-Heavy Sandbox** | `~27k`w Inst · `26` TIs (`13` YAML) | Early **`~265–340` cr** · Mature **`~350–410` cr** (`\$0.35–\$0.41`) | Early **`~1,150–1,250` cr** · Mature **`~1,450–1,560` cr** (`\$1.45–\$1.56`) |

---

## 3. How the Estimator Works (Inside `tools/validate_iw_json.py` & `.ps1`)

1. Measures exact expression-stripped character counts of Always-On instructions (`InstChars`), AI-visible tracker schemas (`StaticTiChars`), and total `loreBookEntries[]` (`AvgKibChars ≈ min(10,000, 18% × total KIB chars)`).
2. Projects live runtime tracker growth across two campaign phases:
   - **Early (`T2–10`):** `~850` chars per YAML registry + `~220` chars per scalar/text tracker, light `STM`, `0` `LTM` through `T8` (first async summary lands on `T9`).
   - **Mature (`T50+`):** `~3,800` chars per YAML registry + `~300` chars per scalar/text tracker, mid-cycle `STM` average, and steady-state V12 `LTM` (`~19%` selective retrieval plateau).
3. Adds complexity-scaled output estimates (`Light` / `Medium` / `Heavy`), applies a **`+75` cr** non-YAML rewrite penalty if a world uses `>=8` AI trackers without YAML, and outputs four scenarios (**Early Routine**, **Mature Routine**, **Mature Combat/Active**, and **Heavy Spike**) for both **`Caracal 2`** and **`Massive Cat Thinking`**.

---

## 4. High-Impact Ways to Lower World Play Cost

- **Move conditional lore and niche subsystems into `KIBs`** (`0.0` cr when inactive) rather than Always-On `instructionBlocks[]`.
- **Keep player-facing sheets `player_only` (`0.0` cr)** and refresh them with one repeatable `effectRunScript` trigger instead of burning AI input/output credits on display formatting.
- **Use YAML registries for multi-entry trackers** so the AI emits tiny `$set` patches instead of rewriting multi-kilobyte text blobs every turn.
- **Auto-blank one-shot opening/awakening Instruction Blocks** via `triggerOnPawScript` + `effectModifyInstructionBlock` once no longer needed.
- **Document expected model & cost transparently** in your world's `/description` (e.g., recommending a full thinking model for complex simulations or `Caracal 2` for reduced cost).
