extends "res://scripts/dev/every_card_monsters_base.gd"
## Every monster in play is met once: it arrives, you Spin onto it, and it takes its swing.
## Run: godot --headless --path . --script res://scripts/dev/every_card_monsters_selftest.gd
## Expect EVERY_MONSTER_OK. EVERY_CARD_ONLY=<id,id> runs just those.


func part() -> String:
	return "meet"
