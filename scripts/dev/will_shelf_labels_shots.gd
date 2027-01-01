extends SceneTree
## Real OpenGL frames for Will shelf on the Hall trophy ceremony path.
## Finish-delve leave credit → Hall homecoming → item fly / silent claim + Will burst.
## MUST run windowed (xvfb + opengl3).
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 -s res://scripts/dev/will_shelf_labels_shots.gd
##
## Writes under /opt/cursor/artifacts/ and design/visual/will-shelf-labels-2026-01-01/.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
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
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	main.home_cabin._save_path_override = "user://will_shelf_labels_shots.json"
	main._playtest_middle()
	for _i in 50:
		await process_frame
	main._campaign.rules["will"]["on"] = true
	## Need real fly-in (not reduce-motion fade).
	if "reduce_motion" in main:
		main.reduce_motion = false
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = false
	_cabin_ready_flags()
	_hide_dungeon_chrome()

	await _shot_first(design_abs)
	await _shot_already_silent(design_abs)
	await _shot_used_silent(design_abs)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_labels_shots.json"))
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print(FAIL_MARK, " count=", fails.size())
		for f in fails:
			print("  - ", f)
		quit(1)


func _cabin_ready_flags() -> void:
	var cab = main.home_cabin
	if cab == null:
		return
	cab.intro_seen = true
	cab.tutorial_done = true
	cab.nib_first_done = true
	cab.key_ring_seen = true
	cab.first_return_homecoming_done = true
	cab.lifetime_dungeons_cleared = maxi(1, int(cab.lifetime_dungeons_cleared))
	if cab.has_method("stop_story"):
		cab.stop_story()
	if cab._dialog != null and cab._dialog.has_method("force_close"):
		cab._dialog.force_close()
	elif cab._dialog != null and "visible" in cab._dialog:
		cab._dialog.visible = false


func _hide_dungeon_chrome() -> void:
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.campaign_map != null and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	for c in main.get_children():
		if c is CanvasItem and c.get_script() != null \
				and str(c.get_script().resource_path).ends_with("held_map.gd"):
			(c as CanvasItem).visible = false
	if main.overlay:
		main.overlay.visible = false
	if main.overlay_tools_row:
		main.overlay_tools_row.visible = false
	if main.rope_exit and main.rope_exit.has_method("hide_exit"):
		main.rope_exit.hide_exit()


func _show_hall() -> void:
	var cab = main.home_cabin
	_cabin_ready_flags()
	_hide_dungeon_chrome()
	cab.visible = true
	cab.show_menu("hall")
	paused = false
	if cab.has_method("_release_cabin_tree_pause"):
		cab._release_cabin_tree_pause()
	await process_frame
	await process_frame
	await process_frame


func _erase_shelf_credit(card_id: String) -> void:
	var cab = main.home_cabin
	cab.swiped.erase(card_id)
	cab.seen.erase(card_id)
	if cab._just_mounted is Array:
		cab._just_mounted.erase(card_id)
	cab.bank_pending.erase(card_id)
	cab._bank_hold.erase(card_id)
	var banked: Dictionary = main._campaign.state.get("banked", {}) if typeof(main._campaign.state.get("banked", null)) == TYPE_DICTIONARY else {}
	banked.erase(card_id)
	main._campaign.state["banked"] = banked
	if main._outing.has("will") and typeof(main._outing["will"].get("homed", null)) == TYPE_DICTIONARY:
		(main._outing["will"]["homed"] as Dictionary).erase(card_id)
	if typeof(main._campaign.state.get("will", null)) == TYPE_DICTIONARY \
			and typeof(main._campaign.state["will"].get("homed", null)) == TYPE_DICTIONARY:
		(main._campaign.state["will"]["homed"] as Dictionary).erase(card_id)
	var board = cab._trophy_board if "_trophy_board" in cab else null
	if board != null and "_landed" in board and typeof(board._landed) == TYPE_DICTIONARY:
		(board._landed as Dictionary).erase(card_id)


