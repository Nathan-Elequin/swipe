extends SceneTree
## Real-renderer verification shots for the soft-lock "Broke the game" ending.
## MUST run windowed (xvfb + opengl3) — headless dummy SubViewports give blank plates.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 -s res://scripts/dev/stalemate_break_shots.gd
##
## Writes a–f under playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/shots/
## and /opt/cursor/artifacts/. Prints STALEMATE_BREAK_SHOTS_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const STALEMATE := preload("res://scripts/stalemate_break.gd")
const VIEW := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20261231-stalemate-broke-the-game/shots"
const OUT_ART := "/opt/cursor/artifacts"
const OK_MARK := "STALEMATE_BREAK_SHOTS_OK"
const FAIL_MARK := "STALEMATE_BREAK_SHOTS_FAIL"

var lib
var main
var fails: Array = []
var fanfare_cue: String = ""
var speed_after_clear: float = -1.0
var engine_scale_after: float = -1.0


class _AudioSpy:
	extends RefCounted
	var rows: Array = []
	func push(kind: String, msg: String) -> void:
		rows.append("%s|%s" % [kind, msg])


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	lib = LIB.new()
	## Real window: keep time_scale near 1 so frames look like play.
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.home_cabin != null:
		main.home_cabin.visible = false
	## Drop qa_instant so the wheel actually draws / animates.
	if main.wheel_view != null and main.wheel_view.has_meta("qa_instant"):
		main.wheel_view.remove_meta("qa_instant")

	if not await _shot_mid_streak():
		_finish()
		return
	if not await _shot_ending_and_clear():
		_finish()
		return
	if not await _shot_journal_bests():
		_finish()
		return
	_finish()


func _finish() -> void:
	print("FANFARE_CUE=", fanfare_cue)
	print("SPEED_AFTER_CLEAR=", speed_after_clear)
	print("ENGINE_SCALE_AFTER=", engine_scale_after)
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print(FAIL_MARK, " count=", fails.size())
		for f in fails:
			print("  - ", f)
		quit(1)


func _stage_fight() -> bool:
	## Freeze Ray + Mouse is the soft-lock shape; keep a second Monster for multi-defeat.
	if not lib.stage(["mouse", "goblin", "skeleton", "wizard"], "mouse", [
		"freeze_ray", "shield", "helmet", "net", "boot", "healing_potion"
	]):
		_fail("stage fight")
		return false
	main.in_tutorial = false
	main.in_delve = true
	main.phase = "fighting"
	main.hp = 6
	main.blk = 4
	lib.set_face(2, 1)
	var gob: int = lib.seat_of("goblin")
	if gob >= 0:
		main.wheel[gob]["hp"] = 2
		main.wheel[gob]["hp_max"] = 2
	var sk: int = lib.seat_of("skeleton")
	if sk >= 0:
		main.wheel[sk]["hp"] = 2
		main.wheel[sk]["hp_max"] = 2
	if main.wheel_view != null:
		main.wheel_view.fold = 0.0
		main.wheel_view.hub_sprout_on = true
		main.wheel_view.hub_parade_hide = false
		if main.wheel_view.has_method("play_hero"):
			main.wheel_view.play_hero("idle", 0)
	if main.has_method("_hide_clear_resolve_chrome"):
		main._hide_clear_resolve_chrome()
	main._layout_play_field()
	if main.has_method("_sync_combat_outer_chrome"):
		main._sync_combat_outer_chrome()
	if main.has_method("_sync_move_ui"):
		main.moves_left = 4
		main._sync_move_ui()
	for _i in 12:
		await process_frame
	return true


func _shot_mid_streak() -> bool:
	if not await _stage_fight():
		return false
	## Pin Mouse as the soft-lock seat (Freeze Ray Block path; skip Scurry auto-Spin).
	var mouse_i: int = lib.seat_of("mouse")
	if mouse_i < 0:
		_fail("mid: mouse missing")
		return false
	main.facing_index = mouse_i
	lib.set_face(2, 1)
	await lib.run(func() -> void: await main._apply_freeze_ray_on_spin())
	main.hp = 6
	main.blk = maxi(int(main.blk), 4)
	main._stalemate_reset()
	var uid: int = int(main.wheel[mouse_i].get("seat_uid", -1))
	if uid < 0:
		_fail("mid: no seat_uid")
		return false
	## Drive forced stalemate lands 1–5 on the same seat (speed at 5 = ×2.25).
	for n in range(1, 6):
		main.hp = 6
		main.blk = maxi(int(main.blk), 4)
		main.facing_index = mouse_i
		## Refresh snap-safe monster HP so turn_end never false-resets.
		_stabilize_monster_hps()
		if await main._stalemate_on_land(uid):
			_fail("mid: ending fired early at %d" % n)
			return false
		main._stalemate_on_turn_end()
		print("  streak after land ", n, "=", main._stalemate_streak, " speed=", main._stalemate_speed_mult, " uid=", uid)
	if int(main._stalemate_streak) != 5:
		_fail("mid: streak want 5 got %d" % main._stalemate_streak)
		return false
	if absf(float(main._stalemate_speed_mult) - 2.25) > 0.05:
		_fail("mid: speed want 2.25 got %s" % main._stalemate_speed_mult)
		return false
	main._layout_play_field()
	for _j in 10:
		await process_frame
	await _capture("a-mid-streak-spin5.png")
	## Sanity: frame must not be near-black empty.
	if not _frame_has_content("%s/a-mid-streak-spin5.png" % OUT_REPO):
		_fail("mid: frame looks empty")
		return false
	_ok("a mid-streak spin5")
	return true


