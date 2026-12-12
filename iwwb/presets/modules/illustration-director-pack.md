```yaml
id: mod-illustration-director
name: Illustration Director & Video Prompt Pack (3 Selectable Tiers)
tier: module
genres: [universal]
solves: Awkward camera-staring portraits, bloated >200-word corrupted image prompts, character-vs-setting bleed, anachronistic modern image terms, footwear forcing full-body shots, and inconsistent video generation.
when_to_apply: Choose ONE tier in world/blueprint.md — Lite (best token-to-quality balance), Cinematic Director (maximum visual quality & framing control), or Minimal/Off (lowest credit cost).
when_to_skip: Skip if the creator wants pure default Infinite Worlds image behavior or plays with illustrations turned off.
token_cost: Low
requires: []
conflicts_with: []
pairs_well_with: [mod-tactical-combat, mod-dynamic-weather, mod-prose-dialogue-naming]
iw_schema_version: "2.6"
pawscript_version: "1.5"
attribution: Lite tier inspired by TheFred's Simple Illustration Instructions; Cinematic Director tier inspired by Xyphrax Image Instructions, Xyphrax Thyr Dolphin Image Instructions, and Morwen's Illustration Director; separated Physical/Clothing appearance tracking inspired by Morwen's Grab Bag; literal-tag & pose tips inspired by Uncanary's Toolkit (Infinite Worlds Wiki), modernized for IW 2.6 plain-prose, Custom Gryphon Styles, and Video Prompt Instructions
```

# Illustration Director & Video Prompt Pack

> **Pick ONE turn-direction tier below (`Lite`, `Cinematic Director`, or `Minimal/Off`)—never combine two competing illustration blocks in the same world.**
>
> **Default Custom Gryphon Image Style (`world.json`):** For every **new world** (unless the creator requests a stock IW preset or turns illustrations off), default to crafting a bespoke **Custom Gryphon Image Style** directly in `world/src/world.json` (`"imageModel": "gryphon"`, `"imageStyle": "custom"`, plus tailored `Pre`/`Post` wrappers below). For **existing imported worlds**, inspect the current style first (`tools/inspect_world`) and ask the creator before replacing it.
>
> **Platform Reminder (`Other characters`):** Whenever filling out `Appearance` or `Clothing` in IW's `Other characters` panel, **avoid mentioning footwear**, as IW warns it forces full-body shots.

---

## 0. Custom Gryphon Image Style Blueprint (`world/src/world.json` — Default for New Worlds)

Gryphon responds far better to cohesive, natural-language art direction than generic tag-soup buzzwords (`"8k, raytracing, masterpiece"`). Put the world's shared visual identity into `world/src/world.json` so **every** cover, character portrait, and turn illustration inherits the same look at **`0` extra LLM instruction tokens**:

```json
{
  "imageModel": "gryphon",
  "imageStyle": "custom",
  "imageStyleCharacterPre": "[Medium, visual style, and character framing lead-in, e.g., 'Painterly high-fantasy character illustration of']",
  "imageStyleCharacterPost": "[Lighting, brushwork/surface materials, color palette, facial/hair rendering, and camera feel tailored to this world's genre and tone.]",
  "imageStyleNonCharacterPre": "[Matching medium and environment lead-in, e.g., 'Painterly high-fantasy landscape and architecture illustration of']",
  "imageStyleNonCharacterPost": "[Atmospheric depth, environmental materials, sky/lighting mood, and composition matching the character style.]",
  "illustrationStyleCharacterHighPriority": "",
  "illustrationStyleCharacterLowPriority": "[Optional 3-6 subtle genre atmosphere tags, e.g., 'weathered brass, sunlit clouds, grounded fantasy']",
  "illustrationStyleNonCharacterHighPriority": "",
  "illustrationStyleNonCharacterLowPriority": "[Optional 3-6 subtle world scenery tags]"
}
```

