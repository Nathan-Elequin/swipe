extends RefCounted
## Ctrl+F9 Review Reel — Slice 1 overnight: Grandpa's Will arc + Lantern + Rest Will tags.
## Dev only. Loaded by review_reel.gd; never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "will_ledger_cabin",
		"title": "Cabin: Will Ledger",
		"look": "Front Room standing ledger. Read the three rows: points earned (and why, if a haul just landed), next seal naming the area, and the next unlock pair — not a 5-item cabinet or a lever.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "show_will_ledger"},
		],
		"replay": [
			{"do": "show_will_ledger"},
		],
		"restage": true,
	},
	{
		"id": "will_doc_cabin",
		"title": "Cabin: Grandpa's Will Cover",
		"look": "The Will cover parchment: paragraphs 3–4 explain beating monsters and bringing new finds home to fill the Will, and gold seals opening places — not filling a 5-item cabinet or pulling a lever. R opens the cover again.",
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
		"id": "will_map_abyss_lantern",
		"title": "Map: Shadow Abyss Lantern",
		"look": "Held map with the Shadow Abyss stamp. Hover it: the tip must say break for 3 Defeats now, or carry the Lantern unlit from Verdant Hollow to open Grandpa's Bellyvault — never a lever.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "open_map_abyss_lantern"},
		],
		"replay": [
			{"do": "open_map_abyss_lantern"},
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
		"id": "will_rest_tags",
		"title": "Rest: Rope vs Portal Will Tags",
		"look": "Rest floor haul with Will +N tags on unpaid finds. Hover the rope: climb-home Will total. Hover the open portal: soup/go-deeper skips those points. Lantern post (if shown) teaches break vs Bellyvault.",
		"scene": "rest",
		"areas": ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"],
		"here": 0,
		"items": ["sledgehammer", "healing_potion", "boot"],
		"will_tags": [
			{"id": "sledgehammer", "will_pts": 16, "will_mode": "full"},
			{"id": "healing_potion", "will_pts": 8, "will_mode": "full"},
			{"id": "boot", "will_pts": 0, "will_mode": "already"},
		],
		"will_haul_pts": 24,
		"locked_next": false,
		"after": [
			{"do": "rest_will_tags"},
		],
		"replay": [
			{"do": "rest_will_tags"},
		],
		"restage": true,
	},
	{
		"id": "will_return_hall",
		"title": "Homecoming: Will Tally Burst",
		"look": "Back at the Will Hall after a haul. The board is a rarity collection, not five lights and a lever. R plays a Will shelf burst: points from bringing a find home.",
		"scene": "will_hall",
		"replay": [
			{"do": "will_burst", "id": "sledgehammer", "pts": 16},
		],
		"auto": true,
		"restage": false,
	},
	{
		"id": "will_area_reveal",
		"title": "Homecoming: Area Unlock Reveal",
		"look": "Unlock reveal title must read as an inheritance beat (Grandpa's Will fills…), not 'The dungeon grows more dangerous'. Gold page says the area is open. Chest still summons cards.",
		"scene": "cabin",
		"room": "main",
		"after": [
			{"do": "will_area_reveal"},
		],
		"replay": [
			{"do": "will_area_reveal"},
		],
		"restage": true,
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
