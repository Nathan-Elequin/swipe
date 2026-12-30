extends RefCounted
## Ctrl+F9 Review Reel — Matchup Mode shell stop.
## Dev only. Appended after Laws on the Will-unlock Ctrl+F9 path when present.
## Never packaged in the web build. Never preload this from runtime game code.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "matchup_mode_shell",
		"title": "Matchup Mode",
		"look": "Matchup overlay opens over the fight. Pick Items or Monsters, then Quick 10 or a full ranking run. Esc leaves.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["shield", "sai", "net", "helmet", "cleaver", "da_boot"],
		"hp": 8,
		"blk": 2,
		"after": [
			{"do": "call", "fn": "matchup_mode_review_open", "args": [], "wait": false},
		],
		"replay": [
			{"do": "call", "fn": "matchup_mode_review_open", "args": [], "wait": false},
		],
		"restage": true,
	},
]
