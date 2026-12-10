# Spinheritance hotbar item icon audit

Base: `playtest/latest` @ **a364d3ec** ("Keep hotbar face glyphs inside the item plate", 3:40 PM CT Dec 10).
Every card was rendered by the real `ItemCard` + `ItemFace` in Godot 4.7.2 (Linux, xvfb) through `main._spawn_item_card()` on a fresh item with default numbers, outside a fight.
Glyph rects were measured from the live Control tree (`_audit/cards.json`), not eyeballed.

**74 items** (catalog minus 4 retired: Dagger, hidden Helmet, Bandana, Caltrops). Includes granted tokens (Marble, Spider Egg, Rust, Toll, Blood Pact, Fairy) and Grandpa's Lantern.

| Check | Fails |
|---|---|
| 1. Missing glyph that should exist | 18 |
| 2. Glyph doesn't say how it works | 17 |
| 3. Glyph outside the plate (at a364d3ec) | 2: Spiked Flail, Grief Jar. The bleed sup is now **clipped** to a 3px red sliver by the new `clip_contents`. 4 more were fixed by a364d3ec and are marked `3*`. |
| 4. Uniformity | 30 |
| Any check failed | 51 of 74 |

`3*` = it overflowed before a364d3ec and fits now. Throwing Knife, Lucky Nickel and Signpost were drawn 8-189px on a 174px plate (+15px past the right edge). Now they draw 10-166px with icons shrunk 43 → **37px**. Cursed Scroll never overflowed (16-159px at 43px).

## Check 3 after a364d3ec: inside, but is 37px too small?
- Everything sits inside the plate now. The widest row runs 10-166px on a 174px plate. Recycler has no face (it shows the big live number).
- **37px is readable**: the numbers stay at 22pt with a 4px outline. The cost is that the pixels look uneven:
  - 24px art at 37px is 1.54x, so some art pixels draw 1px wide and some 2px.
  - It shows on outlines next to the full 43px rows.
  - 43px is already off-grid (1.79x for the 24px pips, 2.15x for the 20px heart). Every glyph on the hotbar has uneven pixels today. 37 just makes it more obvious.
- Better than shrinking: cut rows to 3 cells, using the shared vocab (Signpost → 3, Crossbow → 2, Polymorph → 2). Then only Throwing Knife and Lucky Nickel still need 4.
- Optional, Nathan's call: snap glyphs to whole-number scales. That means 48 (2x) for rows of 1-3 cells and 36 (1.5x, still uneven) or 24 (1x) for 4 cells. Don't change it without his OK, because the size 43 was his Nov 2 retune.
- **Regression**: the `sup == "bleed"` badge is placed at `px - s` inside a host that now clips, so Spiked Flail and Grief Jar show only a sliver of the red drop. The proposed fix is the `when_hurt` trigger cell, which replaces the sup.

## Swift Sneaks after a364d3ec
- `[west] "2" [east]` (main.gd ~26618).
- `west` is `face/east.png` with `flip_h`. `east` is `face/east.png`, a plain cream horizontal arrow.
- It reads as "2 left and 2 right", or "pick a side". Nothing says it's **random**.
- The same `east` arrow also means:
  - "Move →" on Shuriken
  - "then" on Revival Potion (skull → heart)
- Proposed: `[move_rand] "2"`. `move_rand` is a two-headed arrow with a die in the middle. Die = random everywhere: Lucky Nickel, Marble, Smoke Bomb, Love Potion.

