extends SceneTree
## Live defeat screen: after a real death, Delve Again / What You Gained / Return to Cabin
## must not share one rectangle, and first-defeat Will gains on the strip must match
## what `_will_close` awards. Run:
##   godot --headless --path . --script res://scripts/dev/defeat_live_layout_selftest.gd
## Expect DEFEAT_LIVE_LAYOUT_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const W := preload("res://scripts/will_rules.gd")
const T := preload("res://scripts/will_tally.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("DEFEAT_LIVE_LAYOUT_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://defeat_live_layout_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame

	_check("stagger_rise skips container-owned position", _juice_skips_container_position())

	main._campaign.rules["will"]["on"] = true
	main._campaign.state.will = W.blank()
	await _set_out()
	var plan: Array = main._will_plan()
	_check("outing holds a blank Will", main._will_live() and int(main._outing.will.points) == 0)
	_check("first promise is due", W.first_promise_due(main._outing.will, plan) == int(plan[0].at))

	_check("fight staged", lib.stage(["dire_wolf", "goblin", "ogre"], "dire_wolf", ["shield"]))
	main.in_delve = true
	main.in_tutorial = false
	main.dungeon_index = 1
	main.dungeons_cleared = 0
	main.hp = 1
	main.blk = 0

	## Snapshot before death must already include the first-notch promise.
	var snap: Dictionary = main._defeat_gains_snapshot()
	var shown_pts: int = int(snap.get("will_points", -1))
	_check("snapshot shows first-promise Will", shown_pts == int(plan[0].at))
	var unlocks: Array = snap.get("unlocks", [])
	var unlock_blob := ",".join(PackedStringArray(unlocks)).to_lower()
	## First Will notch pair (live plan) — not a hard-coded Helmet/Skeleton pair.
	var first_item := str(plan[0].items[0]).to_lower()
	var first_monster := str(plan[0].monsters[0]).to_lower()
	_check("snapshot names first Will item", unlock_blob.find(first_item) >= 0)
	_check("snapshot names first Will monster", unlock_blob.find(first_monster) >= 0)

	## Real death path (same _player_down → play_sequence as in-game).
	Engine.time_scale = 12.0
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	var spot = main.defeat_spotlight
	_check("defeat spotlight exists", spot != null)
	if spot == null:
		_finish()
		return

	## Fire-and-forget inside main; poll the settled defeat UI (signal alone can miss
	## under time_scale / cascade restores in headless).
	main._player_down(false, "monster")
	var settled := false
	var deadline_ms: int = Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline_ms:
		if spot.visible and spot.buttons_ready() and str(main.phase) == "defeat":
			settled = true
			break
		await process_frame
	_check(
		"live sequence settled (phase=%s visible=%s buttons=%s)" % [
			main.phase, spot.visible, spot.buttons_ready()
		],
		settled
	)
	_check("buttons are live", spot.buttons_ready())

	## Force a few design sizes so layout stays honest under Reduce Motion + resize.
	for sz in [Vector2(1680, 1040), Vector2(1280, 800), Vector2(1920, 1080)]:
		await _check_buttons_separated(spot, sz)
		_check("gains parchment plate @ %dx%d" % [int(sz.x), int(sz.y)], spot.gains_has_readable_plate())

	## Reduce Motion path: re-run play_sequence with comfort flag if present.
	if main.settings_ui != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = true
	spot.dismiss()
	await process_frame
	spot.configure_gains(snap)
	await spot.play_sequence(main.wheel_view, main.art)
	_check("reduce-motion buttons live", spot.buttons_ready())
	await _check_buttons_separated(spot, Vector2(1680, 1040))

	## Displayed gains match what leaving defeat awards (exactly once).
	var gains_ui: Dictionary = spot.gains_snapshot() if spot.has_method("gains_snapshot") else {}
	_check("UI still shows first-promise Will", int(gains_ui.get("will_points", -1)) == shown_pts)
	var before_pts: int = int(main._campaign.state.will.points)
	main._outing_close("lost")
	var awarded: int = int(main._campaign.state.will.points) - before_pts
	## `_will_close` awards the promise into will.points; tally records it under "first".
	_check("awarded Will matches the strip", awarded == shown_pts)
	_check("first source recorded once", int((main._outing.will_from.get("first", [0, 0]) as Array)[1]) == shown_pts)
	## Closing again must not double-award (outing already closed).
	var mid_pts: int = int(main._campaign.state.will.points)
	main._outing_close("lost")
	_check("second close does not re-award", int(main._campaign.state.will.points) == mid_pts)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://defeat_live_layout_selftest.json"))
	_finish()


func _check_buttons_separated(spot, sz: Vector2) -> void:
	var root_n: Control = spot.get_node_or_null("Root") as Control
	if root_n != null:
		root_n.size = sz
	if spot.has_method("_layout"):
		spot._layout()
	for _i in 3:
		await process_frame
	if spot.has_method("_layout"):
		spot._layout()
	await process_frame
	var buttons: Node = root_n.find_child("Buttons", true, false) if root_n != null else null
	_check("Buttons row present @ %dx%d" % [int(sz.x), int(sz.y)], buttons != null)
	if buttons == null:
		return
	var rects: Array = []
	for c in buttons.get_children():
		if not (c is Control):
			continue
		var ctl := c as Control
		if not ctl.visible:
			continue
		## Gains strip is a VBox; both buttons are Button.
		rects.append({"name": ctl.name, "r": ctl.get_global_rect(), "click": ctl is BaseButton and not (ctl as BaseButton).disabled})
	_check("three controls in the stack @ %dx%d" % [int(sz.x), int(sz.y)], rects.size() == 3)
	if rects.size() < 3:
		return
	## Top to bottom: Delve Again, gains, Return to Cabin.
	_check("Delve is first", str(rects[0].name).find("Button") >= 0 or rects[0].name == buttons.get_child(0).name)
	for i in rects.size():
		var a: Rect2 = rects[i].r
		_check("non-empty rect %s" % rects[i].name, a.size.x > 8.0 and a.size.y > 8.0)
		_check("visible alpha on %s" % rects[i].name, (buttons.get_child(i) as CanvasItem).modulate.a > 0.9)
		for j in range(i + 1, rects.size()):
			var b: Rect2 = rects[j].r
			var overlap := a.intersects(b)
			## Allow a 1px shared edge from separation rounding; reject real pile-ups.
			if overlap:
				var inter: Rect2 = a.intersection(b)
				overlap = inter.size.x > 2.0 and inter.size.y > 2.0
			_check(
				"%s vs %s do not overlap @ %dx%d" % [rects[i].name, rects[j].name, int(sz.x), int(sz.y)],
				not overlap
			)
		if i == 0 or i == 2:
			_check("%s is clickable" % rects[i].name, bool(rects[i].click))
	## Distinct Y origins — the live bug put all three at the same global y.
	_check(
		"distinct Y origins @ %dx%d" % [int(sz.x), int(sz.y)],
		absf(rects[0].r.position.y - rects[1].r.position.y) > 8.0
		and absf(rects[1].r.position.y - rects[2].r.position.y) > 8.0
	)


func _juice_skips_container_position() -> bool:
	var src := FileAccess.get_file_as_string("res://scripts/fx/juice_ui.gd")
	return src.find("_parent_owns_layout") >= 0 and src.find("not _parent_owns_layout") >= 0


func _set_out() -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	await process_frame


func _check(what: String, ok: bool) -> void:
	if ok:
		print("ok  ", what)
		return
	failed = true
	print("FAIL ", what)


func _finish() -> void:
	print("DEFEAT_LIVE_LAYOUT_FAIL" if failed else "DEFEAT_LIVE_LAYOUT_OK")
	quit(1 if failed else 0)
