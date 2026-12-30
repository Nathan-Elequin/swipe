# Paper Fight — item reworks (2026-12-29)

Eight cards in one fight. Do not implement until Nathan answers. Quoted Ability text waits on the collisions below; inspect stays on the live cards until then so F5 does not lie.

---

## 1. Warhorn

**Pitch (Nathan’s words):** Give +3 Attack to Any Monster, then gain Block equal to their Attack.

**Restate (what the player does):** During a fight you click Warhorn, then click any living monster on the wheel (including the one you face). That monster’s Attack goes up by 3. Then you gain Block equal to **that same monster’s** Attack (not the lowest on the wheel). Warhorn is used up.

**Where it happens in a round:** Fight only. Used up. Click then pick a target (Throwing Knife). The +3 is a sticky bonus on that seat unless Nathan says this-fight-only. Block is a snapshot at click time.

**Which existing cards this touches:**
- **Commander / Lich** — plate Attack includes their aura. Block from “their Attack” is the number on the plate after +3, or printed+3 ignoring aura?
- **Wraith / Slime** — live formula Attack vs printed.
- **Serpent** — Attack can already be 0 this fight.
- **Goblin** — Attack number still shows; you can still buff them and take Block.
- **Twins** — even Block doubles.
- **Empty / last monster** — Any living seat; one-alive wheel still has a legal pick (facing).
- **Undo** — current Warhorn already restores the bonus.

**Generous reading:** +3 lasts the rest of the dungeon while they live. Block = the plate after +3 (including Commander). Facing is legal.

**Stingy reading:** +3 lasts this fight only. Block = their Attack **before** the +3. Aura ignored.

**Ways it can fail:**
- Picker still open after the card is gone.
- Block uses lowest-on-wheel leftover from the old card.
- Buffing a 0 Attack monster yields 0 Block if we snapshot before +3, or 3 if after — inspect must match.

**What the player sees:** Wheel pick, then the chosen plate ticks +3, then your Block number jumps by that plate.

**If we skip this:** Keep today’s “Block = lowest Attack on the wheel.”

**If we take the strongest reading:** Buff Dragon / Commander-buffed Boss, gain a huge Block, and they stay scarier all dungeon.

**Settled without asking:** click-then-pick Any living; used up; Block is **that** monster, not the lowest. “Then” means Block after the +3.

---

## 2. Rubber Vest

**Pitch (Nathan’s words):** Rewrite to “Flee, then the next Monster you Spin Attacks itself.” This should trigger all on-attack abilities that exist like Tyrant (would give me an attack then flee), or Damsel (would trigger neighbors to attack as well).

**Restate (what the player does):** Click during a fight. Vest is used up. You Flee (wheel spins without resolving that fight). The monster you land on immediately Attacks **itself** with its full Attack (every swing). Anything that says “when I Attack” still runs.

**Where it happens in a round:** Fight click → Flee auto-Spin → bounce before Take unlocks. Used up. No extra target click. Live Attack pipeline (Pocketwatch / monster-hits-monster), not a fake HP subtract.

**Which existing cards this touches:**
- **Tyrant (Mockery)** — “When I Attack while you face me, Gain 1 Item and Flee.” You are facing him. Generous: item, then Flee again. Stingy: self-hit is not “Attacking you,” Mockery skips.
- **Damsel in Distress** — “When I Attack, my Neighbors also attack you (Left, then Right), then I Heal you for 3.” Generous: she hits herself, neighbors hit **you**, then Heal 3. Stingy: only she chips herself; neighbors and Heal skip because she did not Attack you.
- **Hornet / Spider Queen / Shambling Mound / Shark** — extra swings all bounce into themselves (already on the live vest).
- **Dragon** — pierce vs self; ignore-block does not matter on a monster.
- **Goblin / Blood Diamond / Oddjob** — unhittable / 0 rules on the self-hit.
- **Needleback / Powder Keg Short Fuse** — on-**hit** (they took Attack damage), not only on-attack. Self-hit that actually costs HP should still poke / fuse.
- **Bodyguard / Prism** — redirect of a self-targeted Attack.
- **Mimic** — self-kill still drops the gift.
- **Quiet Bell** — silenced Damsel/Tyrant should not fire the extra clause; the self-hit number still happens.
- **Solo last monster** — Flee lands back on them; they still self-hit (live vest).
- **Tutorial kit** — Flee exists; bounce after is new for that kit if Vest is offered there (it is not Pool 1).