## Shared vocabulary (proposed)
| Meaning | Glyph | Used by |
|---|---|---|
| Attack / Block / Heal / Defeat | burst / pip_block / heart / pip_skull (existing) | all |
| **Take damage (an enemy Attack hits you)** | **pip_take_hit_b** (new, pick B) | Fangs, Signpost, Spider Egg |
| Lose HP (no block) | heart −N (existing). Drop the duplicate `set_hp_cost` chip | Arrow Head, Rust, Cursed Scroll, Blood Pact, Lucky Nickel |
| Poison | **pip_poison** (new, green, outlined) | Poison Flask, Kiss, Miasma, Venom Veins |
| Target left / right neighbour | **target_left / target_right** (arrow + red target ring) | Left/Right Bracer |
| Either neighbour (you choose) | **target_either** (one glyph, replaces the nw+ne pair) | Crossbow, Poison Flask, Kiss, Signpost, Polymorph, Ball & Chain |
| Moves you right / left | **move_r / move_l** (arrow + speed lines). Plain `east` is now only "then" | Shuriken |
| Moves you, random left or right | **move_rand** | Swift Sneaks |
| Random | **random** (die). The slash stays as "you choose" | Lucky Nickel, Marble, Smoke Bomb, Love Potion |
| Whenever you move left (trigger) | **when_move_left** (ring = "whenever") | Captain's Wheel |
| Whenever you lose HP (trigger) | **when_hurt** | Spiked Flail, Grief Jar, Pacemaker, Breastplate |
| Grows | **grow** (green chevrons, optional) | Knucklers, Lantern, Marble |
| You | **you** (pawn) | Toll ("you die" vs Hex), Napalm, Blood Pact, Ale Flagon |
| Across | `far` (existing). Replaces the word "Across" | Longbow, Pocketwatch, Tesla Coil |
| Keep | `hand` (existing), only when Keep is conditional or optional | Throwing Knife, Breastplate, Lantern |
| Draw / Spin / Flee / Swap / Retain / Cleave | existing face glyphs | unchanged |

### Uniformity inconsistencies found (check 4)
1. Poison is drawn three ways:
   - a flat tan `droplet.svg` (not green, no outline): Poison Flask, Miasma, Venom Veins
   - the 64px item sprite `flask`: Kiss of Death, Venom Veins
   - `drop` is also the alias for `heal` in `_path_for`
2. "Neighbour" is drawn as two diagonal arrows. The same nw/ne pair means "either side" on Crossbow, Polymorph and Signpost, but one diagonal means "that side's Attack" on the Bracers. Poison Flask, Kiss and Ball & Chain target a neighbour and show no arrow at all.
3. The `east` arrow means "move" on Shuriken and Swift Sneaks but "then" on Revival Potion.
4. The skull means "defeat the enemy" on 11 items but "you die" on Toll and Revival Potion. Hex skull 6 and Toll skull 6 look identical but have opposite outcomes.
5. The slash means "you choose" on Throwing Knife but "random" on Lucky Nickel and Marble.
6. Across shows as the word "Across" on Pocketwatch and Tesla Coil, but as the `far` glyph on Longbow.
7. Take damage uses the burst plus a 1px tan `StyleBoxFlat` frame (`border:"self"`). At 43px it reads as an ordinary attack.
8. "Grows when you lose HP" uses the bleed sup on Spiked Flail and Grief Jar (now clipped). The other grow-on-trigger items have nothing: Captain's Wheel (move left), Knucklers (discard), Pacemaker (lose exactly 2), Lantern.
9. Keep: the hand shows on Throwing Knife only. Breastplate and Lantern have conditional Keep with no mark. Always-Keep items (Chain, Nickel, Sneaks) correctly show none, but that rule isn't written anywhere.
10. Heart −N is shown twice on Arrow Head, Rust and Cursed Scroll: once as the face glyph and again as the tiny `set_hp_cost` chip "♥−N".
11. Buckler and the Bracers idle as "—". Buckler shows a bare "—" text cell while the Bracers show a shield with "—".
12. Flat 2D glyphs that don't match the shaded set: `droplet.svg`, `ban.svg` and `copy.svg`. They're 12px-grid vector art with one fill and no outline. Also the `flask` sprite: 16px art at 4x, different density.
13. Word cells where siblings use glyphs: "Move" (Grappling Hook), "Eject" (Catapult; a `kw_eject` keyword icon exists), "Fill", "Bag", "Off". These need Spin, see below.

