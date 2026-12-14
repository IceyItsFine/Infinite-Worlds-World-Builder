# Infinite Worlds Turn Exporter (`v1.2.3`)

A lightweight, 1-click browser extension for **Infinite Worlds** that exports the current turn into a clean `.txt` file **and** selectively patches Long Term Memory (LTM) fields from tiny JSON patch files without touching any other fields—great for sharing playtest logs, cleaning legacy LTM nuggets across world updates, or backing up campaigns.

- **Works in:** Google Chrome, Microsoft Edge, Brave, Opera, Vivaldi, and Arc (any Chromium-based browser).
- **100% Local & Private:** Scoped strictly to Infinite Worlds (`infiniteworlds.app` and `infinite-worlds.enterprise.anvil.app`). Makes zero external network requests, collects zero telemetry, and declares zero extra browser permissions.

---

## Changes in v1.2.3

- Stops if the displayed turn or narrative changes during capture. Credit Activity must contain the requested turn number. Unmatched costs are omitted with a diagnostic. Different games or rerolls can share a number, so verify the transaction when comparing charges.
- Preserves already-expanded rows, restores the panels it opened and avoids accepting unrelated dialogs on Stop.
- Patch preview needs a live memory snapshot. Changing patch text invalidates the preview. Ambiguous operations and conflicting edits are rejected. Partial batches stay open for review. A save request still needs confirmation in IW.

## Security & Privacy Summary (For Code Reviewers)

Every file in this extension (`manifest.json`, `content.js`, `page-bridge.js`) is plain, readable, unminified JavaScript so you can inspect every line before loading it:

- **Zero browser permissions:** `manifest.json` requests no `permissions`, no `host_permissions`, and calls no `chrome.*` APIs.
- **Zero network requests:** No `fetch()`, `XMLHttpRequest`, `WebSocket`, `sendBeacon`, or external URLs exist anywhere in the codebase.
- **Zero account/cookie access:** Never reads `document.cookie`, `sessionStorage`, or Infinite Worlds login data. Local persistence is limited strictly to two UI preference keys in `localStorage` (`iwTurnExporterPos_v1`, `iwTurnExporterCollapsed_v1`) and your optional chosen output folder handle in local `IndexedDB` (`iwTurnExporterDB_v1`).
- **Why `page-bridge.js` uses `"world": "MAIN"`:** Infinite Worlds runs on Anvil/Skulpt, whose Long Term Memory dictionary lives in the page's JavaScript runtime. `page-bridge.js` stays completely dormant during normal play and standard exports (zero background polling, zero cloning). Only when you explicitly check `+LTM` or open `⬆ Patch LTM` does it read the already-loaded LTM object over same-origin `window.postMessage` (`window.location.origin`) and immediately release all references afterward.

---

## Installation (Takes ~60 Seconds)

1. **Unzip the archive** somewhere you won't accidentally delete it (for example, `Documents\iw-turn-exporter`).
   - *Important:* Chrome/Edge loads the extension directly from this folder, so keep the folder in place after installing.
   - Make sure the folder you select in Step 4 directly contains `manifest.json`, `content.js`, and `page-bridge.js`.
2. Open your browser's Extensions page:
   - **Chrome:** paste `chrome://extensions` into the address bar and press Enter
   - **Edge:** paste `edge://extensions` into the address bar and press Enter
   - **Brave:** paste `brave://extensions` into the address bar and press Enter
   - **Opera:** paste `opera://extensions` into the address bar and press Enter
3. Turn **ON** **Developer mode** (toggle in the top-right corner on Chrome/Brave, or left sidebar on Edge).
4. Click **Load unpacked** and select the unzipped `iw-turn-exporter` folder.
5. **Refresh** any already-open Infinite Worlds tab. You will see a compact floating bar in the bottom-right corner:
   `⋮⋮` · `📁 Folder` · `⬇ Export Turn` · `⬆ Patch LTM` · `☑ +Cost` · `☐ +LTM` · `—`
   - **Move it anywhere:** Drag the **`⋮⋮`** grip handle (or any empty edge of the bar) to move it out of the way of toasts/error popups. Your chosen position is remembered automatically across reloads; **double-click `⋮⋮`** to snap back to bottom-right, or click **`—`** to minimize it into a tiny pill.

---

## Recommended Infinite Worlds Setup (World Debug Tools)

By default, Infinite Worlds hides most internal debug panels during normal play. **The exporter will still work without them** (capturing Player Action, Narrative Output, Secret Info, standard Tracked Items, and `+Cost` cleanly), **but** to capture full playtest diagnostics—and to use `+LTM` or `⬆ Patch LTM`—enable all 6 options in Infinite Worlds' **World debug tools** menu (the *"Here be dragons"* dialog in your world/game settings):

- [x] **Instructions sent to the AI** *(captures Active Instructions & triggered KIBs)*
- [x] **Trigger status** *(captures Triggers execution logs)*
- [x] **AI thinking and evaluation** *(captures Evaluation & Model Thinking)*
- [x] **Long term memory (games started on the new memory system)** *(required for `+LTM` exports and **`⬆ Patch LTM`**)*
- [x] **Include "Extra-hidden" tracked items in "Hidden tracked items" view** *(required to capture `ai_only` / extra-hidden YAML trackers)*
- [x] **PawScript (scripts, conditions and the Sandbox)** *(captures PawScript logs & errors)*

---

## How to Use

1. Open the Infinite Worlds turn you want to capture.
2. *(Optional, recommended)* Click **`📁 Folder`** and pick a local folder for your character/campaign (e.g., `MyCharacter`).
   - Once picked, your folder is **remembered automatically across page reloads** via IndexedDB (`📁 <FolderName>` appears right on the bar). After a browser reload, your first click on **`⬇ Export Turn`** triggers a quick 1-click browser permission confirm (no re-browsing folders), and every export after that saves straight to `Turn <N>.txt` silently.
   - If you skip picking a folder, clicking export will download `<Character> - Turn <N>.txt` normally **and** copy the text to your clipboard.
