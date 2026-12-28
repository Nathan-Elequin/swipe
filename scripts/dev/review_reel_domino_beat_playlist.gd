extends RefCounted
## Ctrl+F9 Review Reel — Domino-beat On-Spin chain choreography stops.
## Dev only. Appended after Causal Clarity by review_reel.gd.
## Never packaged in the web build (scripts/dev/* excluded).
##
## Space / → next · ← prev · R replay · T move bar · Esc / F9 exit.

const STOPS := [
	{
		"id": "domino_chain_first",
		"title": "Domino-beat: first-time 3-step chain",
		"look": "A real Spin just fired Hydra → Fairweather → Poison Frog. Watch each source pulse, then a crisp arc, with pitch climbing a little each step. First time in this dungeon = fully readable beats.",
		"scene": "fight",
		## Durable Neighbors so Hydra's bite does not wipe the wheel.
		## Face Poison Frog so the third On-Spin step is real Poison.
		"monsters": ["golem", "hydra", "ogre", "fairweather", "poison_frog", "bandit"],
		"face": "poison_frog",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"hp": 14,
		"blk": 4,
		"after": [
			{"do": "causal_reset_pace"},
			{"do": "domino_reduce_motion", "on": false},
			{"do": "spin_onto", "id": "poison_frog"},
		],
		"replay": [
			{"do": "causal_reset_pace"},
			{"do": "domino_reduce_motion", "on": false},
			{"do": "spin_onto", "id": "poison_frog"},
		],
		"restage": true,
	},
	{
		"id": "domino_chain_repeat",
		"title": "Domino-beat: repeat 3-step chain (snappy)",
		"look": "Same Hydra → Fairweather → Poison Frog chain after it already fired once this dungeon. Pulses, arcs, and pauses should stay sequential but snappier — not a flat simultaneous pop.",
		"scene": "fight",
		"monsters": ["golem", "hydra", "ogre", "fairweather", "poison_frog", "bandit"],
		"face": "poison_frog",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"hp": 14,
		"blk": 4,
		"after": [
			{"do": "domino_mark_chain_seen"},
			{"do": "domino_reduce_motion", "on": false},
			{"do": "spin_onto", "id": "poison_frog"},
		],
		"replay": [
			{"do": "domino_mark_chain_seen"},
			{"do": "domino_reduce_motion", "on": false},
			{"do": "spin_onto", "id": "poison_frog"},
		],
		"restage": true,
	},
	{
		"id": "domino_chain_reduce_motion",
		"title": "Domino-beat: Reduce Motion",
		"look": "Reduce Motion is on. The same 3-step chain should skip anticipation pulses and travel arcs — rules still resolve in order, but the choreography compresses away.",
		"scene": "fight",
		"monsters": ["golem", "hydra", "ogre", "fairweather", "poison_frog", "bandit"],
		"face": "poison_frog",
		"items": ["cleaver", "shield", "net", "sai", "helmet", "da_boot"],
		"hp": 14,
		"blk": 4,
		"after": [
			{"do": "causal_reset_pace"},
			{"do": "domino_reduce_motion", "on": true},
			{"do": "spin_onto", "id": "poison_frog"},
			{"do": "domino_reduce_motion", "on": false},
		],
		"replay": [
			{"do": "causal_reset_pace"},
			{"do": "domino_reduce_motion", "on": true},
			{"do": "spin_onto", "id": "poison_frog"},
			{"do": "domino_reduce_motion", "on": false},
		],
		"restage": true,
	},
]
