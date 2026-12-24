extends SceneTree
## Grandpa's Will and the areas: a gold seal opens one, any open area is a starting point
## except the Shadow Abyss, whose door wants Grandpa's Lantern in hand. The Lantern comes
## with the seal, and clearing the Abyss opens Endless. Off: levers and cabinets as before.
## Pure rules, no scene.
## Run: godot --headless --path . --script res://scripts/dev/will_areas_selftest.gd
## Expect WILL_AREAS_OK.

const SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const LEVERS := ["b2", "b3", "b4", "b5"]

var failed := false


func _init() -> void:
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)

	## --- Off: a lever opens the way, the Lantern is not asked for. ---
	rules["will"]["on"] = false
	var off: Dictionary = SHELL.fresh_state()
	off["map_pieces"] = LEVERS.duplicate()
	SHELL.begin_run(off, 3, false, false)
	_check("off: the Abyss needs no Lantern", SHELL.can_push(rules, off) and SHELL.push_block_key(rules, off) == "")
	off["will"] = {"areas": LEVERS.duplicate()}
	off["map_pieces"] = []
	_check("off: the Will opens nothing", not SHELL.is_biome_startable(rules, off, 1))

	## --- On. ---
	rules["will"]["on"] = true
	var s: Dictionary = SHELL.fresh_state()
	s["map_pieces"] = LEVERS.duplicate()
	for i in range(1, 5):
		_check("a lever opens nothing now (%d)" % i, not SHELL.is_biome_startable(rules, s, i))
	SHELL.begin_run(s, 0, false, false)
	_check("shut way down", not SHELL.can_push(rules, s) and SHELL.push_block_key(rules, s) == "nib.push_block.will")
	SHELL.end_run(s)
	s["will"] = WILL.blank()
	s["will"]["areas"] = ["b2", "b3", "b4"]
	for i in 4:
		_check("open area %d is a start" % i, SHELL.is_biome_startable(rules, s, i))
	SHELL.queue_tithe_ceremony_if_needed(rules, s)
	_check("no Lantern before the last seal", not SHELL.tithe_ceremony_pending(s))
	SHELL.begin_run(s, 3, false, false)
	_check("the Abyss still shut", SHELL.push_block_key(rules, s) == "nib.push_block.will")
	SHELL.end_run(s)

	## --- The last gold seal. ---
	s["will"]["areas"].append("b5")
	_check("open, but never a start", SHELL.biome_unlocked(rules, s, 4) and not SHELL.is_biome_startable(rules, s, 4))
	SHELL.queue_tithe_ceremony_if_needed(rules, s)
	_check("the Lantern waits at home", SHELL.tithe_ceremony_pending(s))
	SHELL.complete_tithe_ceremony(s)
	_check("lit Lantern: only Verdant is a start", SHELL.is_biome_startable(rules, s, 0) and not SHELL.is_biome_startable(rules, s, 1) and not SHELL.is_biome_startable(rules, s, 2) and not SHELL.is_biome_startable(rules, s, 3))
	SHELL.set_tithe_loadout_lit(s, false)
	_check("dim Lantern: Crystal is a start again", SHELL.is_biome_startable(rules, s, 1))
	SHELL.set_tithe_loadout_lit(s, true)
	SHELL.begin_run(s, 1, false, false)
	_check("not given below the top", not SHELL.should_grant_tithe_lantern_on_start(s))
	SHELL.end_run(s)
	SHELL.begin_run(s, 0, false, false)
	_check("given at the top", SHELL.should_grant_tithe_lantern_on_start(s))
	for i in 3:
		_check("floor %d goes down without it" % i, SHELL.push_deeper(rules, s))
	_check("without the Lantern the door is shut", not SHELL.can_push(rules, s) and SHELL.push_needs_nib(rules, s))
	_check("and Nib says why", SHELL.push_block_key(rules, s) == "nib.push_block.lantern")
	s["run"]["lantern"] = true
	_check("with it, open", SHELL.can_push(rules, s) and SHELL.push_block_key(rules, s) == "" and SHELL.push_deeper(rules, s))
	_check("in the Abyss", SHELL.current_biome_id(rules, s) == "b5")

	## --- Clearing it. ---
	_check("Endless is sealed", not bool(s["endless_unlocked"]))
	_check("leaving is not clearing", SHELL.recognize_final_dungeon_clear(rules, s, "b5").is_empty() and not bool(s["endless_unlocked"]))
	SHELL.note_tip_dungeon_cleared(rules, s)
	_check("the clear counts", not SHELL.recognize_final_dungeon_clear(rules, s, "b5").is_empty())
	_check("and opens Endless", bool(s["endless_unlocked"]))

	## --- The words exist. ---
	var words: String = FileAccess.get_file_as_string("res://data/player-copy.json")
	for key in ["nib.push_block.will", "nib.push_block.lantern", "map.abyss.from_top", "map.endless.sealed_will"]:
		_check("words for " + key, words.contains('"%s"' % key))
	print("WILL_AREAS_FAIL" if failed else "WILL_AREAS_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