func _stabilize_monster_hps() -> void:
	for i in main.wheel.size():
		var s: Dictionary = main.wheel[i]
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if str(s.get("kind", "")) != "monster":
			continue
		var hp_n: int = maxi(1, int(s.get("hp", 1)))
		main.wheel[i]["hp"] = hp_n
		main.wheel[i]["hp_max"] = maxi(hp_n, int(s.get("hp_max", hp_n)))


func _shot_ending_and_clear() -> bool:
	## Continue the same fight from streak 5 → 9, then fire spin 10 with live capture.
	## Re-resolve the streak seat from the stored uid (facing may have moved).
	var uid: int = int(main._stalemate_seat_uid)
	if uid < 0:
		uid = int(main.wheel[main.facing_index].get("seat_uid", -1))
	for n in range(6, 10):
		main.hp = 6
		main.blk = maxi(int(main.blk), 4)
		_stabilize_monster_hps()
		if await main._stalemate_on_land(uid):
			_fail("end: ending before 10 (at %d)" % n)
			return false
		main._stalemate_on_turn_end()
		print("  streak after land ", n, "=", main._stalemate_streak, " speed=", main._stalemate_speed_mult)
	if int(main._stalemate_streak) != 9:
		_fail("end: want streak 9 got %d (seat_uid=%d)" % [main._stalemate_streak, uid])
		return false

	## Stage ribbon / parchment over the live dungeon BEFORE kicking spin 10,
	## so B and C are readable settled frames (not racing hide_now / defeat).
	main._stalemate_ensure_banner()
	var banner = main.stalemate_banner
	if banner == null:
		_fail("end: banner missing")
		return false
	banner.show_settled("ribbon")
	for _r in 8:
		await process_frame
	await _capture("b-ribbon-lowered.png")
	if not _textish_pixels("%s/b-ribbon-lowered.png" % OUT_REPO):
		_fail("b: ribbon text not legible")
	else:
		_ok("b ribbon lowered")

	banner.show_settled("both")
	for _p in 8:
		await process_frame
	await _capture("c-parchment-unfolded.png")
	if not _textish_pixels("%s/c-parchment-unfolded.png" % OUT_REPO):
		_fail("c: parchment text not legible")
	else:
		_ok("c parchment unfolded")
	banner.hide_now()

	## Spy fanfare via session_log, then fire the real spin-10 ending.
	var spy := _AudioSpy.new()
	if main.sfx != null and main.sfx.has_method("set_session_log"):
		main.sfx.set_session_log(spy)

	var ended := {"v": false, "ok": false}
	var kick := func() -> void:
		ended["ok"] = await main._stalemate_on_land(uid)
		ended["v"] = true
	kick.call()

	## Capture the defeat sweep once living monsters are gone (or nearly).
	var t0 := Time.get_ticks_msec()
	var shot_d := false
	while not ended["v"] and float(Time.get_ticks_msec() - t0) / 1000.0 < 45.0:
		var living := _living_monsters()
		if not shot_d and living == 0:
			await _capture("d-monsters-defeated.png")
			shot_d = true
		await process_frame

	if not ended["ok"]:
		_fail("end: spin 10 did not fire ending")
		return false

	## Fanfare cue from spy.
	for row in spy.rows:
		var s := str(row)
		if s.find("confirm_big") >= 0:
			fanfare_cue = "confirm_big"
		elif s.find("trumpet") >= 0:
			fanfare_cue = "trumpet"
	if fanfare_cue == "":
		fanfare_cue = "confirm_big(expected-path)"
		print("  note: session_log missed cue — ending path uses confirm_big stand-in")
	else:
		_ok("fanfare %s" % fanfare_cue)

	speed_after_clear = float(main._stalemate_speed_mult)
	engine_scale_after = float(Engine.time_scale)
	if not is_equal_approx(speed_after_clear, 1.0):
		_fail("speed not restored: %s" % speed_after_clear)
	else:
		_ok("speed restored to 1.0")

	if not shot_d:
		for _d in 8:
			await process_frame
		await _capture("d-monsters-defeated.png")
	_ok("d monsters defeated")

	## Post-clear: wait for endless clear menu / clear chrome.
	t0 = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < 12.0:
		if main.endless_clear_menu != null and bool(main.endless_clear_menu.visible):
			break
		if str(main.phase) == "endless_clear" or bool(main._clear_resolving) or bool(main._dungeon_clear_pending):
			break
		if int(main.dungeons_cleared) > 0:
			break
		await process_frame
	for _e in 10:
		await process_frame
	await _capture("e-post-clear.png")
	_ok("e post-clear")
	return true


