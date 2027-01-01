extends SceneTree
## Real OpenGL frames for homecoming Will shelf labels (animate ⇔ pts > 0).
## MUST run windowed (xvfb + opengl3) — headless dummy SubViewports give blank plates.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 -s res://scripts/dev/will_shelf_labels_shots.gd
##
## Writes under /opt/cursor/artifacts/ and design/visual/will-shelf-labels-2026-01-01/.
## Prints WILL_SHELF_LABELS_SHOTS_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const WILL_RULES := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const COPY := preload("res://scripts/player_copy.gd")
const VIEW := Vector2i(1680, 1040)
const ARTIFACTS := "/opt/cursor/artifacts"
const DESIGN_SHOTS := "res://design/visual/will-shelf-labels-2026-01-01"
const OK_MARK := "WILL_SHELF_LABELS_SHOTS_OK"
const FAIL_MARK := "WILL_SHELF_LABELS_SHOTS_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	var design_abs: String = ProjectSettings.globalize_path(DESIGN_SHOTS)
	DirAccess.make_dir_recursive_absolute(design_abs)

	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	## Shots need real wall-clock so floats are still readable.
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	main.home_cabin._save_path_override = "user://will_shelf_labels_shots.json"
	main._playtest_middle()
	for _i in 40:
		await process_frame
	main._campaign.rules["will"]["on"] = true
	main._will_animate_used_new_shelf = true
	if "reduce_motion" in main:
		main.reduce_motion = true
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = true
	_hide_chrome()

	## Silent frame first so leftover burst hearts from scoring shots do not pollute it.
	await _shot_already_silent(design_abs)
	await _shot_first(design_abs)
	await _shot_used_remainder(design_abs)
	await _shot_composite(design_abs)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_labels_shots.json"))
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print(FAIL_MARK, " count=", fails.size())
		for f in fails:
			print("  - ", f)
		quit(1)


func _shot_first(design_abs: String) -> void:
	await _set_out()
	main.hotbar = [main._make_item("sledgehammer")]
	main._will_seen = int(main._outing["will"]["points"])
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_close(true)
	if str(main._will_shelf_kind.get("sledgehammer", "")) != "first":
		_fail("first kind missing")
		return
	if int(main._will_shelf_pts.get("sledgehammer", 0)) <= 0:
		_fail("first pts missing")
		return
	_ok("first kind + pts=%d" % int(main._will_shelf_pts.get("sledgehammer", 0)))
	await main._will_shelf_prepare()
	await _clear_labels()
	var pts: int = int(main._will_shelf_pts.get("sledgehammer", 16))
	await main._will_shelf_burst("sledgehammer")
	var strip = main._will_scroll()
	var line: String = COPY.fill("will.shelf.first", {"n": pts}, "+{n} First time home!")
	var lab: Label = strip.spawn_float_plus(pts, Vector2(840, 420), true, line)
	if lab != null:
		lab.modulate.a = 1.0
		lab.z_index = 4096
		lab.set_meta("will_float_plus", true)
	await _hold_frame()
	if _find_float_substr("First time home") == null:
		_fail("first float not on screen")
	else:
		_ok("first float text=%s" % line)
	await _capture("will-shelf-01-first-time", design_abs)


func _shot_used_remainder(design_abs: String) -> void:
	await _set_out()
	main.hotbar = [main._make_item("net")]
	var net_uid: String = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	WILL_RULES.use_and_clear(main._campaign.rules, main._outing["will"], "net", main._will_item_rank("net"))
	main._will_save()
	main.home_cabin.bank_pending = ["net"]
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_close(true)
	var pts: int = int(main._will_shelf_pts.get("net", 0))
	if str(main._will_shelf_kind.get("net", "")) != "first" or pts <= 0:
		_fail("used-new remainder kind/pts missing")
		return
	_ok("used-new remainder pts=%d" % pts)
	await main._will_shelf_prepare()
	await _clear_labels()
	await main._will_shelf_burst("net")
	var strip = main._will_scroll()
	var line: String = COPY.fill("will.shelf.first", {"n": pts}, "+{n} First time home!")
	var lab: Label = strip.spawn_float_plus(pts, Vector2(840, 420), true, line)
	if lab != null:
		lab.modulate.a = 1.0
		lab.z_index = 4096
	await _hold_frame()
	if _find_float_substr("First time home") == null:
		_fail("used-new float not on screen")
	else:
		_ok("used-new float text=%s" % line)
	await _capture("will-shelf-02-used-remainder", design_abs)


