# Monsters — exported from `data/catalog.json`

Generated: `2026-12-10T22:08:21Z`

Regenerate with `python3 tools/outside_designer_export.py`.

## Counts

- Catalog rows: **70**
- Live + visible (not `flags.hide`): **61**
- Other (todo / hold / retired / hidden): **9**

HP/ATK columns are catalog bases. Formulas (Dire Wolf ATK = your HP, Slime ATK = HP, etc.) live in Ability text and `scripts/main.gd` monster specials.

Player-facing UI never shows the words Tier / ATK / Weak / Tough / Deadly; those are design labels only.

## Pool 1 — b1 (Verdant Hollow)

| Tier | Id | Name | HP | ATK | Call name | Ability | Count |
| ---: | --- | --- | ---: | ---: | --- | --- | ---: |
| 1 | `eel` | Eel | 4 | 6 | Conductive | When facing me, I take Attack damage equal to Block you gain. | 1 |
| 1 | `goblin` | Goblin | 1 | 3 | Evasive | I cannot take Attack damage. | 2 |
| 1 | `golem` | Golem | 7 | 3 |  |  | 2 |
| 1 | `wizard` | Wizard | 2 | 5 |  |  | 2 |
| 2 | `berserker` | Berserker | 4 | 5 | Hot and Cold | On Spin, 50%: gain +4 Attack. Otherwise: lose 3 Attack. | 1 |
| 2 | `dire_wolf` | Dire Wolf | 4 | 0 | Kill Shot | My Attack always equals your HP. | 2 |
| 2 | `needleback` | Needleback | 4 | 4 | Spiky | I Attack you for 2 Damage each time I take Attack Damage. | 1 |
| 2 | `ogre` | Ogre | 10 | 5 | Empath | When you lose HP, I lose equal HP. | 2 |
| 3 | `dragon` | Dragon | 6 | 6 | Firebreather | My Attack ignores Block. | 1 |
| 3 | `slime_boss` | Slime Boss | 10 |  | Body Slam | My Attack always equals my HP. | 1 |
| 3 | `vampire` | Vampire | 5 | 5 | Bloodlust | Every time you lose HP, I gain +1 HP and +1 Attack. | 1 |

## Pool 2 — b2 (Crystal Cavern)

| Tier | Id | Name | HP | ATK | Call name | Ability | Count |
| ---: | --- | --- | ---: | ---: | --- | --- | ---: |
| 1 | `bandit` | Bandit | 3 | 0 | Hoarder | +1 Atk for each Item you hold. | 2 |
| 1 | `juggernaut` | Juggernaut | 3 | 7 | Blockhead | When you Spin me, Gain a Shield | 1 |
| 1 | `shambling_mound` | Shambling Mound | 6 | 1 | Self Deconstruct | I Attack repeatedly until I die. I lose 1 HP each time I Attack. | 1 |
| 1 | `skeleton` | Skeleton | 3 | 3 | HP Echo | I copy the HP of the last enemy you faced. | 2 |
| 1 | `hollow` | Twins | 6 | 6 | Doubly Troubled | Attack or Block values that are Even happen twice against me. | 1 |
| 2 | `harpy` | Harpy | 5 | 2 | Impatient | I attack you when you Spin me, and after each item you use when facing me. | 1 |
| 2 | `poison_frog` | Poison Frog | 4 | 2 | Toxic Skin | When you Spin me and when I take Atk damage from any source, you Gain 2 Poison | 1 |
| 2 | `quicksand_crab` | Quicksand Crab | 10 | 5 | Crabwalk | When you Move, I lose 2 HP. When you Spin me, you Gain 1 Move. | 1 |
| 2 | `shark` | Shark | 6 | 3 | Blood Thresh | I Attack until you lose HP | 1 |
| 3 | `amalgam` | Amalgam | 6 | 5 | Adaptation | After any Item you Use while facing me, double my remaining HP and Attack. | 1 |
| 3 | `commander` | Commander | 3 | 3 | War Cry | My Neighbors Always have +2 Attack. The first time I would be Defeated, I Flee and Gain 3 HP. | 2 |
| 3 | `phoenix_egg` | Phoenix Egg | 2 | 2 | Hatch | When I am Defeated, I Flee and hatch into a Phoenix. | 1 |
| 3 | `spider_queen` | Spider Queen | 3 | 3 | Egg Layer | Each time you Spin, Gain 1 Spider Egg. Spinning me discards those eggs; I gain +2 HP and +2 Attack for each. | 1 |