**Custom Gryphon Craft Rules:**
- **Always set `"imageModel": "gryphon"` and `"imageStyle": "custom"`** (never empty `""`, which causes `KeyError: ''` on cover/portrait generation; setting `"custom"` ensures IW uses your `Pre`/`Post` wrappers instead of overriding them with a stock preset).
- **Match Character & Non-Character styles seamlessly:** `CharacterPre`/`Post` and `NonCharacterPre`/`Post` should look like stills from the *same* film, comic, or painting tradition—differing only in subject focus (portraits/action vs. architecture/landscapes/relics).
- **Describe concrete medium, light, and materials:** Specify art medium (painterly anime, oil-and-ink dark fantasy, retro-futurist concept art, atmospheric noir film still), lighting contrast, color temperature, fabric/surface texture, and lens feel. Avoid empty buzzword soup (`"hyper-detailed 8k raytracing"`).
- **Keep `HighPriority` clean unless deliberate:** Never leave stray mismatched tags (like `"post-apocalyptic"` inside a high-fantasy world) in `illustrationStyleCharacterHighPriority` / `illustrationStyleNonCharacterHighPriority`.
- **No duplicate style bloat:** When `world.json` already defines a strong Custom Gryphon Style, omit inline `[CUSTOMIZE ART STYLE HERE]` repetition from your turn `Illustration Direction` block—let the block focus purely on subject, pose, action, and framing!

---

## Tier 1 — Lite Illustration Instructions (`~220` words, Best Credit Efficiency)

Preserves Infinite Worlds' character caching while fixing the biggest everyday image bugs (canonical names, PC inclusion, anachronistic words, dynamic poses).

### Plain-Prose Template (Tier 1 — `Illustration Direction` Extra Instruction Block)

```text
Choose one clear focal subject per turn: either the primary active character (using their full canonical name in illustrSubject and setting illustrIsCharacter to true) or a pivotal landscape, artifact, or wide scene (setting illustrIsCharacter to false). Do illustrate the player character whenever they change outfits, inspect themselves, act solo, or anchor the emotional beat of the turn.

Keep static physical traits separated from temporary scene actions and clothing wear. Describe visible, concrete cues rather than abstract feelings, and add brief artistic direction covering lighting, color mood, and framing. Use expressive, active body posture and interaction rather than stiff standing or A-poses. Avoid ambiguous literal nouns that confuse image models (describe fur-trimmed wool rather than naming a live animal, specify visual apparent age rather than raw fantasy lifespans like "500-year-old elf", and clarify animal-derived names when describing people). For non-modern settings, strictly avoid words that pull modern visuals into the frame ([CUSTOMIZE BANNED ANACHRONISMS, e.g., industrial, clinical, neon, synthetic]) and translate fantasy or sci-fi ancestries into clear visual anatomy so the image model renders them consistently.
```

---

## Tier 2 — Cinematic Illustration Director (Maximum Visual Control — Camera, Back-to-Camera, 3-Layer Setting & Hard Word Caps)

Use this when rich, cinematic, interactive illustrations (fights at moment of impact, natural face-to-face conversations, dramatic wide angles, video-ready start frames) are a major appeal. *(Tip: For strongest style lock across scenes, set world `Image Style` to `"custom"` — never empty `""`, which causes `KeyError: ''` on cover/portrait generation — and inject your chosen art style inside `illustrAppearance` below, or keep a preset world `Image Style` and omit the inline style line.)*

### Plain-Prose Template (Tier 2 — `Illustration Direction` Extra Instruction Block)