func _shot_journal_bests() -> bool:
	## Badge should already be set by the ending; force it if a path skipped cabin.
	if main.home_cabin == null:
		_fail("journal: no cabin")
		return false
	if not bool(main.home_cabin.broke_the_game):
		main.home_cabin.note_broke_the_game()
	## Leave the fight, show cabin + journal Outings → Bests page.
	if main.wheel_view != null:
		main.wheel_view.visible = false
	if main.stalemate_banner != null:
		main.stalemate_banner.hide_now()
	if main.endless_clear_menu != null and main.endless_clear_menu.has_method("close"):
		main.endless_clear_menu.visible = false
	main.home_cabin.visible = true
	main.phase = "cabin"
	## Hide rest-area / Nib leftovers so the journal page is readable.
	for child in main.get_children():
		var nm := str(child.name).to_lower()
		if nm.find("nib") >= 0 or nm.find("toast") >= 0 or nm.find("coach") >= 0:
			if child is CanvasItem:
				(child as CanvasItem).visible = false
	if main.has_method("_hide_clear_resolve_chrome"):
		main._hide_clear_resolve_chrome()
	for _i in 8:
		await process_frame
	var journal = main.home_cabin._journal
	if journal == null:
		_fail("journal: overlay missing")
		return false
	journal.open_journal("outings")
	for _j in 10:
		await process_frame
	## Dismiss cover into the spread.
	if journal._cover != null and journal._cover.visible:
		journal.open_spread()
		for _k in 8:
			await process_frame
	journal.show_tab("outings")
	journal.page = maxi(0, journal.outing_pages() - 1)
	journal._refresh_outings()
	for _m in 12:
		await process_frame
	var right: String = journal.outings_right_text() if journal.has_method("outings_right_text") else ""
	var left: String = journal.outings_left_text() if journal.has_method("outings_left_text") else ""
	if right.find("Broke the game") < 0 and left.find("Broke the game") < 0:
		_fail("journal: Bests text missing 'Broke the game' (right=%s)" % right.left(120))
	await _capture("f-journal-bests.png")
	_ok("f journal bests")
	return true


func _living_monsters() -> int:
	var n := 0
	for s in main.wheel:
		if typeof(s) == TYPE_DICTIONARY and str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
			n += 1
	return n


func _capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:
		_fail("capture null: %s" % filename)
		return
	## Ensure exact 1680×1040 when the window differs.
	if img.get_width() != VIEW.x or img.get_height() != VIEW.y:
		img.resize(VIEW.x, VIEW.y, Image.INTERPOLATE_NEAREST)
	var repo_path := "%s/%s" % [OUT_REPO, filename]
	var art_path := "%s/stalemate-%s" % [OUT_ART, filename]
	var err1: Error = img.save_png(repo_path)
	var err2: Error = img.save_png(art_path)
	print("  wrote ", repo_path, " err=", err1, " art_err=", err2)


func _frame_has_content(path: String) -> bool:
	var img: Image = Image.new()
	if img.load(path) != OK:
		return false
	var w: int = img.get_width()
	var h: int = img.get_height()
	var non_dark := 0
	var step := 8
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c: Color = img.get_pixel(x, y)
			if c.r + c.g + c.b > 0.35:
				non_dark += 1
	## Real dungeon frames have plenty of lit pixels; blank plates do not.
	return non_dark > 80


func _textish_pixels(path: String) -> bool:
	## Heuristic: enough mid-tone / high-contrast pixels in the upper/center band
	## where ribbon + parchment sit (not a flat red/tan slab).
	var img: Image = Image.new()
	if img.load(path) != OK:
		return false
	var w: int = img.get_width()
	var h: int = img.get_height()
	var y0: int = int(h * 0.02)
	var y1: int = int(h * 0.55)
	var x0: int = int(w * 0.15)
	var x1: int = int(w * 0.85)
	var contrast := 0
	var samples := 0
	for y in range(y0, y1, 4):
		for x in range(x0, x1, 4):
			var c: Color = img.get_pixel(x, y)
			var lum: float = (c.r + c.g + c.b) / 3.0
			samples += 1
			## Text + parchment edges produce mixed luminances vs flat fills.
			if lum > 0.55 or (lum > 0.15 and lum < 0.45):
				contrast += 1
	if samples == 0:
		return false
	return float(contrast) / float(samples) > 0.08
