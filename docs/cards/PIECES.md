# Card pieces

Which pieces each card has, and which it still needs. Written by
`tools/qa/card_pieces.py`; do not edit by hand. Run it again after adding art, sound,
text, a journal entry or a test.

**139 cards are in play. 21 of them have every piece.**

| Missing piece | Cards in play without it |
|---|---|
| A picture of any kind | 1 |
| Card text | 0 |
| A sound | 9 |
| A journal entry | 67 |
| A test that names the card | 39 |
| A rule in the play-test bot | 110 |

How to read the columns:

- **Picture**: "yes" is the card's own art. "icon only" is a stock icon standing in.
  "MISSING" shows the "?" stand-in tile in the game.
- **Movement** (monsters): how many idle frames and attack frames exist.
- **Sound**: the card's own sound when it is used (items) or acts (monsters).
- **Card text**: "plain" means the card has no ability on purpose.
- **Test**: how many self-tests name the card. "says/does" means the card also has an
  expected result in `data/card-expectations.json`.
- **State**: "in play" can turn up in a run today. "off" is finished but switched off.
  "not built" is planned.

## Monsters

| Card | Rank | State | Picture | Movement | Sound | Card text | Journal | Test | Bot | Still needs |
|---|---|---|---|---|---|---|---|---|---|---|
| Almighty Worm | Boss | in play | yes | idle 4, attack 6 | yes | yes | none | 1 test | no | journal, bot |
| Amalgam | Boss | in play | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Anvil | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | no | bot |
| Bandit | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 7 tests | yes | nothing |
| Beggar | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | none | no | test, bot |
| Berserker | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | yes | nothing |
| Bodyguard | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Bushido | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Cleric | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Clockwork Knight | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | none | no | test, bot |
| Collector | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Commander | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Cultist | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Damsel In Distress | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Death Bell | Boss | in play | yes | idle 4, attack 6 | yes | yes | none | none | no | journal, test, bot |
| Dire Wolf | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | none | yes | test |
| Dragon | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | 6 tests | yes | nothing |
| Druid | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Eel | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | yes | journal |
| Fairy | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Fungal Colony | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Gelatinous Cube | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | none | no | test, bot |
| Glass Asp | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | 4 tests | no | journal, bot |
| Goblin | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 25 tests | yes | nothing |
| Golem | Minion | in play | yes | idle 4, attack 4 | none | plain | yes | 2 tests | yes | sound |
| Harpy | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | no | bot |
| Hired Hand | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Huntsman | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Hydra | Elite | in play | yes | idle 4, attack 6 | yes | yes | none | 3 tests | no | journal, bot |
| Imp | Minion | in play | yes | idle 4, attack 5 | none | yes | none | 4 tests | no | sound, journal, bot |
| Juggernaut | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | no | bot |
| Leech League | Boss | in play | yes | idle 4, attack 5 | none | yes | yes | 1 test | no | sound, bot |
| Lich | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | no | bot |
| Lurker | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Magicat | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Martyr | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Merchant | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | none | no | test, bot |
| Minotaur | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Mouse | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Needleback | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Ogre | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 14 tests | yes | nothing |
| Oligarch | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Phantom | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 3 tests | no | journal, bot |
| Phoenix Egg | Boss | in play | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Poison Frog | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Prism | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Quicksand Crab | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Rust Bucket | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Sandbag | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Shambling Mound | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Shark | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Skeleton | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | yes | nothing |
| Slime Boss | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | none | yes | test |
| Snitch | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Spider Queen | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Trapper | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Twins | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Tyrant | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Vampire | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | none | yes | test |
| Wick | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | none | no | test, bot |
| Wizard | Minion | in play | yes | idle 4, no attack | none | plain | yes | 4 tests | no | sound, bot |
| Wraith | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | none | no | test, bot |
| Zombie | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| B.R.I.C.K. | Elite | off | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Basilisk | Boss | off | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Bear Trap | Token | off | yes | no idle, no attack | yes | yes | none | 5 tests | no | idle, bot |
| Speed Demon | Boss | off | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Gargoyle | Elite | not built | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Hornet Swarm | Minion | not built | yes | idle 4, attack 5 | yes | yes | yes | none | yes | test |
| Mimic | Elite | not built | yes | idle 4, attack 5 | yes | yes | yes | none | yes | test |
| Phoenix | Boss | not built | yes | idle 4, attack 5 | yes | yes | none | none | no | journal, test, bot |
| Plague Doctor | Elite | not built | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Scorpion | Minion | not built | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |
| Shadow Puppet | Minion | not built | yes | idle 4, attack 4 | yes | yes | none | none | no | journal, test, bot |

## Items

