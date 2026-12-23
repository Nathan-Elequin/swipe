# Paper Fight — Berserker never does nothing

**Pitch (Nathan’s words):**
This should be a 50/50 between Gaining +4Atk, or Losing 3 Atk. It should never do nothing (gain +0 atk)

**Restate (what the player does):**
They Spin. Each living unsilenced Berserker rolls. One side of the roll is +4 Attack. The other side is −3 Attack. They do not click a target.

**Where it happens in a round:** On Spin, before they pick an item. Not used up. No extra click. The bonus is sticky on that copy (outburst) and keeps updating every Spin.

**Which existing cards this touches:**
- Berserker (Hot and Cold)
- Commander (adds after this)
- Silence / Nope (skip the roll)
- Undo (Spin is already committed)

**Generous reading:**
If the −3 side would not change Attack (already 0), treat that roll as the +4 side instead, so every Spin that fires always moves the number.

**Stingy reading:**
Keep today’s clamp: −3 at 0 Attack stays 0. The 50/50 is still +4 vs −3; “do nothing” is only the floor, not a third outcome.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- Ability says “otherwise: lose 3 Attack” with no floor; Flow says clamp at 0.
- Log currently prints `+0` when the clamp eats the −3, which reads as a third outcome.
- Forcing +4 when already at 0 makes a long fight only climb, never sit at 0.

**What the player sees:**
Slice Attack pips change, rage-up or rage-down on the facing copy, log line “Hot and Cold”.

**If we skip this:**
At 0 Attack, half of Spins look like the ability did not fire.

**If we take the strongest reading:**
A Berserker at 0 Attack who “loses 3” instead gains +4, so the number always moves.

**Questions for Nathan:**
1. When Berserker is already at 0 Attack and the lose-3 side hits, what should happen?

**Answer (2026-12-22):** Stay at 0 (the floor). Just stop showing it as +0.

**Shipped:** Log prints the roll (`−3 → 0`), never `+0`. Rage animation and slice announce skip when Attack did not move.
