extends RefCounted
## F9 Review Reel playlist. A new wave only edits STOPS; the runner is review_reel.gd.
##
## Every stop:
##   id      short name, printed by the selftest
##   title   plain title on the caption bar
##   look    one or two plain sentences: what to look at, hover or click
##   scene   "fight" | "rest" | "will_hall" | "cabin" | "credits_hall" | "unlock_reveal" |
##           "biome_splash"
##   after   steps run once, right after the scene is staged
##   replay  steps run when R is pressed
##   auto    true = also run `replay` on arrival
##   restage true = R stages the scene afresh before `replay` (for FX that use the state up)
##
## scene "fight": monsters, face, items (real catalog ids), and optionally
##   hp, blk, monster_hp, delve (false = no dungeon behind the fight, so a kill deals no loot),
##   endless_floor, endless_best, goal_ring,
##   item_fields {item id: {field: value}}  (a value "@uid:<item id>" becomes that item's uid)
## scene "rest": areas (names in order), here (index of the area just cleared), items,
##   and optionally beaten (Bosses beaten this outing: their trophies), waiting (Bosses of
##   the next dungeon: their threat panels), score (the Dungeon Delve Score on the wall)
## scene "cabin": room = "main" (Front Room) | "hall" | "study" | "workshop" | "loft" |
##   "designed_with" (the Workshop, then the walk in through its Designed with Friends door)
##
## scene "unlock_reveal": the Unlock Reveal screen on a real notch of Grandpa's Will (two
##   items, two monsters). flipped = how many cards are already face up when the stop
##   opens (leave it out to watch the screen open from the start)
##
## scene "biome_splash": the Biome Entry Splash. sets = [{biome, monsters (six ids), seed
##   (optional: a fixed line-up; leave it out for a new one every time)}]; the stop opens
##   on the first set
##
## Steps ({"do": ...}):
##   use_item {id}            click the item for real; the first choice / first legal target is taken
##   call {fn, args, wait}    call a function on the main game; wait=true awaits it.
##                            args may hold "@face", "@face+1", "@face-1", "@uid:<item>", "@pos:<item>"
##   set_seat {seat, fields}  change a monster on the wheel (seat takes the same "@face" words)
##   set_item {id, fields}    change an item in the hand
##   hurt {n}                 the player really loses n HP (Block is skipped)
##   slash {ids}              each monster's cut-in, one after another
##   pick2 {items:[a, b]}     open a real Pick-2 over the fight with these two items
##   rail_hop                 Sprout hops one area along the compass rail (rest scene)
##   sign_cycle               the hanging sign shows the next area (rest scene)
##   rest_tour                the Rest Area's next state (rest scene): the mouse on the waiting
##                            Boss named by the stop's `hover`, then the soup bursting and adding
##                            `score_add` to the score, then the room at rest. `tour_looks` holds
##                            the caption of each state (at rest, hover, soup)
##   will_burst {id, pts}     Grandpa's Will bar: +pts launch, rising ticks, impact
##   splash_next              the Biome Entry Splash's next set (scene "biome_splash"), in a new line-up
##   reveal_click {n}         click the Unlock Reveal screen n times, each after the last has played
##   hover_credit {id}        show that card in the credits hall as if hovered
##   hover_spot {id}          hover a thing in the cabin room on screen (scene "cabin"):
##                            a hotspot name such as "Hatch", or "ReturnDoor" inside the hall
##   open_rules                 open the ? rules drawer on The basics (3 Laws card)
##   wait {sec}, refresh

const AREAS := ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"]