## Pool 3 — b3 (Ashen Crypt)

| Tier | Id | Name | HP | ATK | Call name | Ability | Count |
| ---: | --- | --- | ---: | ---: | --- | --- | ---: |
| 1 | `beggar` | Beggar | 2 | 2 | Finders Keepers | While I am in the Dungeon I will Always select a random Item. That Item is Discarded when you Spin me | 1 |
| 1 | `bodyguard` | Bodyguard | 3 | 3 | Protector | When my Neighbors would take Attack Damage, I take it instead | 1 |
| 1 | `fairy` | Fairy | 1 | 1 | Fairy Dust | My Neighbors Always have at least 1 HP | 2 |
| 1 | `sandbag` | Sandbag | 4 | 6 | Sandbag | When you Spin me, if my Attack would kill you, I Flee and lose 2 Attack | 1 |
| 1 | `scorpion` | Scorpion | 2 | 4 | Venom Sac | When you Spin me, I transform a random Attack or Block Item into a Poison Flask of equal value | 1 |
| 2 | `druid` | Druid | 4 | 7 | Cultivator | After I Attack, I Heal you for double the HP I cause you to lose. | 1 |
| 2 | `fungal_colony` | Fungal Colony | 6 | 3 | Cordycepticide | When I deal any Atk damage to you, I replace the weakest monster in the dungeon with a Copy of myself, then I Flee. | 1 |
| 2 | `gelatinous_cube` | Gelatinous Cube | 4 | 3 | Devour Item | When you Spin me, feed me one of two items. | 1 |
| 2 | `wraith` | Wraith | 2 | 4 | Lifelink | When I am Defeated, set your HP to my most recent HP. | 2 |
| 2 | `zombie` | Zombie | 5 | 4 | Life and Death | When you Spin me, I Decay two of your Items. | 1 |
| 3 | `almighty_worm` | Almighty Worm | 12 | 12 | Hunger Pains | When you Spin me, you may Discard Items. Each sacrifice reduces my Atk and HP by 3. | 1 |
| 3 | `damsel_in_distress` | Damsel In Distress | 9 | 0 | Guarded by Monsters | My Neighbors will attack you (Left, then Right), then I will Heal you for 3 HP. | 1 |
| 3 | `death_bell` | Death Bell | 12 | 8 | Death Knell | When I Spawn, Gain 1 Toll. On Spin, I lose 2 HP. When I am Defeated, Discard 1 Item. | 1 |
| 3 | `leech_league` | Leech League | 2 | 4 | Blood Rise | On Spin, raise the HP of the Lowest HP Monster until it equals the HP of another Monster. When I spawn, I take over another Monster. | 1 |

## Pool 4 — b4 (Cinder Forge)

| Tier | Id | Name | HP | ATK | Call name | Ability | Count |
| ---: | --- | --- | ---: | ---: | --- | --- | ---: |
| 1 | `cultist` | Cultist | 2 | 2 | Blood Pact | When you Spin me or my Neighbor, Gain 1 Blood Pact | 1 |
| 1 | `huntsman` | Huntsman | 2 | 3 | Straight Shot | When the monster Across from me Attacks you, I also Attack. | 1 |
| 1 | `imp` | Imp | 2 | 2 | Execution Escort | When you Spin me, I force you to Move to the highest Attack enemy. | 1 |
| 1 | `martyr` | Martyr | 6 | 0 | Noble Death | When I lose HP, I die. When I am Defeated. My Neighbors gain HP equal to my remaining HP. | 1 |
| 1 | `merchant` | Merchant | 4 | 4 | Fair Trade | When you Spin me, choose an Item and I will swap it for one from a higher rarity | 1 |
| 2 | `bushido` | Bushido | 6 | 5 | Stance Swap | After each Item you use while facing me, swap my HP and Attack. | 1 |
| 2 | `cleric` | Cleric | 5 | 4 | Health Insurance | After you Spin, if you are missing at least 3 HP I will Heal you for 3 and take your worst Item | 1 |
| 2 | `glass_asp` | Glass Asp | 6 | 2 | Bitter Blood | When you Spin me, you Gain 4 Poison. When I lose HP, you lose Equal Poison | 1 |
| 2 | `oligarch` | Oligarch | 6 | 5 | Wealth Tax | When I enter the Dungeon, Gain 2 Items. Whenever you Spin, I force you to use a random Item | 1 |
| 2 | `wick` | Wick | 10 | 6 | Death Toll | I Lose 2 HP each time a Neighbor is Defeated | 1 |
| 3 | `phantom` | Phantom | 6 | 6 | Dark Matter | I Always Shroud my Neighbors and the Dungeon Deck. When I enter, I Shuffle the wheel. | 1 |
| 3 | `prism` | Prism | 6 | 8 | Refract Damage | When I would take Attack damage, both of my Neighbors take it instead. | 1 |
| 3 | `cowardly_king` | Tyrant | 14 | 3 | Mockery | When I Attack while you face me, I force you to Gain 1 Item and Flee. | 1 |