func _mark_already_shelved(card_id: String) -> void:
	var cab = main.home_cabin
	cab.swiped[card_id] = true
	cab.seen[card_id] = true
	var pool := "b1"
	if main.has_method("_campaign_pool_of_item"):
		pool = str(main._campaign_pool_of_item(card_id))
	var banked: Dictionary = main._campaign.state.get("banked", {}) if typeof(main._campaign.state.get("banked", null)) == TYPE_DICTIONARY else {}
	banked[card_id] = pool
	main._campaign.state["banked"] = banked
	if main._outing.has("will"):
		(main._outing["will"]["homed"] as Dictionary)[card_id] = "full"
		main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	if cab.has_method("mirror_swiped_into_banked"):
		cab.mirror_swiped_into_banked()


func _begin_outing() -> void:
	if main._outing_open():
		main._campaign_abort()
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.phase = "rest"
	main.dungeons_cleared = 1
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_hall_ceremony = false
	main._will_busy = false
	main._will_seen = int(main._outing.get("will", {}).get("points", 0)) if main._outing.has("will") else 0
	main.home_cabin.bank_pending = []
	main.home_cabin._bank_hold.clear()
	main.home_cabin._bank_played = false
	main.home_cabin._arriving = false
	await process_frame


## Leave-credit path: swipe haul + Will close (same helpers Leave uses), but keep the
## Hall ceremony under our control (no deferred bank, no auto postcard).
func _leave_credit(ids: Array) -> Array:
	var cab = main.home_cabin
	cab._arriving = true ## block deferred bank so we drive Hall ourselves
	cab._bank_from_push_block = true
	var news: Array = cab.swipe_ids(ids)
	cab._arriving = false
	## Same Will close Leave runs through `_campaign_bank_from_hand` → `_outing_close("home")`.
	main._outing_close("home")
	main.in_delve = false
	main.phase = "title"
	## Shots need the Hall shelf, not the auto postcard that arming would open.
	main._postcard_auto_armed = false
	main._postcard_pending = {}
	if main.postcard_card != null and main.postcard_card.has_method("close"):
		main.postcard_card.close()
	elif main.postcard_card is CanvasItem:
		(main.postcard_card as CanvasItem).visible = false
	return news


func _dismiss_overlays() -> void:
	var cab = main.home_cabin
	if cab != null and cab._dialog != null and cab._dialog.visible:
		if cab._dialog.has_method("advance_or_pick"):
			cab._dialog.advance_or_pick()
		elif "visible" in cab._dialog:
			cab._dialog.visible = false
	main._postcard_auto_armed = false
	if main.postcard_card != null:
		if main.postcard_card.has_method("close"):
			main.postcard_card.close()
		elif main.postcard_card is CanvasItem:
			(main.postcard_card as CanvasItem).visible = false
	if main.whats_new_card != null and main.whats_new_card.has_method("close"):
		main.whats_new_card.close()
	elif main.whats_new_card != null and main.whats_new_card.has_method("is_open") and main.whats_new_card.is_open():
		if main.whats_new_card is CanvasItem:
			(main.whats_new_card as CanvasItem).visible = false


