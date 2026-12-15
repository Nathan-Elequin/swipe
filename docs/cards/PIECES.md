# Card pieces

Which pieces each card has, and which it still needs. Written by
`tools/qa/card_pieces.py`; do not edit by hand. Run it again after adding art, sound,
text, a journal entry or a test.

**139 cards are in play. 39 of them have every piece.**

| Missing piece | Cards in play without it |
|---|---|
| A picture of any kind | 1 |
| Card text | 0 |
| A sound | 9 |
| A journal entry | 67 |
| A test of what it should do (beyond being used once) | 35 |
| A rule in the play-test bot | 63 |

How to read the columns:

- **Picture**: "yes" is the card's own art. "icon only" is a stock icon standing in.
  "MISSING" shows the "?" stand-in tile in the game.
- **Movement** (monsters): how many idle frames and attack frames exist.
- **Sound**: the card's own sound when it is used (items) or acts (monsters).
- **Card text**: "plain" means the card has no ability on purpose.
- **Test**: every card in play is used or met once by the every-card tests. "says/does"
  means it also has an expected result in `data/card-expectations.json`; "N tests"
  means that many other self-tests name it; "use-once only" means neither.
- **State**: "in play" can turn up in a run today. "off" is finished but switched off.
  "not built" is planned.

## Monsters

| Card | Rank | State | Picture | Movement | Sound | Card text | Journal | Test | Bot | Still needs |
|---|---|---|---|---|---|---|---|---|---|---|
| Almighty Worm | Boss | in play | yes | idle 4, attack 6 | yes | yes | none | 1 test | no | journal, bot |
| Amalgam | Boss | in play | yes | idle 4, attack 5 | yes | yes | none | use-once only | yes | journal, expected result |
| Anvil | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | yes | nothing |
| Bandit | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Beggar | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Berserker | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | yes | nothing |
| Bodyguard | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | no | bot |
| Bushido | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | use-once only | yes | journal, expected result |
| Cleric | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Clockwork Knight | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | use-once only | no | expected result, bot |
| Collector | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Commander | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | yes | nothing |
| Cultist | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | yes | journal, expected result |
| Damsel In Distress | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Death Bell | Boss | in play | yes | idle 4, attack 6 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Dire Wolf | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Dragon | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | says/does | yes | nothing |
| Druid | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | use-once only | yes | journal, expected result |
| Eel | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | yes | journal |
| Fairy | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Fungal Colony | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Gelatinous Cube | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | use-once only | no | expected result, bot |
| Glass Asp | Elite | in play | yes | idle 4, attack 5 | yes | yes | none | 4 tests | yes | journal |
| Goblin | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Golem | Minion | in play | yes | idle 4, attack 4 | none | plain | yes | says/does | yes | sound |
| Harpy | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | yes | nothing |
| Hired Hand | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Huntsman | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | yes | journal |
| Hydra | Elite | in play | yes | idle 4, attack 6 | yes | yes | none | 5 tests | no | journal, bot |
| Imp | Minion | in play | yes | idle 4, attack 5 | none | yes | none | 4 tests | no | sound, journal, bot |
| Juggernaut | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | yes | nothing |
| Leech League | Boss | in play | yes | idle 4, attack 5 | none | yes | yes | 1 test | no | sound, bot |
| Lich | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | no | bot |
| Lurker | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Magicat | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Martyr | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Merchant | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Minotaur | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | yes | journal |
| Mouse | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | yes | journal |
| Needleback | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Ogre | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | says/does | yes | nothing |
| Oligarch | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Phantom | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 3 tests | no | journal, bot |
| Phoenix Egg | Boss | in play | yes | idle 4, attack 5 | yes | yes | none | 1 test | no | journal, bot |
| Poison Frog | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | yes | journal, expected result |
| Prism | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Quicksand Crab | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Rust Bucket | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Sandbag | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | use-once only | yes | journal, expected result |
| Shambling Mound | Minion | in play | yes | idle 4, attack 5 | yes | yes | none | 2 tests | yes | journal |
| Shark | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 2 tests | yes | journal |
| Skeleton | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | yes | nothing |
| Slime Boss | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | yes | expected result |
| Snitch | Minion | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | yes | journal |
| Spider Queen | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Trapper | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Twins | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Tyrant | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Vampire | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | use-once only | yes | expected result |
| Wick | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Wizard | Minion | in play | yes | idle 4, no attack | none | plain | yes | 4 tests | no | sound, bot |
| Wraith | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | yes | expected result |
| Zombie | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| B.R.I.C.K. | Elite | off | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Basilisk | Boss | off | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Bear Trap | Token | off | yes | no idle, no attack | yes | yes | none | 5 tests | no | idle, bot |
| Speed Demon | Boss | off | yes | idle 4, attack 4 | yes | yes | none | 2 tests | no | journal, bot |
| Gargoyle | Elite | not built | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Hornet Swarm | Minion | not built | yes | idle 4, attack 5 | yes | yes | yes | says/does | yes | nothing |
| Mimic | Elite | not built | yes | idle 4, attack 5 | yes | yes | yes | use-once only | yes | expected result |
| Phoenix | Boss | not built | yes | idle 4, attack 5 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Plague Doctor | Elite | not built | yes | idle 4, attack 5 | yes | yes | none | 1 test | yes | journal |
| Scorpion | Minion | not built | yes | idle 4, attack 4 | yes | yes | none | use-once only | no | journal, expected result, bot |
| Shadow Puppet | Minion | not built | yes | idle 4, attack 4 | yes | yes | none | use-once only | yes | journal, expected result |

