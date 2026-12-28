extends RefCounted
## Ctrl+F9 Review Reel — Smooth Easing stops (loot flyers, Will tally, Rest soup/rope).
## Dev only. Appended after Will unlock by review_reel.gd when this file exists.
## Never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const AREAS := ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"]

const STOPS := [
	{
		"id": "smooth_loot_flyer",
		"title": "Loot flyer easing",
		"look": "Shield flies from the item deck into the hotbar on a weighty cubic arc. Land squash is soft, not a hard pop. Durations match the old deal.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["net", "sai", "helmet", "cleaver", "da_boot"],
		"hp": 10,
		"blk": 0,
		"after": [
			{"do": "reduce_motion", "on": false},
			{"do": "call", "fn": "_smooth_easing_review_loot_fly", "args": ["shield"], "wait": true},
		],
		"replay": [
			{"do": "reduce_motion", "on": false},
			{"do": "call", "fn": "_smooth_easing_review_loot_fly", "args": ["shield"], "wait": true},
		],
		"restage": true,
	},
	{
		"id": "smooth_will_tally",
		"title": "Will tally easing",
		"look": "Hall Will strip. Sledgehammer shelf burst — one +16 over the board; all four Will diamonds fill; Rares count ticks up by 1. R replays from a clean unbanked state. Cubic rise; impact timing unchanged.",
		"scene": "will_hall",
		"after": [
			{"do": "reduce_motion", "on": false},
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"replay": [
			{"do": "reduce_motion", "on": false},
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"auto": false,
		"restage": true,
	},
	{
		"id": "smooth_rest_soup_rope",
		"title": "Rest soup and rope easing",
		"look": "Rest opens with a soft fade. R cycles: room → Dragon hover → soup burst with cubic toss arcs into the Delve Score. Rope open fade on first show.",
		"tour_looks": [
			"Rest room open fade is sine-soft. R: hover the Dragon.",
			"Dragon pop-up. R: soup bursts — toss arcs and score sparks use smooth easing.",
			"Soup burst and score roll. R: back to the room at rest.",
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
		"after": [
			{"do": "reduce_motion", "on": false},
			{"do": "call", "fn": "_smooth_easing_review_rope_open_fade", "args": [], "wait": false},
			{"do": "wait", "sec": 0.35},
		],
		"replay": [
			{"do": "reduce_motion", "on": false},
			{"do": "rest_tour"},
		],
		"restage": false,
	},
	{
		"id": "smooth_reduce_motion",
		"title": "Reduce Motion",
		"look": "Reduce Motion is on. Loot deal snaps into the hotbar — no flight across the board. Leave the reel to restore saves.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["net", "sai", "helmet", "cleaver", "da_boot"],
		"hp": 10,
		"blk": 0,
		"after": [
			{"do": "reduce_motion", "on": true},
			{"do": "call", "fn": "_smooth_easing_review_loot_fly", "args": ["net"], "wait": true},
		],
		"replay": [
			{"do": "reduce_motion", "on": true},
			{"do": "call", "fn": "_smooth_easing_review_loot_fly", "args": ["net"], "wait": true},
		],
		"restage": true,
	},
]