**Generous reading:** Full “when I Attack” package (Tyrant Mockery, Damsel neighbors hit you + Heal 3, Snitch aura, etc.) plus on-hit thorns. Bodyguard can eat the self-hit.

**Stingy reading:** Only the monster’s Attack number hits its own HP. Commanded neighbor swings and Mockery do not run. Redirect does not steal the bounce.

**Ways it can fail:**
- Tyrant bounce → Mockery Flee → infinite Flee if every landing is another Tyrant/Vest flag still on. Flag must be one-shot.
- Damsel neighbors hit you for lethal while you thought this was Cheese.
- Vest used up twice if Flee and bounce both count as a use.

**What the player sees:** Flee spin, then the landed monster slashes **itself**, then any extra portraits (neighbors / Mockery gift / second Flee).

**If we skip this:** Keep today’s vest (Flee + self-hit via Pocketwatch) without promising Tyrant/Damsel packages.

**If we take the strongest reading:** Damsel Cheese becomes: she might kill herself **and** her neighbors still punch you, then Heal 3. Tyrant Cheese becomes: he chips himself, you get a free item, you Flee again.

**Settled without asking:** Flee first, then the **next** Spin’s monster; one-shot flag; Hornet-style extra swings bounce; live Attack pipeline.

---

## 3. Freeze Ray (move to Pool 3)

**Pitch (Nathan’s words):** “Unfreeze all your Items. On Spin, Freeze 1 Item, Gain that much Block, and increase this by 1.” (the hotbar should show the indicator number go up each time)

**Restate (what the player does):** While Freeze Ray is in your hand it is a growing On Spin: first Spin freezes 1 other item and you gain 1 Block; next Spin freezes 2 and you gain 2 Block; and so on. The number on the hotbar is that freeze-count. Separately, using the card Unfreezes every Frozen item in your hand.

**Where it happens in a round:** On Spin = real Spin only (not Move), same slot as today’s Freeze Ray (after Poison/Hex/Boulder, before enemy On-Spin). Unfreeze is a fight click. Indicator is per-card, starts at 1.

**Which existing cards this touches:**
- **Ice Queen / Crystal Warden / Gargoyle / Basilisk** — other Freeze sources; Unfreeze all must clear their ice too, or only Ray ice?
- **Twins** — even Block from the freeze-count doubles.
- **Two Freeze Rays** — two counters; second Ray sees items the first already froze.
- **Frozen Ray** — today’s card skips On Spin if it is Frozen. Same?
- **Ouroboros / Nebula / Hex** — same On Spin window.
- **Hand with 0 unfrozen playables** — freeze 0, Block 0, still increment?
- **Keep / tokens / curses / Smoke / always-unplayable passives** — eligible or not (today: other non-spent, non-Frozen playable items).

**Generous reading:** Click Unfreeze **keeps** the Ray (you can thaw whenever). N never resets. Block = the number even if fewer items froze. Unfreeze clears every Frozen item, any source.

**Stingy reading:** Click Unfreeze **spends** the Ray (today). N resets each dungeon. Block = how many items actually froze. Ray never Unfreezes Basilisk stone / Ice Queen ice. Ray can freeze itself and then stall.

**Ways it can fail:**
- N increments on a skipped Spin (Move, Frozen Ray, dead landing).
- Indicator shows N but Block used floor(half) leftover from the old card.
- Unfreeze spends the card while inspect still reads as an On Spin keeper.

**What the player sees:** A count on the Ray (1, then 2, then 3). Each Spin, that many cards ice up and Block ticks by that much. Click thaws the bar.

**If we skip this:** Keep “On Spin freeze half; Use Unfreeze all and discard.” Stay Pool 2.

**If we take the strongest reading:** One Ray thaws the whole bar for free every fight, then taxes more cards each Spin for more Block, all outing.

