extends RefCounted
## Ctrl+F9 Review Reel — Slice 2 Causal Clarity stops (card text + chain pace + impact).
## Dev only. Appended after the Will-unlock playlist by review_reel.gd so this file merges
## cleanly with PR #1041 (which owns the Will stops). Never packaged in the web build.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "causal_card_boot",
		"title": "Card text: Boot",
		"look": "Hover Boot. Ability should say Defeat a Monster (not enemy), with no Deal-N-Attack phrasing and no tier words.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["da_boot", "shield", "net", "sai", "helmet", "cleaver"],
		"monster_hp": 1,
		"hp": 8,
		"after": [],
		"replay": [],
		"restage": true,
	},
	{
		"id": "causal_card_crossbow",
		"title": "Card text: Crossbow",
		"look": "Hover Crossbow. Ability should read Attack 4 to a Neighboring Monster — Attack (not Deal), Neighbor capitalized, Monster not enemy.",
		"scene": "fight",
		"monsters": ["bandit", "goblin", "skeleton", "wizard", "golem", "ogre"],
		"face": "bandit",
		"items": ["crossbow", "shield", "net", "sai", "helmet", "cleaver"],
		"after": [],
		"replay": [],
		"restage": true,
	},
	{
		"id": "causal_card_poison_flask",
		"title": "Card text: Poison Flask",
		"look": "Hover Poison Flask. Ability should say Neighbor (capital N), not lowercase neighbor.",
		"scene": "fight",
		"monsters": ["bandit", "goblin", "skeleton", "wizard", "golem", "ogre"],
		"face": "bandit",
		"items": ["poison_flask", "shield", "net", "sai", "helmet", "cleaver"],
		"after": [],
		"replay": [],
		"restage": true,
	},
	{
		"id": "causal_chain_first",
		"title": "First-time On-Spin chain",
		"look": "A real Spin just fired. Watch Hydra Hungry Heads arc to a Neighbor, then Fairweather grow — crisp source-to-target arcs and a readable beat. This is the clear path.",
		"scene": "fight",
		## Durable Neighbors (Golem / Ogre) so Hydra's bite does not wipe the wheel.
		## Spin lands on Fairweather so Take is not lethal while the chain plays.
		"monsters": ["golem", "hydra", "ogre", "fairweather", "bushido", "bandit"],
		"face": "fairweather",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"hp": 12,
		"blk": 4,
		"after": [
			{"do": "causal_reset_pace"},
			{"do": "spin_onto", "id": "fairweather"},
		],
		"replay": [
			{"do": "causal_reset_pace"},
			{"do": "spin_onto", "id": "fairweather"},
		],
		"restage": true,
	},
	{
		"id": "causal_chain_repeat",
		"title": "Repeat On-Spin chain (fast)",
		"look": "Same Hydra → Fairweather chain after it has already fired once this dungeon. Arcs and pauses should feel snappier than the previous stop.",
		"scene": "fight",
		"monsters": ["golem", "hydra", "ogre", "fairweather", "bushido", "bandit"],
		"face": "fairweather",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"hp": 12,
		"blk": 4,
		"after": [
			{"do": "causal_mark_chain_seen"},
			{"do": "spin_onto", "id": "fairweather"},
		],
		"replay": [
			{"do": "causal_mark_chain_seen"},
			{"do": "spin_onto", "id": "fairweather"},
		],
		"restage": true,
	},
	{
		"id": "causal_impact_block",
		"title": "Full-Block / Exact-Kill impact",
		"look": "Use Shield so the faced hit is fully Blocked, or Cleaver for an exact kill. Feel the short 30–50 ms impact freeze. With Reduce Motion on, that freeze should not play.",
		"scene": "fight",
		"monsters": ["bandit", "goblin", "skeleton", "wizard", "golem", "ogre"],
		"face": "bandit",
		"items": ["shield", "cleaver", "net", "sai", "helmet", "da_boot"],
		"blk": 6,
		"monster_hp": 3,
		"hp": 10,
		"after": [],
		"replay": [
			{"do": "use_item", "id": "shield"},
		],
		"auto": true,
		"restage": true,
	},
]
