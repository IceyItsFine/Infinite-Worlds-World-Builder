# Custom & Community Modules (`iwwb/presets/custom/`)

Drop any custom or community-shared IWWB module (`.md` or `.txt`) into this folder, or paste a template/system directly into chat and ask your assistant to intake it.

## How Custom Modules Work

1. **Auto-Discovered at Startup:** Run `tools/list_modules.py` (or `tools/list_modules.ps1`) — or start Chat 1 — and every file here automatically appears in your **Installed Modules Menu** under **Custom / Community Installed** alongside the 26 official presets in `iwwb/presets/manifest.json`.
2. **Attribution Preserved:** Every custom module records its `attribution:` metadata so the original creator (you or a community author) is automatically credited in your built world's storefront `description` footer and `designNotes` (`0` play tokens).
3. **Two Integration Modes:** When intaking a custom module, your assistant always asks whether you want to:
   - **Adapt & Harmonize** it to fit IWWB `v4` presets (`ai_only` YAML + `0`-token `player_only` sheets, `10k` watchdogs, `Primer -> KIB`, deduplicated overlap), or
   - **Keep As-Is (Bare-Minimum Compatibility Shim)** so the author's wording and mechanics stay verbatim with only hard Infinite Worlds `2.6` blockers fixed.
4. **Share Back Easily:** Anytime you want to share a custom module with the IWWB maintainer or other creators, ask your assistant (or run `tools/export_module_contribution`) to generate a single self-contained, drop-in **Module Contribution File** in `world/contributions/`.

See `iwwb/workflow/05-custom-modules-and-contributions.md` and `iwwb/presets/CONTRIBUTING.md` for full details.
