# Paper Fight — Hex after Poison, Common rank (done)

**Pitch (Nathan’s words):** Hex should become a Tier 1 item, and should be programmed so it only fires (and discarded) AFTER Poison, meaning it can't be discarded if that target is killed by poison instead (it would just defeat the NEXT target). By the way, this should be true of ALL counting items on spin (Marble, etc.) - a Spin still took place, even if the spun target died immediately to Poison or Hex or something else.

**Answers:**
1. Common — override the locked rank.
2. Later Spin — stays in hand; fires after Poison on a later landing who is still alive.
3. Still count down on a Poison-kill Spin (2 → 1); just do not fire or discard.

**Built:** Hex `tier` 1, stays pool 2 (Pool 1 already has Boot as Cheese). `_tick_spin_count_items` runs after facing Poison on every Spin (Marble, Spinning Top, Hex countdown). `_step_hexs` fires only if someone is still facing and Hex is at 0.
