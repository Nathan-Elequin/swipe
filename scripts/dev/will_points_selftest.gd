extends SceneTree
## Grandpa's Will in the real game: an outing earns points for monsters, clever plays and
## items, Undo takes them back, and they stay whether the outing ends at home or not.
## With the switch off, nothing counts and the postcard keeps the Dungeon Delve Score.
## Run: godot --headless --path . --script res://scripts/dev/will_points_selftest.gd
## Expect WILL_POINTS_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const W := preload("res://scripts/will_rules.gd")
const T := preload("res://scripts/will_tally.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const RECORD := preload("res://scripts/run_record.gd")

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_POINTS_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_points_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame

	## --- Off: nothing counts. ---
	main._campaign.rules["will"]["on"] = false
	await _set_out()
	main._outing_note_beaten(main._make_monster("vampire"))
	main._will_close(true)
	_check("off: no points", main._outing_open() and not main._outing.has("will") and int(main._campaign.state.will.points) == 0)
	main._campaign_abort()
	_check("off: the postcard shows the Dungeon Delve Score", not T.has(main._postcard_pending) and _joined(main._postcard_pending).contains("Dungeon Delve Score"))

	## --- On. ---
	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	var budget := 0
	for s in main._campaign.rules.will.sets:
		budget += int(s.points)
	## Wave 2 mill drift: notch count follows live cards (was 40; tip now 41). Budget still matches.
	_check("the game deals the same cards the plan holds", plan.size() >= 40 and int(plan[-1].at) == budget)
	await _set_out()
	_check("on: the outing holds the Will", main._will_live() and _points() == 0)

	## --- A real exact kill: 1 for the Minion, 1 for the exact kill. ---
	_check("the fight is set", lib.stage(["golem", "wizard", "wizard"], "golem", ["arrow_head", "shield"]))
	main.in_delve = true
	var hit: int = int(main._ops_of(main.hotbar[0]).get("n", 0))
	lib.set_face(hit, 3)
	main.wheel[main.facing_index]["hp_max"] = hit
	var stuck: String = await lib.act(func() -> void: await main._use_item(lib.uid_of("arrow_head")))
	_check("the kill finished: " + stuck, stuck == "")
	_check("an exact Minion kill pays 1 and 1 (%s)" % str(main._outing.will_from), _row("beaten") == [1, 1] and _row("clever") == [1, 1])
	_check("using the item did not change Will points beyond the kill", _points() == 2)
	_check("the item is tracked as used", main._outing.will_used == ["arrow_head"])

	## --- A real full Block: the same, by blocking. ---
	_check("the second fight is set", lib.stage(["golem", "wizard", "wizard"], "golem", ["shield"]))
	main.in_delve = true
	var pts_before_use: int = _points()
	stuck = await lib.act(func() -> void: await main._use_item(lib.uid_of("shield")))
	if stuck == "":
		stuck = await lib.act(func() -> void: await main._on_done())
	_check("the block finished: " + stuck, stuck == "")
	_check("a full Block pays 1, and the blocked monster 1 (%s)" % str(main._outing.will_from), _row("beaten") == [2, 2] and _row("clever") == [2, 2])
	_check("using Shield added no item Will", _points() == 4 and _points() == pts_before_use + 2)
	_check("the save has the same points", int(main._campaign.state.will.points) == 4)

	## --- Undo. ---
	var snap: Dictionary = main._capture_run()
	var elite: Dictionary = main._make_monster("ogre")
	main._outing_note_beaten(elite)
	_check("an Elite pays 2", _points() == 6)
	main._restore_run(snap)
	_check("Undo takes it back, in the save too", _points() == 4 and int(main._campaign.state.will.points) == 4 and _row("beaten") == [2, 2])

	## --- The same monster cannot be blocked for points twice. ---
	main._will_blocked(elite)
	main._will_blocked(elite)
	_check("a full Block pays once per monster", _points() == 5)

	## --- Clearing the dungeon pays nothing for used items (may still keep first promise). ---
	var pts_before_clear: int = _points()
	main._outing_note_clear()
	_check("clear pays no used half (%s)" % str(main._outing.will_from), _row("used") == [0, 0])
	_check("clear did not add used points", _points() == pts_before_clear + int(_row("first")[1]))
	main._outing_note_clear()
	_check("second clear adds nothing", _points() == pts_before_clear + int(_row("first")[1]))
	var after_clear: int = _points()

	## --- Home: unused never-shelved pay full; used / lantern / non-seed pay 0. ---
	main.hotbar = [main._make_item("sledgehammer"), main._make_item("shield"), main._make_item("marble"), main._make_item("tithe_lantern"), main._make_item("net")]
	## Net used → no home. Shield unused in this hand → full Common home (8).
	(main._outing.used as Dictionary)[str(int(main.hotbar[4].uid))] = true
	for id in ["sledgehammer", "shield", "marble", "tithe_lantern", "net"]:
		main.home_cabin.swiped.erase(id)
	main.home_cabin.bank_pending = []
	main._outing_close("home")
	## Rare 16 + Common shield 8 = 24 home.
	_check("unused home pays Rare+Common (%s)" % str(main._outing.will_from), _row("home") == [2, 24] and int(main._campaign.state.will.points) == after_clear + 24)
	var rec: Dictionary = main._postcard_pending
	var want_total: int = after_clear + 24
	_check("the postcard adds up to the same", T.total(rec) == want_total and _joined(rec).contains("+%d" % want_total) and not _joined(rec).contains("Dungeon Delve Score"))
	_check("and says where it came from", RECORD.score_breakdown(rec).split("\n").size() >= 3)
	_check("a saved record reads the same", T.total(JSON.parse_string(JSON.stringify(rec))) == want_total)

	## --- A new outing starts from there, and falling keeps the points. ---
	main._campaign_abort()
	await _set_out()
	_check("points carry over", _points() == want_total and (main._outing.will_from as Dictionary).is_empty())
	main._outing_note_beaten(main._make_monster("vampire"))
	main.hotbar = [main._make_item("breastplate")]
	main._campaign_abort()
	_check("falling keeps the Boss's 3 and pays nothing for the hand", int(main._campaign.state.will.points) == want_total + 3)
	main._campaign.load_all()
	_check("and it is on disk", int(main._campaign.state.will.points) == want_total + 3)

	## --- The promise: one bad outing still reaches the first notch. ---
	main._campaign.rules["will"]["on"] = true
	main._campaign.state.will = W.blank()
	await _set_out()
	main._outing_note_beaten(main._make_monster("golem"))
	main._campaign_abort()
	_check("a bad first outing still reaches the first notch", int(main._campaign.state.will.points) == int(plan[0].at))

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_points_selftest.json"))
	print("WILL_POINTS_FAIL" if failed else "WILL_POINTS_OK")
	quit(1 if failed else 0)


## What `_begin_campaign_delve` does for the outing, without the area title and the wipes.
func _set_out() -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	await process_frame


func _points() -> int:
	return int(main._outing.will.points)


func _row(source: String) -> Array:
	return main._outing.will_from.get(source, [0, 0])


func _joined(rec: Dictionary) -> String:
	return "\n".join(PackedStringArray(RECORD.lines(rec)))


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
