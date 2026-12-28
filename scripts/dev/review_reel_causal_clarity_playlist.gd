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
		"look": "Watch the first Hydra / Fairweather On-Spin chain: crisp source-to-target arcs and a readable beat between steps. Do not rush — this is the clear path.",
		"scene": "fight",
		"monsters": ["scorpion", "hydra", "scorpion", "fairweather", "bushido", "bear_trap"],
		"face": "fairweather",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"monster_hp": 1,
		"after": [
			{"do": "causal_reset_pace"},
			{"do": "set_seat", "seat": "@face", "fields": {"hp": 4}},
		],
		"replay": [
			{"do": "causal_reset_pace"},
		],
		"restage": true,
	},
	{
		"id": "causal_chain_repeat",
		"title": "Repeat On-Spin chain (fast)",
		"look": "Same chain signature after it has already fired once this dungeon: arcs and pauses should feel snappier. R marks the Hydra→Fairweather chain as already seen so the fast path shows.",
		"scene": "fight",
		"monsters": ["scorpion", "hydra", "scorpion", "fairweather", "bushido", "bear_trap"],
		"face": "fairweather",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"monster_hp": 1,
		"after": [
			{"do": "causal_mark_chain_seen"},
		],
		"replay": [
			{"do": "causal_mark_chain_seen"},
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