**Settled without asking:** Pool 3; hotbar count goes up after each successful freeze-Spin; starts at Freeze 1.

---

## 4. Scythe to Tier 2 (Uncommon)

**Pitch (Nathan’s words):** Scythe to Tier 2 (uncommon).

**Restate (what the player does):** Same click: Defeat Any Monster whose HP equals yours. Only the rank pip changes from Rare-looking T3 to Uncommon T2. Rarity on the live card is already Uncommon; **tier** is 3 today (`measuring_tape`, Pool 2).

**Where it happens in a round:** Unchanged. Used up. Click then pick Any.

**Which existing cards this touches:**
- **The Boot / Sledgehammer / Blood Bank / Rubber Vest** — Pool 2 already has several Cheese. Scythe is the T3 Cheese prize there today.
- **Soup / Will / loot rank** — T2 pays 4 soup pips instead of 6.
- Mill mix: Pool 2 T3 Cheese slot empties; T2 Cheese gets another body next to Blood Bank and Rubber Vest.

**Generous reading:** Tier 2, stay Pool 2, no other mill moves.

**Stingy reading:** Tier 2 and bump it later because Pool 2 Cheese is already heavy.

**Ways it can fail:** Inspect still says Rare; soup still pays 6.

**What the player sees:** Uncommon pip. Same equal-HP Defeat.

**If we skip this:** Scythe stays the Pool 2 T3 prize.

**If we take the strongest reading:** Equal-HP Any-Defeat shows up earlier as Uncommon.

**Settled without asking:** No rule change on the hit. I will not cascade other mill cards unless the answers force a pool move.

---

## 5. Chakram

**Pitch (Nathan’s words):** “Block equal to all Attack damage you've dealt since your last Spin” — starts at 0 (hotbar should show block 0). Increases equal to actual Attack Damage dealt to targets (excludes overkill, includes self damage from Wrecking Ball, excludes things like Spiky/Short Fuse since that is not player-derived attack damage). Resets to 0 on Spin. Should have an sfx each time it 'charges up' from dealing attack damage.

**Restate (what the player does):** Chakram sits in the hotbar showing a Block number that starts at 0 after every Spin. Whenever **your** Attack actually removes HP from a target, that HP is added to the number and a charge sound plays. Overkill past 0 HP is not added. Wrecking Ball leftover that hits **you** is added (that is still your Attack). Needleback Spiky and Powder Keg Short Fuse hitting you are not added. Click Chakram to gain that much Block. Spin sets it back to 0.

**Where it happens in a round:** Meter lives all fight until Spin. Click during a fight to cash Block. Number is live, not copied once.

**Which existing cards this touches:**
- **Wrecking Ball** — each swing’s HP actually lost on the monster counts; overkill remainder that hits you also counts (Nathan). Cap-10 loop can charge a lot.
- **Hornet / Cleaver / Fan Knives / Great Axe** — each landed HP loss adds, per target.
- **Throwing Knife / Crossbow / Steel Drum** — player-derived Attack, counts.
- **Goblin** — 0 HP lost, no charge.
- **Bodyguard / Prism** — HP lost on whoever actually took the hit.
- **Needleback Spiky / Powder Keg Short Fuse / Signpost neighbor / Damsel neighbors** — not player-derived; exclude.
- **Pocketwatch / Rubber Vest bounce** — monster Attack, exclude.
- **Poison / Defeat items / Hex** — not Attack damage, exclude.
- **Twins** — doubling the cashed Block, not the meter.
- **Arrow Head** — extra on your Attack is still your Attack (HP actually lost).
- **Two Chakrams** — one shared meter or two copies of the same public number.

**Generous reading:** Click **keeps** Chakram (cash the meter, meter stays until Spin). Grey never; 0 is a legal click for 0. Shared meter. Charge SFX per damaging event.

**Stingy reading:** Click **spends** Chakram. At 0 it is grey and will not spend. Each copy tracks separately (still the same events). Charge SFX once per item-use, not per HP.