## Items

| Card | Rank | State | Picture | Sound | Card text | Journal | Test | Bot | Still needs |
|---|---|---|---|---|---|---|---|---|---|
| Abacus | Common | in play | yes | yes | yes | none | 1 test | yes | journal |
| Ale Flagon | Common | in play | yes | yes | yes | none | 1 test | yes | journal |
| Arrow Head | Uncommon | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Bag Of Holding | Uncommon | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Bag Of Marbles | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Ball & Chain | Common | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Blood Chalice | Common | in play | yes | yes | yes | none | 1 test | yes | journal |
| Blood Pact | Token | in play | yes | yes | yes | none | says/does | yes | nothing |
| Bloody Wraps | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Breastplate | Rare | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Buckler | Common | in play | yes | yes | yes | none | use-once only | yes | journal, expected result |
| Captain's Wheel | Common | in play | yes | none | yes | none | 2 tests | no | sound, journal, bot |
| Catapult | Uncommon | in play | yes | yes | yes | none | 4 tests | no | journal, bot |
| Chain | Common | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Chakram | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Chaos Stone | Uncommon | in play | yes | yes | yes | yes | use-once only | no | expected result, bot |
| Cleaver | Uncommon | in play | yes | yes | yes | none | says/does | yes | journal |
| Crossbow | Uncommon | in play | yes | yes | yes | yes | 6 tests | yes | nothing |
| Crowbar | Common | in play | yes | yes | yes | none | 1 test | yes | journal |
| Cursed Scroll | Common | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Echo Bell | Rare | in play | yes | yes | yes | yes | use-once only | no | expected result, bot |
| Fairy In A Bottle | Token | in play | MISSING | yes | yes | none | says/does | no | picture, bot |
| Fan Knives | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Fangs | Uncommon | in play | yes | yes | yes | yes | 5 tests | yes | nothing |
| Flying Saucer | Uncommon | in play | yes | yes | yes | none | 1 test | yes | journal |
| Grandpa's Lantern | Rare | in play | yes | none | yes | none | 6 tests | no | sound, journal, bot |
| Grappling Hook | Common | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Great Axe | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Grief Jar | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Grimoire | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Hammock | Common | in play | yes | yes | yes | none | use-once only | yes | journal, expected result |
| Helmet | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Hex | Uncommon | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Kiss Of Death | Uncommon | in play | yes | none | yes | none | 1 test | no | sound, journal, bot |
| Knucklers | Common | in play | yes | yes | yes | yes | use-once only | no | expected result, bot |
| Lantern | Rare | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Left Bracer | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Longbow | Uncommon | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Love Potion | Uncommon | in play | yes | none | yes | none | 3 tests | no | sound, journal, bot |
| Lucky Nickel | Uncommon | in play | yes | yes | yes | none | 4 tests | yes | journal |
| Marble | Token | in play | yes | yes | yes | none | 4 tests | no | bot |
| Medallion | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Miasma | Rare | in play | yes | yes | yes | none | use-once only | yes | journal, expected result |
| Mirror Shard | Uncommon | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Napalm | Rare | in play | yes | yes | yes | none | 2 tests | yes | journal |
| Net | Common | in play | yes | yes | yes | yes | 12 tests | yes | nothing |
| Orb | Uncommon | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Pacemaker | Uncommon | in play | yes | yes | yes | none | use-once only | yes | journal, expected result |
| Paci-Fist | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Padlock | Rare | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Pocketwatch | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Poison Flask | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Polymorph | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Quiet Bell | Uncommon | in play | yes | yes | yes | yes | use-once only | no | expected result, bot |
| Recycler | Uncommon | in play | yes | yes | yes | none | use-once only | no | journal, expected result, bot |
| Right Bracer | Common | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Rust | Token | in play | yes | yes | yes | none | 2 tests | no | bot |
| Sai | Common | in play | yes | yes | yes | yes | 11 tests | yes | nothing |
| Scythe | Rare | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Shield | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Shuriken | Common | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Signpost | Common | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Sledgehammer | Rare | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Sling | Common | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Spider Egg | Token | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Spiked Flail | Rare | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Spiked Shield | Common | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Spinning Top | Common | in play | yes | yes | yes | none | 2 tests | yes | journal |
| Stone Wall | Rare | in play | yes | yes | yes | none | use-once only | yes | journal, expected result |
| Tesla Coil | Common | in play | yes | yes | yes | none | 5 tests | yes | journal |
| The Boot | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Throwing Knife | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Toll | Token | in play | yes | yes | yes | none | 1 test | no | bot |
| Venom Veins | Uncommon | in play | yes | none | yes | none | 2 tests | no | sound, journal, bot |
| Victory Flask | Uncommon | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Wastebasket | Common | in play | yes | yes | yes | none | use-once only | no | journal, expected result, bot |
| Boomerang | Common | off | yes | yes | yes | none | 1 test | no | journal, bot |
| Danger Magnet | Uncommon | off | yes | yes | yes | yes | 1 test | no | bot |
| Exhaustion | Token | off | yes | yes | yes | none | 2 tests | no | bot |
| Revival Potion | Rare | not built | yes | yes | yes | yes | 2 tests | yes | nothing |
| Smoke Bomb | Uncommon | not built | yes | yes | yes | yes | 6 tests | no | bot |
| Swift Sneaks | Uncommon | not built | yes | yes | yes | none | 3 tests | no | journal, bot |