```text
Direct every turn illustration like a cinematographer choosing the shot first and describing only what the frame actually sees. Output concise, comma-separated one-to-three-word visual descriptors rather than full sentences, avoiding empty praise words such as beautiful, stunning, or hyper-detailed, never using pronouns, and never using negative phrasing (describe only what is visibly present, never what is absent).

Subject Rules: Prioritize one or two identifiable characters formatted as (First_Last) in illustrSubject with illustrIsCharacter set to true, including the player character whenever their action or reaction drives the beat. Never use Crowd, Object, or Environment as a character subject, and cap character subjects at two. Only when an inanimate relic, doorway, or sweeping vista carries the beat alone, set illustrIsCharacter to false and name that single object or place. Separate two character subjects with a vertical pipe across every character field as (First_Last): descriptors | (First_Last): descriptors.

Orientation and Camera Framing: Prioritize spatial positioning over facial expression. Never write facing the camera, angled toward the viewer, or not looking at camera—mentioning the camera causes subjects to stare at the viewer. During conversation or direct interaction, place subjects in profile or three-quarter profile facing each other or an in-scene object. During combat, spell clashes, or dramatic scale moments facing away, use back-to-camera framing with no facial features—identifying the subject by silhouette, build, hair, non-human traits, clothing, and gear. Frame combat wide-angle at the exact moment of impact or immediately before impact so weapon arcs and energy trajectories show clear cause and target. Every shot must also work cleanly as a frozen start or end frame for motion video.

Field Structure and Cinematography: Populate illustrAppearance with the chosen art style ([CUSTOMIZE ART STYLE HERE]), subject count, and concrete visible traits (apparent age, build, skin tone, hair, single-word eye color omitted when back-to-camera, non-human anatomy, grime or blood). Populate illustrClothes with garments, fabric, fit, wear, and damage (omitting footwear unless a wide full-body shot demands it). Populate illustrExpressionPosition with director framing—choosing one fitting camera/lens feel (14-24mm wide dramatic, 35-50mm natural, 70-85mm portrait, or 100mm+ telephoto), aperture depth, lighting angle, and explicit spatial placement (left foreground, right foreground, profile-to-profile, overlapping silhouettes), pose, action, and gaze target. Populate illustrSetting strictly in three depth layers with characters completely forbidden inside illustrSetting: Layer 1 background (distant horizon, sky, time of day, light source), Layer 2 midground (immediate architecture, terrain, lighting, shadows, and any background crowds), and Layer 3 foreground (weather particles, dust, smoke, framing objects).

Hard Word Budget: Keep total prompt output strictly at or under 200 words (100 words per subject in dual-subject scenes) and each individual field (illustrAppearance, illustrClothes, illustrExpressionPosition, illustrSetting) strictly at or under 50 words. Count before finalizing; if over limit, trim setting first, clothing detail second, and standard appearance third, never trimming distinct non-human or transformation traits.
```

---

## Optional Add-On — Separated `Player Appearance` YAML Tracker (Stops Visual Drift)

When visual continuity across outfits, injuries, or long journeys matters, store permanent physical traits separately from current clothing in one compact `everyone` YAML tracker (`player_appearance`, `autoUpdate: true`, `initialValueBasedOnPC: "character"`):

```yaml
_schema_version: 1
physical: "[TEMPLATE - replace or leave untouched] Apparent age, build, skin tone, face, hair, eye color, and distinct permanent traits (max 45 words)."
clothing: "[TEMPLATE - replace or leave untouched] Current garments, layers, and visible accessories only; omit footwear (max 25 words)."
```

**Update Instructions (plain prose):**
```text
Keep physical and clothing strictly separated inside Player Appearance and leave this tracker untouched on turns when neither changes. Update physical only for lasting bodily changes such as new scars, haircuts, aging, or transformations, keeping it under 45 words and using visual apparent age rather than raw fantasy lifespans. Update clothing only when the player changes outfits, adds gear, or sustains visible garment damage, keeping it under 25 words and omitting footwear so portraits do not force awkward full-body shots. Preserve _schema_version: 1.
```

---

## Optional 4th Specialist Slot — `Video prompt instructions` (Unbilled on Normal Turns)

Only runs when the player clicks *Generate video* on an illustration; supports `<<$videoDuration>>` and `<<$videoStyle>>`:

```text
Animate the turn illustration over <<$videoDuration>> seconds in <<$videoStyle>> style as one continuous, physically grounded camera shot. Preserve exact character anatomy, outfits, lighting, and setting continuity from the still frame. Animate one clear primary motion (a weapon follow-through, wind whipping cloaks and weather particles, flickering firelight, or a subtle turn of the head) paired with smooth cinematic camera drift, avoiding abrupt cuts, morphing faces, or extra limbs.
```