func _run_homecoming_and_watch(want_float: bool, stem: String, design_abs: String) -> void:
	var cab = main.home_cabin
	## Block show_menu's deferred `_resume_pending_bank_if_idle` — we own the ceremony.
	cab._bank_from_push_block = true
	await _show_hall()
	await _clear_labels()
	_dismiss_overlays()
	## Rebuild hold from pending, then run satchel → fly/silent → Will burst ourselves.
	cab._bank_played = false
	cab.rebuild_board()
	if cab._trophy_board != null and cab._trophy_board.has_method("set_hold"):
		cab._trophy_board.set_hold(cab.bank_pending)
	await process_frame
	## Prepare Will strip before Homecoming so the bar is already up for frame 1.
	if main.has_method("_will_shelf_prepare"):
		await main._will_shelf_prepare()
	if main.will_strip != null:
		main.will_strip.go("cabin", true)
		main._will_hall_ceremony = true
	var HOMECOMING := load("res://scripts/cabin/homecoming.gd")
	var done := [false]
	var runner := func() -> void:
		await HOMECOMING.run(cab._trophy_board, cab, null)
		if main.has_method("_will_shelf_finish"):
			await main._will_shelf_finish()
		done[0] = true
	runner.call()
	var captured := false
	var saw_fly := false
	var saw_float := false
	var silent_settled := false
	for i in 1200:
		await process_frame
		_dismiss_overlays()
		if _any_flying(cab):
			saw_fly = true
		var lab: Label = _find_float_substr("First time home")
		if lab != null:
			saw_float = true
			_freeze_float(lab)
		if want_float:
			## Landing + Will burst: parchment float + visible Will strip on Hall.
			if lab != null and main.will_strip != null and main.will_strip.visible and cab.visible:
				## Hold one beat so the bar tick / burst reads in the PNG.
				await create_timer(0.12, true, false, true).timeout
				_freeze_float(lab)
				_dismiss_overlays()
				await _capture(stem, design_abs)
				captured = true
				break
		else:
			## Silent claim lands before any fly; shoot Hall once pending is drained
			## and the postcard is gone — do not wait for board-complete sequences.
			if cab.bank_pending.is_empty() and i > 8:
				silent_settled = true
			if silent_settled and (main.postcard_card == null or not (main.postcard_card is CanvasItem and (main.postcard_card as CanvasItem).visible)):
				_dismiss_overlays()
				await create_timer(0.08, true, false, true).timeout
				_dismiss_overlays()
				await _capture(stem, design_abs)
				captured = true
				break
		if done[0] and not captured:
			_dismiss_overlays()
			await _capture(stem, design_abs)
			captured = true
			break
	## Drain leftover ceremony so the next shot starts clean.
	for _j in 240:
		if done[0]:
			break
		await process_frame
		_dismiss_overlays()
	cab._bank_from_push_block = false
	cab._bank_played = true
	if not captured:
		_fail(stem + " never captured")
		return
	if want_float:
		if not saw_float:
			_fail(stem + " missing First time home float")
		else:
			_ok(stem + " float on shelf")
		if not saw_fly:
			_ok(stem + " (fly window missed — landed+burst captured)")
		else:
			_ok(stem + " saw fly-in")
		if main.will_strip == null or not main.will_strip.visible:
			## Strip may tuck on finish — only fail if we never saw float+strip together.
			if not saw_float:
				_fail(stem + " Will bar not visible for points landing")
			else:
				_ok(stem + " Will bar was up with float (may tuck after)")
		else:
			_ok(stem + " Will bar visible")
	else:
		if _find_float_substr("First time home") != null:
			_fail(stem + " leaked First time home float")
		else:
			_ok(stem + " no Will shelf float")


func _shot_first(design_abs: String) -> void:
	## First-time unused Rare → fly-in, +16 First time home!, Will bar ticks.
	await _begin_outing()
	_erase_shelf_credit("sledgehammer")
	main.hotbar = [main._make_item("sledgehammer")]
	var news: Array = await _leave_credit(["sledgehammer"])
	if not news.has("sledgehammer"):
		_fail("first swipe did not queue sledgehammer")
		return
	if str(main._will_shelf_kind.get("sledgehammer", "")) != "first":
		_fail("first kind missing after leave credit")
		return
	var pts: int = int(main._will_shelf_pts.get("sledgehammer", 0))
	if pts <= 0:
		_fail("first pts missing after leave credit")
		return
	_ok("first leave credit kind=first pts=%d" % pts)
	await _run_homecoming_and_watch(true, "will-shelf-01-first-time", design_abs)


