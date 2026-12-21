# Card pieces

Which pieces each card has, and which it still needs. Written by
`tools/qa/card_pieces.py`; do not edit by hand. Run it again after adding art, sound,
text, a journal entry or a test.

**164 cards are in play. 68 of them have every piece.**

| Missing piece | Cards in play without it |
|---|---|
| A picture of any kind | 0 |
| Card text | 0 |
| A sound | 9 |
| A journal entry | 19 |
| A test of what it should do (beyond being used once) | 16 |
| A rule in the play-test bot | 83 |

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
| Almighty Worm | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | 2 tests | no | bot |
| Amalgam | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | yes | nothing |
| Anvil | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | yes | nothing |
| Bandit | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Barkeep | Minion | in play | yes | idle 6, attack 4 | yes | yes | none | 1 test | yes | journal |
| Beggar | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Berserker | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | yes | nothing |
| Blood Diamond | Minion | in play | yes | no idle, attack 1 | yes | yes | none | 3 tests | no | idle, journal, bot |
| Bodyguard | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 5 tests | no | bot |
| Bounty Hunter | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Brainiac | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Bushido | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | use-once only | yes | expected result |
| Cleric | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | no | bot |
| Clockwork Knight | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | use-once only | no | expected result, bot |
| Cloud of Daggers | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Collector | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | no | bot |
| Commander | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 3 tests | yes | nothing |
| Cultist | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Damsel in Distress | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Death Bell | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | use-once only | no | expected result, bot |
| Dire Wolf | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Dragon | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | says/does | yes | nothing |
| Druid | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | yes | nothing |
| Eel | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Fairy | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Fungal Colony | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | no | bot |
| Gelatinous Cube | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Glass Asp | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | 5 tests | yes | nothing |
| Goblin | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | says/does | yes | nothing |
| Goblin Queen | Boss | in play | yes | idle 4, attack 4 | yes | yes | none | 3 tests | no | journal, bot |
| Golem | Minion | in play | yes | idle 4, attack 4 | none | plain | yes | says/does | yes | sound |
| Harpy | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 6 tests | yes | nothing |
| Hired Hand | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | no | bot |
| Huntsman | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Hydra | Boss | in play | yes | idle 4, attack 6 | yes | yes | yes | 6 tests | no | bot |
| Imp | Minion | in play | yes | idle 4, attack 5 | none | yes | yes | 7 tests | no | sound, bot |
| Juggernaut | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | yes | nothing |
| Junkie | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | 1 test | no | journal, bot |
| Leech League | Boss | in play | yes | idle 4, attack 5 | none | yes | yes | 1 test | no | sound, bot |
| Lich | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 5 tests | no | bot |
| Living Armor | Minion | in play | yes | no idle, attack 5 | yes | yes | none | says/does | no | idle, journal, bot |
| Lurker | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | no | bot |
| Magicat | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | use-once only | no | expected result, bot |
| Martyr | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | use-once only | no | expected result, bot |
| Merchant | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Minotaur | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Mouse | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Needleback | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | yes | nothing |
| Ogre | Elite | in play | yes | idle 4, attack 5 | yes | yes | yes | says/does | yes | nothing |
| Oligarch | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 5 tests | no | bot |
| Phantom | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | no | bot |
| Phoenix Egg | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Poison Frog | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Prism | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | no | bot |
| Quicksand Crab | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | no | bot |
| Rust Bucket | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Sandbag | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | yes | expected result |
| Scaredcrow | Elite | in play | yes | idle 4, attack 4 | yes | yes | none | says/does | yes | journal |
| Scorpion | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Shambling Mound | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | yes | nothing |
| Shark | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | yes | nothing |
| Skeleton | Minion | in play | yes | idle 4, attack 5 | yes | yes | yes | 18 tests | yes | nothing |
| Slime Boss | Boss | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Snitch | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | yes | nothing |
| Spider Queen | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 2 tests | no | bot |
| Trapper | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Twins | Minion | in play | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | yes | nothing |
| Tyrant | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Vampire | Boss | in play | yes | idle 4, attack 5 | yes | yes | yes | 3 tests | yes | nothing |
| Wick | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | use-once only | no | expected result, bot |
| Wizard | Minion | in play | yes | idle 4, attack 4 | none | plain | yes | 41 tests | no | sound, bot |
| Wraith | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 3 tests | yes | nothing |
| Zombie | Elite | in play | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | no | bot |
| B.R.I.C.K. | Elite | off | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Basilisk | Boss | off | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Bear Trap | Token | off | yes | no idle, no attack | yes | yes | yes | 5 tests | no | idle, bot |
| Speed Demon | Boss | off | yes | idle 4, attack 4 | yes | yes | yes | 4 tests | no | bot |
| Gargoyle | Elite | not built | yes | idle 4, attack 4 | yes | yes | yes | 2 tests | no | bot |
| Hornet Swarm | Minion | not built | yes | idle 4, attack 5 | yes | yes | yes | says/does | yes | nothing |
| Ice Queen | Minion | not built | yes | idle 4, attack 4 | yes | yes | yes | 1 test | no | bot |
| Mimic | Elite | not built | yes | idle 4, attack 5 | yes | yes | yes | use-once only | yes | expected result |
| Phoenix | Boss | not built | yes | idle 4, attack 5 | yes | yes | yes | 1 test | no | bot |
| Plague Doctor | Elite | not built | yes | idle 4, attack 5 | yes | yes | yes | 3 tests | yes | nothing |
| Shadow Puppet | Minion | not built | yes | idle 4, attack 4 | yes | yes | yes | use-once only | yes | expected result |

