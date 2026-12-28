extends RefCounted
## Ctrl+F9 Review Reel — Grandpa's Will unlock explainers (cabin, map, return home).
## Dev only. Loaded by review_reel.gd; never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "will_doc_cabin",
		"title": "Cabin: Grandpa's Will",
		"look": "The Will cover parchment (not the ledger folio): paragraphs 3–4 explain beating monsters and bringing new finds home to fill the Will, and gold seals opening places — not filling a 5-item cabinet or pulling a lever. R opens the cover again.",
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
		"look": "The way-down arch is shut (no swirl). Its real hover tip says Locked / fill Grandpa's Will to open Crystal Cavern — never a cabinet quota or a lever. R re-locks and re-hovers.",
		"scene": "rest",
		"areas": ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"],
		"here": 0,
		## No floor haul — locked-arch focus matches a clean Will-on rest (no cabinet chip, no loot shelf).
		"items": [],
		"locked_next": true,
		"after": [
			{"do": "lock_next_arch"},
		],
		"replay": [
			{"do": "lock_next_arch"},
		],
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
		"id": "will_return_hall",
		"title": "Return Home: Will Hall Board",
		"look": "Back at the Will Hall after a haul. The board is a rarity collection (Commons / Uncommons / Rares), not five lights and a lever. R plays a Will shelf burst: points from bringing a find home.",
		"scene": "will_hall",
		"replay": [
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"auto": true,
		"restage": false,
	},
	{
		"id": "will_return_mission",
		"title": "Return Home: Continue Mission",
		"look": "Nib's Front Room talk bar is open with the Will continue-mission line (Grandpa's Will, not the trophy cabinet). He points at the wall map. R opens the talk bar again.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "show_return_mission"},
		],
		"replay": [
			{"do": "show_return_mission"},
		],
		"restage": true,
	},
]
