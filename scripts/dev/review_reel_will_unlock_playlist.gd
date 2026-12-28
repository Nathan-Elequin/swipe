extends RefCounted
## Ctrl+F9 Review Reel — Slice 5 stuck helper, Slice 3 danger / Delve Again, then Will / Lantern.
## Dev only. Loaded by review_reel.gd; never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "slice5_silent_pulse",
		"title": "Slice 5: Silent pulse",
		"look": "Ready-to-Spin board: Spin gets a gentle silent pulse — no text. Reduce Motion uses a static warm tint instead. Space advances.",
		"scene": "fight",
		"monsters": ["mouse", "goblin", "dragon"],
		"face": "mouse",
		"items": ["shield", "sai"],
		"hp": 6,
		"blk": 0,
		"restage": true,
		"after": [
			{"do": "stuck_pulse"},
		],
		"replay": [
			{"do": "stuck_pulse"},
		],
	},
	{
		"id": "slice5_optin_hint",
		"title": "Slice 5: Opt-in tactical hint",
		"look": "Lethal board (1 HP vs Dragon). Quiet Nib lamp bottom-right — click it for one factual line. Hint stays hidden until you click (same as real play). No 'tier' in the line.",
		"scene": "fight",
		"monsters": ["dragon", "goblin", "mouse"],
		"face": "dragon",
		"items": ["shield", "sai"],
		"hp": 1,
		"blk": 0,
		"monster_hp": 6,
		"restage": true,
		"after": [
			{"do": "stuck_hint"},
		],
		"replay": [
			{"do": "stuck_hint"},
		],
	},
	{
		"id": "slice5_help_level",
		"title": "Slice 5: Settings Help Level",
		"look": "Video Settings → Preferences: Help Level cycles Full / Minimal / Off. Full in tutorial by default; Minimal after unless you chose. Off suppresses pulse and lamp.",
		"scene": "cabin",
		"room": "main",
		"restage": true,
		"after": [
			{"do": "stuck_settings"},
		],
		"replay": [
			{"do": "stuck_settings"},
		],
	},
	{
		"id": "slice3_wheel_danger",
		"title": "Slice 3: Wheel danger before Spin",
		"look": "Sprout at 1 HP, no Block. Dragon (6 Attack) shows a passive skull on the wheel before you Spin. Hover warnings still work. Look: crimson rim + blinking skull on the lethal Monster seat.",
		"scene": "fight",
		"monsters": ["dragon", "goblin", "mouse"],
		"face": "dragon",
		"items": ["shield", "sai"],
		"hp": 1,
		"blk": 0,
		"monster_hp": 6,
		"restage": true,
	},
	{
		"id": "slice3_lethal_take",
		"title": "Slice 3: Lethal Take badge, no confirm",
		"look": "Facing Dragon at 1 HP: Take glows with a lethal skull. Click Take once — it runs immediately, no \"This will kill you\" modal. Undo still rewinds. Hover the Monster if you want the old warning text.",
		"scene": "fight",
		"monsters": ["dragon", "goblin", "mouse"],
		"face": "dragon",
		"items": ["shield", "sai"],
		"hp": 1,
		"blk": 0,
		"monster_hp": 6,
		"restage": true,
	},
	{
		"id": "slice3_defeat_delve",
		"title": "Slice 3: Defeat — Delve Again + Will gains",
		"look": "Defeat screen: primary Delve Again on top, What You Gained strip (Will points + unlocks), Return to Cabin below. No Quick start / Limp home. Space advances when you are done looking.",
		"scene": "defeat",
		"will_points": 12,
		"unlocks": ["Crystal Cavern", "Hex"],
		"restage": true,
	},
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
		"look": "Tip on Shadow Abyss: break for 3 Defeats, or carry Lantern unlit from Verdant to open Bellyvault.",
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
		"items": ["sledgehammer", "shield", "da_boot"],
		"will_tags": [
			{"id": "sledgehammer", "will_pts": 16, "will_mode": "full"},
			{"id": "shield", "will_pts": 8, "will_mode": "full"},
			{"id": "da_boot", "will_pts": 0, "will_mode": "already"},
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
	## --- Slice 6: hidden opening-hand balance (dev caption only) ---
	{
		"id": "starter_hand_balance",
		"title": "Opening Hand Balance",
		"look": "Dev only. Before the quiet swap this opener was all Heal/Utility (Lollipop, Ale Flagon, Cursed Scroll, Victory Flask, Lantern, Hammock) — no Attack or Block. After: Shield replaced Ale Flagon at the same rank. Same deal animation; no player message. Mid-run loot and wheel odds untouched.",
		"scene": "fight",
		"monsters": ["goblin", "ogre", "skeleton", "bandit", "wizard", "golem"],
		"face": "goblin",
		"items": ["lollipop", "shield", "cursed_scroll", "victory_flask", "lantern", "hammock"],
		"delve": false,
		"replay": [],
		"restage": true,
	},
]