## Items

| Card | Rank | State | Picture | Sound | Card text | Journal | Test | Bot | Still needs |
|---|---|---|---|---|---|---|---|---|---|
| Abacus | Common | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Ale Flagon | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Anchor | Uncommon | in play | yes | yes | yes | none | says/does | no | journal, bot |
| Arrow Head | Uncommon | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Bag of Holding | Uncommon | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Bag of Marbles | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Ball & Chain | Common | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Blight Flight | Rare | in play | yes | yes | yes | none | 1 test | no | journal, bot |
| Blood Chalice | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Blood Pact | Token | in play | yes | yes | yes | none | says/does | yes | nothing |
| Bloody Wraps | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Bola | Common | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Boomerang | Common | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Bounty | Common | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Breastplate | Rare | in play | yes | yes | yes | yes | 6 tests | yes | nothing |
| Buckler | Common | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Captain's Wheel | Common | in play | yes | none | yes | yes | 2 tests | no | sound, bot |
| Catapult | Uncommon | in play | yes | yes | yes | yes | 5 tests | no | bot |
| Chain | Common | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Chakram | Uncommon | in play | yes | yes | yes | yes | 1 test | no | bot |
| Chaos Stone | Uncommon | in play | yes | yes | yes | yes | use-once only | no | expected result, bot |
| Cleaver | Uncommon | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Crossbow | Uncommon | in play | yes | yes | yes | yes | 8 tests | yes | nothing |
| Crowbar | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Cursed Scroll | Common | in play | yes | yes | yes | yes | 4 tests | yes | nothing |
| Echo Bell | Rare | in play | yes | yes | yes | yes | 4 tests | no | bot |
| Fairy in a Bottle | Token | in play | yes | yes | yes | none | says/does | no | bot |
| Fan Knives | Common | in play | yes | yes | yes | yes | 1 test | no | bot |
| Fangs | Uncommon | in play | yes | yes | yes | yes | 5 tests | yes | nothing |
| Flying Saucer | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Gelatinous Cube | Token | in play | yes | yes | yes | none | 2 tests | no | bot |
| Glass Cannon | Rare | in play | yes | yes | yes | none | says/does | no | journal, bot |
| Grandpa's Lantern | Rare | in play | yes | none | yes | yes | 11 tests | no | sound, bot |
| Grappling Hook | Common | in play | yes | yes | yes | yes | 4 tests | no | bot |
| Great Axe | Uncommon | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Grief Jar | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Grimoire | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Hammock | Common | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Helmet | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Hex | Common | in play | yes | yes | yes | yes | 5 tests | no | bot |
| Kiss of Death | Uncommon | in play | yes | none | yes | yes | 2 tests | no | sound, bot |
| Knucklers | Common | in play | yes | yes | yes | yes | 1 test | no | bot |
| Lantern | Rare | in play | yes | yes | yes | yes | 7 tests | yes | nothing |
| Left Bracer | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Lollipop | Common | in play | yes | yes | yes | none | says/does | yes | journal |
| Longbow | Uncommon | in play | yes | yes | yes | yes | 8 tests | yes | nothing |
| Love Potion | Uncommon | in play | yes | none | yes | yes | 3 tests | no | sound, bot |
| Lucky Nickel | Uncommon | in play | yes | yes | yes | yes | 7 tests | yes | nothing |
| Marble | Token | in play | yes | yes | yes | none | 9 tests | no | bot |
| Medallion | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Miasma | Rare | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Mirror Shard | Uncommon | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Napalm | Rare | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Net | Common | in play | yes | yes | yes | yes | 21 tests | yes | nothing |
| Ofuda | Uncommon | in play | yes | yes | yes | none | 5 tests | no | journal, bot |
| Orb | Uncommon | in play | yes | yes | yes | yes | 1 test | no | bot |
| Pacemaker | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Paci-Fist | Uncommon | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Padlock | Rare | in play | yes | yes | yes | yes | 1 test | no | bot |
| Pain Mail | Uncommon | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Pocketwatch | Rare | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Poison Flask | Uncommon | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Polymorph | Rare | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Quiet Bell | Uncommon | in play | yes | yes | yes | yes | 5 tests | no | bot |
| Recycler | Uncommon | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Right Bracer | Common | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Rust | Token | in play | yes | yes | yes | none | 5 tests | no | bot |
| Sai | Common | in play | yes | yes | yes | yes | 15 tests | yes | nothing |
| Scary Mask | Uncommon | in play | yes | yes | yes | none | says/does | no | journal, bot |
| Scythe | Rare | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Shield | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Shrapnel Gun | Rare | in play | yes | yes | yes | none | says/does | yes | journal |
| Shuriken | Common | in play | yes | yes | yes | yes | 1 test | no | bot |
| Signpost | Common | in play | yes | yes | yes | yes | 4 tests | no | bot |
| Sledgehammer | Rare | in play | yes | yes | yes | yes | 2 tests | yes | nothing |
| Sling | Common | in play | yes | yes | yes | yes | 2 tests | no | bot |
| Smoke Bomb | Common | in play | yes | yes | yes | yes | 5 tests | no | bot |
| Spider Egg | Token | in play | yes | yes | yes | yes | 3 tests | no | bot |
| Spiked Flail | Rare | in play | yes | yes | yes | yes | 4 tests | yes | nothing |
| Spiked Shield | Common | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Spinning Top | Common | in play | yes | yes | yes | yes | 3 tests | yes | nothing |
| Stone Wall | Rare | in play | yes | yes | yes | yes | 1 test | yes | nothing |
| Tesla Coil | Common | in play | yes | yes | yes | yes | 5 tests | yes | nothing |
| The Boot | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| The Boulder | Uncommon | in play | yes | yes | yes | none | 3 tests | no | journal, bot |
| Throwing Knife | Common | in play | yes | yes | yes | yes | says/does | yes | nothing |
| Venom Veins | Uncommon | in play | yes | none | yes | yes | says/does | no | sound, bot |
| Victory Flask | Uncommon | in play | yes | yes | yes | yes | use-once only | yes | expected result |
| Wand of Nope | Rare | in play | yes | yes | yes | none | 2 tests | no | journal, bot |
| Wastebasket | Common | in play | yes | yes | yes | yes | 1 test | no | bot |
| Wrecking Ball | Uncommon | in play | yes | yes | yes | none | says/does | yes | journal |
| Big Shard | Uncommon | off | yes | yes | yes | none | 1 test | no | journal, bot |
| Danger Magnet | Uncommon | off | yes | yes | yes | yes | 1 test | no | bot |
| Exhaustion | Token | off | yes | yes | yes | none | 6 tests | no | bot |
| Medium Shard | Common | off | yes | yes | yes | none | 1 test | no | journal, bot |
| Shrapnel Crossbow | Common | off | MISSING | none | yes | none | says/does | yes | picture, sound, journal |
| Shrapnel Longbow | Common | off | MISSING | none | yes | none | says/does | yes | picture, sound, journal |
| Small Shard | Common | off | yes | yes | yes | none | 1 test | no | journal, bot |
| Revival Potion | Rare | not built | yes | yes | yes | yes | 6 tests | yes | nothing |
| Swift Sneaks | Rare | not built | yes | yes | yes | yes | 3 tests | no | bot |
| Toll | Token | not built | yes | yes | yes | none | 3 tests | no | bot |
