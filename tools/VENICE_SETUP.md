# Using `IWWB v4` with Venice AI (VS Code + Cline)

> **Why use Venice AI?** If you already have a Venice subscription (or want privacy-first / uncensored open-weight models for mature Infinite Worlds projects), you can run the full `IWWB v4` workflow locally for free using **VS Code + Cline** connected to Venice's OpenAI-compatible API—no extra coding-agent subscription required.

---

## Before You Start (Venice API Credits)

Venice's API uses **Venice Credits** (separate from unlimited web chat):
- **Pro** includes a small monthly API credit allowance (enough for quick smoke tests; you can top up pay-as-you-go API credits anytime in Venice Settings).
- **Pro Plus** and **Max** include large monthly API credit pools you can use directly.
- Because `IWWB v4` compiles modular plain-text files locally via `tools/build_iw_json`, building or modernizing a full world typically uses very few turns.

---

## 5-Minute Setup (Step by Step)

### Step 1 — Install VS Code & Cline
- **Install VS Code** (free): https://code.visualstudio.com/
- **Option A (1-Click Helper on Windows):** Right-click `tools/install_cline_vscode.ps1` → **Run with PowerShell** (or run `powershell -ExecutionPolicy Bypass -File tools\install_cline_vscode.ps1`). It checks for VS Code and installs the **Cline** extension (`saoudrizwan.claude-dev`) automatically.
- **Option B (Manual — Windows/macOS/Linux):** Open VS Code → click the **Extensions** icon on the far-left bar (`Ctrl+Shift+X` / `Cmd+Shift+X`) → search **`Cline`** → click **Install**.
  *(Note: **Roo Code** (`RooVeterinaryInc.roo-cline`) also works with these exact same steps!)*

### Step 2 — Generate a Venice API Key
1. Go to **venice.ai → Settings → API** and click **Generate New API Key**.
2. Use these settings:
   - **Name:** `IWWB`
   - **Permissions:** **`Inference`** *(never needs `Admin`)*
   - **Model Privacy:** **`All models`** *(lets you use both Private uncensored models and Anonymous frontier models)*
   - **Spend Limits (Recommended Safety Cap):** Optional, but setting a **Monthly USD Limit** (e.g., `$5` or `$10`) prevents any runaway agent loop from spending more than you intend.
3. Click **Generate key** and copy it right away (Venice only displays the key once—never paste it into a shared folder or public chat).

### Step 3 — Connect Cline to Venice AI
1. Click the **Cline robot icon** on VS Code's far-left sidebar.
2. On Cline's first-run welcome screen (**"How will you use Cline?"**):
   - Select **`Bring my own API key`** and click **`Continue`**.
3. On **"Configure your provider"**:
   - Click the **`API Provider`** box (defaults to `OpenRouter`) → change it to **`OpenAI Compatible`**.
   - **Base URL:** `https://api.venice.ai/api/v1` *(double-check it ends in `/v1`!)*
   - **OpenAI Compatible API Key:** paste your Venice key *(no `Bearer` prefix)*.
   - **Model ID:** choose a Venice model that explicitly supports **Tool Calling / Function Calling** (strong Qwen Coder, DeepSeek, GLM, or frontier models in Venice's dropdown). Pure chat/roleplay models without tool-calling support may struggle with file edits.
4. Click **`Continue`**. *(You can switch models anytime later by clicking the **Gear** icon at the top-right of the Cline panel.)*

### Step 4 — Open Your World Folder & Trust It (**Important!**)
1. Copy a fresh copy of `IWWB-v4-Starter-Kit` for your world (e.g., `Desktop/My-World/`).
2. In VS Code, click **File → Open Folder…** and open your new world folder.
3. **CRITICAL — If the Cline icon disappears:** Look at the **very bottom-left corner** of VS Code for a blue **`Restricted Mode`** badge. VS Code pauses extensions in brand-new folders until you approve them.
   - Click **`Restricted Mode`** → click **`Trust`**.
   - The Cline robot icon immediately reappears on the left sidebar with all your Venice settings saved!

### Step 5 — Turn On Auto-Approve for Smooth Builds
1. Click the **`Auto-approve: ... >`** bar directly above Cline's message box.
2. Check **`Execute safe commands`** (so Cline can automatically run `tools/build_iw_json.ps1`, `tools/validate_iw_json.ps1`, and `tools/inspect_world.ps1` without pausing on every step). Keep **`Read`** and **`Edit`** checked.
3. Make sure the toggle at the bottom-right of Cline's chat box is set to **`Act`**.
4. Say hello in Chat 1—Cline reads `AGENTS.md` and `context.md` automatically and walks you through building a new world or upgrading an existing `.json`!

---

## Tip: Adding Custom / Mature Genre Presets

`IWWB v4`'s preset library (`iwwb/presets/`) is 100% modular and extensible. If you build custom mature or niche genre playbooks, relationship mechanics, or tone modules with Venice AI, you can drop them straight into `iwwb/presets/archetypes/` or `iwwb/presets/modules/` and register them in `iwwb/presets/catalog.md` (see `iwwb/presets/CONTRIBUTING.md`) so every future world folder can reuse them cleanly.
