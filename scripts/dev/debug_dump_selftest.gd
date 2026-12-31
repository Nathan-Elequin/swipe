extends SceneTree
## F5 "Copy debug log" dump: header, locks, wheel, never player-facing ATK.
## Run: godot --headless --path . --script res://scripts/dev/debug_dump_selftest.gd
## Expect DEBUG_DUMP_OK.

const D := preload("res://scripts/debug_dump.gd")
const COPY_HAND := preload("res://scripts/ui/copy_hand.gd")

var failed := false


func _init() -> void:
	var text: String = D.compose({
		"time_unix": 1,
		"ticks_msec": 2,
		"playtest_on": true,
		"playtest_chrome": true,
		"editor": true,
		"headless": true,
		"phase": "fighting",
		"hp": 4,
		"hp_max": 6,
		"blk": 0,
		"moves": 2,
		"player_poison": 0,
		"facing_index": 1,
		"in_tutorial": false,
		"in_delve": true,
		"mobs_defeated": 7,
		"time_scale": 1.0,
		"locks": {
			"spin_inflight": true,
			"on_spin_stack_open": true,
			"slay_busy": false,
		},
		"pending": {"feed": {}},
		"wheel": [
			{"i": 0, "facing": false, "card_id": "brainiac", "hp": 3, "atk": 2, "poison": 0},
			{"i": 1, "facing": true, "card_id": "bodyguard", "hp": 0, "atk": 3, "poison": 8},
		],
		"hotbar": [{"card_id": "croc_duster", "name": "Croc Duster", "spent": false}],
		"combat_log": "Spin Bodyguard\npoison  →  0 HP",
		"session_log": "1 on_spin Bodyguard",
	})
	_check("header", text.find("=== SPINHERITANCE DEBUG DUMP ===") >= 0)
	_check("phase and facing", text.find("phase fighting") >= 0 and text.find("facing 1") >= 0)
	_check("lock flags", text.find("on_spin_stack_open true") >= 0)
	_check("dead facing seat", text.find("bodyguard") >= 0 and text.find("\"hp\":0") >= 0)
	_check("combat log included", text.find("poison") >= 0)
	_check("never ATK as a token", text.find(" ATK") < 0)
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main builds debug tag", src.find("Copy debug log") >= 0)
	_check("chrome gated", src.find("PlaytestFlag.chrome()") >= 0 and src.find("CopyDebugLogTag") >= 0)
	var hand := FileAccess.get_file_as_string("res://scripts/ui/copy_hand.gd")
	_check("copy_hand has debug dump", hand.find("copy_debug_now") >= 0)
	_check("copy_hand class exists", COPY_HAND != null)
	## Nathan Dec 31 2026: stack Copy debug log above Copy my hand (same right edge),
	## never to the left over the hotbar.
	_check("debug stacks above hand", hand.find("var debug_slot: int = slot + 1") >= 0)
	_check("debug same right column", hand.find("debug_button.offset_left = -200") >= 0)
	_check("debug not left-of-hand", hand.find("offset_left = -424") < 0)
	_check("debug lifts clear of hotbar", hand.find("_lift_debug_clear_of_hotbar") >= 0)
	_check("debug clips long label", hand.find("debug_button.clip_text = true") >= 0)
	print("DEBUG_DUMP_FAIL" if failed else "DEBUG_DUMP_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("  ok  ", label)
