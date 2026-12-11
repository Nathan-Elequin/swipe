# Paper Fight — Chain rework (exact Defeat Keep +1)

**Pitch (Nathan’s words):** REWORK: 'Chain'. Deal 2 Atk. If this perfectly Defeats the Enemy, Keep this and it Gains +1 Atk.

**Restate (what the player does):** During a fight you click Chain. It deals 2 Attack to the monster you spun (no extra click). If that hit Defeats them and their HP was exactly 2, the card stays in your hand and its Attack becomes 3. If they live, or they die with leftover damage, the card is used up. Each later perfect Defeat does the same: Keep, and Attack goes up by 1.

**Where it happens in a round:** Fight only. Click Chain; it fires by itself at the facing monster (not Throwing Knife targeting). The number starts at 2 and goes up on the card when you Keep. Used up unless the Defeat was exact.

**Which existing cards this touches:**
- **Goblin** — cannot take Attack damage. 2 does 0, they live, Chain is used up.
- **Anvil** — takes 1 from Attack. A 2 HP Anvil is not exact lethal from a 2. A 1 HP Anvil might be exact after the cut.
- **Bodyguard / Protector** — the hit can land on the neighbor instead. Exact might be their HP, not the one you spun.
- **Wick** — first time they would be Defeated they Flee and Gain HP. That is not a Defeat, so Chain would discard with no +1.
- **Gargoyle** — cannot be Defeated. Chain would discard.
- **Hornet / Queen** — they still Attack after if they live. Chain no longer copies Block, so this is just a 2 (then 3, 4…) hit.
- **Echo Bell** — copies the last item you used, including Keep. Does Echo copy Chain at 2, or at the grown number? Does Echo Keep and grow, or is it used up?
- **Counting Beads / Sai / Knucklers** — other cards whose Attack number changes. Chain would be a per-card number, or a shared dungeon number.
- **Pacemaker** — already cares about an exact 2. Chain is exact HP vs its own Attack, not “you lost exactly 2.”
- **Scythe / Boot / Paci-Fist** — other “read one plate number” Cheese. This is Attack with an exact-lethal Keep, not Cheese.
- **Recycler** — Keep does not tick Discard. A failed Chain (discard) does.
- **Oligarch** — can force a Chain click. If it Keeps and grows, she can force it again later.
- **Tutorial kit** — Chain is pool 5, not in How to Play.
- **Developer Test** — still a legal click at 2.

**Answers (2026-12-11):**
1. +1 lasts this dungeon — next dungeon it is 2 again.
2. Perfect = whoever actually took the hit died with no leftover (HP equaled the damage that landed, after Anvil).
3. Two Chains: only the copy you clicked grows.
4. Echo deals Chain's Attack at the moment you used Chain, then Echo is used up.

**Shipped:** `atk_exact_keep` on `iron_chain`. Per-copy `chain_atk`. Echo flattens to a one-shot Attack.

**Self-audit:** restated as what the player does · named Goblin/Anvil/Bodyguard/Echo · both readings · questions would change the code · implemented after answers
