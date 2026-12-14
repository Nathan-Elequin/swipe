# Items — exported from `data/catalog.json`

Generated: `2026-12-10T22:08:21Z`

Regenerate with `python3 tools/outside_designer_export.py`.

## Counts

- Catalog rows: **78**
- Live + visible (not `flags.hide`): **64**
- Other (todo / hold / retired / hidden): **14**

Pool 1–5 maps to biomes via `data/campaign.json` `card_pools`. Pool −1 / 0 are Aside / Token / special.

**Ground truth note:** Ability text and numbers below are from the catalog. Many behaviors are implemented in `scripts/main.gd` (ITEM ops table + specials). Empty `ops` does not mean the card is inert — verify in code.

## Pool 1 — b1 (Verdant Hollow)

| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |
| ---: | --- | --- | --- | --- | --- | --- | ---: |
| 1 | `net` | Net | utility | Choose to reduce the facing owner's Attack by 1, 2, or 3. | (−1) or (−2) or (−3) | choose | 1 |
| 1 | `bracers` | Right Bracer | blk | Block equal to the Neighboring enemy's Attack on the Right. | (Right Neighbor Attack) | blk_neighbor | 1 |
| 1 | `sai` | Sai | atk | Flips 2 ↔ 4 after each Item used. | (2) then (4) then (2)… | atk_alt_24 | 2 |
| 1 | `shield` | Shield | blk | Gain 4 Block. | (BLK 4) | blk | 1 |
| 1 | `da_boot` | The Boot | defeat | Defeat an enemy with fewer HP than you (not equal). | Defeat Enemy if they have less HP | defeat_hp | 2 |
| 1 | `throwing_knife` | Throwing Knife | atk | Atk 3, or Atk 1 and Keep this item | (3) or (1 and Keep) | choose | 2 |
| 2 | `arrow_head` | Arrow Head | atk | 6 Atk and Lose 2 HP. | (Attack 6) Lose 2 HP | atk | 1 |
| 2 | `crossbow` | Crossbow | atk | Deal 4 Attack to a Neighboring enemy. | (Attack 4) Neighbor | atk_neighbor | 1 |
| 2 | `fangs` | Fangs | defeat | Let the Enemy Attack, then Defeat them and Heal equal to their current HP. | Take Attack → Defeat → Heal HP | —(code) | 2 |
| 2 | `poison_flask` | Poison Flask | defeat | Mark a Neighbor with 4 Poison. | Neighbor gets 4 Poison | mark_poison | 2 |
| 2 | `victory_flask` | Victory Flask | heal | Heal 1, plus 1 for each monster Defeated | (1 + Defeats) | heal_kills | 1 |
| 3 | `breastplate` | Breastplate | blk | Gain 2 Block. If you lose HP this combat, Keep this Item. | (BLK 2) Keep if Bleed | —(code) | 1 |
| 3 | `sledgehammer` | Sledgehammer | defeat | Defeat an enemy with 6 or more Attack. | (ENEMY Attack ≥ 6) | defeat_atk | 1 |
| 3 | `spiked_flail` | Spiked Flail | atk | This gains +2 Attack each time you lose any HP. | (2 × Bleeds) | atk_hp_loss | 1 |

## Pool 2 — b2 (Crystal Cavern)

| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |
| ---: | --- | --- | --- | --- | --- | --- | ---: |
| 1 | `bloody_gauntlets` | Bloody Wraps | atk | +1 Attack for each HP you are missing. | (1 + missing HP) | atk_7_hp | 1 |
| 1 | `helmet` | Helmet | blk | Block equal to the lower HP between you and the Enemy. | (Lower of YOUR HP or ENEMY HP) | blk_min_hp | 2 |
| 1 | `medallion` | Medallion | blk | +1 Block for each HP you are missing. | (1 + missing HP) | blk_from_hp | 1 |
| 1 | `shuriken` | Shuriken | atk | Move →, then Attack 3. | Move →, then (Attack 3). | atk_move | 1 |
| 1 | `signpost` | Signpost | blk | Block 7, then choose a Neighbor to Attack you | (BLK 7) then a Neighbor Attacks you | signpost | 1 |
| 2 | `catapult` | Catapult | defeat | Eject your Enemy. Draw an Item. | Eject them. Draw 1. | eject_draw | 1 |
| 2 | `flying_saucer` | Flying Saucer | blk | Flee, then Gain 5 Block | Flee, then (BLK 5) | flee_then_blk | 1 |
| 2 | `double_axe` | Great Axe | atk | Deal 2 Attack to the enemy you are facing and each Neighboring enemy. The same enemy is only hit once. | (Attack 2) facing + Neighbors | atk_cleave | 1 |
| 2 | `grimoire` | Grimoire | atk | Attack equal to the Attack of the last monster you spun. | (LAST SPUN Attack) | —(code) | 1 |
| 2 | `hex` | Hex | defeat | Unplayable. Defeats the Monster 6 Spins from now. | Defeat at Spin 0 | hex | 1 |
| 2 | `swift_sneaks` | Swift Sneaks | heal | Move 2 in a random direction, and Keep this. | Move 2 and Keep | move2_keep | 1 |
| 3 | `bag_of_marbles` | Bag Of Marbles | utility | Fill your inventory with Marbles | Fill hand with 10 Marbles | bag_marbles | 1 |
| 3 | `measuring_tape` | Scythe | defeat | Defeat Any Monster with HP equal to yours | (ENEMY HP = YOUR HP) | defeat_double_hp | 1 |

