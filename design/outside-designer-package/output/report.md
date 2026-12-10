# Spinheritance — outside design review

**Date:** 2026-12-10 · **Branch read:** `playtest/latest` · **Mode analysed:** Adventure / campaign (the friends' itch path). Challenge is called out separately in section 7.

**How I worked.** Read the package, then `data/catalog.json`, `data/campaign.json`, `data/runtime.json`, `data/keyword-defs.json`, the op tables and resolve path in `scripts/main.gd`, and `scripts/campaign_shell.gd`. Reused `design/idea-bank/`, `playtest/balance/` and `docs/catalog-audit/`. Ran my own throwaway coverage script over the 65 monster ids (78 copies) the build can actually deal. Nothing outside `design/outside-designer-package/output/` was changed.

**What I did not do.** I did not play the build, and I did not audit all of `main.gd`. Where a claim rests on catalog Flow text rather than code I read, it is marked *(flow text)*. Where I could not verify at all it is marked *(unverified)*.

---

## The short version

1. **The best thing in the game is not in the briefing.** Only unspent items in your hand bank (`main.gd:4373 _campaign_bank_from_hand`). Every item is both a tool and a trophy, and you cannot have both. That is the thief fantasy turned into a rule, and it is why the game is interesting.
2. **A full Block is a kill.** Under `one_encounter_then_gone` an owner who swings and deals 0 leaves exactly like one you slew, and killing pays nothing extra. So Block beats Attack as a class: one Shield removes 50% of dealt monster copies with no damage; a 3 Attack item removes 31%.
3. **There is no numeric difficulty ramp.** If you ate every first swing, a dungeon deals about 44 damage in Verdant Hollow and about 44 in Shadow Abyss. Depth is carried entirely by rules complexity. That may be intended; it should be a decision, not an accident.
4. **HP refills between dungeons** (`main.gd:5180 _prep_next_dungeon`), so HP at the end of a dungeon is worth nothing and Push costs only carry slots.
5. **Three Keep items break Carry-3.** Lantern, Chain and Lucky Nickel fit the three slots exactly and never run out.
6. **The docs have drifted.** Four monsters marked `todo` are being dealt. Spiked Flail has four different descriptions. The three free Moves per dungeon are not in the package at all.

The 22 proposed cards in `new-content.json` are aimed at points 2, 3 and the unused numbers in section 4.

---

## 1. What makes the game fun

### 1.1 Spend it or bank it

`_campaign_bank_from_hand` (`scripts/main.gd:4373`) walks the hotbar and banks what is still there. A cabinet needs five unique items of its pool (`campaign.json: cabinet_quota 5`). So in every fight the question is not only "can I survive" but "can I survive *without the Scythe I have not banked yet*."

This produces good, specific decisions:

- You hold a new Stone Wall (pool 5) and face Death Bell at 8 Attack. Spending it is safe. Eating 8 is death. Shield plus Net is two cards you have already banked. The game is asking which cards you are willing to lose.
- Unplayable cards (Hex, Pacemaker, Recycler) are free cabinet credit: they bank just by being carried.
- The true ending asks you to carry Grandpa's Lantern, unspent, through the final clear (`campaign_shell.gd:704 queue_tithe_ending_from_clear(state, lantern_held)`). That is the same rule used as a story beat. It is the smartest thing in the campaign layer.

The package README lists seven decision points and does not name this one. It should be the first.

### 1.2 The door

Take seats an owner *and* hands you their item. Pass costs one of three refusals (`REFUSALS_MAX := 3`, `main.gd:74`); after the third the rest auto-fill. The item is the bait and the monster is the price, and both are visible. Because loot tier matches owner tier, a gold-rim item always arrives with a Deadly. That is a clean greed test.

### 1.3 Cards read numbers you can see

The idea bank states the house rule well: one click, one verb, one live number. The roster mostly honours it, and the best cards are the ones where two visible numbers cross:

- **The Boot** — their HP under yours. It weakens as you bleed: it answers 58% of dealt copies at 6 HP, 33% at 4 HP, 21% at 3 HP.
- **Sledgehammer** — Attack 6 or more (24% of copies). The scarier they are, the easier.
- **Scythe** — HP equal to yours (19% at full HP), and the number moves both ways.
- **Dire Wolf** — his Attack is your HP. Being hurt makes him gentler. Medallion and Bloody Wraps then pay you for the same wound.
- **Eel** — takes damage equal to Block you gain. A Shield kills it. The best "the wrong tool is the right tool" card in the first pool.

### 1.4 The wheel is a board

Neighbors, Across and collapse make position matter with almost no rules text. Commander's +2, Bodyguard's intercept, Prism's refraction, Crossbow, Longbow and Pocketwatch all read the same six seats. The three free Moves per dungeon (`ADVENTURE_MOVES := 3`, `main.gd:82`) are a quiet, excellent lever — they let you slide off a bad Spin — and they are **not mentioned anywhere in README or RULES**.

### 1.5 Owners that change what "safe" means

Amalgam (doubles after every item), Bushido (swaps HP and Attack after every item), Harpy (swings after every item) and Almighty Worm (feed it cards) each make "use more items" the wrong answer in a different way. Tyrant gives you an item and throws you out. Collector bags every other owner you Defeat. These are memorable because each one rewrites the turn rather than adding a number.

### 1.6 Tone

"Owners" who speak in first person about their loot, Nib as a proud and annoyed fence, a trophy cabinet as the progress bar. It is coherent and it is cheerful. Hired Hand taking a bribe to punch his neighbor is the house style in one card.

---

## 2. What would improve it — prioritised

| # | Change | Why | Cost |
|---|---|---|---|
| 1 | **Give killing a payoff, or give leaving alive a cost.** | Section 5.1. Block is a kill today; Attack items that only hit the facing owner are the weakest class in the game. | Rule change *or* content. Content route: Mule, Snitch, Crowbar, Cleaver, Pitchfork in `new-content.json`. Rule route: discussion question 1. |
| 2 | **Decide whether HP should carry between dungeons.** | Section 6.3. Full heal on Push makes late-dungeon HP free and Push nearly costless. | One line in `_prep_next_dungeon`, large feel change. Question 3. |
| 3 | **Look at the three-Keep carry.** | Section 5.3. Lantern + Chain + Nickel is a perpetual kit that fits Carry-3 exactly. | Number tweaks, or a rule that carried Keep items return "tired". Question 4. |
| 4 | **Choose a difficulty curve on purpose.** | Section 5.2. Raw incoming damage is flat from biome 1 to Endless. | Mix numbers in `campaign.json` or a per-biome stat nudge. Question 2. |
| 5 | **Reconcile `status` with what is dealt.** | Section 3.1. Hornet Swarm, Mimic, Gargoyle and Plague Doctor are `todo` and live in play. | Data hygiene. |
| 6 | **Fix card text that disagrees with code.** | Section 3.2. Spiked Flail, Lantern, Lich, Needleback, Fairy, Catapult. Players read Flow-derived text; so do agents. | Data hygiene. |
| 7 | **Tell the player the bank rule and the Move bank.** | They are the two best systems and neither is surfaced in the docs I was given. If the game teaches them, good; if not, it should. | Tutorial / Nib line (Jam's copy). |
| 8 | **Give biomes an identity.** | Section 3.4. Monsters from every opened pool mix into every biome, so "Ashen Crypt" is a tier mix and a backdrop. | Design call. Question 6. |
| 9 | **Use the numbers nobody reads.** | Section 4. Wheel count, Moves left, the Dungeon Deck, overkill, player Poison, dungeons cleared. | The 22 cards. |
| 10 | **Give the Lantern a cost.** | Section 5.4. Defeat any three is 30% of a dungeon for one card. | Question 5. |

---

## 3. Strange, inconsistent or confusing

### 3.1 `status: todo` does not mean "not in the game"

`_fill_pools` (`main.gd:6143`) and `_campaign_card_base_ok` (`main.gd:4287`) drop only `retired` and `hold`. `data/runtime.json` lists `hornet_swarm`, `mimic`, `gargoyle`, `plague_doctor`, `smoke_bomb` and `healing_potion`. So four `todo` monsters are dealt in Adventure. `MONSTERS.md` and the export's "live" counts (61 monsters) exclude them; the real dealt set is **65 ids / 78 copies**. Every stat in the package is computed on the wrong roster, and so is the keyword-cap logic in `monster-shorthand.mdc`.

Plague Doctor is the sharpest case: Ability says "On each Spin, I give all You and all Monsters 1 Poison"; Flow (SP-28) says neighbors gain 2 Poison and heal 2 and Poison never activates while he lives. Those are two different monsters and one of them is being dealt.

### 3.2 Card text against code and against itself

| Card | Text A | Text B | What the code does |
|---|---|---|---|
| `spiked_flail` | Ability: "+2 Attack each time you lose any HP" | Ruling `flail_on_hp_loss`: "ATK 2 + 1 per HP-loss event". Notes: "Change to Base 0 ATK". Sim ASSUMPTIONS: "2 × events". | `out["n"] = 2 * hp_loss_events` (`main.gd:26978`). Ability is right; the ruling is stale. |
| `lantern` | Ability: "Heal 1, then increase this number by 1" | Flow: "Heal 2, cap 6" | `ITEM_OPS lantern n: 1`, then `_lantern_set_n(it, n + 1)` (`main.gd:14148`). Ability is right; Flow is stale. |
| `sledgehammer` | Ability: "6 or more Attack" | Idea bank and MECHANICS.md: "ATK 5+" | `>= 6` (`main.gd:26985`). |
| `lich` | Row: pool 5, 3 HP / 7 Attack | Flow: "Pool 3, tier 3, 3 HP, 6 Attack" | Row values *(not traced further)*. |
| `needleback` | Row: 4 / 4 | Flow: "ATK 3, HP 5" | Row values *(not traced further)*. |
| `fairy` | Row + Ability: 1 / 1, "My Neighbors Always have at least 1 HP" (locked 2026-11-06) | Ruling SP-23 (2026-10-25): 1 / 4, grants Fairy in a Bottle | Newest Saved text wins per the brief, so SP-23 is dead — but `fairy_in_a_bottle` is still a live token with no source. |
| `phoenix_egg` | Flow: hatches a 4 / 6 Phoenix | `phoenix` row: 4 / 5 | *(unverified)* |
| `catapult` | `mode_pool: all`, pool 2 | Flow and Notes: "Challenge only" | It is in `runtime.json`; if the mode gate is only in prose, it is dealt in Adventure. |
| `orb`, `spinning_top` | Rows: pool 3 | Notes: "Pool 4" and "Pool 1" | Rows. |
| `miasma` | Poison Flask marks 4 | Notes: "Flask is +5" | 4 (`ITEM_OPS poison_flask n: 4`). |
| `spider_queen` | Ruling `double_hit_spends_block`: she swings twice | Flow: "(Changed) Only attacks once" | *(unverified)*. The Paper Fight rubric still lists "Queen" as a two-swing collision. |
| Poison keyword | `keyword-defs.json`: "lose that much HP when you Spin **them**" | Miasma Flow: on the next Spin every poisoned monster pays "wherever they sit" | *(unverified)* — one of them misleads the player. |

None of these is a balance problem. Together they mean an agent or a new collaborator cannot trust the Flow field, which is the field `monster-shorthand.mdc` says is "the rule".

### 3.3 Things the package does not tell you

- **Three Moves per dungeon** (`ADVENTURE_MOVES := 3`). Captain's Wheel, Quicksand Crab, Imp and Bear Trap are unintelligible without it.
- **Undo exists** (`_on_undo`, `main.gd:13317`; ruling SP-03). In a game about reading numbers before committing, free Undo up to the next Spin changes how punishing a misread is. I could not tell from the docs how far it reaches.
- **HP resets to 6 on Push** (`_prep_next_dungeon`).
- **Hand limit is 50 in campaign** (`_hand_limit`, `main.gd:6196`), 10 in Challenge. Bandit ("+1 Attack per item you hold") has no ceiling in Adventure; at an opening hand of 6 plus his own item he is 3 HP / 7 Attack, tier 1.
- **Dead op kinds in code.** `ITEM_OPS` has `energy_drink: player_flee_keep` with no catalog row, and the resolver still handles `atk_wheel`, `atk_strong_neighbor`, `atk_2_kills`, `atk_7_items`, `heal_swap_keep`, `skip_swing`. These are free prototypes for future cards (Abacus is `atk_wheel`'s sibling).

### 3.4 Biomes are a mix and a painting

`rows_for_biome` (`campaign_shell.gd:259`, comment "Monsters from every opened pool mix into every opened biome (Nathan 2026-11-13)") means that once Crystal Cavern is open, Crystal monsters appear in Verdant. Items behave the same way. The only thing that distinguishes Ashen Crypt from Cinder Forge in play is the Weak / Tough / Deadly count (5/3/2 against 4/4/2). Meanwhile the cabinet credits the item's *pool*, not where you found it. A player can reasonably ask "why did my Cinder board fill while I was in the Hollow?" (OPEN_QUESTIONS #7 already suspects this.)

### 3.5 Tier 1 is not always weak

Weak-rank owners with first-swing Attack of 6 or more: Eel (6), Juggernaut (7), Twins (6), Sandbag (6), Bandit (7+ with a normal hand). Each has a rule that softens it — Eel dies to a Shield, Juggernaut hands you one, Sandbag runs if it would kill you — so this is design, not error. But Wizard is a textless 2 HP / 5 Attack in the first pool with two copies, and Dire Wolf (two copies, pool 1) deals your full HP if you hold no Block and cannot make 4 damage. The first biome's Weak owners average **3.56** Attack (copy-weighted, as faced at 6 HP); pool 4's average **2.2**.

### 3.6 Wording that will trip players

- **"Defeated" has three meanings.** The keyword definition is "Remove from Dungeon". Wick and Clockwork Knight count an owner who was fully Blocked and left as Defeated *(flow text)*. Banner copy distinguishes SLAIN / Escaped / nothing (ruling SP-14). Victory Flask counts "monsters Defeated". A player cannot tell whether Blocking a Goblin feeds the Flask.
- **"Flee"** is used for the player leaving (Flying Saucer), a monster staying while you leave (Commander, Mouse) and a forced exit (Tyrant). One word, three subjects.
- **Scythe's id is `measuring_tape`**, Paci-Fist's is `last_match`, Chaos Stone's is `mute_stone`, Captain's Wheel's is `shardplate`, Twins' is `hollow`, Tyrant's is `cowardly_king`. Harmless to players, expensive for anyone reading logs or the sim.
- **Counting Beads** — Ability "(1), (2), (3), (4) or (5) Atk. Changes on Item use" — is the only attack whose number depends on how many *other* cards you have clicked this dungeon. With Sai (2↔4), Spiked Shield (Attack↔Block) and Shuriken (direction) also flipping on every item use, a hand can hold four cards that all change when you click a fifth.

---

## 4. Underexplored mechanics

The coverage matrix in `report.html` shows every live card against every verb. The gaps:

| Number or verb the game already shows | Live readers | Notes |
|---|---|---|
| **Monsters on the wheel** | none | `num_mobs` is a named variable in the catalog; Counting Beads was repurposed away from it. → Abacus, Ringmaster |
| **Moves left** | none (Quicksand Crab adds one) | Three per dungeon and nothing prices them. → Walking Stick, Gatekeeper, Jailer |
| **The Dungeon Deck / reserve of 4** | Trapper, Catapult, Phantom | Visible, and you cannot act on it. → Padlock, Bouncer |
| **Overkill / leftover Attack** | none | → Pitchfork |
| **Leftover Block** | Stone Wall; Chain reads held Block | |
| **Killing with Attack as a trigger** | Mimic (todo), Needleback, Poison Frog (both punish) | Nothing rewards it. → Crowbar, Cleaver, Snitch |
| **Letting them swing as a trigger** | Fungal Colony, Tyrant, Druid | → Snitch, Mule |
| **Player Poison** | Poison Frog, Glass Asp, Venom Veins | Three sources, no outlet. → Spittoon |
| **Across** | Longbow, Tesla Coil, Pocketwatch; Huntsman | One monster. → Parrot |
| **Exact numbers / parity** | Pacemaker, Twins, Scythe, Spinning Top | → Cleaver, Whittling Knife |
| **Voluntary Discard** | none (Worm and Hired Hand offer it on their terms) | Knucklers and Recycler want it. → Wastebasket |
| **Spin count, monster side** | Spider Queen (via Eggs), Berserker (random) | → Cuckoo Clock |
| **Defeat count** | Victory Flask; Wick and Collector shrink | → Vulture |
| **Dungeons cleared / the Push layer** | none | No card cares how deep you are. → Notched Belt |
| **Hoarding as a cost** | Bandit, Cursed Scroll | The bank rule is never the subject of a card. → Golden Idol |
| **Your HP as their HP** | Helmet and Scythe compare | → Doppelganger |
| **Editing enemy HP** | Ale Flagon, Love Potion, Napalm | → Whittling Knife |
| **Keep, monster side** | none live (Basilisk is on hold) | Left alone on purpose; see 5.3 |
| **Rerolls at the door** | none | Out of combat; left alone |

Verbs that are **well** covered and do not need more: hand tax (nine monsters take, eat, mark or transform your items), "last X" memory (Grimoire, Buckler, Mirror Shard, Blood Chalice, Echo Bell), Defeat checks (eleven items), on-Spin triggers (23 monsters).

---

## 5. Balance outliers, with evidence

Numbers are from my script over the 78 dealt copies, with formula monsters set to what you face at 6 HP and a normal hand (Dire Wolf 6 Attack, Slime Boss 10, Bandit 8, Anvil 7 / 6).

### 5.1 Block is a kill, so Attack is the weak class

| One card, used alone, at 6 HP | Dealt copies it fully answers |
|---|---|
| Shield (Block 4) — single swing, no pierce, Attack ≤ 4 | **39 / 78 = 50%** |
| The Boot — their HP under 6 | **45 / 78 = 58%** |
| Any 6 Block (Lucky Nickel high roll, Signpost, Stone Wall) | 59 / 78 = 76% |
| Stone Wall (Block 9) | 68 / 78 = 87% |
| A 3 Attack item (Throwing Knife) — kill before they swing | 24 / 78 = 31% |
| A 4 Attack item (Sai high, Crossbow) | 39 / 78 = 50% |
| A 6 Attack item (Arrow Head, and you Lose 2 HP) | 58 / 78 = 74% |
| Sledgehammer | 19 / 78 = 24% |
| Scythe | 15 / 78 = 19% |

A Shield and a 4 Attack item have the same coverage, but the Attack item also fails against Goblin, wakes Needleback and Poison Frog, bounces off Prism and Bodyguard, and feeds Amalgam and Bushido just the same. Mean dealt HP is higher than mean dealt Attack at every tier (Weak 3.45 HP / 3.42 Attack, Tough 5.46 / 4.14, Deadly 6.79 / 5.79), so it always costs more Attack to kill than Block to ignore.

The existing sim agrees without saying so: `block_wall_shield_breastplate_net_helmet` wins 100% against all fourteen focus monsters in `playtest/balance/heatmap_focus.md`, while three of the Attack-led tier-2 loadouts go 0% into Dragon. `ASSUMPTIONS.md` states the cause plainly ("any monster whose Attack you can fully Block is a free win").

Where Attack *is* good today: hitting someone you are **not** facing. Crossbow, Longbow, Great Axe, Poison Flask and Pocketwatch remove an owner without spending a Spin on them. That is a two-for-one. The weak cards are the facing-only attacks: Sai, Counting Beads, Bloody Wraps, Knucklers, Grimoire, Spiked Flail, Arrow Head.

### 5.2 Flat difficulty

Expected damage if you took every owner's first swing with no items, by the biome's Weak / Tough / Deadly mix:

| Biome | Mix | Fresh save (pools opened so far) | Veteran (all pools) |
|---|---|---|---|
| Verdant Hollow | 6 / 3 / 1 | 43.8 | 38.7 |
| Crystal Cavern | 5 / 3 / 2 | 44.8 | 41.1 |
| Ashen Crypt | 5 / 3 / 2 | 43.2 | 41.1 |
| Cinder Forge | 4 / 4 / 2 | 42.0 | 41.8 |
| Shadow Abyss | 4 / 3 / 3 | 43.5 | 43.5 |
| Endless | 1 / 7 / 2 | 44.0 | 44.0 |

A new player's first dungeon is, by raw numbers, as heavy as the last. The reason is that pool 1's Weak and Tough owners hit hard (Tough mean 5.14 Attack, the highest of any pool) and later pools trade Attack for rules. This is a rough measure — it ignores multi-swing, pierce and hand tax, which do climb — but it shows that the mix numbers in `campaign.json` are not doing the work their names suggest. Against that budget the player has 6 HP and roughly 16 items (6 opening + one per owner).

### 5.3 Keep snowballs and Carry-3

| Card | Per fight, forever | Note |
|---|---|---|
| `lantern` (pool 3, tier 3) | Heal 1, then 2, then 3… while still hurt | `main.gd:14148`. By the fourth use it out-heals most single swings. |
| `iron_chain` (pool 5, tier 1) | Attack = Block held, and you keep the Block | A tier 1 Keep that turns every Block card into Block + Attack. |
| `lucky_nickel` (pool 3, tier 2) | 2 Block, or 6 Block and Lose 2 HP (coin flip) | Feeds Chain every fight. |
| `throwing_knife` (pool 1, tier 1) | Attack 1 | Fine. |
| `swift_sneaks` (pool 2, tier 2) | Move 2, random | Fine; charges Captain's Wheel. |
| `bag_of_holding` (pool 4, tier 2) | Re-usable capture | *(flow text)* |

Carry-3 (`carry_limit.gd CARRY_MAX = 3`) was meant to make you choose. With Lantern, Chain and Nickel in hand there is no choice: those three are worth more than any three spent-on-use cards, they fill the limit exactly, and they bank at the end as well. The package asks (OPEN_QUESTIONS #5) whether Keep scaling is intentional snowball. Individually, yes. As a carried trio, it is a solved kit.

### 5.4 Grandpa's Lantern

Defeat any three, no condition, in a dungeon of ten. It replaces one of six opening cards on Verdant-origin runs. Even Lich only chips. It is a victory-lap item and that is a fine thing to give a player who finished Cinder — but it removes the Deadly and the two worst Toughs from the dungeon where the mix is already gentlest, and the true-ending rule (hold it unspent) is a much better use of the same object. As a combat card it has no tension; as a thing you must *not* use it has plenty.

### 5.5 Binary checks

- **Lich** (two copies, 3 HP / 7 Attack): only Defeat items chip him. Without one, you Block 7 (Signpost, Stone Wall, or two cards) or you take 7 and die. Attack items are blank. This is the purest "bring the key" owner.
- **Dire Wolf** (two copies, pool 1): no Block and no 4 damage means death from any HP. With a Shield, 2 damage.
- **Dragon**: 6 pierce is death at 6 HP unless you Defeat, kill or Net. The sim's 0% rows are all Dragon.
- **Amalgam** (6 / 5, pool 2): the intuitive play kills you. Shield gives 4 Block, then his Attack doubles to 10, and 10 − 4 = 6. The correct line at full HP is to use *nothing* and take 5, or Scythe (HP equal), or Quiet Bell. The Boot fails (6 is not under 6). At 5 HP or less with no Defeat tool he is lethal with no answer at all. He is a gold-rim owner and may be allowed to be this sharp, but he needs the loudest telegraph in the game.

The Defeat keys (OPEN_QUESTIONS #1) are *not* the problem I expected. Boot, Sledgehammer and Scythe together cover different owners and all three move with visible numbers; that is good design. The binary feeling comes from the four owners above, where the question is "do you hold the answer" rather than "can you make the number".

### 5.6 Smaller notes

- **Bandit** with a 50-card hand cap is unbounded; an Oligarch or Tyrant gift makes him worse. Tier 1.
- **Arrow Head** (6 Attack, Lose 2 HP) pays a third of your life to do what a Shield does free against half the roster.
- **Counting Beads** averages 3 and you cannot plan the number without counting clicks.
- **Medallion / Bloody Wraps** are strong exactly when you are near death, and HP refills on Push, so they are weakest at the start of each dungeon. Fine, but worth knowing.
- **Collector** (15 / 10) gives you a Bag of every other owner you Defeat *(flow text)*. That is a great deal of free material from a Deadly; I would watch what players do with it.

---

## 6. How decisions actually work, and where they collapse

### 6.1 At the door

*Live:* Take seats a known owner next to chosen neighbors and gives a known item; three Passes.
*Collapses when:* the item is a new unique. A "New!" badge (ruling SP-15) plus a cabinet at 4/5 makes Take automatic whatever the owner is. Passes are scarce enough (3 for 10 offers) that most of the dungeon is forced anyway. The real choice is **which three to refuse**, and Deadlies are the obvious three.

### 6.2 In the fight

*Live:* the bank rule (1.1), spend order against Harpy / Amalgam / Bushido, off-turn kills, Moves.
*Collapses when:*
- The owner is single-swing with Attack at or under your best Block. Click Block, click Done. Half the roster.
- You hold a legal Defeat key. Click it.
- You hold an already-banked duplicate. Spend that one first, always.

The interesting fights are the other 30–40%: multi-swing, pierce, item-reactive owners, and any fight where the only answer in hand is a card you have not banked.

### 6.3 At the end of a dungeon

Because HP resets, on the last one or two owners HP is free. The optimal line is to take every hit you can survive and keep every card. That is a fun realisation once; after that it is a routine. If HP carried over, the last fight would be the tensest instead of the slackest.

### 6.4 Bank or Push

*Live:* Push risks the hand you are carrying.
*Collapses because:* you keep at most three, HP refills, and the cabinet only wants uniques. If your three best cards are already banked (or are Keep cards), Push is free. If you are holding the fifth unique for a lever, Bank is forced. There is rarely a middle. Nothing in the roster rewards depth itself.

### 6.5 Which uniques to chase

Pools have 11–14 items and a cabinet needs 5. This is generous, which is right for a friends' build. It also means the player never has to bank a card they dislike. Golden Idol is proposed as the one trophy that hurts to carry.

---

## 7. Mode caveat — Adventure against Challenge and the sheet

Everything above is Adventure. The catalog still speaks an older language, and some of it is wrong for the mode friends play:

| Sheet / Challenge language still in the repo | Adventure reality |
|---|---|
| `STARTER_ITEM_COUNT := 4`; rulings `starters_player_place`, `starter_three_smoke`: four starters, always Smoke Bomb | Six from `starter_item_mix [3,2,1]`; `_campaign_grant_starter_six` (`main.gd:6636`) explicitly rejects `smoke_bomb` |
| `draft.choice: add_monster / bribe_monster` | Take / Pass at the gate |
| `wheel.slots: 8`, "Fill eight seats" in the Creative Bible | 6 on the wheel, 4 in reserve (`campaign.json deck`) |
| `draft.tier_odds 0.4 / 0.35 / 0.25` | Fixed per-biome mix from `compose()` |
| Hand cap 10 (`CHALLENGE_HAND`) | 50 (`HAND_MAX`) |
| 0 Moves | 3 Moves per dungeon |
| `tier_count_targets` (10 / 6 / 1 starters…) | Not used by the campaign deal |
| `playtest/balance` ladders (`pool1_mix_a` etc.) | Fixed monster lists with four-card loadouts; not a campaign dungeon |
| `monster-shorthand.mdc`: "Smoke Bomb — always one of the four opening items"; Pool 1 must teach Spin | Smoke Bomb is not granted in Adventure, so pool 1 has no Spin teacher there either |

Three consequences for anyone balancing from the docs:

1. **The sim is a Challenge-shaped instrument.** Four-card loadouts against one monster cannot see the bank rule, Carry-3, Moves, reserve refills or a 16-card dungeon. Its flags are still useful (Dragon, Dire Wolf); its win rates are not Adventure win rates.
2. **Walking Stick, Gatekeeper and Jailer are Adventure cards.** In Challenge there are no Moves; Walking Stick is Attack 1.
3. **Catapult** says Challenge-only in prose and `all` in data. Decide which.

---

## 8. The proposed cards

Twelve items and ten monsters in `new-content.json`, each with `design_intent`, `explores_mechanic`, `risks` and `interactions`. Rendered as cards in `report.html`. All ids were checked against all 148 catalog rows (including retired) and all 100 idea-bank lines; two entries build on bank ideas and say so (Notched Belt on #49, Vulture on #80).

| Pool | Items | Monsters |
|---|---|---|
| 1 Verdant | Abacus | Mule |
| 2 Crystal | Whittling Knife, Notched Belt | Snitch, Gatekeeper, Doppelganger |
| 3 Ashen | Cleaver, Pitchfork | Cuckoo Clock, Vulture |
| 4 Cinder | Crowbar, Spittoon, Golden Idol | Bouncer |
| 5 Abyss | Hammock, Wastebasket, Walking Stick, Padlock | Parrot, Ringmaster, Jailer |

Pools are suggestions. `monster-shorthand.mdc` says Cursor places cards; several of these would displace something.

**If only five ship**, I would pick, in order: **Mule** (teaches that Block is not a kill, in pool 1, with one sentence), **Crowbar** (first reward for a kill), **Golden Idol** (the bank rule as a card), **Padlock** (first real use of the visible reserve), **Cuckoo Clock** (a timer anyone can read).

**Cards I am least sure of:** Notched Belt (Endless growth), Walking Stick (7 Attack at full Moves is a lot), Jailer (depends entirely on which Flee reading Nathan wants), Vulture (rewards not killing, which cuts against priority 1).

**Art notes only:** every card needs a unique sprite per `unique-art.mdc`; one-line prompts are in each card's `notes`. Doppelganger asks for a grey copy of the player sprite, which may brush the no-recolor rule — flagging, not deciding.

---

## 9. What I would check next, with the build in hand

1. Player Poison pay timing, and whether Miasma really pays "wherever they sit".
2. Whether a fully Blocked owner counts for Victory Flask.
3. What exactly is lost on death (RULES.md's own listed gap).
4. How far Undo reaches, and whether it reaches past a coin flip (Lucky Nickel) or a Berserker roll.
5. Whether Lantern's grown number survives a Carry.
6. Whether Catapult appears in Adventure.
