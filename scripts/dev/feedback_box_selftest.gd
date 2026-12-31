extends SceneTree
## Workshop Feedback Box: wall hotspot, plaque, opens F2 Feedback (no card), close restores.
## Run: godot --headless --path . --script res://scripts/dev/feedback_box_selftest.gd
## Expect FEEDBACK_BOX_OK.

const COPY := preload("res://scripts/player_copy.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	_check("copy cabin.hot.feedback_box", COPY.text("cabin.hot.feedback_box", "") == "Feedback Box")

	lib = LIB.new()
	if not await lib.boot(self):
		_fail("main boot failed")
		_done()
		return
	main = lib.main
	paused = false
	Engine.time_scale = 1.0

	var cabin = main.home_cabin
	_check("cabin present", cabin != null)
	if cabin == null:
		_done()
		return
	cabin._save_path_override = "user://feedback_box_selftest_cabin.json"
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.bank_pending = []
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu("workshop")
	cabin._nav_beat_until_ms = 0
	for key in ["playtest_intro", "playtest_feedback", "playtest_tier", "playtest_hub"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	main._whats_new_fresh = false
	var WN = preload("res://scripts/ui/whats_new_card.gd")
	cabin.coach_seen.erase(WN.seen_key(WN.latest_id()))
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
	await _frames(16)
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await _frames(2)

	_check("in workshop", str(cabin.get("_current_room")) == "workshop")
	_check("cabin not busy before feedback box", not cabin._busy())
	_check("cabin has feedback_wanted signal", cabin.has_signal("feedback_wanted"))

	var shop = cabin._rooms.get("workshop", null)
	_check("workshop room", shop != null)
	var box = null
	if shop != null:
		box = shop.spots.get("FeedbackBox", null)
	_check("FeedbackBox hotspot", box != null)
	if box != null:
		_check("FeedbackBox tag", str(box.tag_key) == "cabin.hot.feedback_box")
		_check("FeedbackBox wood art", box.find_child("WoodBox", true, false) != null)
		var box_r := Rect2(box.position, box.size)
		## Clear of lamp, Study door, Dummy, Matchup, Gazette, Patents.
		if shop.lamp != null:
			_check("box does not overlap lamp", not box_r.intersects(Rect2(shop.lamp.position, shop.lamp.size)))
		for spot_name in ["BackDoor", "Dummy", "MatchupTable", "Gazette", "Patents", "BragOMeter", "CodesignerDoor"]:
			var other = shop.spots.get(spot_name, null)
			if other == null:
				continue
			var other_r := Rect2(other.position, other.size)
			if other.get("_hit") != null:
				var oh: Control = other._hit as Control
				if oh != null:
					other_r = Rect2(other.position + oh.position, oh.size)
			_check("box does not overlap %s" % spot_name, not box_r.intersects(other_r))
		## Upper-right: right of lamp center, left of Study door.
		if shop.lamp != null:
			_check("box sits right of lamp", box.position.x >= shop.lamp.position.x + shop.lamp.size.x - 8.0)
		var door = shop.spots.get("BackDoor", null)
		if door != null:
			_check("box sits left of Study door", box.position.x + box.size.x <= door.position.x + 0.5)
		var plaque: Control = shop.cozy.get("PlaqueFeedbackBox", null) as Control if shop.cozy != null else null
		_check("FeedbackBox plaque present", plaque != null)
		if plaque != null:
			_check("plaque always visible", plaque.visible)
			_check("plaque below box", plaque.position.y >= box.position.y + box.size.y - 0.5)
			var plaque_r := Rect2(plaque.position, plaque.size)
			if shop.lamp != null:
				_check("plaque does not overlap lamp", not plaque_r.intersects(Rect2(shop.lamp.position, shop.lamp.size)))
			for spot_name in ["BackDoor", "Dummy", "MatchupTable", "Gazette", "Patents"]:
				var other2 = shop.spots.get(spot_name, null)
				if other2 == null:
					continue
				var or2 := Rect2(other2.position, other2.size)
				if other2.get("_hit") != null:
					var oh2: Control = other2._hit as Control
					if oh2 != null:
						or2 = Rect2(other2.position + oh2.position, oh2.size)
				_check("plaque does not overlap %s" % spot_name, not plaque_r.intersects(or2))
			var door_plaque: Control = shop.cozy.get("PlaqueBackDoor", null) as Control
			if door_plaque != null:
				_check(
					"plaque does not overlap Study door plaque",
					not plaque_r.intersects(Rect2(door_plaque.position, door_plaque.size))
				)
		var hit: Control = box._hit as Control
		if hit == null:
			hit = box.find_child("Hit", true, false) as Control
		_check("FeedbackBox hit", hit != null)
		if hit != null:
			hit.mouse_entered.emit()
			await _frames(4)
			_check("hover scales feedback box", box.scale.x >= 1.0)
			hit.mouse_exited.emit()
			await _frames(4)

	## Corner What's new / Feedback must stay available in the workshop.
	if main.playtest_fab != null:
		_check("Feedback corner tag visible", main.playtest_fab.visible)
	if main.whats_new_btn != null and main.has_method("whats_new_due") and main.whats_new_due():
		_check("What's new tag visible in workshop", main.whats_new_btn.visible)

	## Click path via cabin hotspot handler (same as Matchup / Gazette).
	cabin._on_hotspot("FeedbackBox", "workshop")
	await _frames(12)
	_check("feedback opens from box", main.playtest_feedback != null and main.playtest_feedback.visible)
	if main.playtest_feedback != null and main.playtest_feedback.visible:
		## General feedback: no card attached.
		_check("no card attached", str(main.playtest_feedback.get("_card_id")) == "")
		_check("no card kind", str(main.playtest_feedback.get("_card_kind")) == "")
		var attach = main.playtest_feedback.get("_attach")
		if attach is CanvasItem:
			_check("attach label hidden", not (attach as CanvasItem).visible)
		## Close restores workshop input.
		main.playtest_feedback.close_box()
		await _frames(8)
	_check("feedback closed", main.playtest_feedback == null or not main.playtest_feedback.visible)
	_check("cabin not busy after feedback close", not cabin._busy())
	if main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()
		await _frames(2)
	if main.playtest_fab != null:
		_check("Feedback corner tag after close", main.playtest_fab.visible)

	## Busy gate: dialog blocks the box like other hotspots.
	if cabin._dialog != null and cabin._dialog.has_method("say"):
		cabin._dialog.say(["nib.fire"])
		await _frames(5)
		var was_open: bool = main.playtest_feedback != null and main.playtest_feedback.visible
		cabin._on_hotspot("FeedbackBox", "workshop")
		await _frames(8)
		_check("feedback blocked while dialog", was_open or main.playtest_feedback == null or not main.playtest_feedback.visible)
		if cabin._dialog.has_method("force_close"):
			cabin._dialog.force_close()
		elif cabin._dialog.has_method("close"):
			cabin._dialog.close()
		await _frames(4)

	## Export-safe: runtime paths must not preload scripts/dev/*.
	var room_src := FileAccess.get_file_as_string("res://scripts/cabin/room_workshop.gd")
	_check("workshop does not preload scripts/dev", room_src.find("scripts/dev/") < 0)
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("home_cabin does not preload feedback_box_selftest", cabin_src.find("feedback_box_selftest") < 0)

	_done()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fail(label: String) -> void:
	failed = true
	print("FAIL ", label)


func _check(label: String, ok: bool) -> void:
	if not ok:
		_fail(label)


func _done() -> void:
	print("FEEDBACK_BOX_FAIL" if failed else "FEEDBACK_BOX_OK")
	quit(1 if failed else 0)
