extends RefCounted
## Ctrl+F9 Review Reel — one stop for the 3 Laws of the Wheel rules card.
## Dev only. Appended after Domino-beat on the Will-unlock Ctrl+F9 path.
## Never packaged in the web build. Never preload this from runtime game code.
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "laws_of_the_wheel",
		"title": "3 Laws of the Wheel",
		"look": "Rules drawer: Laws card at the top — On Spin before bonus Spin, Full Block = Defeat, Lose HP bypasses Block.",
		"scene": "fight",
		"monsters": ["goblin", "bandit", "skeleton", "wizard", "golem", "ogre"],
		"face": "goblin",
		"items": ["shield", "sai", "net", "helmet", "cleaver", "da_boot"],
		"hp": 8,
		"blk": 2,
		"after": [
			{"do": "open_rules"},
		],
		"replay": [
			{"do": "open_rules"},
		],
		"restage": true,
	},
]
