# Paper Fight — Minotaur, Snitch, Lurker / Exhaustion, Gelatinous Cube rework

**Pitch (Nathan’s words):**
- Minotaur T2, 6 HP 3 ATK, Stubborn: Each time you Block any attack, I Gain +1 Atk. Hornet Swarm double-counts if each swing is fully blocked. Blocking 0 (Net) still counts.
- Snitch T1, 5 HP 1 ATK, Point The Finger: When I Attack, my Neighbors Gain +2 Attack. Triggers off Pocketwatch, Damsel.
- Lurker T3, 5 HP 5 ATK, Drag Down: When you Move, Gain Exhaustion. On Spin, I Gain +1 HP and ATK for each Exhaustion you have. Exhaustion is a Curse token: Gain 1 Move, Lose 2 HP, and Keep this.
- Gelatinous Cube rework: 4 HP 2 ATK. When you Spin me, I eat your highest Attack or Block item and gain Attack equal to its value. Highest possible current value (Signpost 7, Lucky Nickel 6). Same value helper as Magicat / Scorpion.

**Restate (what the player does):**
- Minotaur: you fight as usual. Each time Block fully stops an incoming Attack (including a 0 Attack), Minotaur’s Attack pip goes up by 1. You do not click Minotaur.
- Snitch: when Snitch actually Attacks (Done, Pocketwatch, Damsel neighbor swing, and the same class of forced Attack), living neighbors’ Attack pips go up by 2. You do not click Snitch.
- Lurker: each time you spend Move (same as Quicksand Crab: a step, not merely Gaining a Move charge), you Gain an Exhaustion curse. Click Exhaustion: Gain 1 Move, Lose 2 HP, Keep. When a Spin happens that Lurker cares about, Lurker’s HP and Attack each go up by the number of Exhaustion you have. You do not click Lurker.
- Cube: when you Spin Cube, one Attack or Block item with the highest current value is discarded (not an item use). Cube’s Attack goes up by that number. No two-card picker.

**Where it happens in a round:**
- Minotaur: on each fully blocked incoming Attack, during fight. Kept on the wheel. Automatic. Number keeps updating on that Minotaur.
- Snitch: when Snitch Attacks. Automatic. Neighbors’ numbers update (duration is a question).
- Lurker: Move spend → Gain Exhaustion. Spin (whose Spin is a question) → Lurker grows. Exhaustion is a Keep curse you can click in a fight.
- Cube: On Spin me, before/with other On Spin eats. Automatic pick. Discard is not an item use (Beads / Toll / Echo / Harpy after-use stay off, same as today’s feed).

**Which existing cards this touches:**
- **Hornet Swarm** — two Attacks. Minotaur: +1 per fully blocked swing (Nathan). Snitch: Hornet as neighbor gets +2 Attack; Hornet still two swings of the new number.
- **Spider Queen** — extra swing if a neighbor is weaker. Minotaur counts each fully blocked swing. Snitch buffing Queen or Queen’s neighbor changes the “weaker neighbor” read.
- **Damsel In Distress** — neighbors Attack, then Heal 3. Snitch as a Damsel neighbor Attacks and buffs the other neighbor (timing is a question). Minotaur can grow off those neighbor Attacks if fully blocked.
- **Pocketwatch** — forces Attack. Snitch fires. Minotaur can grow if that Attack is fully blocked.
- **Net** — Attack 0 still “an attack.” Minotaur +1 if you Block it (Nathan).
- **Dragon** — ignores Block. Minotaur does not grow (you did not Block).
- **Eel** — full Block then the Blocked hit comes back. Minotaur grows on the full Block, then you take the Eel hit.
- **Bodyguard** — intercept. Minotaur: you still spent Block; Bodyguard may take leftover. Full Block of 0 leftover still grew Minotaur.
- **Commander / Lich** — last in the formula. Snitch +2 is a Gain on the plate, then Commander’s neighbor +2 still applies if Commander is alive.
- **Wraith** — copies a neighbor’s live Attack. After Snitch, Wraith copies the buffed number.
- **Slime Boss** — Attack Always equals HP. Snitch +2 vs Always: Always wins unless we treat Snitch as a lasting Gain that Always then overwrites. Slime as Cube food is not an item.
- **Goblin** — cannot take Attack damage. Cube eating an Attack item still discards it; Goblin is unrelated to Minotaur Block.
- **Mimic** — may not Attack. Snitch does not fire if Mimic never Attacks.
- **Hydra** — extra Take swings are Attacks on you. Minotaur can grow per fully blocked extra swing. Those are not Snitch Attacking.
- **Quicksand Crab** — live definition of Move: each spent step, after resolve; Gain Move charge is not Move. Lurker uses that.
- **Swift Sneaks / Grappling Hook / Shuriken / Bear Trap** — Move steps. Each step can grant Exhaustion.
- **Magicat / Scorpion** — current Attack/Block value. Cube uses the same helper. Lucky Nickel’s `_item_view` n is currently 2; Nathan named 6 as highest possible — the shared helper should return 6 for Nickel (and Signpost 7, already).
- **Signpost** — value 7. Cube can eat it and Gain +7 Attack.
- **Lucky Nickel** — highest possible 6.
- **Throwing Knife** — highest possible current is 3, not the Keep 1.
- **Marble** — `marble_n` on both faces; that number is the value.
- **Rust / Toll / Spider Egg / Hex** — curses. Cube eat pool include/skip is a question. Exhaustion is a Curse (cannot toss over cap; Cube/Worm/Beggar can still take it).
- **Quiet Bell** — silences On Spin / When I Attack / When you Move on that monster.
- **Empty alcove / last owner** — Snitch with one or zero neighbors: buff who exists. Cube empty hand: eat nothing, stay at 2 Attack.
- **Tutorial kit** — Net + Block exist in Pool 1. Minotaur is T2 so not tutorial. Snitch T1 may land early.
- **Developer Test** — one-monster wheel: Snitch has no neighbors; Lurker Move still grants Exhaustion; Cube eats from the test hand.