| Card | Rank | State | Picture | Sound | Card text | Journal | Test | Bot | Still needs |
|---|---|---|---|---|---|---|---|---|---|
| Abacus | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Ale Flagon | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Arrow Head | Uncommon | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Bag Of Holding | Uncommon | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Bag Of Marbles | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Ball & Chain | Common | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Blood Chalice | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Blood Pact | Token | in play | yes | yes | yes | none | none | no | test, bot |
| Bloody Wraps | Common | in play | yes | yes | yes | yes | none | no | test, bot |
| Breastplate | Rare | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Buckler | Common | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Captain's Wheel | Common | in play | yes | none | yes | none | 2 tests | no | sound, journal, bot |
| Catapult | Uncommon | in play | yes | yes | yes | none | 4 tests | no | journal, bot |
| Chain | Common | in play | yes | yes | yes | yes | none | no | test, bot |
| Chakram | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Chaos Stone | Uncommon | in play | yes | yes | yes | yes | none | no | test, bot |
| Cleaver | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Crossbow | Uncommon | in play | yes | yes | yes | yes | 6 tests | yes | nothing |
| Crowbar | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Cursed Scroll | Common | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Echo Bell | Rare | in play | yes | yes | yes | yes | none | no | test, bot |
| Fairy In A Bottle | Token | in play | MISSING | yes | yes | none | 2 tests | no | picture, bot |
| Fan Knives | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Fangs | Uncommon | in play | yes | yes | yes | yes | 5 tests | yes | nothing |
| Flying Saucer | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Grandpa's Lantern | Rare | in play | yes | none | yes | none | 6 tests | no | sound, journal, bot |
| Grappling Hook | Common | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Great Axe | Uncommon | in play | yes | yes | yes | yes | 1 test | no | bot |
| Grief Jar | Uncommon | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Grimoire | Uncommon | in play | yes | yes | yes | yes | 1 test | no | bot |
| Hammock | Common | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Helmet | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Hex | Uncommon | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Kiss Of Death | Uncommon | in play | yes | none | yes | none | 1 test | no | sound, journal, bot |
| Knucklers | Common | in play | yes | yes | yes | yes | none | no | test, bot |
| Lantern | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Left Bracer | Common | in play | yes | yes | yes | yes | 1 test | no | bot |
| Longbow | Uncommon | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Love Potion | Uncommon | in play | yes | none | yes | none | 3 tests | no | sound, journal, bot |
| Lucky Nickel | Uncommon | in play | yes | yes | yes | none | 4 tests | no | journal, bot |
| Marble | Token | in play | yes | yes | yes | none | 4 tests | no | bot |
| Medallion | Common | in play | yes | yes | yes | yes | none | yes | test |
| Miasma | Rare | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Mirror Shard | Uncommon | in play | yes | yes | yes | yes | none | no | test, bot |
| Napalm | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Net | Common | in play | yes | yes | yes | yes | 12 tests | yes | nothing |
| Orb | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Pacemaker | Uncommon | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Paci-Fist | Uncommon | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Padlock | Rare | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Pocketwatch | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Poison Flask | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Polymorph | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Quiet Bell | Uncommon | in play | yes | yes | yes | yes | none | no | test, bot |
| Recycler | Uncommon | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Right Bracer | Common | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Rust | Token | in play | yes | yes | yes | none | 2 tests | no | bot |
| Sai | Common | in play | yes | yes | yes | yes | 11 tests | yes | nothing |
| Scythe | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Shield | Common | in play | yes | yes | yes | yes | 19 tests | yes | nothing |
| Shuriken | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Signpost | Common | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Sledgehammer | Rare | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Sling | Common | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Spider Egg | Token | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Spiked Flail | Rare | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Spiked Shield | Common | in play | yes | yes | yes | yes | none | no | test, bot |
| Spinning Top | Common | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Stone Wall | Rare | in play | yes | yes | yes | none | none | yes | journal, test |
| Tesla Coil | Common | in play | yes | yes | yes | none | 5 tests | no | journal, bot |
| The Boot | Common | in play | yes | yes | yes | yes | 4 tests | yes | nothing |
| Throwing Knife | Common | in play | yes | yes | yes | yes | 6 tests | yes | nothing |
| Toll | Token | in play | yes | yes | yes | none | 1 test | no | bot |
| Venom Veins | Uncommon | in play | yes | none | yes | none | 2 tests | no | sound, journal, bot |
| Victory Flask | Uncommon | in play | yes | yes | yes | yes | none | yes | test |
| Wastebasket | Common | in play | yes | yes | yes | none | none | no | journal, test, bot |
| Boomerang | Common | off | yes | yes | yes | none | 1 test | no | journal, bot |
| Danger Magnet | Uncommon | off | yes | yes | yes | yes | 1 test | no | bot |
| Exhaustion | Token | off | yes | yes | yes | none | 2 tests | no | bot |
| Revival Potion | Rare | not built | yes | yes | yes | yes | 2 tests | no | bot |
| Smoke Bomb | Uncommon | not built | yes | yes | yes | yes | 6 tests | no | bot |
| Swift Sneaks | Uncommon | not built | yes | yes | yes | none | 3 tests | no | journal, bot |