const STOPS := [
	{
		"id": "combat_overhaul",
		"title": "Combat Screen Overhaul",
		"look": "Two-row item bar: ice-blue Shield with Attack and Utility items. Combat Log starts collapsed; a single-line entry has no arrow. Floor number sits in the top-right plaque; Hide log [L] and ? clear the goal ring; no blue reroll counter by the deck.",
		"scene": "fight",
		"monsters": ["ogre", "goblin", "skeleton", "bandit", "wizard", "golem"],
		"face": "ogre",
		"items": ["shield", "sai", "net", "lantern", "throwing_knife", "helmet"],
		"monster_hp": 9,
		"endless_floor": 3,
		"endless_best": 5,
		"goal_ring": true,
		"after": [
			{"do": "use_item", "id": "throwing_knife"},
			{"do": "use_item", "id": "helmet"},
		],
		"replay": [],
		"restage": true,
	},
	{
		"id": "pick2_slabs",
		"title": "Pick-2 Relic Slabs",
		"look": "Two slabs side by side, right side up: rarity ribbon, title and framed art on top, full rules text, Pick button at the bottom, no stray star. The 12 o'clock monster keeps its nameplate, HP and Attack. R deals the pair again.",
		"scene": "fight",
		"monsters": ["bounty_hunter", "goblin", "ogre", "skeleton", "wizard", "golem"],
		"face": "bounty_hunter",
		"items": ["shield", "sai"],
		"after": [
			{"do": "pick2", "items": ["sledgehammer", "grief_jar"]},
		],
		"replay": [],
		"restage": true,
	},
	{
		"id": "poison_fx",
		"title": "Poison VFX & SFX",
		"look": "Monsters already carry Poison. R sends fresh Poison flying to the enemy and a neighbor, then the enemy's Poison ticks and it pops.",
		"scene": "fight",
		"monsters": ["golem", "fungal_colony", "wizard", "skeleton", "bandit", "ogre"],
		"face": "golem",
		"items": ["poison_flask", "miasma", "shield", "sai"],
		"monster_hp": 9,
		"delve": false,
		"after": [
			{"do": "call", "fn": "_add_monster_poison", "args": ["@face+1", 2, true]},
			{"do": "call", "fn": "_add_monster_poison", "args": ["@face-1", 1, true]},
			{"do": "refresh"},
		],
		"replay": [
			{"do": "set_seat", "seat": "@face", "fields": {"hp": 2, "hp_max": 2}},
			{"do": "refresh"},
			{"do": "call", "fn": "_add_monster_poison", "args": ["@face", 3, false, "@pos:poison_flask"]},
			{"do": "call", "fn": "_add_monster_poison", "args": ["@face+1", 2, false, "@pos:poison_flask"]},
			{"do": "wait", "sec": 1.2},
			{"do": "call", "fn": "_tick_facing_monster_poison", "args": [true], "wait": true},
		],
		"restage": true,
	},
	{
		"id": "blood_bank_swear_jar",
		"title": "Blood Bank & Swear Jar",
		"look": "R costs you 1 HP: Swear Jar jiggles, drops a coin and gains +2 Block; Blood Bank pulses as it banks the loss. After 4 presses, click Blood Bank to defeat the 3-HP enemy.",
		"scene": "fight",
		"monsters": ["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"face": "golem",
		"items": ["blood_bank", "grief_jar", "shield", "sai"],
		"monster_hp": 3,
		"delve": false,
		"replay": [
			{"do": "hurt", "n": 1},
		],
		"restage": false,
	},
	{
		"id": "frozen_infinite",
		"title": "Frozen Counters & Infinite Use",
		"look": "Spinning Top and Swear Jar are Frozen: clicking them does nothing, yet their counters still tick. R ticks them, then uses the Infinite Sai, which leaves an unused copy behind.",
		"scene": "fight",
		"monsters": ["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"face": "golem",
		"items": ["spinning_top", "grief_jar", "ouroboros_band", "sai", "shield"],
		"monster_hp": 20,
		"delve": false,
		"item_fields": {
			"spinning_top": {"petrified": true, "petrify_source": "freeze_ray", "spinning_top_n": 2},
			"grief_jar": {"petrified": true, "petrify_source": "freeze_ray"},
			"sai": {"infinite": true, "infinite_band_uid": "@uid:ouroboros_band"},
		},
		"replay": [
			{"do": "call", "fn": "_tick_spin_count_items", "args": []},
			{"do": "hurt", "n": 1},
			{"do": "refresh"},
			{"do": "wait", "sec": 0.9},
			{"do": "use_item", "id": "sai"},
		],
		"restage": true,
	},
	{
		"id": "rubber_vest_item_fx",
		"title": "Rubber Vest Bounce & Item VFX",
		"look": "R uses Rubber Vest: you Flee, the wheel Spins, and the next monster bounces off and hits itself. The Spin also fires Freeze Ray's beams. Click Homunculus or Throwing Knife for theirs.",
		"scene": "fight",
		"monsters": ["golem", "ogre", "wizard", "skeleton", "bandit", "goblin"],
		"face": "golem",
		"items": ["rubber_vest", "freeze_ray", "homunculus", "throwing_knife", "sai", "shield", "helmet"],
		"monster_hp": 9,
		"delve": false,
		"replay": [
			{"do": "use_item", "id": "rubber_vest"},
		],
		"restage": true,
	},
	{
		"id": "compass_rail",
		"title": "Compass Rail Run Tracker",
		"look": "Top-left of the rest room: the dark-oak and brass rail with the five area icons in a row. R makes Sprout hop from the area just cleared to the next one.",
		"scene": "rest",
		"areas": AREAS,
		"here": 0,
		"items": ["shield", "sledgehammer"],
		"replay": [
			{"do": "rail_hop"},
		],
		"auto": true,
		"restage": false,
	},
	{
		"id": "damsel_slash",
		"title": "Damsel in Distress Slash",
		"look": "Her 9-frame cut-in plays: gasp, hand to mouth, then a held peak before the slash out. R plays it again.",
		"scene": "fight",
		"monsters": ["damsel_in_distress", "goblin", "wizard", "ogre", "skeleton", "bandit"],
		"face": "damsel_in_distress",
		"items": ["shield", "sai"],
		"delve": false,
		"replay": [
			{"do": "slash", "ids": ["damsel_in_distress"]},
		],
		"auto": true,
		"restage": false,
	},
	{
		"id": "monster_slashes",
		"title": "Monster Slash Redesigns",
		"look": "Six cut-ins back to back, 6 frames each: Martyr, Fairy, Prism, Barkeep, Merchant, Trapper. R runs all six again.",
		"scene": "fight",
		"monsters": ["martyr", "fairy", "prism", "barkeep", "merchant", "kobold_trapper"],
		"face": "martyr",
		"items": ["shield", "sai"],
		"delve": false,
		"replay": [
			{"do": "slash", "ids": ["martyr", "fairy", "prism", "barkeep", "merchant", "kobold_trapper"]},
		],
		"auto": true,
		"restage": false,
	},
	{
		"id": "rest_area",
		"title": "Rest Area",
		"look": "The portal has a carved dark-oak doorframe and its area sign hangs from ceiling chains, clear of the Waiting list above it. R swaps the sign to the next area. Hover the pot and the ladder for their hanging signs.",
		"scene": "rest",
		"areas": AREAS,
		"here": 0,
		"items": ["shield", "sledgehammer", "net"],
		"replay": [
			{"do": "sign_cycle"},
		],
		"restage": false,
	},
	{
		"id": "rest_area_wall",
		"title": "Rest Area: Bosses, Trophy, Score",
		"look": "Red panels: Bosses still waiting, alive and moving. Top-left: the beaten Spider Queen is a bare shield. Hearts and Moves sit clear of the ladder. R: hover the Dragon.",
		"tour_looks": [
			"Red panels: Bosses still waiting, alive and moving. Top-left: the beaten Spider Queen is a bare shield. Hearts and Moves sit clear of the ladder. R: hover the Dragon.",
			"The mouse rests on the Dragon: its pop-up opens beside the panel, stays up and reads cleanly, clear of Grandpa's Will. R: the soup bursts.",
			"The soup bursts and gold sparks fly into the Dungeon Delve Score; its two numbers roll up only as they land. R: back to the room at rest.",
		],
		"scene": "rest",
		"areas": AREAS,
		"here": 1,
		"items": ["shield", "sledgehammer", "net", "throwing_knife"],
		"beaten": ["spider_queen"],
		"waiting": ["amalgam", "dragon"],
		"score": 6,
		"hover": "dragon",
		"score_add": 12,
		"replay": [
			{"do": "rest_tour"},
		],
		"restage": false,
	},
	## --- Wave 3 Batch 5: Biome Entry Splash ---
	{
		"id": "biome_entry_splash",
		"title": "Biome Entry Splash",
		"look": "An irregular horde of six pure black monsters faces Sprout: bosses loom large, minions are smaller, as on the wheel. R: next area. Space: next stop.",
		"scene": "biome_splash",
		"sets": [
			{"biome": "b2", "monsters": ["dragon", "mouse", "almighty_worm", "goblin", "vampire", "dire_wolf"]},
			{"biome": "b1", "monsters": ["goblin", "poison_frog", "ogre", "scorpion", "zombie", "wraith"]},
			{"biome": "b4", "monsters": ["bodyguard", "speed_demon", "eel", "needleback", "sandbag", "snitch"]},
			{"biome": "b3", "monsters": ["lich", "barkeep", "spider_queen", "oligarch", "plague_doctor", "quicksand_crab"]},
			{"biome": "b5", "monsters": ["harpy", "commander", "phoenix", "basilisk", "bandit", "imp"]},
		],
		"replay": [
			{"do": "splash_next"},
		],
		"restage": false,
	},
	{
		"id": "will_hall",
		"title": "Grandpa's Will Hall",
		"look": "The Will bar slides into the hall. R launches +16 from the shelf: ticks rise in pitch as the bar fills, then it lands with a burst of gold sparks and a shake.",
		"scene": "will_hall",
		"replay": [
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"auto": true,
		"restage": false,
	},
	## --- Wave 3 Batch 3: Unlock Reveal, four states in a row ---
	{
		"id": "unlock_reveal_summon",
		"title": "Unlock Reveal 1: Will bar and chest",
		"look": "The Will bar fills to the notch, a colour per area. Sparks run to the small chest and it brings out two card backs: rarity and small picture, rank and a breathing shape. R plays it again.",
		"scene": "unlock_reveal",
		"replay": [],
		"restage": true,
	},
	{
		"id": "unlock_reveal_item",
		"title": "Unlock Reveal 2: Item flip",
		"look": "The item's card back swirls, then turns over in sparkles into its real in-game card, and the Items counter ticks up. Hover the card for its usual pop-up. R plays the flip again.",
		"scene": "unlock_reveal",
		"flipped": 0,
		"replay": [
			{"do": "reveal_click", "n": 1},
		],
		"auto": true,
		"restage": true,
	},
	{
		"id": "unlock_reveal_monster",
		"title": "Unlock Reveal 3: Monster flip",
		"look": "One heavy hit and the monster steps forward into its idle. HP and Attack sit right under it, the numbers inside the heart and the burst. Hover it. R plays the flip again.",
		"scene": "unlock_reveal",
		"flipped": 1,
		"replay": [
			{"do": "reveal_click", "n": 1},
		],
		"auto": true,
		"restage": true,
	},
	{
		"id": "unlock_reveal_counters",
		"title": "Unlock Reveal 4: Counters and next area",
		"look": "The first pair is put away as small tiles by the counters, the second pair comes out and turns. Both counters tick up; the scroll's top line counts unlocks to the next area. R replays.",
		"scene": "unlock_reveal",
		"flipped": 2,
		"replay": [
			{"do": "reveal_click", "n": 3},
		],
		"auto": true,
		"restage": true,
	},
	{
		"id": "credits_hall",
		"title": "Designed with Friends Hall",
		"look": "Candlelit slate alcoves, flickering torches, two staggered rows of plinths: ITEMS left, MONSTERS right. Hover the full-color Fungal Colony with its \"by Logan\" placard, or press R for its card.",
		"scene": "credits_hall",
		"expect_credit": {"id": "fungal_colony", "plaque": "by Logan"},
		"replay": [
			{"do": "hover_credit", "id": "fungal_colony"},
		],
		"restage": false,
	},
	## --- Cabin Overhaul ---
	{
		"id": "cabin_front_room",
		"title": "Cabin: Front Room",
		"look": "The hearth glow breathes, dust drifts in the firelight and the firefly jar glows on the radio. The Will ledger stands by the fire. Both doors carry a name plaque under a swaying sign. R hovers the ledger.",
		"scene": "cabin",
		"room": "main",
		"replay": [
			{"do": "hover_spot", "id": "WillLedger"},
		],
		"restage": false,
	},
	{
		"id": "cabin_will_hall",
		"title": "Cabin: Will Hall",
		"look": "The Will Hall: the board with its count, the page dots, and Nib standing clear of the frame. The doorway back has a name plaque. R hovers the doorway: its label sits clear of the plaque.",
		"scene": "cabin",
		"room": "hall",
		"replay": [
			{"do": "hover_spot", "id": "BackDoor"},
		],
		"restage": false,
	},
	{
		"id": "cabin_workshop_doorway",
		"title": "Cabin: Workshop Doorway",
		"look": "The Designed with Friends sign hangs just under the pegboard, clear of it, over the lit door. The lamp sways; sawdust and a few sparks drift over the bench. R hovers the door: the label stays off the sign.",
		"scene": "cabin",
		"room": "workshop",
		"replay": [
			{"do": "hover_spot", "id": "CodesignerDoor"},
		],
		"restage": false,
	},
	{
		"id": "cabin_designed_with",
		"title": "Cabin: Designed with Friends Walk-in",
		"look": "From the Workshop the view walks in through the door and the candlelit hall comes up: rug, bench, plinths. R hovers the doorway on the left wall: its label sits above the sign, not on it.",
		"scene": "cabin",
		"room": "designed_with",
		"replay": [
			{"do": "hover_spot", "id": "ReturnDoor"},
		],
		"restage": false,
	},
	{
		"id": "cabin_loft",
		"title": "Cabin: Loft",
		"look": "Motes fall through the moonlight, the candle smokes, the cat breathes in its basket. Bottom left: the floor hatch glows inside a brass rim under a Workshop plaque with an arrow down. R hovers the hatch.",
		"scene": "cabin",
		"room": "loft",
		"replay": [
			{"do": "hover_spot", "id": "Hatch"},
		],
		"restage": false,
	},
]
