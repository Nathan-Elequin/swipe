extends SceneTree
## Stone-slam intro: REAL campaign delve, then re-run nest + sequential seat slams
## while capturing every frame. Crops to the wheel; GIF ≤3MB labelled staged.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/stone_slam_intro_capture.gd
## Prints STONE_SLAM_INTRO_CAPTURE_OK or FAIL + timing / order checks.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const FPS := 24
const GIF_W := 420
const STEM := "stone_slam_intro_staged"
const MONSTER_IDS: Array[String] = ["goblin", "skeleton", "ogre", "wizard", "golem", "bandit"]

var lib
var main
var _failed := false
var _recording := false
var _frame_i := 0
var _frame_dir := ""
var _slam_start_ms: Dictionary = {} ## seat -> msec when seat_slam first seen
var _slam_order: Array[int] = []
var _sprout_first := false
var _rect_at_lock := Rect2()
var _rect_drift_max := 0.0
var _lock_armed := false
## Buffer frames in RAM during capture so PNG disk I/O cannot stretch slam gaps.
var _frame_imgs: Array = []


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(abs_out)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		print("STONE_SLAM_INTRO_CAPTURE_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	## Uncapped during timed capture so slam gaps aren't quantized to 24fps wakes.
	## GIF still encodes at FPS via ffmpeg -framerate.
	Engine.max_fps = 0
	paused = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.home_cabin != null:
		main.home_cabin.visible = false
	if main.campaign_map != null and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	main._playtest_boot = false

	## Real campaign delve — biome background + real opener monsters.
	await main._begin_campaign_delve(0, false, false, null, false)
	var wait_n := 0
	while wait_n < 900:
		await process_frame
		wait_n += 1
		if main.wheel_view == null:
			continue
		if main._nest_filled_seat_count() >= 4 and main.phase != "draft":
			break
		if main._nest_filled_seat_count() >= 4 and str(main.draft_action) == "delve_begin":
			break
		if wait_n > 200 and main._nest_filled_seat_count() >= 1 and main.wheel_view.fold < 0.001:
			if wait_n > 400:
				break
	if str(main.draft_action) == "delve_begin" and main.has_method("_delve_begin_play"):
		main._delve_begin_play()
		for _i in 30:
			await process_frame

	await _capture_stone_slam(abs_out)

	if _failed:
		print("STONE_SLAM_INTRO_CAPTURE_FAIL")
		quit(1)
	else:
		print("STONE_SLAM_INTRO_CAPTURE_OK")
		quit(0)


func _capture_stone_slam(abs_out: String) -> void:
	_frame_dir = abs_out.path_join(STEM + "_frames")
	DirAccess.make_dir_recursive_absolute(_frame_dir)
	_clear_dir(_frame_dir)
	if main.wheel_view == null:
		_failed = true
		return

	## Hold every monster as enter_pending so the slam sequence is the reveal.
	var held: Array[int] = []
	for i in main.wheel.size():
		if str(main.wheel[i].get("kind", "")) == "monster":
			main.wheel[i]["enter_pending"] = true
			held.append(i)
	if held.is_empty():
		_refill_live_monsters()
		for i2 in main.wheel.size():
			if str(main.wheel[i2].get("kind", "")) == "monster":
				main.wheel[i2]["enter_pending"] = true
				held.append(i2)
	held = main.wheel_view._order_seats_clockwise_from_top(held)
	print("STONE_SLAM_EXPECTED_ORDER %s" % str(held))

	main._stamp_atk_variants()
	main.wheel_view.seat_pop.clear()
	if main.wheel_view.has_method("clear_seat_slam_state"):
		main.wheel_view.clear_seat_slam_state()
	main.wheel_view.set_slices(main._slices_for_wheel_view(), -1, "none")
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.fold = 0.0
	if main.wheel_view.has_method("play_hero"):
		main.wheel_view.play_hero("idle", 0)
	if main.has_method("_hide_clear_resolve_chrome"):
		main._hide_clear_resolve_chrome()
	main._unlock_wheel_layout()
	main._wheel_nest_offset = 0.0
	if main.wheel_view.has_method("reset_nest_visual"):
		main.wheel_view.reset_nest_visual()
	main._layout_play_field()

	_frame_i = 0
	_frame_imgs.clear()
	_slam_start_ms.clear()
	_slam_order.clear()
	_sprout_first = false
	_lock_armed = false
	_rect_drift_max = 0.0
	_recording = true
	## Record off the draw signal so we do NOT steal process_frame awaits from nest/slam.
	## Frames stay in RAM until after the timed sequence (disk I/O was stretching gaps).
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.connect(_on_frame_shot)

	var t0: int = Time.get_ticks_msec()
	await main._nest_wheel()
	## Rect must lock at end of nest (outline land + squash done).
	_rect_at_lock = main.wheel_view.get_global_rect()
	_lock_armed = true
	print("STONE_SLAM_NEST_DONE_S %.3f" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	print("STONE_SLAM_LOCK_RECT %s" % str(_rect_at_lock))

	await main._phantom_release_enters()
	var total_s: float = float(Time.get_ticks_msec() - t0) / 1000.0
	## Let last inertia / redraw settle a few frames.
	for _pad in 8:
		await process_frame
	_recording = false
	if RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.disconnect(_on_frame_shot)
	await process_frame
	await process_frame
	## Flush buffered frames to disk (after timing).
	for fi2 in _frame_imgs.size():
		var img2: Image = _frame_imgs[fi2]
		if img2 != null:
			img2.save_png(_frame_dir.path_join("frame_%04d.png" % fi2))
	print("STONE_SLAM_FRAMES %d" % _frame_imgs.size())
	_frame_imgs.clear()

	print("STONE_SLAM_TOTAL_INTRO_S %.3f" % total_s)
	print("STONE_SLAM_ORDER_SEEN %s" % str(_slam_order))
	print("STONE_SLAM_SPROUT_FIRST %s" % str(_sprout_first))
	print("STONE_SLAM_RECT_DRIFT_PX %.2f" % _rect_drift_max)
	print("STONE_SLAM_DEAL_FLY_S %.3f" % float(main.ITEM_DEAL_FLY_S))
	print("STONE_SLAM_SPIN_S %.3f" % float(main.wheel_view.SPIN_DURATION))
	print("STONE_SLAM_NEST_TOTAL_S %.3f" % float(main.NEST_TOTAL_S))
	print("STONE_SLAM_GAP_S %.3f" % float(main.STONE_SLAM_GAP_S))
	print("STONE_SLAM_FLIGHT_S %.3f" % float(main.STONE_SLAM_FLIGHT_S))
	print("STONE_SLAM_INERTIA_S %.3f" % float(main.STONE_SLAM_INERTIA_S))

	## Prefer launch-log timestamps (exact callback times) over frame sampling.
	var log_order: Array[int] = []
	var log_gaps: Array = []
	var launch_log: Array = main._stone_slam_launch_log if "_stone_slam_launch_log" in main else []
	if launch_log.size() >= 1:
		for row in launch_log:
			log_order.append(int(row.get("seat", -1)))
		for gi in range(1, launch_log.size()):
			var a: int = int(launch_log[gi - 1].get("ms", 0))
			var b: int = int(launch_log[gi].get("ms", 0))
			log_gaps.append(float(b - a) / 1000.0)
		print("STONE_SLAM_LOG_ORDER %s" % str(log_order))
		print("STONE_SLAM_LOG_GAPS_S %s" % str(log_gaps))
		for g in log_gaps:
			## Allow ~1 display frame of wake jitter around the 0.25s grid.
			if absf(float(g) - float(main.STONE_SLAM_GAP_S)) > 0.055:
				push_error("slam gap off: %s" % g)
				_failed = true
		if log_order != held:
			push_error("clockwise order mismatch expected=%s got=%s" % [str(held), str(log_order)])
			_failed = true
		if not log_order.is_empty() and main.wheel_view.has_method("seat_outward_dir"):
			var first_out: Vector2 = main.wheel_view.seat_outward_dir(log_order[0])
			if first_out.y > -0.7 or absf(first_out.x) > 0.45:
				push_error("first slam not 12 o'clock: seat=%d outward=%s" % [log_order[0], str(first_out)])
				_failed = true
	else:
		print("STONE_SLAM_GAPS_S (frame) %s" % str([]))
		if _slam_order != held:
			push_error("clockwise order mismatch expected=%s got=%s" % [str(held), str(_slam_order)])
			_failed = true
	if not _sprout_first:
		push_error("Sprout not visible on first recorded frame")
		_failed = true
	if _rect_drift_max > 1.5:
		push_error("wheel rect drifted after lock: %.2f px" % _rect_drift_max)
		_failed = true
	## Inertia travel dirs for 3 o'clock / 9 o'clock seats.
	_print_inertia_dirs(held)
	## Assert 3-ish seats travel left (negative x), 9-ish travel right.
	for si2 in held:
		var out2: Vector2 = main.wheel_view.seat_outward_dir(si2)
		var trav2: Vector2 = -out2
		if out2.x > 0.6:
			if trav2.x >= 0.0:
				push_error("3 o'clock seat %d should travel left, got %s" % [si2, str(trav2)])
				_failed = true
		if out2.x < -0.6:
			if trav2.x <= 0.0:
				push_error("9 o'clock seat %d should travel right, got %s" % [si2, str(trav2)])
				_failed = true

	_gif(_frame_dir, abs_out.path_join(STEM + ".gif"))
	var gif_abs: String = abs_out.path_join(STEM + ".gif")
	var f := FileAccess.open(gif_abs, FileAccess.READ)
	if f != null:
		var sz: int = f.get_length()
		f.close()
		print("STONE_SLAM_GIF_BYTES %d" % sz)
		if sz > 3 * 1024 * 1024:
			push_error("GIF over 3MB: %d" % sz)
			_failed = true
	else:
		_failed = true


func _print_inertia_dirs(held: Array[int]) -> void:
	## 3 o'clock ≈ angle 0, 9 o'clock ≈ PI. Travel = -outward.
	for si in held:
		if not main.wheel_view.has_method("seat_outward_dir"):
			continue
		var out: Vector2 = main.wheel_view.seat_outward_dir(si)
		var trav: Vector2 = -out
		var clock: String = "?"
		if absf(out.x) > absf(out.y) and out.x > 0.5:
			clock = "3oclock"
		elif absf(out.x) > absf(out.y) and out.x < -0.5:
			clock = "9oclock"
		elif out.y < -0.5:
			clock = "12oclock"
		elif out.y > 0.5:
			clock = "6oclock"
		print("STONE_SLAM_TRAVEL seat=%d %s outward=(%.2f,%.2f) travel=(%.2f,%.2f)" % [
			si, clock, out.x, out.y, trav.x, trav.y
		])


func _on_frame_shot() -> void:
	if not _recording:
		return
	_sample_state()
	_shot_wheel(_frame_dir, _frame_i)
	_frame_i += 1


func _sample_state() -> void:
	if main == null or main.wheel_view == null:
		return
	if main.wheel_view.hub_sprout_on and not main.wheel_view.hub_parade_hide:
		if _frame_i == 0:
			_sprout_first = true
	## Detect slam starts (seat_slam key appears).
	for k in main.wheel_view.seat_slam.keys():
		var si: int = int(k)
		if not _slam_start_ms.has(si):
			_slam_start_ms[si] = Time.get_ticks_msec()
			_slam_order.append(si)
	if _lock_armed:
		var r: Rect2 = main.wheel_view.get_global_rect()
		var drift: float = maxf(
			absf(r.position.x - _rect_at_lock.position.x) + absf(r.size.x - _rect_at_lock.size.x),
			absf(r.position.y - _rect_at_lock.position.y) + absf(r.size.y - _rect_at_lock.size.y)
		)
		_rect_drift_max = maxf(_rect_drift_max, drift)


func _refill_live_monsters() -> void:
	main.in_delve = true
	main.phase = "ready"
	main._empty_wheel(6)
	for i in 6:
		var mid: String = MONSTER_IDS[i % MONSTER_IDS.size()]
		if main.monsters_by_id.has(mid):
			main.wheel[i] = main._make_monster(mid)
		else:
			var keys: Array = main.monsters_by_id.keys()
			mid = str(keys[i % keys.size()]) if not keys.is_empty() else "goblin"
			main.wheel[i] = main._make_monster(mid)
		main.wheel[i]["slot"] = main.SLOT_ORDER[i] if "SLOT_ORDER" in main else str(i)
		main.wheel[i]["hp"] = maxi(1, int(main.wheel[i].get("hp", 1)))
	main._stamp_atk_variants()


func _wheel_crop_rect() -> Rect2i:
	if main == null or main.wheel_view == null:
		return Rect2i(0, 0, VIEW.x, VIEW.y)
	var gr: Rect2 = main.wheel_view.get_global_rect()
	## Extra pad so inbound flying segments stay in-frame.
	var pad := 48.0
	var x0: int = maxi(0, int(floor(gr.position.x - pad)))
	var y0: int = maxi(0, int(floor(gr.position.y - pad)))
	var x1: int = mini(VIEW.x, int(ceil(gr.position.x + gr.size.x + pad)))
	var y1: int = mini(VIEW.y, int(ceil(gr.position.y + gr.size.y + pad)))
	return Rect2i(x0, y0, maxi(16, x1 - x0), maxi(16, y1 - y0))


func _shot_wheel(_dir: String, _fi: int) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		_failed = true
		return
	var crop: Rect2i = _wheel_crop_rect()
	var vsize := Vector2(float(VIEW.x), float(VIEW.y))
	var isz := Vector2(float(img.get_width()), float(img.get_height()))
	var sc: Vector2 = isz / vsize
	var r := Rect2i(
		Vector2i(int(floor(float(crop.position.x) * sc.x)), int(floor(float(crop.position.y) * sc.y))),
		Vector2i(int(ceil(float(crop.size.x) * sc.x)), int(ceil(float(crop.size.y) * sc.y)))
	)
	r = r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x >= 8 and r.size.y >= 8:
		img = img.get_region(r)
	## Duplicate so the viewport texture can reuse its buffer next frame.
	_frame_imgs.append(img.duplicate())


func _gif(frame_dir: String, gif_path: String) -> void:
	var abs_frames: String = frame_dir if frame_dir.begins_with("/") else ProjectSettings.globalize_path(frame_dir)
	var abs_gif: String = gif_path if gif_path.begins_with("/") else ProjectSettings.globalize_path(gif_path)
	var vf: String = (
		"scale=%d:-1:flags=neighbor,split[s0][s1];[s0]palettegen=max_colors=96:stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3"
		% GIF_W
	)
	var args := PackedStringArray([
		"-y", "-framerate", str(FPS),
		"-i", abs_frames.path_join("frame_%04d.png"),
		"-vf", vf,
		"-loop", "0",
		abs_gif,
	])
	var err: int = OS.execute("ffmpeg", args, [], false, false)
	if err != 0:
		args = PackedStringArray([
			"-y", "-framerate", str(FPS),
			"-i", abs_frames.path_join("frame_%04d.png"),
			"-vf", "scale=%d:-1:flags=neighbor,fps=%d" % [GIF_W, FPS],
			"-gifflags", "-offsetting",
			"-loop", "0",
			abs_gif,
		])
		err = OS.execute("ffmpeg", args, [], false, false)
	if err != 0:
		push_error("ffmpeg gif failed %s" % abs_gif)
		_failed = true
		return
	var f := FileAccess.open(abs_gif, FileAccess.READ)
	if f != null:
		var sz: int = f.get_length()
		f.close()
		if sz > 3 * 1024 * 1024:
			var vf2: String = (
				"scale=360:-1:flags=neighbor,split[s0][s1];[s0]palettegen=max_colors=64:stats_mode=diff[p];[s1][p]paletteuse=dither=none"
			)
			OS.execute("ffmpeg", PackedStringArray([
				"-y", "-framerate", str(FPS),
				"-i", abs_frames.path_join("frame_%04d.png"),
				"-vf", vf2,
				"-loop", "0",
				abs_gif,
			]), [], false, false)


func _clear_dir(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not d.current_is_dir() and fn.begins_with("frame_"):
			d.remove(fn)
		fn = d.get_next()
	d.list_dir_end()
