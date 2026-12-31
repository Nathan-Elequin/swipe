# Paper Fight — Warhorn rework (gold box)

**Pitch (Nathan’s words):**
REWORK: "Give +2 Attack to both Neighbors, then gain Block equal to their combined Attack." - this only counts their attack values, does not count for multiattacks

**Restate (what the player does):**
During a fight, uses Warhorn. Both Neighbors of the faced Monster each gain +2 Attack. Then the player gains Block equal to those two Neighbors' Attack numbers added together (their Attack values only, not how many times they swing).

**Where it happens in a round:** fighting / used up / no target pick if Neighbors are automatic from facing / Attack bonus sticky for the dungeon like today's Warhorn? / Block gained once on use

**Which existing cards this touches:**
- Current Warhorn (pick any Monster, +3 Attack, Block = that Monster's Attack)
- Twins / multiattack Monsters (Attack value vs swing count — note already says Attack values only)
- Empty Neighbor seats / one Neighbor only
- Bodyguard redirect / facing changes before Use resolves
- Undo

**Generous reading:**
Both wheel Neighbors of the faced Monster get +2 sticky Attack. Block = (left Attack after buff) + (right Attack after buff). Missing Neighbor = 0 for that side. No wheel picker.

**Stingy reading:**
Still opens a picker, or only works when both Neighbor seats are living Monsters; Block uses pre-buff Attack; or "Neighbors" means something other than wheel seats.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- Picker UX left in place while Ability says Neighbors
- Multiattack still double-counting Block
- Empty seats granting unexpected Block or blocking the Use

**What the player sees:**
Ability line updated to the rework sentence. Behavior still old until this Paper Fight is answered.

**If we skip this:**
Inspect shows the new Ability while the card still picks one Monster for +3.

**If we take the strongest reading:**
Automatic both-Neighbors +2, Block = combined post-buff Attack values, no picker.

**Questions for Nathan:**
1. Neighbors of the faced Monster only (no picker), or still click a Monster first?
2. If one Neighbor seat is empty / dead, does Warhorn still play, and is that side 0?
3. Is Block from Attack values after the +2, or before?
4. Is the +2 sticky for the rest of the dungeon (like today's +3), or only this fight?

**Self-audit:** restated as what the player does · named a live collision · both readings · questions would change the code · not implementing this turn