**Ways it can fail:**
- Overkill on the monster still added (text would lie).
- Spiky charges it (text would lie).
- Reset on Move instead of Spin, or not on Flee auto-Spin.
- Face shows Attack 3 leftover from the old Chakram.

**What the player sees:** Block 0 on the card. After you hit, the 0 ticks up and chirps. Click turns that into Block. Next Spin, 0 again.

**If we skip this:** Keep “Block 3 if no Block item / Attack 3 if no Attack item.”

**If we take the strongest reading:** One Wrecking Ball fight banks a huge Block, cashed every fight if Keep, never spent.

**Settled without asking:** Meter starts 0; actual HP lost only; Wrecking self-overkill in; Spiky/Short Fuse out; reset on Spin; charge SFX when it goes up.

---

## 6. Mirror Shard

**Pitch (Nathan’s words):** “Gain Block equal to the highest Block you've gained.” — essentially as it is now, but can never be overwritten by a lower value.

**Restate (what the player does):** Click during a fight. Gain Block equal to the largest single Block gain you have recorded in the window (not your current leftover Block). A later Shield 1 cannot replace an earlier Shield 5. If you have never gained Block in the window, the click does nothing and the card stays. Used up when it pays.

**Where it happens in a round:** Fight click. Used up on a real pay. High-water snapshot; does not keep updating after you click.

**Which existing cards this touches:**
- **Helmet / Medallion / Pain Mail / Freeze Ray / Chakram (new)** — each `_gain_blk` is a candidate.
- **Twins** — a doubled even Block is the number stored if that gain is the peak.
- **Rust / leftover Block spent** — current leftover is irrelevant; only gains.
- **Mirror Shard itself** — paying the peak is another gain equal to the peak; high water stays.
- **0 Block gains** — do not overwrite a peak.

**Generous reading:** High water is the **whole outing** (every dungeon).

**Stingy reading:** High water is **this fight** only (Spin clears it).

**Middle (today’s last-Block window):** High water is **this dungeon**, clears on a new dungeon.

**Ways it can fail:**
- A 0-Block “gain” overwrites 5.
- Current leftover Block used instead of a gain event.
- Inspect still says “last Block.”

**What the player sees:** Same click as today, but a small Shield 1 after a big Shield does not shrink Mirror.

**If we skip this:** Last Block still overwrites, including downward.

**If we take the strongest reading:** One big Block in dungeon 1 makes Mirror a copy of that for the rest of the outing.

**Settled without asking:** Used up on a real pay; never overwritten by a lower gain; 0/no-gain does not spend.

---

## 7. Nebula (On Use)

**Pitch (Nathan’s words):** Changing to an On Use ability: “Silence your Enemy, then randomly Discard 1 Item and Swap another.” — the discard and Swap are both random, so this should be animated somewhat slowly and as clearly tied to Nebula so the player can follow the causality.

**Restate (what the player does):** Click Nebula during a fight. The facing enemy is Silenced (rest of dungeon, same as Quiet Bell). Then one **other** item in your hand is chosen at random and Discarded. Then a **different** remaining item is chosen at random and Swapped (same rarity, Chaos Stone style). Nebula is used up. The three beats play slowly so you can see Silence → discard → Swap.

**Where it happens in a round:** Fight click, not On Spin. Used up. No target pick (all random after Silence).

**Which existing cards this touches:**
- **Quiet Bell / Bola** — Silence keyword; already-Silenced enemy still spends?
- **Chaos Stone** — Swap rules (same rarity, not itself).
- **Hex / Ouroboros / Freeze Ray / Croc Duster** — can be the random discard or Swap.
- **Tokens / curses / Smoke / Frozen / Keep** — legal random victims or excluded.
- **Recycler / Echo / Knucklers** — discard hooks.
- **Hand with only Nebula** — Silence then nothing to discard/Swap.
- **Hand with Nebula + one other** — discard that one, skip Swap, or Swap it instead of discarding?
- **Oligarch / Cube** — force-use still needs a legal click.
- **Tutorial** — not in Pool 1.

**Generous reading:** Always Silences (even ability-less). Short hand: do as much as exists (1 other → discard only; 0 other → Silence only). Frozen/tokens legal. Spends even if already Silenced.

