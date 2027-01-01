extends SceneTree
## Victory seal exit: REAL campaign delve, then a real clear_parade exit.
## Fresh boot → _begin_campaign_delve → wait for ready → snapshot seeds →
## play death beats → run clear_parade (no forced Sprout poses) while recording.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/victory_seal_exit_capture.gd
## Prints VICTORY_SEAL_EXIT_CAPTURE_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const FPS := 24
const GIF_W := 480
const STEM := "victory_seal_exit"
const SHEET_STEM := "victory_seal_exit_keyframes"
## Staged capture label (not a full player-input clear of every seat).
const STAGED_NOTE := "staged capture — campaign delve boot + injected slay + real clear_parade; not a real playthrough"
const CROP_X0 := 493
const CROP_Y0 := 0
const CROP_X1 := 1187
const CROP_Y1 := 660
const MIN_GIF_W := 400
const MIN_GIF_H := 400

var lib
var main
var _failed := false
var _recording := false
var _frame_i := 0
var _frame_dir := ""
var _frame_imgs: Array = []
var _rect_at_lock := Rect2()
var _rect_drift_max := 0.0
var _lock_armed := false
var _sprout_scale_0 := 0.0
var _sprout_scale_max_delta := 0.0


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(abs_out)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		print("VICTORY_SEAL_EXIT_CAPTURE_FAIL boot")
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

	## Fresh campaign delve (biome art + real openers).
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
		for _i in 45:
			await process_frame

	## Ensure seeds snapshotted after openers (begin_play already calls this).
	if main.victory_seed_ids.is_empty() and main.has_method("_snapshot_victory_seeds"):
		main._snapshot_victory_seeds()
	print("VICTORY_SEAL_SEEDS %s" % str(main.victory_seed_ids))
	print("VICTORY_SEAL_POOL %s" % str(main._victory_seal_pool_id() if main.has_method("_victory_seal_pool_id") else "?"))
	## Capture mode: real campaign delve boot + nest, then injected play_slay death
	## anims + real clear_parade (no forced Sprout poses). Not a full player-input
	## clear of every seat — frame 1 is a real death anim on a real campaign wheel.
	print("VICTORY_SEAL_CAPTURE_MODE campaign_delve+injected_slay+real_clear_parade")
	print("VICTORY_SEAL_CAPTURE_STAGED %s" % STAGED_NOTE)

	await _capture_seal_exit(abs_out)

	if _failed:
		print("VICTORY_SEAL_EXIT_CAPTURE_FAIL")
		quit(1)
	else:
		print("VICTORY_SEAL_EXIT_CAPTURE_OK")
		quit(0)