## Per-item table
| Item | Rarity | What it does (catalog `ability`) | Current hotbar glyphs | Fails | Proposed fix | Shared glyph |
|---|---|---|---|---|---|---|
| Throwing Knife | Common | Atk 3, or Atk 1 and Keep this item | burst 3 · slash · burst 1 · hand | 3*,4 | Fits now at 37px (shrunk). Keep 3 / 1+Keep, but hand = Keep only on the "1" option is correct. Consider moving hand to a corner badge so the row drops to 3 cells at full 43px. | slash = you choose; hand = Keep |
| Shield | Common | Gain 4 Block. | shield 4 | — | OK. | pip_block |
| Sai | Common | Flips 2 ↔ 4 after each Item used. | burst 2 | 1 | Number flips 2<->4 after each item use; nothing says it flips. Add small swap/flip mark (reuse swap glyph) next to the burst. | impact + swap |
| Medallion | Common | +1 Block for each HP you are missing. | shield 1 | 1 | Block from missing HP; shows only shield N. Optional: when_hurt trigger is wrong (not a trigger). Leave, the live number explains it; hover covers rule. | pip_block |
| Helmet | Common | Block equal to the lower HP between you and the Enemy. | shield 6 | — | OK (live number). | pip_block |
| The Boot | Common | Defeat an enemy with fewer HP than you (not equal). | skull | 2 | Bare skull — every condition-defeat item (Boot, Sledgehammer, Paci-Fist, Scythe, Orb, Lantern) is the same skull. Fine as a family, but Scythe targets Any monster: add target_any later if Spin wants it. | pip_skull |
| Grimoire | Uncommon | Attack equal to the Attack of the last monster you spun. | burst 0 | — | OK (live number). | impact |
| Bloody Wraps | Common | +1 Attack for each HP you are missing. | burst 1 | — | OK (live number grows as HP drops). | impact |
| Breastplate | Rare | Gain 2 Block. If you lose HP this combat, Keep this Item. | shield 2 | 1 | Keep-if-you-lose-HP has no mark. Add [when_hurt]+[hand] or a hand corner badge. | pip_block + when_hurt + hand |
| Right Bracer | Common | Block equal to the Neighboring enemy's Attack on the Right. | shield — · ne | 2,4 | Shield shows "—" idle; ne arrow is the same glyph Crossbow uses for "hit either side". Use target_right (arrow with target ring) so "right neighbour" is explicit. | target_right |
| Smoke Bomb | Uncommon | Spin again and gain a Random Item. | spin · draw | 1 | Random item has no random mark. [spin][random][draw] or [spin][draw] + die sup. | spin + random + draw |
| Knucklers | Common | This gains +1 Attack for each Item you discard. | burst 0 | 1 | Grows on every discard; nothing says so. Add a discard trigger later (no discard glyph exists yet), or grow chevron. | impact + grow |
| Fangs | Uncommon | Let the Enemy Attack, then Defeat them and Heal equal to their current HP. | burst 0 +self frame · skull · heart ? | 2,4 | Take-damage = burst with a 1px tan frame; reads as a normal attack. Swap to new pip_take_hit (B). | pip_take_hit |
| Poison Flask | Uncommon | Mark a Neighbor with 4 Poison. | droplet(flat) 4 | 2,4 | Plain flat tan droplet (not even green), no target. -> [target_either][pip_poison N]. | target_either + pip_poison |
| Cursed Scroll | Common | Heal 6. On Spin, lose 1 HP. | heart 6 · | · spin · heart −1 | 4 | Never overflowed: measured 16-159px of 174 at full 43px (the bar is 6px wide). Heart -1 also gets the tiny hp_cost chip "♥-1" = shown twice. Drop the chip or the heart cell. | heart / spin |
| Spider Egg | Token (granted) | Take 1 Attack. If you still hold this when you Spin Spider Queen, discard it; she gains +2 HP and +2 Attack. | burst 1 +self frame | 4 | Take 1 Attack: same framed burst as Fangs/Signpost. -> pip_take_hit. | pip_take_hit |
| Spiked Flail | Rare | This gains +2 Attack each time you lose any HP. | burst 0 +bleed sup | 3,4 | Red "bleed" sup is now clipped to a sliver by the a364d3ec clip. -> [when_hurt][impact N]. | when_hurt + impact |
| Revival Potion | Rare | Unplayable. If you would die, discard this and Heal 3. | skull · east · heart 3 | 2,4 | Skull here means "you would die", elsewhere skull = defeat the enemy; east arrow here means "then", on Shuriken it means move. -> [you-skull or skull_hp][then][heart 3]; keep east only for move. | pip_skull_hp(?) + heart |
| Crossbow | Uncommon | Deal 4 Attack to a Neighboring enemy. | nw · burst 4 · ne | 4 | nw+ne pair = "either neighbour" but costs 2 cells. -> [target_either][impact N]. | target_either |
| Sledgehammer | Rare | Defeat an enemy with 6 or more Attack. | skull | — | OK (skull family). | pip_skull |
| Pocketwatch | Rare | Target any enemy. That enemy attacks the monster that is Across from them. | "Across" | 4 | Word "Across"; Longbow says the same thing with the "far" glyph. -> far glyph (Spin call: dropping the word). | far |
| Great Axe | Uncommon | Deal 2 Attack to the enemy you are facing and each Neighboring enemy. The same enemy is only hit once. | burst 2 · cleave | — | OK (cleave glyph). | impact + cleave |
| Victory Flask | Uncommon | Heal 1, plus 1 for each monster Defeated | heart 1 | — | OK. | heart |
| Grappling Hook | Common | Move to Any Monster, then Draw 1 Item | "Move" · draw | 4 | Word "Move" while Shuriken/Sneaks use arrows. -> [move_any (new, not drawn)][draw]; Spin call on the word. | move + draw |
| Spiked Shield | Common | 3 Attack or 3 Block. Alternates on Item Use | burst 3 | 1 | Alternates Attack/Block on item use; only one side shows. Add swap mark. | impact/pip_block + swap |
| Grief Jar | Uncommon | This gains +2 Block each time you lose any HP. | shield 0 +bleed sup | 3,4 | Same clipped bleed sup as Spiked Flail. -> [when_hurt][shield N]. | when_hurt + pip_block |
| Longbow | Uncommon | Deal 5 Attack to the monster directly across from you. | burst 5 · far | — | OK ("far" = across). Make this the across glyph for all. | far |
| Lantern | Rare | Heal 1, then increase this number by 1. Keep this if you are still missing HP. | heart 1 | 1 | Grows by 1 and Keeps while missing HP; just heart N. Add hand (keep) or grow. | heart + grow/hand |
| Mirror Shard | Uncommon | Gain Block equal to the last Block you gained. | shield 0 | — | OK (live number). | pip_block |
| Echo Bell | Rare | Becomes a copy of the last item you used. | bagq | — | OK ("?" until it copies; then shows copied face). | question |
| Quiet Bell | Uncommon | Remove your Enemy's unique ability | ban | 4 | Flat 2D ban.svg. -> pip_ban (outlined, shaded). | pip_ban |
| Net | Common | Choose to reduce the facing owner's Attack by 1, 2, or 3. | burst (blue) | — | OK (blue burst + 1/2/3 chip). | impact |
| Chain | Common | Deal Attack equal to Block you hold. Keep this item. | burst 0 | 1 | Keep this item: no mark (always kept, same as Sneaks/Nickel). Rule: always-Keep items show no hand; only conditional/optional Keep shows hand. | impact |
| Counting Beads | Common | (1), (2), (3), (4) or (5) Atk. Changes on Item use | burst 1 | 1 | Number cycles 1-5 on item use; no hint. Optional swap/cycle mark. | impact |
| Paci-Fist | Uncommon | If you have no playable items that Attack, Defeat the enemy. | skull | — | OK (skull family). | pip_skull |
| Scythe | Rare | Defeat Any Monster with HP equal to yours | skull | — | OK (skull family); "Any monster" not shown. | pip_skull |
| Chaos Stone | Uncommon | Choose 2 Items and Swap them. | swap | — | OK (swap). | swap |
| Left Bracer | Common | Block equal to the Neighboring enemy's Attack on the Left. | shield — · nw | 2,4 | Same as Right Bracer. -> target_left. | target_left |
| Arrow Head | Uncommon | 6 Atk and Lose 2 HP. | burst 6 · heart −2 | 4 | Heart -2 plus duplicate tiny "♥-2" hp_cost chip. Show once. | impact + heart |
| Danger Magnet | Uncommon | Choose Highest Attack, Lowest Attack, or Off. The next Spin lands on that monster, then discard this. | "Off" | 1 | Word "Off/Highest/Lowest"; item is on hold status. Leave until mechanic is live. | — |
| Shuriken | Common | Move →, then Attack 3. | east · burst 3 | 4 | Uses "east" (same arrow Revival Potion uses for "then"). -> move_r. | move_r |
| Miasma | Rare | Apply Poison to all Monsters equal to the lowest HP on any Monster | droplet(flat) 0 | 4 | Flat tan droplet. -> pip_poison. | pip_poison |
| Bag Of Marbles | Rare | Fill your inventory with Marbles | "Fill" | 1,4 | Word "Fill". Leave or marble glyph x N (needs Spin). | — |
| Marble | Token (granted) | Gain 0 Atk or 0 Block randomly. On Spin, increase these numbers by 1 | burst 0 · slash · shield 0 | 2,4 | Random Attack OR Block uses slash (= you choose). -> die between them. | random |
| Hex | Uncommon | Unplayable. Defeats the Monster 6 Spins from now. | skull 6 | 2,4 | Skull 6 — identical to Toll skull 6, which means YOU die. Give Toll a distinct "you die" mark. | pip_skull + countdown |
| Ale Flagon | Common | Heal yourself and the Enemy for 3 HP. Then draw an Item. | heart 3 · draw | 2 | Heals the enemy too; only one heart. Optional [heart 3 you][heart 3 enemy] — low priority. | heart + draw |
| Napalm | Rare | Set the HP of the Enemy, its Neighbors, and yourself to 1 HP | heart =1 | 1 | Sets enemy, both neighbours and you to 1; only heart "=1". Optional add cleave/either-neighbour + you. | heart + target_either + you |
| Lucky Nickel | Uncommon | Gain 2 Block, or Gain 6 Block and Lose 2 HP. Keep. | shield 2 · slash · shield 6 · heart −2 | 2,3*,4 | Fits now at 37px. Slash says "you choose" but it is a coin flip. -> die instead of slash. Title shows "{lucky} Nickel" (name token not resolved on the hotbar title). | random |
| Buckler | Common | Gain Block equal to the Attack of the last enemy that attacked you. | "—" | 1 | Idle shows only "—" text instead of a shield with —. Use shield cell so Block items match. | pip_block |
| Blood Pact | Token (granted) | You and your Enemy lose 2 HP | heart −2 | 2 | You AND enemy lose 2; one heart. Optional [you][heart -2] style. Low priority. | heart |
| Swift Sneaks | Uncommon | Move 2 in a random direction, and Keep this. | west · "2" · east | 1,2 | After a364d3ec: west / "2" / east reads as "2 both ways" or "pick a side", not random. -> [move_rand][2]. | move_rand |
| Toll | Token (granted) | Unplayable. On Item Use, decrease this by 1. When this reaches 0, Die. | skull 6 | 2,4 | Skull 6 = you die at 0, same glyph as Hex (enemy dies). Needs a "you" variant (skull + you pawn, or pip_skull_hp). | pip_skull + you |
| Pacemaker | Uncommon | Unplayable. When you lose exactly 2 HP, Heal 1. | heart +1 | 1 | When you lose exactly 2, heal 1; heart +1 only. -> [when_hurt "2"][heart +1]. | when_hurt + heart |
| Catapult | Uncommon | Eject your Enemy. Draw an Item. | "Eject" · draw | 4 | Word "Eject". Keep until an eject glyph exists (kw_eject keyword icon exists: reuse at 24px). | kw_eject? + draw |
| Polymorph | Rare | Turn your opponent into an exact copy of a Neighbor of your choice. | nw · question · ne | 4 | nw ? ne -> [target_either][question] (2 cells). | target_either |
| Stone Wall | Rare | Block 9. Retain leftover block from this combat. | shield 9 · retain | — | OK (retain). | pip_block + retain |
| Blood Chalice | Common | Heal equal to the amount of HP you most recently lost. | heart 0 | — | OK. | heart |
| Chakram | Uncommon | Block 3 if you have no playable Items that Block. Attack 3 if you have no playable Items that Attack. | shield 3 · burst 3 | — | OK (shows the half that is live). | pip_block / impact |
| Signpost | Common | Block 7, then choose a Neighbor to Attack you | shield 7 · nw · ne · burst +self frame | 2,3*,4 | Fits now at 37px. -> [shield 7][target_either][pip_take_hit] = 3 cells, full 43px. | target_either + pip_take_hit |
| Sling | Common | Turn any Item in your hand into a Marble, then Draw 1 Item | "0" · draw | 2 | Text "0" then draw: the 0 is a Marble number with no marble. Optional marble mini-glyph. | draw |
| Bag Of Holding | Uncommon | Bag an enemy with less HP than you. | "Bag" | — | Word "Bag" / bagged name. OK for now. | — |
| Ball & Chain | Common | Select a Neighbor. Flee and Spin that selected monster. Draw a Card. | draw | 1 | Select a Neighbour, Flee, Spin it, Draw: shows only Draw. -> [target_either][flee][draw]. | target_either + flee + draw |
| Recycler | Uncommon | Every 5th Item Discarded is copied into your Hand | (no glyph; big live number "5") | 4 | Idle shows big live count (no glyph) — fine; armed state uses flat copy.svg. -> pip_copy. | pip_copy |
| Rust | Token (granted) | Gain 2 Block, Lose 1 HP. Whenever you Gain Block, Gain 1 Rust. | shield 2 · heart −1 | 4 | Heart -1 plus duplicate hp_cost chip. Show once. | pip_block + heart |
| Fairy In A Bottle | Token (granted) | Heal 2. | heart 2 | — | Glyph OK; item sprite missing (shows fallback sword). | heart |
| Orb | Uncommon | Defeat your enemy if you are fully Blocking them, and Gain a Marble equal to their Attack | skull | — | OK (skull family). | pip_skull |
| Flying Saucer | Uncommon | Flee, then Gain 5 Block | flee · shield 5 | — | OK (flee + shield). | flee + pip_block |
| Spinning Top | Common | Defeat an enemy with HP equal to this number. +1 each Spin. | skull 0 · spin | — | OK (skull N + spin). | pip_skull + spin |
| Venom Veins | Uncommon | Gain Poison equal to your HP, then 2 Poison Flasks equal to your current Poison. | droplet(flat) 0 · flask sprite 0 · flask sprite 0 | 4 | Self poison uses flat tan droplet; flasks use the item sprite. -> pip_poison for the drop. | pip_poison |
| Kiss Of Death | Uncommon | Mark a Neighbor with 4 Poison and change their ability to Lifelink. | flask sprite 4 · heart | 2,4 | Uses the flask sprite while Poison Flask uses a drop. -> [target_either][pip_poison 4][heart]. | target_either + pip_poison |
| Captain's Wheel | Common | +2 Block each time you Move Left | shield 0 | 1,2 | Bare shield: nothing says it only grows when you move left. -> [when_move_left][shield N]. | when_move_left |
| Love Potion | Uncommon | Select Any two enemies with Equal HP. Defeat one at random and give their HP to the other. | skull · heart | 1 | Defeat one at random: no random mark. Optional [skull][random][heart]. | random |
| Tesla Coil | Common | Defeat the monster Across from you if you are fully Blocking them. | skull · "Across" | 4 | Word "Across" vs Longbow "far". -> [skull][far]. | far |
| Grandpa's Lantern | Rare (granted) | Defeat any three units | skull | — | OK (granted item; skull). | pip_skull |

