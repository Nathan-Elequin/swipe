extends RefCounted
## Ctrl+F9 Review Reel — Slice 7 feel stops (eye-flow, hover pop, Full-Block, Will glint).
## Dev only. Appended after Will unlock (and Causal Clarity if present) by review_reel.gd.
## Never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "slice7_dungeon_eye_flow",
		"title": "Dungeon start eye-flow",
		"look": "Wheel monsters are already seated. Opening six fan into the hotbar after a short settle beat. Watch the deal land left-to-right.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": [],
		"hp": 10,
		"blk": 0,
		"after": [
			{"do": "wait", "sec": 0.3},
			{"do": "call", "fn": "_slice7_review_deal_six", "args": [["shield", "sai", "net", "helmet", "cleaver", "da_boot"]], "wait": true},
		],
		"replay": [
			{"do": "wait", "sec": 0.3},
			{"do": "call", "fn": "_slice7_review_deal_six", "args": [["shield", "sai", "net", "helmet", "cleaver", "da_boot"]], "wait": true},
		],
		"restage": true,
	},
	{
		"id": "slice7_item_hover_pop",
		"title": "Item hover target pop",
		"look": "Hover Cleaver. Facing Goblin should pop brighter; other monsters soften. Leave the card — everyone returns to normal.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"monster_hp": 6,
		"hp": 10,
		"blk": 0,
		"after": [
			{"do": "call", "fn": "_slice7_review_hover_item", "args": ["cleaver"]},
		],
		"replay": [
			{"do": "call", "fn": "_slice7_review_hover_item", "args": ["cleaver"]},
			{"do": "wait", "sec": 0.8},
			{"do": "call", "fn": "_slice7_review_unhover", "args": []},
		],
		"restage": true,
	},
	{
		"id": "slice7_full_block_hover",
		"title": "Full-Block hover",
		"look": "Hover Shield with Block 0 against Goblin Attack 3. The Block pip shows an ice shatter highlight and a soft chime. Nothing spends; game state stays put.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["shield", "sai", "net", "helmet", "cleaver", "da_boot"],
		"blk": 0,
		"monster_hp": 1,
		"hp": 10,
		"after": [
			{"do": "call", "fn": "_slice7_review_hover_item", "args": ["shield"]},
		],
		"replay": [
			{"do": "call", "fn": "_slice7_review_hover_item", "args": ["shield"]},
			{"do": "wait", "sec": 0.9},
			{"do": "call", "fn": "_slice7_review_unhover", "args": []},
		],
		"restage": true,
	},
	{
		"id": "slice7_rare_spend_will_glint",
		"title": "Rare spend vs Will save glint",
		"look": "Sledgehammer (Rare) and Shield wear a warm wax-seal glint. Use Sledgehammer — hear the weightier sacrifice beat. Glint stays on unpaid finds.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["sledgehammer", "shield", "net", "sai", "helmet", "da_boot"],
		"monster_hp": 1,
		"hp": 10,
		"blk": 2,
		"after": [
			{"do": "call", "fn": "_slice7_review_will_glint", "args": []},
		],
		"replay": [
			{"do": "call", "fn": "_slice7_review_will_glint", "args": []},
			{"do": "use_item", "id": "sledgehammer"},
		],
		"restage": true,
	},
]
