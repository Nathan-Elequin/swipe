# Paper Fight — facing Poison ticks first on Spin

**Pitch (Nathan’s words):** When 'On Spin' effects happen, the facing Enemy poison should always tick first before anything else (including player poison). e.g. if the player would die to their own poison, but the enemy dies to poison first, the player wins and their poison doesn't tick (yet). If it's the end of the dungeon (last monster) then the player simply wins.

**Restate (what the player does):** They click Spin (or the wheel lands). The monster they are now facing pays Poison first — that much HP comes off, then that stack is gone. If that Defeats them, this Spin is over: the player’s Poison stays on them for a later Spin, and other On Spin abilities (Hydra, Frog, Plague Doctor, Glass Asp, …) do not run. Marbles, Hex, and Spinning Top still count this Spin. If that was the last monster, the dungeon is cleared. If the facing monster lives, the player then pays their Poison, then the rest of On Spin runs as today.

**Where it happens in a round:** After the wheel lands, before other On Spin. Automatic. Not a click-target. Poison numbers are the stacks already on that facing seat and on the player; they do not keep updating during the tick.

**Which existing cards this touches:**
- **Poison Flask / Venom Veins / Kiss of Death / Plague** — apply stacks that pay on Spin. Venom Veins flow already says enemy first, then yours, before other On Spin. Live code did the opposite (player first).
- **Poison Frog / Glass Asp / Plague Doctor** — On Spin apply or Outbreak. Skip those if facing Poison already Defeated this Spin.
- **Hydra / Death Bell / Mouse / Queen eggs / Leech / Magicat / Scorpion / Oligarch / Imp / Crab / Harpy / Beggar** — other On Spin. Skip if facing Poison already Defeated.
- **Hex / Marble / Spinning Top** — count this Spin even if facing Poison Defeated.
- **Healing Potion / last monster** — player Poison that would drop them to 0 does not run if facing Poison already ended the fight; last monster is a win.
- **Phoenix Egg / Wick / Martyr Noble Death** — still go through the existing Defeat path after the facing tick.
- **Goblin** — Poison is not Attack damage; still pays.
- **Bodyguard** — does not take neighbor Poison; neighbors never tick (only facing pays).
- **Empty alcove** — you do not Spin an empty seat.
- **Tutorial / Developer Test** — same order.

**Generous reading:** Facing Poison first. If it Defeats, skip player Poison and every other On Spin, and still count Hex / Marble / Top. Last monster is a win. Neighbors never pay Poison until they are facing.

**Stingy reading:** Same facing-first order, but still run other On Spin after a poison kill, or still tick neighbor stacks this Spin.

**Nathan’s picks:** Skip the rest of On Spin on a facing Poison Defeat (Hydra, Frog, Plague, …). Hex / Marble / Top still count. Neighbor Poison never ticks.

**Ways it can fail:**
- Player Poison still runs first, so a lethal stack kills you before a lethal facing stack can win.
- Marbles/Hex counted twice because auto-spin nested inside the poison death.
- Hex hitting 0 tries `_begin_slay` on a seat poison already cleared.
- Neighbor seats still chipping HP (they should not).

**What the player sees:** Facing drip and HP drop first. If that slice dies, slay/win without the hub poison burst. If it lives, then the hub poison burst, then other On Spin.

**If we skip this:** Today’s order: player Poison, then Marbles/Top, then facing Poison. A lethal player stack can lose the run while the facing monster was about to die to Poison.

**If we take the strongest reading:** Facing Poison can win the dungeon before you pay yours, and a mid-dungeon poison kill skips Frog/Plague/Hydra for that land.

**Questions for Nathan:**
1. On a facing Poison Defeat: skip the rest of this Spin vs only skip player Poison vs continue this same Spin onto the next monster. **Answer:** skip other On Spin; Hex / Marble / Top still count.
2. Neighbor Poison this Spin. **Answer:** neighbor Poison never ticks.

**Shipped:** `scripts/main.gd` — `_pay_facing_poison_then_count_spin` after land; player Poison only if facing lived.
