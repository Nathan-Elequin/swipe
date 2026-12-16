extends SceneTree
## Keepsakes: one small thing appears on the front-room shelf for each trophy board that
## has been filled to the last slot. Nothing shows before that.
## Run: godot --headless --path . --script res://scripts/dev/keepsake_selftest.gd
## Expect KEEPSAKE_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("KEEPSAKE_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	main._playtest_middle()
	for i in 90:
		await process_frame
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	var cabin = main.home_cabin
	var room = cabin._rooms.get("main")
	if room == null:
		_fail("the front room was not built")
		return _done()
	var names := ["Keepsake_b1", "Keepsake_b2", "Keepsake_b3", "Keepsake_b4", "Keepsake_b5"]
	for n in names + ["KeepsakeShelf"]:
		if not room.spots.has(n):
			_fail("%s is not in the front room" % n)
	if not fails.is_empty():
		return _done()
	## Nothing earned: nothing shows.
	var state: Dictionary = cabin._campaign_shell.state
	state["board_complete_seen"] = []
	cabin._refresh_rooms()
	for n in names + ["KeepsakeShelf"]:
		if room.spots[n].visible:
			_fail("%s shows before any board is complete" % n)
	## One board complete: its keepsake and the shelf show, the others do not.
	state["board_complete_seen"] = ["b2"]
	cabin._refresh_rooms()
	if not room.spots["KeepsakeShelf"].visible:
		_fail("the shelf did not appear with the first complete board")
	for n in names:
		var want: bool = n == "Keepsake_b2"
		if bool(room.spots[n].visible) != want:
			_fail("%s is %s with only the Crystal Cavern board complete" % [n, "hidden" if want else "showing"])
	## All five.
	state["board_complete_seen"] = ["b1", "b2", "b3", "b4", "b5"]
	cabin._refresh_rooms()
	for n in names:
		if not room.spots[n].visible:
			_fail("%s is hidden with every board complete" % n)
	## Each has a picture, a name for its hover label, and a line.
	for n in names:
		var id: String = n.trim_prefix("Keepsake_")
		for f in ["keepsake_%s.png" % id, "keepsake_%s_hover.png" % id]:
			if not ResourceLoader.exists("res://assets/dungeon/home/props/" + f):
				_fail("missing picture " + f)
		if str(cabin.KEEPSAKE_NAMES.get(n, "")) == "":
			_fail("%s has no name" % n)
		if str(cabin.KEEPSAKE_LINES.get(n, "")) == "":
			_fail("%s has no line" % n)
	## A click says its line and does not get stuck.
	cabin._on_keepsake("Keepsake_b1")
	for i in 20:
		await process_frame
	_done()


func _done() -> void:
	print("KEEPSAKE_OK" if fails.is_empty() else "KEEPSAKE_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
