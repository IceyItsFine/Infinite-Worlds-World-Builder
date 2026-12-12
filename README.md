# Infinite Worlds World Builder (`IWWB v4`) — Starter Kit

Build, validate, and iterate on deep **Infinite Worlds (`schemaVersion: 2.6`)** worlds in minutes instead of 60+ turns—directly inside your AI coding/workspace tool (**Antigravity**, **Codex**, **Claude Code**, **Cursor**, or **VS Code + Cline / Roo Code** with **Venice AI** or any OpenAI-compatible API).

> **Download Without Using Git:** Grab **`IWWB-v4-Starter-Kit.zip`** (and/or standalone **`iw-turn-exporter-v1.2.1.zip`**) from the **[Releases](../../releases)** page — SHA-256 checksums are published with every release.
>
> **Inspect Every Line Before Downloading:** All scripts (`tools/*.py`, `tools/*.ps1`) and the unpacked browser extension source ([`tools/iw-turn-exporter/`](tools/iw-turn-exporter/)) are plain, unminified, zero-telemetry source files browsable right here on GitHub. See [`tools/iw-turn-exporter/README.md`](tools/iw-turn-exporter/README.md) for the extension's Security & Privacy Summary.
>
> **Using Venice AI (including mature/NSFW worlds or BYO-API)?** See **`tools/VENICE_SETUP.md`** (plus the 1-click Windows installer **`tools/install_cline_vscode.ps1`**) for a 5-minute VS Code + Cline setup guide.

---

## 2-Minute Quickstart

1. **Unzip a fresh copy** of this folder for each new world you want to create (e.g., rename the folder `My-SciFi-World/`).
2. **Open that folder** in your AI workspace tool (Antigravity, Codex, Claude Code, etc.).
3. **Start Chat 1** in either lane:
   - **Building a New World:** Just say hello or pitch your world idea! Your assistant automatically reads `AGENTS.md` and `context.md`, displays your live **Installed Modules Menu** (official + any custom modules in `iwwb/presets/custom/`), asks if you want to add any custom/community modules (with attribution, adapted to fit presets or kept as-is, and optionally exportable as a shareable contribution file), and asks for:
     - Your **world premise & vibe**,
     - Your **World Weight / Credit Budget** (`Light`, `Medium`, `Heavy`, or `Ultra-Heavy` — giving you a rough upfront sense of per-turn `Caracal 2` vs. `Massive Cat Thinking` credit cost),
     - Your **Control Tier** (`Light` ~3–6 turns, `Medium` ~8–14 turns, `Heavy` ~15–25 turns, or `Full Control`), and
     - Your **Output Mode** (**JSON-First** recommended, **GUI Copy-Paste**, or **Both**).
   - **Upgrading / Iterating on an Already-Built World:** Drop your existing Infinite Worlds `.json` into `world/builds/` (and any playtest logs or player feedback into `playtests/`) and tell your assistant *"Audit/upgrade my existing world!"* It will auto-inspect the JSON, estimate its play cost, flag bugs/opportunities, and patch cleanly without rewriting your voice.
4. **Playtest, Iterate & Migrate Ongoing Saves in 1 Click (Included Browser Extension!):**
   - Unzip **`tools/iw-turn-exporter-v1.2.1.zip`** and load it as an unpacked Chrome/Edge/Brave extension (60-second setup—see its `README.md`).
   - In Infinite Worlds, click **`📁 Folder`** on the floating bar and pick this project's **`playtests/`** folder.
   - Click **`⬇ Export Turn`** (`☑ +Cost` on by default; check `☑ +LTM` anytime you want a full Long-Term Memory audit). Every exported `Turn <N>.txt` lands directly in `playtests/`—just tell your assistant *"Check Turn 4 and Turn 7 in playtests/"* and it will diagnose root causes and patch straight to `_v2.json`!
   - **Continuing a single live playthrough across world updates?** Export with **`☑ +LTM`**, drop it into your IWWB session, and ask your assistant to generate an **LTM Patch JSON** (`playtests/ltm_patch_v<N>.json`). Click **`⬆ Patch LTM`** on the floating bar to preview diffs, auto-save a backup, and selectively clean legacy LTM artifacts from earlier versions of your world without touching valid memories or restarting your save!

---

## What's Inside

