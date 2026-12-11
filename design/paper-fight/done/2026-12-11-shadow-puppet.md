# Paper Fight — Shadow Puppet (Phantom Pains)

**Pitch (Nathan’s words):** New monster. Tier 1. HP 3 ATK 3. Name Shadow Puppet. Call name Phantom Pains. Ability: My Attack Always equals the Attack of the Monster Across from me. Image: sprite identical to the animated sprite of whatever monster is opposite, except fully opaque black (its shadow). If there is no opposite monster (odd number of monsters), a swirling black shadow humanoid shrugging with hands in the air like it does not know who it is supposed to be.

**Restate (what the player does):** They never click this card. They Spin and fight him like anyone else. While he is alive, the Attack pip on his slice is not the printed 3. It is whatever Attack the monster Across from him currently shows. That number keeps updating while the Across monster’s Attack changes. When nobody is Across from him (odd living count), he still sits on the wheel and still takes a swing; the shrug pose is the tell that there is no one to copy. He is not used up.

**Where it happens in a round:** Passive Always, the whole time he is a living monster on the wheel — ready, spinning, fighting, after a neighbor’s Attack changes. No extra click. The number is live, not a snapshot from when he sat down. Geometry is the same living Across as Huntsman / Pocketwatch / Tesla Coil (`_across_index`): halfway around living monsters; empty seats do not count; an odd living count has nobody Across.

---

**Which existing cards this touches:**

- **Huntsman / Pocketwatch / Tesla Coil / Longbow** — same Across seat. Huntsman does not copy Attack; he swings extra when Across Attacks you. Shadow Puppet copies the number, then swings once when you face him. Do not steal Straight Shot.
- **Dire Wolf / Slime Boss** — already Always formulas (`_atk_is_always`). Wolf = your HP. Slime = its HP. Across those, Puppet’s pip should follow that live number. Puppet himself should join that Always pass so Commander / Clockwork late auras do not sit on top of the copy (otherwise the pip would not equal Across).
- **Commander** — neighbors Always +2 Attack, applied last. If Across is a Commander neighbor, Puppet copies the buffed plate. If Puppet is himself a Commander neighbor, “Always equals Across” means his own +2 must not stack on the copy.
- **Hornet Swarm** — Attacks twice. Copying Hornet: one swing for Hornet’s Attack number, or two swings of that number?
- **Dragon** — Attack ignores Block. Copy the number and still respect Block, or also pierce?
- **Shambling Mound / Shark** — repeat until. Copy only the Attack pip they show, not the repeat rule.
- **Damsel In Distress** — printed Attack 0; neighbors swing. Across Damsel, Puppet’s Attack is 0 unless we copy Damsel’s neighbor swings (we should not).
- **Bandit / Vampire / Berserker / Hydra / Queen eggs / Bushido / Anvil / Collector / Sandbag** — live Attack on the plate. Puppet follows the plate. Anvil’s +4 only while you face Anvil: if you face Puppet, Across Anvil is not facing you, so the copy is Anvil’s unbuffed Attack. If you face Anvil, Puppet (Across from Anvil) copies the buffed Attack.
- **Goblin** — unhittable by Attack. Puppet copying Goblin still hits you for 3. Hitting Puppet with Attack still works (he is not Goblin).
- **Mimic** — may die before a swing; his Attack is still a number on the plate.
- **Wraith** — Lifelink on Defeat, not an Attack copy. No extra rule except his 4 is a normal plate.
- **Quiet Bell** — Always formulas currently turn off (`_atk_is_always` false when silenced). Printed 3 vs still copying is a real split.
- **Two Shadow Puppets Across from each other** — each Always equals the other. That is a loop. Must pick a freeze, 0, or printed 3.
- **Empty / odd wheel** — `_across_index` returns -1. His art brief already names this pose. The Attack number is not named.
- **Hydra / Hired Hand / Prism** — they spend a monster’s Attack as a number against a neighbor. They should read Puppet’s current copied Attack, not 3.
- **Needleback / Bodyguard** — incoming Attack damage. Unrelated except Puppet hitting you uses the copied number.
- **Tutorial / Developer Test** — do not put him in How to Play. A 1-seat or 3-seat test wheel has no Across.
- **Undo / Flee / Move** — Across partner can change mid-dungeon; pip and silhouette must retarget. Odd after a kill: pip drops to the no-Across value in the same beat as the shrug.