## Copy for Spin (no text changed by me)
- **Hotbar title "{lucky} Nickel"**:
  - The catalog name is `{lucky} Nickel`. `_title_case()` → `FitLabelBox.set_plain()` never runs `PLAYER_COPY.apply_names()`, so the raw token shows.
  - Seen in my Godot render. A real playthrough needs to confirm it.
  - Not a wording change: the wiring agent should resolve the name token. Spin should confirm the display is "Lucky Nickel" (the "lucky" name = Grandpa's nickname).
- Word face cells that the vocab would replace with glyphs: "Across" (Pocketwatch, Tesla Coil), "Move" (Grappling Hook), "Eject" (Catapult), "Fill" (Bag of Marbles). Dropping or keeping each word is Spin's call.
- Swift Sneaks: if the face goes to `[move_rand] 2`, no copy change is needed.
- Danger Magnet "Off/Highest/Lowest": leave until it goes live.

## Wiring facts
- **Recipes**: `scripts/main.gd` `_face_rows()` (~line 26527). Each cell is `_fg(k, t, tint, border, sup, id)`.
- **Drawing**: `scripts/item_face.gd`:
  - `_path_for()` maps keys to textures. `make_icon()` builds a TextureRect at `SIZE_HOTBAR`=43 (offer 48), `STRETCH_KEEP_ASPECT_CENTERED`, NEAREST.
  - `fitted_icon_px()` shrinks wide rows down to a floor of `SIZE_HOTBAR_MIN`=28. The budget is `IDLE_FACE_BUDGET`=154, the plate minus `FACE_INSET` 4.
  - Numbers: `make_number()`, 22pt, outline #100e0c size 4.
  - The `border:"self"` take-damage frame is a `StyleBoxFlat` 1px #c4a574 in `_make_cell`. Delete it when `pip_take_hit` lands.
  - The `sup:"bleed"` badge is `droplet` tinted #e06c75 at 45%. It's now clipped.
- **Card**: `scripts/item_card.gd`. The plate is `CARD_W` 172 x `CARD_H` 148 (it lays out at 174 wide). The face lives in `num_host` (CARD_W−14, min h 46).
- **Existing glyph files**:
  - `assets/ui/icons/pips/pip_block_s24_2x.png`, `pip_skull_s24_2x.png`, `atk_burst_single_s24_2x.png`: 48x48 = 24px art at 2x.
  - `assets/ui/hub/heart_full.png`: 80x80 = 20px art at 4x.
  - `assets/ui/icons/face/*.png`: 24x24 at 1x, cream ramp.
  - Flat SVGs in `assets/icons/`: droplet, ban, copy.
- **Palette** (all 1px #100e0c outline, no AA, no semi-alpha):
  - block: ffffff / dcecfa / a0c0e0 / 6c8eb8
  - skull: ffffff / f0ece2 / c4beb2 / 968f84, eyes 241a1e
  - heart: fff2ea / fa8c82 / d8545a / a03442
  - burst: fff0c0 / f69c2c / dc701c / 9c4410
  - face cream: fff2ea / f0e6d8 / b49678
  - new poison: ffffff / d0f080 / 8ac050 / 4a8a3a / 24501e (taken from the poison_flask and miasma sprites)
- **Draft files**:
  - `drafts/pips/` uses the pip scheme: `pip_<name>_s24_2x.png` (48x48), plus `_s24.png` 1x sources. Destination: `assets/ui/icons/pips/`.
  - `drafts/face/<name>.png` (24x24). Destination: `assets/ui/icons/face/`.
  - Add the keys to `_path_for()`:
    - `poison` / `drop` → pip_poison. Keep `heal` off it.
    - `take_hit` → pip_take_hit_b
    - `ban` → pip_ban
    - `copy` → pip_copy
    - one key per face name
  - pip_* paths get the "already coloured" number rule from `_is_pip_path()`.
- **Numbers on take_hit_b**: the burst center is at (13,10) of 24, so a centered number sits a little low and left. It still reads at 43 (see the Fangs mock). Optionally nudge the number +1,-2 art px for this key.
- **Render harness**: `_audit/render_cards.gd` and `_audit/render_after.gd` are in the box worktree `/workspace/item-icon-audit/_wt`. Run with `xvfb-run Godot --rendering-driver opengl3 -s res://_audit/render_cards.gd`. It boots main.gd without `_ready`, so it's static renders only. It's not real-player QA.
