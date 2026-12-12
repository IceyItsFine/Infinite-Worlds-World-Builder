# Infinite Worlds JSON Schema Reference (`schemaVersion: 2.6`)

> Authoritative JSON field map for assembling, linting, and patching directly importable Infinite Worlds files.

---

## 1. Root Object (`56` Standard Keys)

`allowChangeCharacterDescription`, `allowChangeCharacterItemValues`, `allowChangeCharacterName`, `allowChangeCharacterNewPortrait`, `allowChangeCharacterPortrait`, `allowChangeCharacterSkills`, `allowUnlimitedSkillPoints`, `authorStyle`, `autoAdvanceVersion`, `background`, `conditions`, `contentWarnings`, `currentPreviewImageIndex`, `defeatCondition`, `description`, `descriptionRequest`, `designNotes`, `enableAISpecificInstructionBlocks`, `evaluationRequest`, `favorite`, `firstInput`, `fullSizePreviewImage`, `fullSizePreviewImageOptions`, `hideSkillSystem`, `illustrationStyleCharacterHighPriority`, `illustrationStyleCharacterLowPriority`, `illustrationStyleNonCharacterHighPriority`, `illustrationStyleNonCharacterLowPriority`, `imageModel`, `imagePromptDetails`, `imageStyle`, `imageStyleCharacterPost`, `imageStyleCharacterPre`, `imageStyleFilters`, `imageStyleNonCharacterPost`, `imageStyleNonCharacterPre`, `imageStylePromptRewriting`, `instructionBlocks`, `instructions`, `loreBookEntries`, `mature`, `nsfw`, `objective`, `permissionsOnceShared`, `possibleCharacters`, `previewImage`, `previewImageOptions`, `recommendedAIModel`, `schemaVersion` (`2.6`), `skills`, `summaryRequest`, `title`, `trackedItems`, `triggerEvents`, `version`, `victoryCondition`.

### Strict Type Rules (Prevents Import `AttributeError: 'str' object has no attribute 'get'`)
- **`schemaVersion`**: JSON **number** `2.6` (NOT string `"2.6"`).
- **`version`**: **string** (e.g. `"1.0"`), NOT an integer.
- **`contentWarnings`**: **string** (e.g. `""` or semicolon-separated text), NOT an array.
- **`permissionsOnceShared`**: **object** `{"sharing": true, "editing": true}` (NEVER a string).
- **`defeatCondition` / `victoryCondition`**: **`null` OR object** `{"condition": "...", "text": "...", "alreadyFired": false}` (NEVER a string).
- **`imagePromptDetails`**: **object** `{"illustrClothes": "...", "illustrSetting": "...", "illustrSubject": "...", "illustrAppearance": "...", "illustrIsCharacter": false, "illustrExpressionPosition": "..."}` or `{}` (NEVER a string).
- **`recommendedAIModel` / `imageStylePromptRewriting`**: **`null`** when unset (not boolean `true` or `""`).
- **`imageModel` / `imageStyle`**: **NEVER `""`** (empty string causes `KeyError: ''` when generating cover or character images). Default to `"imageModel": "gryphon"` and `"imageStyle": "custom"` (with bespoke `imageStyleCharacterPre`/`Post` and `imageStyleNonCharacterPre`/`Post` wrappers — default for new worlds) or a valid built-in/saved style ID such as `"colorful_fantasy_no_glitter"` or `"user_..."` (all live-verified).
- **Custom Gryphon Style Wrapper Fields:** When `"imageStyle": "custom"` (or a saved `"user_..."` style) is active, IW wraps turn and portrait prompts with `imageStyleCharacterPre` / `imageStyleCharacterPost` (character shots) and `imageStyleNonCharacterPre` / `imageStyleNonCharacterPost` (scenery/object shots), plus optional `illustrationStyleCharacterLowPriority` / `illustrationStyleNonCharacterLowPriority` tone tags and `imageStyleFilters`. Keep `illustrationStyle*HighPriority` empty unless intentionally forcing a hard style override.
- **`loreBookEntries[].keywords`**: **array of strings** `["kw1", "kw2"]` (NEVER a comma-separated string).
- **`possibleCharacters[].skills`**: **object** mapping skill name → integer rating (e.g. `{"DONT USE THIS": 3}` or `{}`), NOT an array.
- **`possibleCharacters[].portraitPromptDetails`**: **object** `{"illustrClothes": "...", "illustrSetting": "...", "illustrAppearance": "...", "illustrExpressionPosition": "..."}` or `{}` (NEVER a string).
- **`possibleCharacters[].portrait` / `fullSizePortrait`**: URL string or `null`; `portraitOptions` / `fullSizePortraitOptions`: `[null]` when unset.