**Generous reading (best for the player when they fight him):** Copy only the Attack number on Across’s plate, live. One swing, Block still works, no extra Hornet hits, no Dragon pierce. No Across: Attack 0 (he shrugs and does not hurt you). Two Puppets Across: both 0 (the loop resolves as nothing). Quiet Bell: printed 3.

**Stingy reading (worst when they fight him):** Copy the full combat behavior of Across (Hornet twice, Dragon pierce, Mound repeats). No Across: printed 3 (the card still hits). Two Puppets Across: each keeps looking until it finds a non-Puppet, or they freeze at 3 and both hit for 3. Quiet Bell still copies. Commander +2 stacks on the copy so the pip can be higher than Across.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- Two Puppets Across: infinite `_sync_wheel_stats` if each frame writes the other’s Attack.
- Treating wheel-index opposite (`_opposite_index`) instead of living Across would lie whenever a seat is empty; odd living count would still show a partner who is not Across.
- Inspect / Shift showing 3 while the slice shows 12 (or the reverse).
- Silhouette matching the facing monster instead of Across (you look at him, you see your own shadow).
- Copying Hornet as two hits while the pip shows 2 once.
- Always pass order: if Commander paints after Puppet, the pip is Across+2 and the Ability is false.
- Odd count after a kill: silhouette still the dead partner for one frame, pip still 12, then you Take 12 from a shrug.
- Tutorial one-monster wheel: he Attacks for 3 while the shrug says he does not know who to be.

**What the player sees:** His slice is a black copy of whoever sits Across, moving with that animation. The Attack pip on his slice matches that partner’s Attack pip. Kill the partner or make the living count odd, and he becomes the shrug silhouette and his Attack pip becomes the no-Across number. Shift should say he Always copies Across, not only the flavor name.

**If we skip this:** Dire Wolf already Always-copies a number (your HP). Huntsman already teaches Across. This card is the first monster whose Attack is another monster’s Attack.

**If we take the strongest reading:** Across from Dragon or Hornet, a 3 HP body hits like the scariest plate on the wheel, twice, through Block. One Spin on a cheap body ends the run. That is too much for Tier 1 unless we copy number only.

**Pool (after answers, already placed in data):** Pool 1, Tier 1. Pool 1 still wants a T1 (4 live T1 vs a 5/3/2 mix). I did not drag anyone. Across is a second spatial word after Neighbor, which Pool 1 already teaches. Always is already on Dire Wolf and Slime in this pool. Hornet Swarm is still `todo` T1 in Pool 1 and does not count as live.

**Art (not coded this turn):** Runtime black silhouette of Across’s live animated sprite when a partner exists. Fallback unique shrug loop when nobody is Across. See ART-REQUEST in chat.

**Questions for Nathan:**
1. When nobody is Across (odd living count): Attack 0, printed 3, or skip the Attack step entirely?
2. Two Shadow Puppets Across from each other: both 0, both printed 3, or copy through until a non-Puppet?
3. Copy only the Attack number on Across’s plate, or also extra swings / ignore Block?
4. Quiet Bell on Puppet: printed 3, or he still copies?

**Self-audit:** restated as what the player does · named Huntsman / Wolf / Slime / Commander / Hornet / Dragon / two-Puppet loop · both readings · questions would change the code · not implementing this turn

**Answers (2026-12-11):**
1. Nobody Across: printed 3
2. Two Puppets Across: both printed 3
3. Copy only the Attack number on Across’s plate
4. Quiet Bell: printed 3

Implemented those four in `scripts/main.gd` Always pass, wheel black silhouette, shrug frames when nobody Across.