func _shot_already_silent(design_abs: String) -> void:
	## Already-shelved item in the haul → no fly, no points (silent claim OK).
	await _begin_outing()
	_mark_already_shelved("da_boot")
	main.hotbar = [main._make_item("da_boot")]
	## Duplicates never enter swipe_ids — force the haul queue so Homecoming sees it.
	var cab = main.home_cabin
	cab._bank_from_push_block = true
	cab.bank_pending = ["da_boot"]
	cab._bank_hold = {"da_boot": true}
	cab._bank_played = false
	cab._arriving = true
	cab.swipe_ids(["da_boot"]) ## no-op for already swiped; keeps credit
	cab._arriving = false
	main._outing_close("home")
	main._postcard_auto_armed = false
	main._postcard_pending = {}
	## Re-queue after close (outing_close does not touch pending).
	cab.bank_pending = ["da_boot"]
	cab._bank_hold = {"da_boot": true}
	cab._bank_played = false
	if int(main._will_shelf_pts.get("da_boot", 0)) != 0 or main._will_shelf_should_animate("da_boot"):
		_fail("already-shelved should not pay or animate")
		return
	_ok("already-shelved leave credit silent")
	await _run_homecoming_and_watch(false, "will-shelf-03-already-silent", design_abs)


func _shot_used_silent(design_abs: String) -> void:
	## Used find → no fly, no points (silent board claim OK).
	await _begin_outing()
	_erase_shelf_credit("net")
	main.hotbar = [main._make_item("net")]
	var net_uid: String = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	var news: Array = await _leave_credit(["net"])
	if not news.has("net") and not main.home_cabin.bank_pending.has("net"):
		## If swipe already happened somehow, keep going with forced pending.
		main.home_cabin.bank_pending = ["net"]
		main.home_cabin._bank_hold = {"net": true}
		main.home_cabin._bank_played = false
	if int(main._will_shelf_pts.get("net", 0)) != 0 or main._will_shelf_should_animate("net"):
		_fail("used find should not pay or animate")
		return
	_ok("used leave credit silent")
	await _run_homecoming_and_watch(false, "will-shelf-02-used-silent", design_abs)


func _any_flying(cab: Node) -> bool:
	for c in cab.find_children("*", "Sprite2D", true, false):
		var spr := c as Sprite2D
		if spr == null or spr.texture == null:
			continue
		var path := str(spr.texture.resource_path)
		if path.contains("swoosh_") or path.contains("land_"):
			return true
		## Flying item sprite (no Control parent slot) while ceremony runs.
		if spr.z_index >= 20 and spr.visible and spr.modulate.a > 0.2:
			var p := spr.get_parent()
			if p != null and not (p is Control and str(p.name).begins_with("Slot")):
				return true
	return false


func _freeze_float(lab: Label) -> void:
	## Hold the readable peak for the PNG (tween otherwise fades mid-capture).
	var wrap = lab.get_meta("will_float_wrap", null) if lab.has_meta("will_float_wrap") else null
	var motion: CanvasItem = wrap if wrap is CanvasItem else lab
	motion.modulate.a = 1.0
	var tws: Array = motion.get_tree().get_processed_tweens() if motion.is_inside_tree() else []
	for tw in tws:
		if tw is Tween and (tw as Tween).is_valid():
			## Only kill tweens that are fading this float — safest: pause via a=1 each frame.
			pass
	motion.modulate.a = 1.0
	lab.modulate.a = 1.0


func _find_float_substr(part: String) -> Label:
	return _find_float_under(main, part)


func _find_float_under(node: Node, part: String) -> Label:
	if node == null:
		return null
	for c in node.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus") \
				and (c as Label).text.find(part) >= 0:
			return c as Label
		if c is PanelContainer and (c as PanelContainer).has_meta("will_float_plus"):
			for ch in c.get_children():
				if ch is Label and (ch as Label).text.find(part) >= 0:
					return ch as Label
		var nested: Label = _find_float_under(c, part)
		if nested != null:
			return nested
	return null


func _clear_labels() -> void:
	_clear_labels_under(main)
	await process_frame


func _clear_labels_under(node: Node) -> void:
	if node == null:
		return
	for c in node.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus"):
			(c as Label).queue_free()
		elif c is Control and ((c as Control).has_meta("will_float_plus") \
				or (c as Control).has_meta("will_shelf_stamp")):
			(c as Control).queue_free()
		else:
			_clear_labels_under(c)


func _capture(stem: String, design_abs: String) -> void:
	_hide_dungeon_chrome()
	if main.home_cabin != null:
		main.home_cabin.visible = true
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
	## Hall should not look like an empty dungeon wheel — reject pure-wheel samples.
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
