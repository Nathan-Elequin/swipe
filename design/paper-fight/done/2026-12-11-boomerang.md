# Paper Fight — Boomerang (Thrown, 3 on next Spin)

**Pitch (Nathan’s words):** Item, Tier 1, Boomerang. Ability: “Attack 3 to the next Monster you Spin, then Keep this if it does not Defeat them.” Thrown overlay until the next Spin. Fire after other On-Spin, immediately before Oligarch. Defeat → discard. Live → Keep. May Throw again.

**Answers (2026-12-11):**
1. Skip fire if this Spin never reaches Oligarch’s slot with a living facing monster (Hex / Cursed Scroll / poison can eat the Spin). Thrown stays if the fight continues.
2. Fight ends before a Spin: Thrown overlay clears; the card stays in hand ready to Throw next fight.
3. Echo is a full rework: copy the last Discarded item into the hand after Echo itself is discarded. Not a fake Boomerang use.
4. No living facing when the 3 would fire: Keep.

**Shipped:** `atk_next_spin_keep` on `boomerang`, pool 4 T1 Attack. Echo `echo` copies last discard. Thrown overlay on the hotbar plate.

**Clustered while coding (did not stop):**
- Two Thrown copies: the first 3 can kill; the second then Keeps with no hit.
- Wick Flee is not Defeat, so Boomerang Keeps.
- Echo’s own discard is not the card it copies.

**Self-audit:** restated · Hex/Oligarch/Goblin/Echo · both readings · implemented after answers