### Suppressing Native Skills (When Using Custom Tracked Skills)
- `"hideSkillSystem": true`
- `"allowChangeCharacterSkills": false`
- `"skills": ["DONT USE THIS"]`
- On each character in `possibleCharacters[]`: `"skills": {"DONT USE THIS": 3}` (or `5` for Custom Character)

---

## 2. `trackedItems[]` (`15` Keys)

- `id` (unique short ID string — referenced by triggers & `possibleCharacters[].initialTrackedItemValues[].id`)
- `name` (display label — **never start with `True`, `False`, or `Null`**)
- `variableName` (PawScript handle `$variableName` — snake_case, unique)
- `dataType` (`"text" | "number" | "yaml"`)
- `visibility` (`"everyone" | "ai_only" | "ai_only_boring" | "player_only" | "hidden"`)
- `autoUpdate` (`true | false` — must be `false` for `player_only` and `hidden`)
- `initialValue` (string; max `10,000` chars; use `_schema_version: 1` for empty YAML registries)
- `initialValueBasedOnPC` (`"same" | "character"`)
- `description` (plain prose; supports live `<<...>>`)
- `updateInstructions` (plain prose; supports live `<<...>>` including `0`-token watchdogs)
- `formatExample` (string; omit on simple 1-level YAML maps to save static prompt tokens)
- `formatSchema` (string; optional)
- `enforceFormat` (`true | false`)
- `driftAcknowledgedForName` (`string | null`)
- `positionInList` (integer, 0-based)

---

## 3. `triggerEvents[]` (`8` Keys)

- `id`, `name`, `triggerOnStartOfGame` (bool), `triggerMidGame` (bool), `canTriggerMoreThanOnce` (bool), `advancedLogic` (bool)
- `triggerConditions[]`: objects with `id`, `category: "condition"`, `type`, `data`:
  - `triggerOnPawScript` (`data`: expression string, single `=` only)
  - `triggerOnTurn` (`data`: turn number as string, e.g. `"1"`, `"2"`)
  - `triggerOnCharacter` (`data`: array of `possibleCharacters[].characterId` strings)
- `triggerEffects[]`: objects with `id`, `type`, `data` (plus optional `name`, `trackedItemID`):
  - `effectRunScript` (`data`: PawScript code string)
  - `effectChangeFirstAction` (`data`: text / `<<...>>`, requires `triggerOnStartOfGame: true`)
  - `effectModifyTrackedItemDetails`: requires top-level `trackedItemID` AND a `data` object containing **all 11 keys** (`trackedItemID`, `name`, `description`, `updateInstructions`, `autoUpdate`, `visibility`, `overrideName`, `overrideDescription`, `overrideUpdateInstructions`, `overrideAutoUpdate`, `overrideVisibility`)—omitting any key triggers `KeyError: overrideName` on editor Save! (`tools/build_iw_json` auto-fills missing defaults automatically.)
  - `effectModifyInstructionBlock`: `data` object `{"id": "<instructionBlocks[].id>", "content": "..."}`

---

## 4. `instructionBlocks[]`, `loreBookEntries[]`, and `possibleCharacters[]`

- **`instructionBlocks[]`:** `{ "id", "name", "content" }` — plain prose paragraphs only, supports live `<<...>>`.
- **`loreBookEntries[]` (KIBs):** `{ "id", "name", "keywords", "content" }` — `keywords` is a JSON array of literal strings (e.g. `["Human", "Humans"]`, zero `<<...>>`); `content` is plain prose supporting live `<<...>>`.
- **`possibleCharacters[]`:** `{ "characterId", "name", "description", "skills": { "<skill>": 3 }, "portrait": null, "fullSizePortrait": null, "portraitOptions": [null], "fullSizePortraitOptions": [null], "currentPortraitIndex": 0, "portraitPromptDetails": { ... }, "initialTrackedItemValues": [...] }`.
  - Every `initialTrackedItemValues[]` entry requires: `{ "id", "name", "visibility", "initialValueBasedOnPC": "character", "initialPCValue": "..." }` where `id` **must** match a real `trackedItems[].id`.