- `AGENTS.md`, `CLAUDE.md` & `context.md` — Automatic workflow brain (`AGENTS.md` + Claude Code shim) and live project state (zero manual workbook copy-pasting across chats).
- `world/` — Your unified `blueprint.md`, modular `src/` files, prose `drafts/`, optional cover `art/`, shareable module `contributions/`, and ready-to-import `builds/`.
- `playtests/` — Drop live `Turn <N>.txt` exports, player feedback notes, or exported saves here for fast iteration.
- `iwwb/workflow/` — 6 lean playbooks (`00-import-existing-world`, `01-premise-and-blueprint` → `04-playtest-and-iterate`, plus on-demand `05-custom-modules-and-contributions`).
- `iwwb/platform/` — Verified Infinite Worlds `schemaVersion: 2.6` specs (runtime pipeline & V12 LTM, KIBs, YAML + PawScript `v1.5`, triggers, editor UX, JSON schema, and `cost-estimation-model.md`).
- `iwwb/presets/` — **26 modular, tagged turnkey presets** (`5` Engine Core, `15` Opt-In Modules, `6` Comprehensive Genre Playbooks) indexed in **`manifest.json`**, plus a drop-in **`custom/`** folder for your own or community-shared modules (see `05-custom-modules-and-contributions.md` and `CONTRIBUTING.md`).
- `tools/` — Installed-module discovery menu (`list_modules.py`/`.ps1`), shareable contribution exporter (`export_module_contribution.py`/`.ps1`), modular JSON compiler (`build_iw_json.py`/`.ps1`), lossless JSON unpacker (`unpack_iw_json.py`/`.ps1`), validator + cost estimator (`validate_iw_json.py`/`.ps1`), existing-world inspector (`inspect_world.py`/`.ps1`), deterministic GUI guide exporter (`export_gui_guide.py`/`.ps1`), 1-click **`iw-turn-exporter-v1.2.1.zip`** browser extension (Turn Exporter + **`⬆ Patch LTM`** live-save migrator), and Venice AI / BYO-API setup helpers (`VENICE_SETUP.md`, `install_cline_vscode.ps1`).

---

## Importing Your World JSON Into Infinite Worlds

1. In Infinite Worlds, open **Create World** (or open an existing draft world to update it).
2. Enable **Misc advanced features → Show raw JSON** (or use **Import World JSON**).
3. Paste or upload `world/builds/<your_world>_v1.json`, save, and run a quick Turn 1 test!
4. **Polish Your Cover Art (Optional):** Generate an initial cover in Infinite Worlds (or drop an image into `world/art/`) and tell your assistant if you want to tweak the artwork or add stylized **cover title text & border framing** (done directly when your active AI model/harness supports image editing/generation, or via copy-ready cover & typography prompts in text-only harnesses).
5. *(Tip: Before first live play on custom PawScript expressions, verify any brand-new PawScript scripts in Infinite Worlds' official Expression/Script Sandbox.)*

---

## Community Inspiration & Credits

`IWWB v4`'s modular preset library (`iwwb/presets/`) builds on original `schemaVersion: 2.6` engineering alongside modernized, re-engineered adaptations inspired by generous community creators on the **[Infinite Worlds Wiki (`Advanced_Templates`)](https://infiniteworlds.mywikis.wiki/wiki/Advanced_Templates)** (each preset carries its exact `attribution:` card):

- **TWNT** (*Storymaster*) — pacing director & scene-rhythm loop
- **Morwen** (*Weather Engine*, *Situation State Machine*, *Class Tree System*, *Encounter Generator*, *Loot Generator*, *Illustration Director*, *Grab Bag*) — zero-token PawScript/YAML engines, cinematic direction, and separated appearance tracking
- **Xyphrax** & **Thyr** (*Xyphrax Image Instructions*, *Xyphrax Thyr Dolphin Image Instructions*) — multi-subject, back-to-camera, and 3-layer illustration framing
- **TheFred** (*Creative Director*, *Simple Illustration Instructions*) — `Secret Info`-to-summary canonical integrity guard and streamlined illustration direction
- **Obscure Idiolect** (*Narrative Improvement Templates*, *Dating-Sim System v1*) — channel-verified NPC knowledge, dialogue/naming craft, relationship agency, and narrative evaluation
- **Jax Artis** (*Storytelling Style Shift*) — dynamic genre/tone style shifting
- **Plucky Sweet Peach** *(with feedback from **Waganga**)* (*Caracal Experience*) — "No-Draft-Step" anti-overthinking guard for reasoning models
- **Uncanary** (*Uncanary's Toolkit*) — literal-tag disambiguation and pose/age visual craft tips
