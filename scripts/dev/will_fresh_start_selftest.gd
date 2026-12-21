extends SceneTree
## Everyone starts Grandpa's Will from nothing. A save from before it loses its opened areas
## and its collection, keeps its journal, records and settings, and is copied aside first.
## Loading a second time changes nothing. Tester codes land the Will in the right place.
## Run: godot --headless --path . --script res://scripts/dev/will_fresh_start_selftest.gd
## Expect WILL_FRESH_START_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const CODES := preload("res://scripts/cabin/cheat_codes.gd")
const CAMPAIGN := "user://campaign_save.json"
const CABIN := "user://home_cabin.json"

var failed := false


func _initialize() -> void:
	## Never on a real profile: this test writes saves.
	if FileAccess.file_exists(CAMPAIGN) or FileAccess.file_exists(CABIN):
		print("FAIL a save is already here; run this with an empty user folder")
		print("WILL_FRESH_START_FAIL")
		quit(1)
		return
	_put(CAMPAIGN, {
		"banked": {"shield": "b1", "net": "b1"}, "map_pieces": ["b2", "b3"], "endless_unlocked": true,
		"endless_best": 7, "tithe_lantern_owned": true, "migrated_board_v1": true, "migrated_board_v2": true,
		"run": {"active": true, "biome_index": 2},
	})
	_put(CABIN, {
		"version": 2, "seen": ["shield"], "swiped": ["shield", "net"], "used": ["net"], "tutorial_done": true,
		"tutorial_short": true, "intro_seen": true, "intro_pack": 1, "nib_first_done": true, "reduce_motion": true,
		"rooms_unlocked": ["main", "hall"], "deepest_belly": 3, "met_monsters": ["ogre"], "bank_pending": ["net"],
	})
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_FRESH_START_FAIL")
		quit(1)
		return
	var main = lib.main
	var s: Dictionary = main._campaign.state
	_check("the Will is on", main._will_on())
	_check("no area open", not SHELL.biome_unlocked(main._campaign.rules, s, 1) and (s["map_pieces"] as Array).is_empty())
	_check("nothing brought home", (s["banked"] as Dictionary).is_empty() and main.home_cabin.swiped.is_empty() and main.home_cabin.bank_pending.is_empty())
	_check("Endless and the Lantern are to be earned again", not bool(s["endless_unlocked"]) and not bool(s["tithe_lantern_owned"]))
	_check("no outing under way", not bool(s["run"].get("active", false)))
	_check("the Will is empty", int(s["will"]["points"]) == 0 and (s["will"]["revealed"] as Array).is_empty())
	_check("best Endless kept", int(s["endless_best"]) == 7)
	_check("journal, tutorial and settings kept", main.home_cabin.met_monsters.has("ogre") and main.home_cabin.tutorial_done and main.home_cabin.reduce_motion and main.home_cabin.deepest_belly == 3)
	var old: Dictionary = SHELL.read_json("user://campaign_save_before_will.json")
	_check("the old campaign is set aside whole", (old.get("banked", {}) as Dictionary).size() == 2 and bool(old.get("endless_unlocked", false)))
	_check("and the old cabin", (SHELL.read_json("user://home_cabin_before_will.json").get("swiped", []) as Array).size() == 2)

	## --- From here on it is an ordinary save. ---
	s["will"]["points"] = 5
	s["banked"]["shield"] = "b1"
	main._campaign.write()
	main.home_cabin.swiped["shield"] = true
	main.home_cabin._save()
	main._campaign.load_all()
	main.home_cabin._load_save()
	_check("the second load keeps progress", int(main._campaign.state["will"]["points"]) == 5 and main._campaign.state["banked"].has("shield") and main.home_cabin.swiped.has("shield"))
	main._dev_fresh_save()
	main._campaign.load_all()
	_check("Brand New is empty and stays an ordinary save", int(main._campaign.state["will"]["points"]) == 0 and bool(SHELL.read_json(CAMPAIGN).get("will_started", false)))

	## --- Developer jumps. ---
	var plan: Array = main._will_plan()
	for area in ["b2", "b3", "b4", "b5"]:
		main._dev_will_jump(area, true)
		_check("one point short of " + area, not SHELL.biome_unlocked(main._campaign.rules, main._campaign.state, int(area.right(1)) - 1))
		var will: Dictionary = main._campaign.state["will"]
		will["points"] = int(will["points"]) + 1
		_check("one more point opens " + area, str(WILL.reveal_due(will, plan)[-1]["opens"]) == area)
	main._dev_will_jump("", false)
	_check("the end is everything", int(main._campaign.state["will"]["notches"]) == plan.size() and not main._will_showing())
	for code in CODES.WILL_AT:
		_check("code %s names a real area" % code, str(CODES.WILL_AT[code][0]) in ["", "b2", "b3", "b4", "b5"])

	print("WILL_FRESH_START_FAIL" if failed else "WILL_FRESH_START_OK")
	quit(1 if failed else 0)


func _put(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
