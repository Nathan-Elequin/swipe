extends SceneTree
## Pass 3: REAL campaign delve capture (not a bare staged wheel).
## Starts via main._begin_campaign_delve(0, false, false, null, false), waits for
## setup, records viewport frames every frame, then stages 1-kill / 3-kill collapses
## from that live state.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/heavy_wood_pass3_capture.gd
## Prints HEAVY_WOOD_PASS3_CAPTURE_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const FPS := 24
const GIF_W := 480
## Catalog ids that exist on playtest/latest (no "slime" / "fairy").
const MONSTER_IDS: Array[String] = ["goblin", "skeleton", "ogre", "wizard", "golem", "bandit"]

var lib
var main
var _failed := false


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(abs_out)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		print("HEAVY_WOOD_PASS3_CAPTURE_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = FPS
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
	## Wait until nest + seating have settled into a playable wheel.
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

	await _capture_dropin(abs_out)
	await _capture_collapse_from_delve(abs_out, 1, "heavy_wood_pass3_1kill_staged")
	await _capture_collapse_from_delve(abs_out, 3, "heavy_wood_pass3_3kill_staged")

	if _failed:
		print("HEAVY_WOOD_PASS3_CAPTURE_FAIL")
		quit(1)
	else:
		print("HEAVY_WOOD_PASS3_CAPTURE_OK")
		quit(0)


func _capture_dropin(abs_out: String) -> void:
	## Re-run nest on the live delve wheel so drop-in frames are real-biome.
	var dir: String = abs_out.path_join("heavy_wood_pass3_dropin_staged_frames")
	DirAccess.make_dir_recursive_absolute(dir)
	_clear_dir(dir)
	if main.wheel_view == null:
		_failed = true
		return
	## Hold seats as enter_pending so pop-in is visible in the recording.
	var held: Array[int] = []
	for i in main.wheel.size():
		if str(main.wheel[i].get("kind", "")) == "monster":
			main.wheel[i]["enter_pending"] = true
			held.append(i)
	## If the delve ended empty, refill with real catalog monsters then hold.
	if held.is_empty():
		_refill_live_monsters()
		for i2 in main.wheel.size():
			if str(main.wheel[i2].get("kind", "")) == "monster":
				main.wheel[i2]["enter_pending"] = true
				held.append(i2)
	main._stamp_atk_variants()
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
	var side: float = maxf(120.0, main.wheel_view.size.y)
	var rest_y: float = main.wheel_view.global_position.y
	var start_off: float = -(rest_y + side + 24.0)
	if start_off > -side:
		start_off = -side - 24.0
	var total_s := 1.20
	var nframes: int = int(ceil(total_s * float(FPS))) + 8
	var revealed: Array[int] = []
	for fi in nframes:
		var t: float = minf(float(fi) / float(FPS), total_s)
		main.wheel_view.hub_sprout_on = true
		main.wheel_view.hub_parade_hide = false
		if main.has_method("_hide_clear_resolve_chrome"):
			main._hide_clear_resolve_chrome()
		main._nest_pose(t, start_off)
		## Reveal seats one at a time clockwise (no all-at-once dump).
		if t >= 0.66 and not held.is_empty():
			var idx: int = int(floor((t - 0.66) / 0.075))
			idx = clampi(idx, 0, held.size() - 1)
			for k in range(idx + 1):
				var si: int = held[k]
				if revealed.has(si):
					continue
				revealed.append(si)
				main.wheel[si].erase("enter_pending")
				main.wheel_view.seat_pop[si] = 0.0
			main.wheel_view.set_slices(main._slices_for_wheel_view(), -1, "none")
			for k2 in revealed.size():
				var si2: int = revealed[k2]
				var age: float = t - 0.66 - float(k2) * 0.075
				main.wheel_view.seat_pop[si2] = clampf(age / 0.20, 0.0, 1.0)
			main.wheel_view.queue_redraw()
		await process_frame
		_shot(dir, fi)
	_gif(dir, abs_out.path_join("heavy_wood_pass3_dropin_staged.gif"))


func _refill_live_monsters() -> void:
	main.in_delve = true
	main.phase = "ready"
	main._empty_wheel(6)
	for i in 6:
		var mid: String = MONSTER_IDS[i % MONSTER_IDS.size()]
		if main.monsters_by_id.has(mid):
			main.wheel[i] = main._make_monster(mid)
		else:
			## Pick any live monster id.
			var keys: Array = main.monsters_by_id.keys()
			mid = str(keys[i % keys.size()]) if not keys.is_empty() else "goblin"
			main.wheel[i] = main._make_monster(mid)
		main.wheel[i]["slot"] = main.SLOT_ORDER[i] if "SLOT_ORDER" in main else str(i)
		main.wheel[i]["hp"] = maxi(1, int(main.wheel[i].get("hp", 1)))
	main._stamp_atk_variants()


func _capture_collapse_from_delve(abs_out: String, kill_n: int, stem: String) -> void:
	var dir: String = abs_out.path_join(stem + "_frames")
	DirAccess.make_dir_recursive_absolute(dir)
	_clear_dir(dir)
	if main.wheel_view == null:
		_failed = true
		return
	## Rebuild a filled wheel of real catalog monsters on the live delve.
	_refill_live_monsters()
	main.wheel_view.fold = 0.0
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.set_slices(main.wheel, -1, "none")
	main._layout_play_field()
	if main.wheel_view.has_method("play_hero"):
		main.wheel_view.play_hero("idle", 0)
	## Clear leftover monster inspect panels before the staged resolve.
	if main.has_method("_hide_dead_monster_panel"):
		main._hide_dead_monster_panel(0)
	if main.face_box != null and is_instance_valid(main.face_box):
		if main.face_box.has_method("hide_plate"):
			main.face_box.hide_plate()
		else:
			main.face_box.visible = false
	for _i in 8:
		await process_frame

	var kills: Array[int] = []
	if kill_n <= 1:
		kills = [0]
	else:
		kills = [0, 2, 4]

	## Record death beats IN the GIF (Pass 3 #6), then wood-only atlas, then collapse.
	## No dark intermediate: atlas hold bridges vacate → shudder on the same wood look.
	var fi := 0
	## Visible death anims while monsters still seated.
	if main.wheel_view.has_method("play_slay"):
		for si in kills:
			main.wheel_view.play_slay(si, true)
		var death_frames: int = int(ceil(0.28 * float(FPS)))
		for _df in death_frames:
			main.wheel_view.hub_sprout_on = true
			main.wheel_view.hub_parade_hide = false
			main._hide_clear_resolve_chrome()
			await process_frame
			_shot_wheel(dir, fi)
			fi += 1
	## Clear dead panels as in a normal fight.
	for si_dead in kills:
		if main.has_method("_hide_dead_monster_panel"):
			main._hide_dead_monster_panel(si_dead)
	main._clear_final_kills = kills.duplicate()

	## Wood-only snapshot WHILE seat fills still exist (HARD RULE: no monster chrome).
	## Hub + Sprout stay live on every frame (including capture); atlas punches the hub.
	main.wheel_view.fold = 0.0
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	if main.wheel_view.has_method("play_hero"):
		main.wheel_view.play_hero("idle", 0)
	main.wheel_view.queue_redraw()
	await process_frame
	if main.wheel_view.has_method("capture_live_wood_atlas"):
		await main.wheel_view.capture_live_wood_atlas()
	## Hold frame of the wood atlas (matches pieces) before fold rises — hub must be live.
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	if main.wheel_view.has_method("play_hero"):
		main.wheel_view.play_hero("idle", 0)
	main._hide_clear_resolve_chrome()
	main.wheel_view.queue_redraw()
	await process_frame
	_shot_wheel(dir, fi)
	fi += 1

	## Vacate ALL seats — atlas hold keeps the wood look (no dark empty flash).
	for si2 in main.wheel.size():
		main.wheel[si2] = {
			"kind": "empty",
			"slot": main.SLOT_ORDER[si2] if "SLOT_ORDER" in main else str(si2),
			"delve_hole": false,
		}
	main._hide_clear_resolve_chrome()
	main.wheel_view.set_slices(main.wheel, -1, "none")
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.fold = 0.0
	if main.wheel_view.has_method("play_hero"):
		main.wheel_view.play_hero("idle", 0)
	await process_frame
	## Confirm hold still matches wood with live hub (no black hole).
	_shot_wheel(dir, fi)
	fi += 1
	var dur: float = main.wheel_view.wood_collapse_duration_for(kills.size())
	main.wheel_view.configure_wood_collapse(kills, dur)
	## Record collapse + hub-drop window.
	var total_s: float = dur + 0.45
	var nframes: int = int(ceil(total_s * float(FPS))) + 1
	for k in nframes:
		var t: float = minf(float(k) / float(FPS), total_s)
		main.wheel_view.hub_sprout_on = true
		main.wheel_view.hub_parade_hide = false
		main._hide_clear_resolve_chrome()
		if t <= dur:
			main.wheel_view.fold = clampf(t / dur, 0.0, 0.999)
		else:
			main.wheel_view.fold = 0.999
		main.wheel_view.queue_redraw()
		await process_frame
		_shot_wheel(dir, fi)
		fi += 1
	main.wheel_view.fold = 0.0
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.hub_sprout_on = true
	if main.wheel_view.has_method("clear_wood_atlas_hold"):
		main.wheel_view.clear_wood_atlas_hold()
	_gif(dir, abs_out.path_join(stem + ".gif"))


func _wheel_crop_rect() -> Rect2i:
	## Crop frames to the wheel control (+small pad) so GIFs stay ≤3MB.
	if main == null or main.wheel_view == null:
		return Rect2i(0, 0, VIEW.x, VIEW.y)
	var gr: Rect2 = main.wheel_view.get_global_rect()
	var pad := 12.0
	var x0: int = maxi(0, int(floor(gr.position.x - pad)))
	var y0: int = maxi(0, int(floor(gr.position.y - pad)))
	var x1: int = mini(VIEW.x, int(ceil(gr.position.x + gr.size.x + pad)))
	var y1: int = mini(VIEW.y, int(ceil(gr.position.y + gr.size.y + pad)))
	return Rect2i(x0, y0, maxi(16, x1 - x0), maxi(16, y1 - y0))


func _shot(dir: String, fi: int) -> void:
	## Full-frame shot (drop-in keeps biome context).
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		_failed = true
		return
	img.save_png(dir.path_join("frame_%04d.png" % fi))


func _shot_wheel(dir: String, fi: int) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		_failed = true
		return
	var crop: Rect2i = _wheel_crop_rect()
	## Map viewport crop into image pixels (handles HiDPI).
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
	img.save_png(dir.path_join("frame_%04d.png" % fi))


func _gif(frame_dir: String, gif_path: String) -> void:
	var abs_frames: String = frame_dir if frame_dir.begins_with("/") else ProjectSettings.globalize_path(frame_dir)
	var abs_gif: String = gif_path if gif_path.begins_with("/") else ProjectSettings.globalize_path(gif_path)
	## Palette GIF ≤3MB: neighbor scale + 96-color palette + ordered dither.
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
		## Fallback without palette split if filter graph fails.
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
	else:
		## Soft cap: if still huge, re-encode at 360w / 64 colors.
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
