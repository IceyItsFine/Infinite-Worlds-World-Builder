# Stage 3 — Validate & Ship Playable v1

> **Goal:** Catch structural, syntax, ID-join, Markdown-leak, KIB-collision, and prompt-budget bugs *automatically* before the creator ever touches Infinite Worlds—then deliver a clean Playable v1 ready for Turn 1 testing.

---

## 1. Run the Automated Pre-Import Validator

Run the local validator against `world/builds/<slug>_vN.json`:

- **Cross-platform (Python 3):**
  ```bash
  python tools/validate_iw_json.py world/builds/<slug>_vN.json
  ```
- **Windows PowerShell (zero dependencies):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File tools\validate_iw_json.ps1 world\builds\<slug>_vN.json
  ```

### Fix Loop
- **Every `[ERR]` must reach `0`** before shipping (JSON syntax, missing IDs, `True`/`False`/`Null` tracker names, Markdown headings/tables in prose fields, `==` in PawScript, PawScript inside KIB `keywords`, `effectChangeFirstAction` missing `triggerOnStartOfGame: true`, >10,000-char initial values).
- **Review every `[WARN]`:** Resolve unintended KIB collisions, unguarded `.remove()` calls, missing `.characters().count()` compaction guards, and any Markdown bullet lists in prose fields.
- **Check `WC_NoExpr` & Estimated Play Cost:** Review the validator's automatic **`Caracal 2` (Low–Mid)** vs. **`Massive Cat Thinking` (High)** per-turn credit estimate (see `iwwb/platform/cost-estimation-model.md`) to confirm baseline prompt weight fits the creator's target credit tier—always flagging it to the creator as a rough estimate only.
- **Verify IWWB, Community & Custom Attribution:** Confirm (unless the creator explicitly opted out) that both the storefront **`description` footer** and **`designNotes`** (`0` play tokens) include the short `Built with Infinite Worlds World Builder (IWWB v4) — build better worlds or contribute presets on the Infinite Worlds Wiki & GitHub.` credit line, followed by credits for **only** the specific community-inspired presets and custom/community modules from `iwwb/presets/custom/` that were actually applied.

---

## 2. Optional GUI Copy-Paste Export (If Output Mode Is `GUI Copy-Paste` or `Both`)

Generate the deterministic editor-ordered paste guide directly from the validated JSON:
- **Python 3:** `python tools/export_gui_guide.py world/builds/<slug>_vN.json`
- **Windows PowerShell:** `powershell -ExecutionPolicy Bypass -File tools\export_gui_guide.ps1 world\builds\<slug>_vN.json`

This produces `world/builds/<slug>_vN_GUI_Guide.md` guaranteed 100% consistent with the validated JSON.

---

## 3. PawScript Sandbox Spot-Check Advisory

Static validation catches syntax patterns, not runtime PawScript semantics. Before first live play on any **brand-new custom PawScript script or complex expression**, advise the creator to paste it into Infinite Worlds' official **PawScript Expression / Script Sandbox** (`infiniteworlds.app/pawscript-sandbox`)—especially custom `Sync Player Sheet Views` projections or custom math scripts.

---

## 4. Handoff to Live Playtesting (3-Tier Evidence Honesty)

Present Playable v1 concisely to the creator with:
1. **Build location:** `world/builds/<slug>_vN.json` (plus GUI guide link if generated).
2. **Validation summary:** Errors (`0`), warnings, tracker split (AI-billed vs. `0`-token `player_only`/`hidden`), and `WC_NoExpr` word count.
3. **Evidence tier statement:** Explicitly state that this build has passed **static pre-import validation** (and Sandbox checks if run), and that **live Infinite Worlds playtesting** is the next step.
4. **Quick Turn 1–5 Smoke Test Checklist:** Suggest 3–5 concrete things to test in live play (e.g., Turn 0 template cleanup / setup wizard / opening action, one AI YAML update + `player_only` sheet refresh, one preset choice turn vs. custom input turn, one KIB keyword trigger, and pacing/tone feel). *(Note: as long as the build was compiled with `tools/build_iw_json` and passed `[TRACKER-ID]` validation with `0` errors, all tracked items already carry IW-native 9-char alphanumeric IDs that survive blank-world import with zero manual trigger re-binding.)*
5. **1-Click Turn Export & Live-Save LTM Patch Tip:** Remind the creator they can unzip `tools/iw-turn-exporter-v1.2.3.zip` in Chrome/Edge, enable all 6 options in Infinite Worlds' **World debug tools** (*"Here be dragons"*—especially **Long term memory** and **Include "Extra-hidden" tracked items**), point **`📁 Folder`** straight at `playtests/`, and click **`⬇ Export Turn`** (`+Cost`, optional `+LTM`) so Stage 4 iteration takes 1–2 turns—and if they keep playing one save across future world updates, they can export **`+LTM`** and use **`⬆ Patch LTM`** with an assistant-generated JSON patch to clean stale earlier-version LTM artifacts cleanly!
6. **Post-Import Cover Art Offer:** Proactively ask the creator: *"Once you've imported the JSON into Infinite Worlds, would you like help creating or polishing your **world cover image** (tweaking a cover you generated in IW, generating a fresh cover, and/or adding stylized **cover title text & framing**)?"*

---

## 5. Optional Post-Import Polish: Cover Image & Stylized Title Text

After the creator imports `world/builds/<slug>_vN.json` into Infinite Worlds, they will often generate an initial cover inside IW's World Editor (or want a custom cover ready to upload). Tailor your help honestly to **what your active AI model/harness can actually do**:

### If Your Current Model / Harness Supports Image Generation or Editing
Offer all three paths directly inside the workspace (saving outputs under `world/art/`):
1. **Tweak an IW-Generated Cover + Add Stylized Title Text:** Have the creator drop/save their IW-generated cover into `world/art/` (or paste/upload it in chat). Apply any requested visual tweaks (lighting, framing, mood, cleanup) and overlay **stylized cover title typography** (plus an optional subtle genre-matched border/frame or accent divider) placed cleanly in the lower or upper negative space so it never obscures faces or focal landmarks.
2. **Generate a Bespoke Cover + Stylized Title Text From Scratch:** Draft a vertical storefront-card composition (~2:3 / 3:4 portrait aspect ratio) tailored to the world's `title`, tone, palette, and focal hook, with clean sculpted/genre-matched title lettering and optional border framing.
3. **Clean Textless Cover or Character Portrait Polish:** Generate or refine artwork without text if the creator prefers bare art.

**Cover Typography & Composition Guardrails:**
- **Exact Spelling Verification:** Inspect every generated/edited cover before presenting it—confirm the world's `title` is spelled 100% accurately with zero garbled AI letters (regenerate/fix if any letter is distorted).
- **Genre-Matched Typography & Framing:** Match font treatment and optional border framing to the world's vibe (e.g., sculpted metallic serif + thin corner filigree for high fantasy, crisp distressed stencil or luminous clean sans for sci-fi, atmospheric serif for noir/mystery, warm editorial serif for slice-of-life/romance).
- **Thumbnail Legibility:** Keep title text high-contrast against its backdrop (subtle dark vignette/scrim or crisp drop shadow if needed) so it stays readable even as a small Infinite Worlds discovery card.
- **Save & Upload:** Save finished images as versioned files in `world/art/` (e.g., `cover_v1.png`, `cover_titled_v1.png`) so the creator can upload their favorite straight into Infinite Worlds' World Editor.

### If Your Current Model / Harness Is Text-Only (No Image Tool Available)
Never pretend you can edit or render images directly—be upfront and still make it effortless:
1. **Ready-to-Paste IW Cover Prompt:** Give the creator a tailored cover prompt for Infinite Worlds' built-in generator (explicitly reserving clean open space at the bottom or top if they plan to add title text afterward, and confirming `imageModel` + `imageStyle` are non-empty).
2. **Ready-to-Paste Title-Overlay Prompt (External Image AI / Editor):** Provide a concise, copy-ready prompt describing the exact `title` wording, font style, placement, and subtle border framing so they can run it in any image-capable AI tool (or overlay in Canva/Photopea) and upload the final image into Infinite Worlds.

---

Update `context.md` (`Active Stage: Stage 4 — Playtest & Iterate`, update `Last Est. Play Cost`, and log the build in Build & Iteration Log).