func _capture_seal_exit(abs_out: String) -> void:
	_frame_dir = abs_out.path_join(STEM + "_frames")
	DirAccess.make_dir_recursive_absolute(_frame_dir)
	_clear_dir(_frame_dir)
	if main.wheel_view == null:
		_failed = true
		return

	## Keep the live seeded cast for the seal etchings; vacate for the exit beat.
	## Injected path: play real death anims, then run clear_parade (no forced poses).
	main.in_delve = true
	main.phase = "ready"
	main._hide_clear_resolve_chrome()
	main._layout_play_field()
	for _w in 8:
		await process_frame

	_rect_at_lock = main.wheel_view.get_global_rect()
	_sprout_scale_0 = main.wheel_view.hub_sprout_draw_px()
	_lock_armed = true
	_rect_drift_max = 0.0
	_sprout_scale_max_delta = 0.0
	print("VICTORY_SEAL_REST_RECT %s" % str(_rect_at_lock))
	print("VICTORY_SEAL_SPROUT_PX %.2f" % _sprout_scale_0)

	## Death beats on living seats (injected — real play_slay, not a forced Sprout pose).
	var kills: Array[int] = []
	for i in main.wheel.size():
		if str(main.wheel[i].get("kind", "")) == "monster" and int(main.wheel[i].get("hp", 0)) > 0:
			kills.append(i)
	if kills.is_empty():
		## Delve may already be mid-fight empty; refill seats so death anims exist,
		## but keep victory_seed_ids from the real opening snapshot.
		_refill_for_death_only()
		for i2 in main.wheel.size():
			if str(main.wheel[i2].get("kind", "")) == "monster":
				kills.append(i2)
	main._clear_final_kills = kills.duplicate()

	_frame_i = 0
	_frame_imgs.clear()
	_recording = true
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.connect(_on_frame_shot)

	if main.wheel_view.has_method("play_slay"):
		for si in kills:
			main.wheel_view.play_slay(si, true)
		for _df in int(ceil(0.28 * float(FPS))):
			await process_frame

	## Wood-only front face for the flip, then vacate.
	if main.wheel_view.has_method("capture_live_wood_atlas"):
		await main.wheel_view.capture_live_wood_atlas()
	for si3 in main.wheel.size():
		main.wheel[si3] = {
			"kind": "empty",
			"slot": main.SLOT_ORDER[si3] if "SLOT_ORDER" in main else str(si3),
			"delve_hole": false,
		}
	main.wheel_view.set_slices(main.wheel, -1, "none")
	main.wheel_view.fold = 0.0
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main._hide_clear_resolve_chrome()
	await process_frame

	## Real clear_parade — owns Sprout poses (proud/crouch/jump). No forced poses here.
	var parade = preload("res://scripts/cabin/clear_parade.gd").new()
	parade.process_mode = Node.PROCESS_MODE_ALWAYS
	main.add_child(parade)
	if parade.has_method("set_collapse_kills"):
		parade.set_collapse_kills(kills)
	## Visual-only: skip dungeon-clear save/log for capture.
	main._clear_commit_visual_only = true
	main._clear_committed = false
	await parade.run(main.wheel_view, main.art, Callable(), false)
	for _pad in 8:
		await process_frame
	_recording = false
	if RenderingServer.frame_post_draw.is_connected(_on_frame_shot):
		RenderingServer.frame_post_draw.disconnect(_on_frame_shot)
	## After the seal grind, the base wheel must stay blank (no empty disc).
	if not bool(main.wheel_view.get("victory_exit_blank")):
		push_error("victory_exit_blank false after clear_parade — empty wheel would linger")
		_failed = true
	else:
		print("VICTORY_SEAL_BLANK_AFTER_EXIT 1")
	if is_instance_valid(parade):
		parade.queue_free()
	if main.wheel_view.has_method("hide_victory_seal"):
		main.wheel_view.hide_victory_seal()
	if not bool(main.wheel_view.get("victory_exit_blank")):
		push_error("victory_exit_blank cleared by hide_victory_seal")
		_failed = true

	var kept := 0
	for fi2 in _frame_imgs.size():
		var img2: Image = _frame_imgs[fi2]
		if img2 == null:
			continue
		if img2.get_width() < 200 or img2.get_height() < 200:
			continue
		img2.save_png(_frame_dir.path_join("frame_%04d.png" % kept))
		kept += 1
	_frame_imgs.clear()
	print("VICTORY_SEAL_FRAMES %d" % kept)
	print("VICTORY_SEAL_RECT_DRIFT_PX %.2f" % _rect_drift_max)
	print("VICTORY_SEAL_SPROUT_DELTA %.3f" % _sprout_scale_max_delta)
	if kept < 30:
		push_error("too few frames: %d" % kept)
		_failed = true
	if _rect_drift_max > 2.0:
		push_error("wheel rect drifted before/during exit: %.2f" % _rect_drift_max)
		_failed = true
	if _sprout_scale_max_delta > 0.5:
		push_error("Sprout draw px changed: delta %.3f" % _sprout_scale_max_delta)
		_failed = true

	_gif(_frame_dir, abs_out.path_join(STEM + ".gif"))
	_assert_gif_dims(abs_out.path_join(STEM + ".gif"))
	_write_contact_sheet(abs_out, kept)

	var gif_abs: String = abs_out.path_join(STEM + ".gif")
	var f := FileAccess.open(gif_abs, FileAccess.READ)
	if f != null:
		var sz: int = f.get_length()
		f.close()
		print("VICTORY_SEAL_GIF_BYTES %d" % sz)
		if sz > 3 * 1024 * 1024:
			push_error("GIF over 3MB: %d" % sz)
			_failed = true
	else:
		_failed = true


func _refill_for_death_only() -> void:
	## Only for death anim frames — does NOT rewrite victory_seed_ids.
	var ids: Array[String] = ["goblin", "skeleton", "ogre", "wizard", "golem", "bandit"]
	main._empty_wheel(6)
	for i in 6:
		var mid: String = ids[i % ids.size()]
		if main.monsters_by_id.has(mid):
			main.wheel[i] = main._make_monster(mid)
		main.wheel[i]["slot"] = main.SLOT_ORDER[i] if "SLOT_ORDER" in main else str(i)
		main.wheel[i]["hp"] = maxi(1, int(main.wheel[i].get("hp", 1)))
	main._stamp_atk_variants()
	main.wheel_view.set_slices(main.wheel, -1, "none")