func _shot_already_silent(design_abs: String) -> void:
	## Already-on-shelf / already-homed: no float, no stamp — quiet stage proof.
	await _set_out()
	(main._outing["will"]["homed"] as Dictionary)["da_boot"] = "full"
	main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	main.hotbar = [main._make_item("da_boot")]
	main.home_cabin.swiped["da_boot"] = true
	main.home_cabin.bank_pending.clear()
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_close(true)
	if int(main._will_shelf_pts.get("da_boot", 0)) != 0 \
			or str(main._will_shelf_kind.get("da_boot", "")) != "":
		_fail("already-on-shelf should have no shelf pts/kind")
		return
	if main._will_shelf_should_animate("da_boot"):
		_fail("already-on-shelf must not animate")
		return
	_ok("already-on-shelf silent (no animate, no pts)")
	await _clear_labels()
	await main._will_shelf_burst("da_boot")
	## Explicitly no labels — stage only.
	if main.will_strip != null:
		main.will_strip.go("cabin", true)
	await _hold_frame()
	if _find_float_substr("First time home") != null or _find_stamp_any() != null:
		_fail("already-on-shelf leaked a label")
	else:
		_ok("already-on-shelf frame has no Will shelf label")
	await _capture("will-shelf-03-already-silent", design_abs)


func _shot_composite(design_abs: String) -> void:
	## Side-by-side: unused full + used remainder (both "+N First time home!").
	await _clear_labels()
	var strip = main._will_scroll()
	strip.go("cabin", true)
	var a_line: String = COPY.fill("will.shelf.first", {"n": 16}, "+{n} First time home!")
	var b_line: String = COPY.fill("will.shelf.first", {"n": 4}, "+{n} First time home!")
	var a: Label = strip.spawn_float_plus(16, Vector2(560, 360), true, a_line)
	var b: Label = strip.spawn_float_plus(4, Vector2(1120, 360), true, b_line)
	if a != null:
		a.modulate.a = 1.0
		a.z_index = 4096
	if b != null:
		b.modulate.a = 1.0
		b.z_index = 4096
	await _hold_frame()
	await _capture("will-shelf-04-first-and-remainder", design_abs)


func _hide_chrome() -> void:
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.campaign_map != null and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	for c in main.get_children():
		if c is CanvasItem and c.get_script() != null \
				and str(c.get_script().resource_path).ends_with("held_map.gd"):
			(c as CanvasItem).visible = false


func _hold_frame() -> void:
	_hide_chrome()
	await create_timer(0.08, true, false, true).timeout
	for _f in 6:
		await process_frame


func _capture(stem: String, design_abs: String) -> void:
	_hide_chrome()
	await process_frame
	await process_frame
	var vp := root.get_viewport()
	if vp == null or vp.get_texture() == null:
		_fail("no viewport texture for " + stem)
		return
	var img: Image = vp.get_texture().get_image()
	if img == null or img.get_width() < 8:
		_fail("empty image for " + stem)
		return
	var black := 0
	var samples := 0
	for y in [100, 520, 900]:
		for x in [200, 840, 1400]:
			samples += 1
			var px: Color = img.get_pixel(clampi(x, 0, img.get_width() - 1), clampi(y, 0, img.get_height() - 1))
			if px.r + px.g + px.b < 0.05:
				black += 1
	if black >= samples:
		_fail("blank/black capture for " + stem + " (need xvfb+opengl3)")
		return
	var art: String = "%s/%s.png" % [ARTIFACTS, stem]
	var des: String = "%s/%s.png" % [design_abs, stem]
	if img.save_png(art) != OK:
		_fail("save artifact " + stem)
	else:
		_ok("wrote " + art)
	if img.save_png(des) != OK:
		_fail("save design " + stem)
	else:
		_ok("wrote " + des)


func _find_float_substr(part: String) -> Label:
	for c in main.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus") and (c as Label).text.find(part) >= 0:
			return c as Label
	return null


func _find_stamp_any() -> Control:
	for c in main.get_children():
		if c is Control and (c as Control).has_meta("will_shelf_stamp"):
			return c as Control
	return null


func _clear_labels() -> void:
	for c in main.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus"):
			(c as Label).queue_free()
		elif c is Control and (c as Control).has_meta("will_shelf_stamp"):
			(c as Control).queue_free()
	await process_frame


func _set_out() -> void:
	if main._outing_open():
		main._campaign_abort()
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_hall_ceremony = false
	main._will_seen = int(main._outing.get("will", {}).get("points", 0)) if main._outing.has("will") else 0
	if main.home_cabin != null:
		main.home_cabin.bank_pending = []
	_hide_chrome()
	if main.will_strip != null:
		main.will_strip.go("cabin", true)
	await process_frame
	await process_frame
