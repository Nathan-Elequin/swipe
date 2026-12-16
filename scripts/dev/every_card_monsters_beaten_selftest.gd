extends "res://scripts/dev/every_card_monsters_base.gd"
## Every monster in play is beaten once, in a small staged fight.
## Run: godot --headless --path . --script res://scripts/dev/every_card_monsters_beaten_selftest.gd
## Expect EVERY_MONSTER_BEATEN_OK. EVERY_CARD_ONLY=<id,id> runs just those.


func part() -> String:
	return "beaten"
