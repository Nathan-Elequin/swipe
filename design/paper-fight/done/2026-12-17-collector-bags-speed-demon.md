# Paper Fight — Collector bags on Spin, Speed Demon self-Poison

**Pitch (Nathan’s words):**

Collector REWORK: When you Defeat any other enemy, I Bag it for you. When you Spin me, Discard all Bags and deal Damage equal to their value. HOW IT WORKS: Collector no longer loses stats when bagging. He works more like Spider Queen, automatically discarding the bags when he is spun, and dealing damage one by one, equal to the value of the bag (the number shown in the hotbar).

Speed Demon CHANGE: On Spin, you and I both Gain Poison equal to your Moves, then you Gain 2 Moves. This now Poisons Speed Demon on Spin.

**Restate (what the player does):**

Collector: You Defeat someone else. Collector puts a Bag of Holding in your hotbar with that enemy's pre-lethal HP on it. Collector no longer loses HP or Attack for doing that. Later, when the wheel lands on Collector, every Bag in the relevant set is discarded without you clicking Use, one after another. Each discarded Bag hits you for the number printed on that Bag.

Speed Demon: Every real Spin while he is alive, you Gain Poison equal to your current Moves, Speed Demon Gains the same Poison number, then you Gain 2 Moves. Quiet Bell still skips him.

**Where it happens in a round:**

Collector bagging is automatic on another enemy's Defeat (no extra click). Collector's Spin is automatic On Spin, like Spider Queen eating eggs. Bags are items in the hotbar; spinning Collector spends them. Speed Demon is automatic On Spin, same beat as today, after facing Poison has already billed.

**Which existing cards this touches:**
- Bag of Holding (mill card you can draft; same sprite and Use as Collector bags)
- Spider Queen (the named peer: discard tokens on Spin, one by one)
- Quiet Bell / Silence (skips On Spin)
- Hand cap of 10 (bagging with no self-cost fills the hand more often)
- Hornet / Hydra (Defeat still bags; extra swings are separate)
- Goblin (only matters if Collector's hit is Attack damage — Goblin is on the wheel, the hit is at you)
- Block / Breastplate / Stone Wall (if the bag hit is Attack, Block absorbs; if it is Damage, it does not)
- Bodyguard (only if the bag hit is routed as Attack at the facing enemy, which the note does not say)
- Mimic (gift / no swing — bagging is on Defeat, not on Mimic's swing)
- Recycler (copying a Bag)
- Echo Bell (copying last item if that was a Bag)
- Wastebasket / forced discard (throwing a Bag without Use)
- Using a Bag yourself (releases the monster; that Bag is gone before Collector Spins)
- Two Collectors (today both bag the same Defeat)
- Plague Doctor / Poison Flask / Glass Asp (Speed Demon's new self-Poison sits in the same Poison bucket as Flask)
- Player Poison billing (Speed Demon already grants player Poison now and bills it on a later Spin)
- Facing Poison order (facing Poison ticks before Speed Demon's On Spin, so new self-Poison would miss this Spin unless we pay it immediately)
- Hydra / last-monster win if Speed Demon dies to his own Poison
- Tutorial kit (Collector is Pool 5, Speed Demon Pool 4 — no tutorial collision)

**Generous reading:**

Collector only auto-discards Bags he created. The hit is Damage that ignores Block, one Bag at a time, so a stack of bags can kill you even through a full shield. Speed Demon takes his new Poison on this same Spin, so he can die to his own Nitrous.

**Stingy reading:**

Collector discards every Bag in the hotbar, including a Bag of Holding you drafted. The hit is Attack at you, so Block absorbs it. Speed Demon Gains Poison now, and it bills the next time you Spin onto him, the same "grant now, bill later" as the player Poison he already applies.

**Ways it can fail (crash, stuck game, card text that does not match the hit):**
- "All Bags" eating a mill Bag of Holding the player wanted to Use.
- Hitting as Attack while the Ability says Damage, or the reverse, so Block / inspect disagree.
- Empty Bags: Spin Collector and nothing happens, which matches the sentence, but a leftover Collector tax animation would lie.
- Hand over cap while bagging with no HP tax: fight stuck on discard.
- Speed Demon Poison applied after facing Poison already billed, so the Ability looks like it failed this Spin.
- Two Speed Demons: the second reads Moves after the first's +2, so he Poisons more — already true for the player half.

**What the player sees:**

Defeat someone else: a Bag lands in the hotbar, Collector's 9/14 plate does not shrink. Spin Collector: Bags leave the hotbar one by one, and you take that many each time. Spin Speed Demon: you and he both get a Poison number equal to Moves, then Moves +2.

**If we skip this:**

Collector still pays 3 HP and 2 Attack per Bag and never dumps the bags at you. Speed Demon never Poisons himself.

**If we take the strongest reading:**

Collector is a delayed shotgun: every other Defeat is a Bag, and spinning him dumps the whole pile into you, Block or not. Speed Demon can kill himself the Spin you land on him if Moves are high.

**Questions for Nathan:**
1. When you Spin Collector, which Bags leave the hotbar?
2. Is each bag hit Attack (Block absorbs) or Damage that ignores Block?
3. When Speed Demon Gains Poison on Spin, does that Poison tick on this same Spin, or wait for a later Spin onto him?

**Self-audit:** restated as what the player does · named a live collision · both readings · questions would change the code · implemented after answers

**Answers (2026-12-17):**
1. Every loaded Bag, including a drafted Bag of Holding that currently holds a monster. Empty Bags stay.
2. Hits Collector, not the player. Each bag's shown HP chips Collector, one by one.
3. Speed Demon Poison bills on a later Spin onto him (grant now, bill later).