## Pool 3 — b3 (Ashen Crypt)

| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |
| ---: | --- | --- | --- | --- | --- | --- | ---: |
| 1 | `ale_flagon` | Ale Flagon | heal | Heal yourself and the Enemy for 3 HP. Then draw an Item. | Heal 3 (you and the Enemy), then draw an Item | heal_both_draw | 1 |
| 1 | `double_buckler` | Buckler | blk | Gain Block equal to the Attack of the last enemy that attacked you. | Block = last attacker Attack | blk_last_atk | 1 |
| 1 | `shardplate` | Captain's Wheel | blk | +2 Block each time you Move Left | (+2 Block) stored each Move Left. Click to gain it. | shardplate | 1 |
| 1 | `counting_beads` | Counting Beads | atk | (1), (2), (3), (4) or (5) Atk. Changes on Item use | (1) then (2) then (3) then (4) then (5) | atk_empty | 2 |
| 1 | `cursed_scroll` | Cursed Scroll | heal | Heal 6. On Spin, lose 1 HP. | (HEAL 6)  Spin: −1 HP | heal_full | 1 |
| 1 | `spinning_top` | Spinning Top | defeat | Defeat an enemy with HP equal to this number. +1 each Spin. | Defeat equal HP. +1 / Spin from 0 | defeat_spins | 1 |
| 2 | `chakram` | Chakram |  | Block 3 if you have no playable Items that Block. Attack 3 if you have no playable Items that Attack. | (BLK 3 if no playable Block Items)  (Attack 3 if no playable Attack Items) | chakram | 1 |
| 2 | `orb` | Orb | defeat | Defeat your enemy if you are fully Blocking them, and Gain a Marble equal to their Attack | If Safe, Defeat them. Gain a Marble of their Attack. | orb | 1 |
| 2 | `pacemaker` | Pacemaker | heal | Unplayable. When you lose exactly 2 HP, Heal 1. | (HEAL 1 on exact -2 loss) | passive | 1 |
| 2 | `last_match` | Paci-Fist | defeat | If you have no playable items that Attack, Defeat the enemy. | No playable Attack items → Defeat | defeat_only_item | 1 |
| 2 | `lucky_nickel` | {lucky} Nickel | blk | Gain 2 Block, or Gain 6 Block and Lose 2 HP. Keep. | +2 BLK OR +6 BLK -2 HP | blk_coin_keep | 1 |
| 3 | `lantern` | Lantern | heal | Heal 1, then increase this number by 1. Keep this if you are still missing HP. | (HEAL 1 → 2) Keep if still missing HP | heal_keep | 1 |
| 3 | `napalm` | Napalm | defeat | Set the HP of the Enemy, its Neighbors, and yourself to 1 HP | HP → 1 (you + Enemy + Neighbors) | napalm | 1 |
| 3 | `polymorph` | Polymorph | defeat | Turn your opponent into an exact copy of a Neighbor of your choice. | Copy a Neighbor onto the enemy you face. | polymorph | 1 |

## Pool 4 — b4 (Cinder Forge)

| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |
| ---: | --- | --- | --- | --- | --- | --- | ---: |
| 1 | `blood_chalice` | Blood Chalice | heal | Heal equal to the amount of HP you most recently lost. | (HEAL = last HP lost) | heal_last_loss | 1 |
| 1 | `knucklers` | Knucklers | atk | This gains +1 Attack for each Item you discard. | (Discarded Items) | atk_discard | 2 |
| 1 | `left_bracer` | Left Bracer | blk | Block equal to the Neighboring enemy's Attack on the Left. | (Left Neighbor Attack) | blk_neighbor | 1 |
| 1 | `sling` | Sling | utility | Discard any Item in your hand and create a Marble, then Draw 1 Item | (Discard an Item → Marble 0), then Draw 1 | sling | 1 |
| 1 | `spiked_shield` | Spiked Shield | atk | 3 Attack or 3 Block. Alternates on Item Use | (Attack 3) or (Block 3), then the other after each Item | shield_alt | 1 |
| 2 | `bag_of_holding` | Bag Of Holding | utility | Bag an enemy with less HP than you. | (ENEMY HP < YOUR HP). They go in the bag. | bag_hold | 1 |
| 2 | `kiss_of_death` | Kiss Of Death | defeat | Mark a Neighbor with 4 Poison and change their ability to Lifelink. | Neighbor: 4 Poison + Lifelink | kiss_of_death | 1 |
| 2 | `mirror_shard` | Mirror Shard | blk | Gain Block equal to the last Block you gained. | (Last BLK) | blk_last | 1 |
| 2 | `quiet_bell` | Quiet Bell | utility | Remove your Enemy's unique ability | Silence | quiet | 1 |
| 2 | `venom_veins` | Venom Veins | defeat | Gain Poison equal to your HP, then 2 Poison Flasks equal to your current Poison. | Poison = your HP, then 2 Flasks of your Poison | venom_veins | 1 |
| 3 | `miasma` | Miasma | utility | Apply Poison to all Monsters equal to the lowest HP on any Monster | Poison all = min HP | miasma | 1 |
| 3 | `pocketwatch` | Pocketwatch | defeat | Target any enemy. That enemy attacks the monster that is Across from them. | Pick any monster. They Attack the monster Across from them. Unplayable when the number of monsters is odd. | —(code) | 1 |

