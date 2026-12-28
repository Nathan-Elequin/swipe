extends RefCounted
## Ctrl+F9 Review Reel — Grandpa's Will unlock explainers (cabin, map, return home).
## Dev only. Loaded by review_reel.gd; never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "will_doc_cabin",
		"title": "Cabin: Grandpa's Will",
		"look": "The Will parchment: paragraphs 3–4 explain beating monsters and bringing new finds home to fill the Will, and gold seals opening places — not filling a 5-item cabinet or pulling a lever. R opens it again.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "open_will"},
		],
		"replay": [
			{"do": "open_will"},
		],
		"restage": true,
	},
	{
		"id": "will_locked_arch",
		"title": "Rest: Locked Way Down",
		"look": "Hover the locked arch below. The tip should say Grandpa's Will opens the next area when you fill it, and that bringing new items home fills it faster — never a cabinet quota or a lever.",
		"scene": "rest",
		"areas": ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"],
		"here": 0,
		"items": ["boot", "net", "shield"],
		"after": [
			{"do": "lock_next_arch"},
		],
		"replay": [],
		"restage": true,
	},
	{
		"id": "will_map_locked",
		"title": "Map: Locked Crystal Cavern",
		"look": "Grandpa's Map with only Verdant open. Crystal Cavern stays locked. Hover Endless if sealed: it should say it opens when you clear the Shadow Abyss, not when you pull a lever.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "open_map_locked"},
		],
		"replay": [
			{"do": "open_map_locked"},
		],
		"restage": true,
	},
	{
		"id": "will_return_home",
		"title": "Return Home: Will Hall",
		"look": "Back at the Will Hall after a haul. The board is a rarity collection (Commons / Uncommons / Rares), not five lights and a lever. R plays a Will shelf burst: points from bringing a find home.",
		"scene": "will_hall",
		"replay": [
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"auto": true,
		"restage": false,
	},
]