**Stingy reading:** Grey unless there is at least one discard victim and one Swap victim (2 other items). Skip if already Silenced. Cannot touch Frozen/tokens.

**Ways it can fail:**
- Swap picks the card already discarded.
- Fast triple-flash; player cannot tell which card died vs swapped.
- Old On Spin [2] charges still fire.

**What the player sees:** Click. Enemy hush. One card lifts out (discard). A pause. Another card turns into a different same-rarity card.

**If we skip this:** Keep unplayable “next [2] Spins: Silence and choose a Swap.”

**If we take the strongest reading:** One click silences the Boss and randomly tears two other cards, including your Keep.

**Settled without asking:** On Use, not On Spin; both victims random; no player pick; animate slowly, tied to Nebula; used up.

---

## 8. NEW — Ballistic Knife Vest (Tier 3, Pool 3)

**Pitch (Nathan’s words):** Tier 3 Pool 3, “Ballistic Knife Vest” (art: a military ballistic vest completely covered in ballistic knives protruding outwards, always ready to fire). “On Spin, Gain 1 Fan Knives” (Fan Knives should be a tooltip reminder like Bear Trap).

**Restate (what the player does):** The Vest sits in the hotbar. You never click it. Every real Spin, you Gain 1 Fan Knives into the hand (the existing item: pick 3 monsters, Attack 1 each). The words Fan Knives on the Vest are a keyword hover, same idea as Bear Trap on Trapper. Vest stays (Keep / unplayable On Spin).

**Where it happens in a round:** Real Spin only. Unplayable. Number does not copy; each Spin grants a new card. Type inferred **Utility** (it does not Attack itself; it grants).

**Which existing cards this touches:**
- **Fan Knives** (Pool 5 mill item) — this is a grant of that same card, not a new verb.
- **Trapper / Bear Trap** — keyword hover pattern.
- **Hand cap 10** — 11th card forces a discard pick.
- **Echo / Recycler / Infinite** — granted Fan Knives is a normal item.
- **Frozen Vest** — skip the grant (same as other On Spin keepers) or still grant?
- **Two Vests** — two Fan Knives per Spin.
- **Flee auto-Spin** — counts as Spin (yes unless we say no).
- **Move / Grappling Hook / Damsel walks** — not Spin.
- **Soup** — Vest is T3 (6 pips); granted Fan Knives is T1 (2 pips) if it is still in hand at soup.

**Generous reading:** Every real Spin including Flee. Frozen Vest still grants. Two Vests stack. Full hand: grant then standard discard pick.

**Stingy reading:** Paid Spin only (not Flee). Frozen skips. One Vest worth even if two copies. Full hand: skip the grant.

**Ways it can fail:**
- Grants a nameless token instead of real Fan Knives (cannot pick 3).
- Fan Knives mill copy-count blocks the grant.
- Keyword missing, so hover is empty.

**What the player sees:** After each Spin, a Fan Knives card lands on the bar. Hovering the Vest explains Fan Knives like Bear Trap.

**If we skip this:** No new T3 in Pool 3.

**If we take the strongest reading:** Every Spin including Flee, even Frozen, floods the bar with Fan Knives; T3 Utility that prints Attack cards.

**Art:** Unique sprite, native 16×16 shipped 4× nearest, one frame unless spec says otherwise. Path `assets/dungeon/items/ballistic_knife_vest.png`. Do not draw until after answers. `tools\request_art.cmd ballistic_knife_vest` after the mill row exists.

**Settled without asking:** Pool 3, Tier 3, On Spin, Fan Knives is a keyword hover. I will not move more than Fan Knives’ mill seat; Vest is extra grant-on-spin, Fan Knives stays mill in Pool 5 unless Nathan says grant-only (hide from mill).

---

## Questions for Nathan

See the clickable form in chat. Only forks that change the code.

**Self-audit:** restated as what the player does · named Tyrant, Damsel, Wrecking Ball, Spiky, Short Fuse, Quiet Bell, Chaos Stone, Fan Knives · both readings · questions would change the code · not implementing this turn