**Generous reading (better for the player):**
- Minotaur +1 lasts only this Spin; only full Block of Attacks aimed at you.
- Snitch +2 lasts this Spin; Damsel’s other neighbor does not get +2 before they swing.
- Lurker grows only when you Spin Lurker; one Exhaustion card with a count; two Lurkers still grant one Exhaustion per Move; Gain Move from clicking Exhaustion is not Move (matches Crab).
- Cube skips Curses; ties pick at random (or the one that hurts Cube less).

**Stingy reading (still matches the sentences):**
- Minotaur +1 stays until that Minotaur is Defeated; every fully blocked Attack from anyone (Damsel, Pocketwatch, extra Take).
- Snitch +2 stays until that neighbor is Defeated; Damsel right-neighbor already has +2.
- Lurker grows on every Spin while alive; a new Exhaustion card each Move (Rust); two Lurkers grant two Exhaustion per Move.
- Cube eats Curses if they are the highest Attack or Block; ties still eaten.

**Ways it can fail:**
- Minotaur + Hornet: counting the pair as one Attack, against Nathan’s ruling.
- Minotaur + Net 0: skipping because remaining damage was already 0.
- Snitch + Damsel: double-buff or skip because Damsel “isn’t Snitch Attacking.”
- Exhaustion click Gain Move treated as Move → infinite Exhaustion cards / freeze.
- Lurker On Spin every Spin with many Exhaustion → HP/Attack explode across a long wheel.
- Cube picker leftover from the old two-item overlay while Ability says highest.
- Magicat still using Nickel n=2 while Cube uses 6.
- Exhaustion over hand cap with all curses: toss overlay cannot toss Exhaustion; leftover discarded (Rust pattern) or freeze.
- Using Exhaustion at 1–2 HP Dies you; Revival Potion must still be legal.

**What the player sees:**
- Minotaur Attack pip ticks up when a Blocked hit shows 0 through.
- Snitch Attack, then neighbor Attack pips +2.
- Move: Exhaustion card (or count) appears. Lurker pips jump on the Spin that counts.
- Cube: the highest Attack/Block card leaves the hotbar; Cube Attack jumps by that number. No “pick one of two.”

**If we skip this:**
- Minotaur is a Block-punish cousin of Needleback (punish Attack). Without it, Shield/Net stay free vs growth.
- Snitch is a one-shot Commander. Commander already Always +2 neighbors.
- Lurker is the first Exhaustion / Move-tax T3. Crab already taxes Move with HP on Crab, not on you.
- Cube today forces a pick of two random items and does not grow. The rework makes Spin-Cube a planned sacrifice of your best number.

**If we take the strongest reading:**
- Minotaur becomes huge if you Block a Hornet and Damsel wave, and that Attack stays for the dungeon.
- Snitch + Damsel can turn a 1 Attack Snitch into a neighbor hitting +2 before they swing, and those buffs stay.
- Lurker grows on every Spin, and every Move adds a Rust-like curse. Clicking Exhaustion for Move, if that also counted as Move, never ends.
- Cube deletes Signpost or Nickel-as-6 and jumps to 9 Attack in one Spin.

**Questions for Nathan:**
1. Minotaur’s +1 Attack: until this Minotaur is Defeated, or only until the next Spin?
2. Snitch’s +2 on neighbors: until that neighbor is Defeated, until the next Spin, or only for that Attack?
3. Damsel: if Snitch is the left neighbor, does the right neighbor already have +2 when they Attack?
4. Lurker: grow on every Spin while Lurker is alive, or only when you Spin Lurker?
5. Exhaustion: one card with a count, or a new Exhaustion card each Move (like Rust)?
6. Two living Lurkers: one Exhaustion per Move total, or one per Lurker?
7. Cube ties at the same highest number: random among them, or Attack items beat Block items?
8. Cube eat pool: can it eat Curses that have Attack or Block (Rust), or skip Curses?

**Answers (2026-12-11):**
1. Minotaur +1 until that Minotaur is Defeated.
2. Snitch +2 until that neighbor is Defeated.
3. Damsel far neighbor is not Snitch’s neighbor except on a 3-alive wheel. +2 applies immediately to Snitch’s actual neighbors.
4. Lurker grows on every Spin while alive.
5. Exhaustion is a new card each Move (Rust copies).
6. Two Lurkers: one Exhaustion per Lurker per Move step.
7. Cube ties: random among tied highest.
8. Cube can eat Curses that have Attack or Block.

**Self-audit:** restated as what the player does · named Hornet, Damsel, Pocketwatch, Net, Crab, Magicat, Scorpion, Signpost, Nickel, Dragon, Commander, Quiet Bell · both readings · implemented after answers