## Pool 5 — b5 (Shadow Abyss)

| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |
| ---: | --- | --- | --- | --- | --- | --- | ---: |
| 1 | `ball_and_chain` | Ball & Chain | utility | Select a Neighbor. Flee and Spin that selected monster. Draw a Card. | Pick a Neighbor. Flee. The Spin lands on them. Draw a Card. | chain_flee | 1 |
| 1 | `iron_chain` | Chain | atk | Deal Attack equal to Block you hold. Keep this item. | (Attack = BLK) Keep | atk_spend_blk | 1 |
| 1 | `grappling_hook` | Grappling Hook | utility | Move to Any Monster, then Draw 1 Item | Move (the shortest path) to Any monster, then Draw 1 Item. | hook_swap | 1 |
| 1 | `tesla_coil` | Tesla Coil | defeat | Defeat the monster Across from you if you are fully Blocking them. | Defeat Across if fully Blocking them. | tesla_coil | 1 |
| 2 | `mute_stone` | Chaos Stone | chaos | Choose 2 Items and Swap them. | Swap 1–2 Items | chaos_reroll | 1 |
| 2 | `grief_jar` | Grief Jar | blk | This gains +2 Block each time you lose any HP. | +2 Block each Lose HP | blk_siphon | 1 |
| 2 | `longbow` | Longbow | atk | Deal 5 Attack to the monster directly across from you. | (Attack 5) opposite | atk_opposite | 2 |
| 2 | `love_potion` | Love Potion | defeat | Select Any two enemies with Equal HP. Defeat one at random and give their HP to the other. | Equal HP. Defeat one at random. The other gains that HP. | love_potion | 1 |
| 2 | `recycler` | Recycler | utility | Every 5th Item Discarded is copied into your Hand | (Every 5th Discard copies that Item into your Hand.) | recycle_watch | 1 |
| 3 | `echo_bell` | Echo Bell | chaos | Becomes a copy of the last item you used. | (Copy last Item) | echo | 1 |
| 3 | `stone_wall` | Stone Wall | blk | Block 9. Retain leftover block from this combat. | (BLK 9) leftover stays for the next fight | blk | 1 |

## Non-live / hidden

| Status | Hide | Id | Name | Pool | Ability |
| --- | --- | --- | --- | ---: | --- |
| hold | False | `danger_magnet` | Danger Magnet | 4 | Choose Highest Attack, Lowest Attack, or Off. The next Spin lands on that monster, then discard this. |
| live | True | `blood_pact` | Blood Pact | -1 | You and your Enemy lose 2 HP |
| live | True | `fairy_in_a_bottle` | Fairy In A Bottle | -1 | Heal 2. |
| live | True | `marble` | Marble | -1 | Gain 0 Atk or 0 Block randomly. On Spin, increase these numbers by 1 |
| live | True | `rust` | Rust | -1 | Gain 2 Block, Lose 1 HP. Whenever you Gain Block, Gain 1 Rust. |
| live | True | `spider_egg` | Spider Egg | -1 | Take 1 Attack. If you still hold this when you Spin Spider Queen, discard it; she gains +2 HP and +2 Attack. |
| live | True | `tithe_lantern` | Grandpa's Lantern | -1 | Defeat any three units |
| live | True | `toll` | Toll | -1 | Unplayable. On Item Use, decrease this by 1. When this reaches 0, Die. |
| retired | True | `bandana` | Bandana | 0 | At the start of each combat, lose 1 HP. |
| retired | True | `caltrops` | Caltrops | 0 | The facing owner's Attack becomes 0 this fight. |
| retired | True | `dagger` | Dagger | 0 | (ATK 2), then return to your hand. |
| retired | True | `helmet_hidden` | Helmet | 0 | (BLK X), where X is the lowest HP between you and the enemy. |
| todo | False | `healing_potion` | Revival Potion | 2 | Unplayable. If you would die, discard this and Heal 3. |
| todo | False | `smoke_bomb` | Smoke Bomb | 1 | Spin again and gain a Random Item. |
