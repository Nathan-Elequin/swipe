extends SceneTree
## Setting out from the map counts an outing: the area title shows the new number, a
## refused start does not count, and an old save that missed some is put right.
## Run: godot --headless --path . --script res://scripts/dev/outing_count_selftest.gd
## Expect OUTING_COUNT_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const DARES := preload("res://scripts/run_dares.gd")

var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _initialize() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("OUTING_COUNT_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	var cabin = main.home_cabin
	## Its own file from here on: this test must never write over a real save.
	cabin._save_path_override = "user://outing_count_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame
	cabin.counters["delves"] = 4
	## An area that does not exist cannot be set out for, and does not count.
	main._on_campaign_start(99, false, false)
	for i in 5:
		await process_frame
	if int(cabin.counters.get("delves", 0)) != 4:
		_fail("a refused start was counted")
	main._on_campaign_start(0, false, false)
	for i in 5:
		await process_frame
	if int(cabin.counters.get("delves", 0)) != 5:
		_fail("setting out left the count at %s" % str(cabin.counters.get("delves", 0)))
	if int(main._campaign_splash_ctx("b1", 1).get("delves", 0)) != 5:
		_fail("the area title does not show the new count")
	## A dare that was not done gives way to another on the next outing.
	if DARES.pick(4, {}, true) == DARES.pick(5, {}, true):
		_fail("the next outing would offer the same dare")
	## A save from before the fix: nine trips written down, none counted.
	cabin._persist_writes = true
	cabin.counters = {"delves": 0, "homecomings": 10, "hauls": 6, "losses": 3}
	cabin._save()
	cabin._load_save()
	if int(cabin.counters.get("delves", 0)) != 9:
		_fail("an old save reads %s outings, not 9" % str(cabin.counters.get("delves", 0)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://outing_count_selftest.json"))
	print("OUTING_COUNT_OK" if fails.is_empty() else "OUTING_COUNT_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