3. *(Optional)* Choose your checkboxes:
   - **`☑ +Cost`** *(on by default)*: includes the turn's Credit Activity **Cost Breakdown** (uncheck for faster exports without cost info).
   - **`☐ +LTM`** *(off by default)*: exports the **full Long Term Memory** (every Story arc, full Current situation, all Key moments, every Character sheet & developments/facts, Plot threads, Secrets, Lore, and Future notes) directly from the page's loaded LTM data in under a second (with an automatic UI fallback). Leave unchecked for compact everyday turns; check it whenever you want a full LTM audit!
4. Click **`⬇ Export Turn`** and wait ~3–6 seconds without clicking around the page while the exporter reads and closes the panels automatically.
5. When the bar shows `✓ Saved to ...` (or `✓ Downloaded ...`), your turn file is ready to share!

---

## What Gets Exported

Depending on what Infinite Worlds displays for your account/world on that turn, each `.txt` file captures:

- **Player Action** and **Narrative Output** (with character/turn header)
- **Secret Info** (when visible)
- **Tracked Items** & **Hidden Tracked Items** (automatically expands collapsed items, strips strikethrough diff noise, and restores prior row expansion when finished)
- **World Debug Data** *(when available)*: Evaluation, Model Thinking, Active Instructions / triggered KIBs, Triggers, PawScript logs, and Long-Term Memory (compact summary by default, or **full expanded LTM tree** when `+LTM` is checked)
- **Cost Breakdown** *(when `+Cost` is checked)*: automatically filters Credit Activity to Turns (ignoring `Bonus credits` / credit purchase rows), expands the matching turn row (clicking `Show more` if needed), and captures both `AI model` and full cost breakdown

*(Note: If a section like World Debug isn't available on a given world or turn, the exporter skips it cleanly and still saves everything else.)*

---

## Selective LTM Patcher (`⬆ Patch LTM`)

Use **`⬆ Patch LTM`** to fix stale or legacy Long Term Memory entries across world updates—**only** the exact fields or list items named in your JSON patch are touched; every other LTM entry stays 100% untouched.

1. Open an active turn in your campaign and click **`⬆ Patch LTM`**.
2. Click **`📂 Load .json File`** or paste a lightweight JSON patch directly into the box.
3. Click **`🔍 Preview Diff Against Live LTM`** — the extension opens World Debug Tools → Long Term Memory (auto-switching to the latest editable memory if needed) and shows a color-coded **`Before → After` / `DELETE`** preview for every matched edit.
4. Keep **`☑ Save LTM JSON backup first`** checked (on by default) so a timestamped backup JSON is saved automatically before any edit runs.
5. Click **`✓ Apply & Review (Manual Save)`** to stage every edit in IW's editor and let you review & click IW's own **`Save changes`** button yourself, or **`⚡ Apply & Save Changes`** to stage and request a save when all edits succeed.

### Lightweight Patch JSON Format

Each entry in `"edits"` targets one path (case- and underscore-insensitive—e.g. `"one_liner"` matches `"One liner"`) and performs one action: `"set"`, `"find"` + `"replace"`, or `"delete": true`. For lists (`story`, `key_moments`, `lore`, `secrets`, or character `facts`/`developments`/`secrets`), identify the item with `"match"` (unique substring, or add `"all": true`) or 0-based `"index"`. *(Note: Character `Names` is read-only in Infinite Worlds and is automatically skipped.)*

```json
{
  "edits": [
    {
      "path": ["current_situation"],
      "find": "old phrase",
      "replace": "corrected phrase"
    },
    {
      "path": ["characters", "Thoren Ironshield", "one_liner"],
      "set": "Garrick's father, a T2 Common metalworker running the family smithy."
    },
    {
      "path": ["characters", "Thoren Ironshield", "secrets"],
      "match": "id: S4",
      "set": "Thoren is proud of Garrick's fine T1 work and wonders when he will step into T2."
    },
    {
      "path": ["key_moments"],
      "match": "I couldn't make this",
      "delete": true
    }
  ]
}
```

---

## Updating or Uninstalling

- **To update:** Replace the files inside your `iw-turn-exporter` folder with the new version, then click the **Reload (↻)** icon on the extension card in `chrome://extensions`.
- **To uninstall:** Click **Remove** on the extension card in `chrome://extensions`, then delete the folder.

---

## Troubleshooting

- **Bar doesn't appear:** Make sure you refreshed the Infinite Worlds tab after clicking *Load unpacked*, and verify the extension is enabled on `chrome://extensions`.
- **Remembered folder asks for permission once after reloading:** Browser security requires a 1-click `"Allow"` confirmation per tab session before writing to a remembered folder; the extension remembers the exact folder via IndexedDB so you never have to browse for it again (amber border = needs 1-click confirm on next export; green border = active).
- **Export says "Open a game turn first!":** Navigate into an active game turn (not the home page or world editor) before clicking `⬇ Export Turn`.
- **Missing debug sections, Extra-hidden YAML trackers, or LTM:** Open Infinite Worlds → **World debug tools** (*"Here be dragons"*) and verify all 6 checkboxes are checked (especially **Long term memory** for `+LTM` / `⬆ Patch LTM`, and **Include "Extra-hidden" tracked items** for `ai_only` YAML trackers).
- **Cost Breakdown didn't capture:** Make sure you're viewing the most recent turns (Credit Activity only loads recent transactions) and avoid clicking while the modal is reading.