func _on_frame_shot() -> void:
	if not _recording:
		return
	if _lock_armed and main.wheel_view != null:
		var r: Rect2 = main.wheel_view.get_global_rect()
		## Only flag drift before the seal grind moves visual layers — the Control rect
		## itself must stay put for the whole exit.
		var drift: float = maxf(
			absf(r.position.x - _rect_at_lock.position.x) + absf(r.size.x - _rect_at_lock.size.x),
			absf(r.position.y - _rect_at_lock.position.y) + absf(r.size.y - _rect_at_lock.size.y)
		)
		_rect_drift_max = maxf(_rect_drift_max, drift)
		var sp: float = main.wheel_view.hub_sprout_draw_px()
		_sprout_scale_max_delta = maxf(_sprout_scale_max_delta, absf(sp - _sprout_scale_0))
	_shot_wheel()
	_frame_i += 1


func _shot_wheel() -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		return
	var crop := Rect2i(CROP_X0, CROP_Y0, CROP_X1 - CROP_X0, CROP_Y1 - CROP_Y0)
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
	var err: int = OS.execute("ffmpeg", PackedStringArray([
		"-y", "-framerate", str(FPS),
		"-i", abs_frames.path_join("frame_%04d.png"),
		"-vf", vf,
		"-loop", "0",
		abs_gif,
	]), [], false, false)
	if err != 0:
		err = OS.execute("ffmpeg", PackedStringArray([
			"-y", "-framerate", str(FPS),
			"-i", abs_frames.path_join("frame_%04d.png"),
			"-vf", "scale=%d:-1:flags=neighbor,fps=%d" % [GIF_W, FPS],
			"-loop", "0",
			abs_gif,
		]), [], false, false)
	if err != 0:
		push_error("ffmpeg gif failed")
		_failed = true
		return
	var f := FileAccess.open(abs_gif, FileAccess.READ)
	if f != null:
		var sz: int = f.get_length()
		f.close()
		if sz > 3 * 1024 * 1024:
			OS.execute("ffmpeg", PackedStringArray([
				"-y", "-framerate", str(FPS),
				"-i", abs_frames.path_join("frame_%04d.png"),
				"-vf",
				"scale=%d:-1:flags=neighbor,fps=%d,split[s0][s1];[s0]palettegen=max_colors=64:stats_mode=diff[p];[s1][p]paletteuse=dither=none" % [GIF_W, FPS],
				"-loop", "0",
				abs_gif,
			]), [], false, false)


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
	print("VICTORY_SEAL_GIF_DIMS %s" % dims)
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


func _write_contact_sheet(abs_out: String, nframes: int) -> void:
	if nframes < 12:
		push_error("not enough frames for 12-keyframe sheet")
		_failed = true
		return
	## Evenly spaced 12 keyframes across the full exit.
	var cleaned: Array[int] = []
	for k in 12:
		var fi: int = int(round(float(k) / 11.0 * float(nframes - 1)))
		cleaned.append(clampi(fi, 0, nframes - 1))
	## Dedupe consecutive.
	var uniq: Array[int] = []
	for p in cleaned:
		if uniq.is_empty() or int(p) != uniq[uniq.size() - 1]:
			uniq.append(int(p))
	while uniq.size() < 12 and uniq.size() < nframes:
		var nxt: int = mini(uniq[uniq.size() - 1] + 1, nframes - 1)
		if nxt == uniq[uniq.size() - 1]:
			break
		uniq.append(nxt)
	while uniq.size() > 12:
		uniq.remove_at(uniq.size() - 2)
	print("VICTORY_SEAL_SHEET_FRAMES %s" % str(uniq))
	var list_path: String = abs_out.path_join("_victory_seal_sheet_list.txt")
	var lf := FileAccess.open(list_path, FileAccess.WRITE)
	if lf == null:
		_failed = true
		return
	for i2 in uniq.size():
		lf.store_line("file '%s'" % _frame_dir.path_join("frame_%04d.png" % uniq[i2]))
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
		print("VICTORY_SEAL_SHEET %s" % sheet_path)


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