## Pool 5 — b5 (Shadow Abyss)

| Tier | Id | Name | HP | ATK | Call name | Ability | Count |
| ---: | --- | --- | ---: | ---: | --- | --- | ---: |
| 1 | `hired_hand` | Hired Hand | 4 | 3 | Bribe | If you Discard an item when facing me, I will Attack one of my Neighbors and Flee. | 1 |
| 1 | `magicat` | Magicat | 3 | 3 | Cat's Eye | When you Spin me, I turn two of your Atk or Blk Items into a Marble with the same value | 1 |
| 1 | `mouse` | Mouse | 6 | 2 | Scurry | When you Spin me, if you have more HP than me I lose 2 HP and Flee | 2 |
| 2 | `anvil` | Anvil | 3 | 2 | Headstrong | I Always have +4 HP and +4 ATK when I am Facing you. | 1 |
| 2 | `hydra` | Hydra | 10 | 3 | Hungry Heads | On Spin, I Attack a Neighbor. Whenever my Attack Defeats someone, I gain an extra Attack. | 1 |
| 2 | `rust_bucket` | Rust Bucket | 4 | 3 | Rust | When I enter the Dungeon, Gain 1 Rust. When I am Defeated, lose all Rust. | 1 |
| 2 | `kobold_trapper` | Trapper | 2 | 3 | Bear Trap | When I arrive, I place a Bear Trap on top of the Dungeon Deck | 1 |
| 3 | `clockwork_knight` | Clockwork Knight | 5 | 4 | Synchronize | When I am Defeated, my Neighbors gain HP until they are equal, and then gain Attack until they are equal. | 1 |
| 3 | `collector` | Collector | 15 | 10 | New Specimen | When you Defeat any other enemy, I Bag it for you, lose 3 HP, and lose 2 Attack. | 1 |
| 3 | `lich` | Lich | 3 | 7 | Undying | When you use Defeat Items against me, they fail, reduce my HP by 1, and are Kept. I cannot lose HP in any other way. | 2 |

## Non-live / hidden

| Status | Hide | Id | Name | Pool | HP | ATK | Ability |
| --- | --- | --- | --- | ---: | ---: | ---: | --- |
| hold | False | `basilisk` | Basilisk | 5 | 6 | 5 | When I enter the Dungeon, I Gaze at 3 of your Items. As soon as you Use 1, the other 2 are Petrified until I am Defeated. |
| live | True | `bear_trap` | Bear Trap | -1 | 2 | 3 | When you Spin me or Move onto me, I immediately Attack you and then I am Defeated |
| retired | False | `three_seeker` | 3-Seeker | 0 | 3 | 3 | If you have 3, 6, or 9 Items, you Always Spin me next |
| retired | False | `triclops` | Triclops | 5 | 7 | 4 | If I have 3 HP, I am Defeated. If I would be Defeated in any other way, I instead lose 2 HP and Flee. |
| todo | False | `gargoyle` | Gargoyle | 2 | 4 | 5 | I petrify your highest Attack item until you Spin again. |
| todo | False | `hornet_swarm` | Hornet Swarm | 1 | 3 | 2 | I Attack twice. |
| todo | False | `mimic` | Mimic | 1 | 6 | 5 | If I go down before I Attack, you gain an Item. |
| todo | True | `phoenix` | Phoenix | -1 | 4 | 5 | If I am Defeated before I Attack, add a Phoenix Egg to the Dungeon Deck. |
| todo | False | `plague_doctor` | Plague Doctor | 4 | 3 | 1 | On each Spin, I give all You and all Monsters 1 Poison. |

## Stat snapshot (live + visible)

- HP bases: n=61, min=1, max=15, mean=5.16
- ATK bases: n=60, min=0, max=12, mean=3.92
- Tier mix: {1: 22, 3: 17, 2: 22}
