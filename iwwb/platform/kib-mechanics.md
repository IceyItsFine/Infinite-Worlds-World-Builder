# Keyword Instruction Blocks (KIBs / `loreBookEntries[]`) — Engine Mechanics

> Reference for `schemaVersion: 2.6`. Always follow these rules when designing KIBs or linting keyword lists.

---

## 1. Confirmed Engine Behavior

| Property | Confirmed Behavior | Design Rule |
| :--- | :--- | :--- |
| **Scanned Surfaces ONLY** | **`playerAction`** (current input) and **recent AI output (`outcomeDescription` & `secretInfo`)** ONLY. | **NEVER** expect words inside Tracked Items, `Main instructions`, `Extra Instruction Blocks`, or `Character Description` to activate a KIB—they are never scanned. |
| **Activation Timing & Window** | Match in `playerAction` → activates **same turn** for **3 turns**. Match in `outcomeDescription` or `secretInfo` → activates **next turn** for **3 turns**. | Any rule needed on a cold turn *before* its keyword appears (Turn-1 setup, cold-turn combat, sudden reputation/consumable math) must have a compact Always-On rule or pointer. |
| **Matching Rule** | Case-insensitive **exact whole-word ONLY**, with **NO pluralization or stemming** (`"hen"` matches `"mother hen"`, NOT `"hens"` or `"then"`). | Explicitly enumerate singular, plural, and key phrase variants in every KIB `keywords` field. |
| **PawScript Support** | KIB **`content`** supports live `<<...>>` expressions. KIB **`keywords`** is **literal text ONLY**. | Never put `<<...>>` inside `keywords`. There is also no trigger effect to create a new KIB at runtime. |
| **Collision Surface** | Collisions occur against `playerAction`, `outcomeDescription`, and fixed `Secret Info` headers/prose. | Lint every keyword against fixed `Secret Info` labels, Turn-1 opening actions, and everyday prose homonyms (e.g., `"bank"` colliding with `"river bank"`). |

---

## 2. Pre-Import KIB Checklist

1. Every KIB lists explicit singular + plural + common multi-word phrase variants.
2. Zero `<<...>>` syntax inside `keywords`.
3. Zero keywords matching recurring `Secret Info` headers (which would force the KIB active every turn).
4. Zero unintended collisions with `firstInput` or `effectChangeFirstAction` Turn-1 opening scripts.
5. Plain prose paragraphs only inside KIB `content` (no Markdown `#` headers or tables).
