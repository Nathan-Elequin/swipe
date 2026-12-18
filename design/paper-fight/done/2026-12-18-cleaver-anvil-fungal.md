# Paper Fight — Cleaver / Anvil / Fungal / Wheel / Boulder 8

Skipped question round: Nathan said **Yes, build all of this**. Generous readings below.

**Pitch (Nathan’s words):**

- Cleaver: Attack 3 repeatedly until the Enemy's HP is less than or equal to your HP. Wrecking Ball icon + animation. 6 vs 2 → 3 then 0. 6 vs 3 → one hit, leave 3.
- Anvil Rare Craftsmanship: Always +2 Atk per Uncommon or Rare in hand. Not facing. Like Dire Wolf.
- Fungal Spore Outbreak: On Spin, 2 Poison to Neighbors. When any monster dies to Poison, you gain the Poison they had.
- Captain’s Wheel: left-turn hotbar tell like Shuriken. Handled here (existing `when_move_left` glyph on the sprite), not a new PNG.
- Boulder gold: Attack 8 (code already 8; JSON ops/explainer still 7).
- Prism HP 8 (`hp.base` was still 6).
- Lich / Cube copy already Saved.

**Restate:** Click Cleaver in a fight; it spends itself; it does not ask for a target. Anvil’s Attack number on the wheel updates whenever the hand mix changes. Fungal sprays on each real Spin. Wheel shows a left-turn glyph on the plate.

**Where it happens:** fighting; Cleaver used up; no extra click; Anvil number keeps updating.

**Which existing cards this touches:**
- Wrecking Ball loop / slash-once / Goblin undying / Prism share
- Dire Wolf Always Attack
- Plague Doctor / poison tick / Quiet Bell
- Shuriken face glyph

**Generous reading (building):**
- Cleaver swings while facing HP **>** player HP; 0 swings if already ≤; cap 10; no overkill onto the player; Goblin/undying burns the cap.
- Anvil counts unspent hotbar `pack_tier` 2 or 3 (not Commons, not tokens, not curses).
- Fungal sprays every living unsilenced colony on the wheel each Spin. Inherit uses the dose on the corpse at the lethal poison tick, only if a living unsilenced Fungal is still on the wheel. Infect-on-hit is gone.
- Wheel overlay uses `when_move_left.png` (already in the face set). No new item sprite.

**Stingy reading (not building):** stop strictly `<` so equal HP still swings; inherit with no Fungal alive; count spent cards.

**Questions for Nathan:** none this turn (build-all). Built.
