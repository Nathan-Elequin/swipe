extends SceneTree
## Telescope-fan intro: REAL campaign delve, then re-run the fan intro while capturing.
## FIXED viewport crop. Wheel rect must not drift.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/telescope_fan_intro_capture.gd
## Prints TELESCOPE_FAN_INTRO_CAPTURE_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor"
const ARTIFACT_OUT := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)
const FPS := 24
const GIF_W := 480
const STEM := "telescope_fan_intro_staged"
const SHEET_STEM := "telescope_fan_intro_keyframes_staged"
const CROP_X0 := 493
const CROP_Y0 := 0
const CROP_X1 := 1187
const CROP_Y1 := 660
const MIN_GIF_W := 400
const MIN_GIF_H := 400
const DURATION_S := 2.0
const MONSTER_IDS: Array[String] = ["goblin", "skeleton", "ogre", "wizard", "golem", "bandit"]

var lib
var main
var _failed := false
var _recording := false
var _frame_i := 0
var _frame_dir := ""
var _rect_at_lock := Rect2()
var _rect_drift_max := 0.0
var _lock_armed := false
var _frame_imgs: Array = []
var _capture_t0_ms: int = 0
var _hub_seen := false
var _wedge_seen := false


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(abs_out)
	DirAccess.make_dir_recursive_absolute(ARTIFACT_OUT)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		print("TELESCOPE_FAN_INTRO_CAPTURE_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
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

	await _capture_fan(abs_out)

	if _failed:
		print("TELESCOPE_FAN_INTRO_CAPTURE_FAIL")
		quit(1)
	else:
		print("TELESCOPE_FAN_INTRO_CAPTURE_OK")
		quit(0)


func _capture_fan(abs_out: String) -> void:
	_frame_dir = abs_out.path_join(STEM + "_frames")
	DirAccess.make_dir_recursive_absolute(_frame_dir)
	_clear_dir(_frame_dir)
	if main.wheel_view == null:
		_failed = true
		return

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
	print("TELESCOPE_FAN_EXPECTED_ORDER %s" % str(held))

	main._stamp_atk_variants()
	main.wheel_view.seat_pop.clear()
	if main.wheel_view.has_method("clear_seat_slam_state"):
		main.wheel_view.clear_seat_slam_state()
	main.wheel_view.set_slices(main._slices_for_wheel_view(), -1, "none")
	main.wheel_view.hub_sprout_on = false
	main.wheel_view.hub_parade_hide = false
	if "intro_blank" in main.wheel_view:
		main.wheel_view.intro_blank = true
	main.wheel_view.fold = 0.0
	if main.has_method("_hide_clear_resolve_chrome"):
		main._hide_clear_resolve_chrome()
	main._unlock_wheel_layout()
	main._wheel_nest_offset = 0.0
	if main.wheel_view.has_method("reset_nest_visual"):
		## reset clears intro_blank — re-assert blank for the fan.
		main.wheel_view.reset_nest_visual()
	if "intro_blank" in main.wheel_view:
		main.wheel_view.intro_blank = true
	main.wheel_view.hub_sprout_on = false
	main._layout_play_field()
	main._capture_wheel_lock()
	_rect_at_lock = main.wheel_view.get_global_rect()
	print("TELESCOPE_FAN_REST_RECT %s" % str(_rect_at_lock))
	print("TELESCOPE_FAN_FIXED_CROP %d,%d..%d,%d" % [CROP_X0, CROP_Y0, CROP_X1, CROP_Y1])
	## Hard rule: gameplay rect stays near 543,16 594x594.
	if absf(_rect_at_lock.position.x - 543.0) > 8.0 or absf(_rect_at_lock.size.x - 594.0) > 8.0:
		push_warning("wheel rect not at expected gameplay box: %s" % str(_rect_at_lock))

	_frame_i = 0
	_frame_imgs.clear()
	_hub_seen = false
	_wedge_seen = false
	_lock_armed = true
	_rect_drift_max = 0.0
	_recording = true
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.connect(_on_frame_shot)

	_capture_t0_ms = Time.get_ticks_msec()
	await main._phantom_release_enters()
	var total_s: float = float(Time.get_ticks_msec() - _capture_t0_ms) / 1000.0
	for _pad in 12:
		await process_frame
	_recording = false
	if RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.disconnect(_on_frame_shot)
	await process_frame
	await process_frame

	var kept := 0
	for fi2 in _frame_imgs.size():
		var img2: Image = _frame_imgs[fi2]
		if img2 == null:
			continue
		if img2.get_width() < 200 or img2.get_height() < 200:
			push_warning("drop undersized frame %d %dx%d" % [fi2, img2.get_width(), img2.get_height()])
			continue
		img2.save_png(_frame_dir.path_join("frame_%04d.png" % kept))
		kept += 1
	print("TELESCOPE_FAN_FRAMES %d" % kept)
	_frame_imgs.clear()
	if kept < 20:
		push_error("too few frames: %d" % kept)
		_failed = true

	print("TELESCOPE_FAN_TOTAL_INTRO_S %.3f" % total_s)
	print("TELESCOPE_FAN_RECT_DRIFT_PX %.2f" % _rect_drift_max)
	print("TELESCOPE_FAN_SPIN_S %.3f" % float(main.wheel_view.SPIN_DURATION))
	print("TELESCOPE_FAN_HUB_SEEN %s" % str(_hub_seen))
	print("TELESCOPE_FAN_WEDGE_SEEN %s" % str(_wedge_seen))

	var launch_log: Array = []
	if "_telescope_fan_launch_log" in main:
		launch_log = main._telescope_fan_launch_log
	elif "_stone_slam_launch_log" in main:
		launch_log = main._stone_slam_launch_log
	print("TELESCOPE_FAN_LOG %s" % str(launch_log))
	if launch_log.size() < 3:
		push_error("expected wedge launch log entries, got %d" % launch_log.size())
		_failed = true
	if _rect_drift_max > 1.5:
		push_error("wheel rect drifted: %.2f px" % _rect_drift_max)
		_failed = true
	if absf(float(main.wheel_view.SPIN_DURATION) - 1.56) > 0.001:
		push_error("spin duration changed")
		_failed = true
	## Fan should complete near 2.0s (capture + settle may add a little).
	if total_s < 1.6 or total_s > 4.5:
		push_error("intro duration off: %.3f" % total_s)
		_failed = true

	_gif(_frame_dir, abs_out.path_join(STEM + ".gif"))
	_assert_gif_dims(abs_out.path_join(STEM + ".gif"))
	_write_contact_sheet(abs_out, kept, total_s)
	_copy_artifacts(abs_out)

	var gif_abs: String = abs_out.path_join(STEM + ".gif")
	var f := FileAccess.open(gif_abs, FileAccess.READ)
	if f != null:
		var sz: int = f.get_length()
		f.close()
		print("TELESCOPE_FAN_GIF_BYTES %d" % sz)
		if sz > 3 * 1024 * 1024:
			push_error("GIF over 3MB: %d" % sz)
			_failed = true
	else:
		_failed = true


func _copy_artifacts(abs_out: String) -> void:
	for stem in [STEM + ".gif", SHEET_STEM + ".png"]:
		var src: String = abs_out.path_join(stem)
		var dst: String = ARTIFACT_OUT.path_join(stem)
		if FileAccess.file_exists(src):
			DirAccess.copy_absolute(src, dst)
			print("TELESCOPE_FAN_ARTIFACT %s" % dst)


func _on_frame_shot() -> void:
	if not _recording:
		return
	_sample_state()
	_shot_wheel()
	_frame_i += 1


func _sample_state() -> void:
	if main == null or main.wheel_view == null:
		return
	if main.wheel_view.hub_sprout_on and not main.wheel_view.hub_parade_hide:
		_hub_seen = true
	var intro_n = main.get("_telescope_intro_node") if "_telescope_intro_node" in main else null
	if intro_n != null and is_instance_valid(intro_n):
		_wedge_seen = true
		if intro_n.get("_hub_spr") != null and intro_n._hub_spr != null and intro_n._hub_spr.visible:
			_hub_seen = true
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
	return Rect2i(CROP_X0, CROP_Y0, CROP_X1 - CROP_X0, CROP_Y1 - CROP_Y0)


func _shot_wheel() -> void:
	## Drop snapshot frames while WheelIntro is capturing the live hubless/hub textures.
	var intro_n = main.get("_telescope_intro_node") if main != null and "_telescope_intro_node" in main else null
	if intro_n != null and is_instance_valid(intro_n) and bool(intro_n.get("capturing_live")):
		return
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
	_frame_imgs.append(img.duplicate())


func _gif(frame_dir: String, gif_path: String) -> void:
	var abs_frames: String = frame_dir if frame_dir.begins_with("/") else ProjectSettings.globalize_path(frame_dir)
	var abs_gif: String = gif_path if gif_path.begins_with("/") else ProjectSettings.globalize_path(gif_path)
	var vf: String = (
		"scale=%d:-1:flags=neighbor,fps=%d,split[s0][s1];[s0]palettegen=max_colors=96:stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3"
		% [GIF_W, FPS]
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


func _assert_gif_dims(gif_path: String) -> void:
	var abs_gif: String = gif_path if gif_path.begins_with("/") else ProjectSettings.globalize_path(gif_path)
	var out: Array = []
	OS.execute("ffprobe", PackedStringArray([
		"-v", "error", "-select_streams", "v:0",
		"-show_entries", "stream=width,height",
		"-of", "csv=p=0:s=x",
		abs_gif,
	]), out, true, false)
	var dims: String = str(out[0]).strip_edges() if not out.is_empty() else ""
	print("TELESCOPE_FAN_GIF_DIMS %s" % dims)
	var parts: PackedStringArray = dims.split("x")
	if parts.size() < 2:
		push_error("could not read GIF dims: %s" % dims)
		_failed = true
		return
	var gw: int = int(parts[0])
	var gh: int = int(parts[1])
	if gw < MIN_GIF_W or gh < MIN_GIF_H:
		push_error("GIF too small %dx%d" % [gw, gh])
		_failed = true


func _write_contact_sheet(abs_out: String, nframes: int, total_s: float) -> void:
	if nframes < 4:
		push_error("not enough frames for contact sheet")
		_failed = true
		return
	var t_to_fi := func(t: float) -> int:
		if total_s <= 0.001:
			return 0
		return clampi(int(round((t / total_s) * float(nframes - 1))), 0, nframes - 1)
	var times: Array = [0.00, 0.12, 0.40, 0.64, 0.88, 1.10, 1.28, 1.50, 1.66, 1.74, 1.88, 2.00]
	var cleaned: Array[int] = []
	for t in times:
		var fi: int = t_to_fi.call(float(t))
		if cleaned.is_empty() or fi != cleaned[cleaned.size() - 1]:
			cleaned.append(fi)
	while cleaned.size() < 12 and cleaned.size() < nframes:
		var nxt: int = mini(cleaned[cleaned.size() - 1] + 1, nframes - 1)
		if nxt == cleaned[cleaned.size() - 1]:
			break
		cleaned.append(nxt)
	while cleaned.size() > 12:
		cleaned.remove_at(cleaned.size() - 2)
	print("TELESCOPE_FAN_SHEET_FRAMES %s" % str(cleaned))
	var list_path: String = abs_out.path_join("_fan_sheet_list.txt")
	var lf := FileAccess.open(list_path, FileAccess.WRITE)
	if lf == null:
		_failed = true
		return
	for i2 in cleaned.size():
		lf.store_line("file '%s'" % _frame_dir.path_join("frame_%04d.png" % cleaned[i2]))
	lf.close()
	var sheet_path: String = abs_out.path_join(SHEET_STEM + ".png")
	var err: int = OS.execute("ffmpeg", PackedStringArray([
		"-y", "-f", "concat", "-safe", "0", "-i", list_path,
		"-vf", "scale=240:-1:flags=neighbor,tile=3x4",
		"-frames:v", "1", sheet_path,
	]), [], false, false)
	if err != 0 or not FileAccess.file_exists(sheet_path):
		push_error("contact sheet failed")
		_failed = true
	else:
		print("TELESCOPE_FAN_SHEET %s" % sheet_path)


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
