extends SceneTree
## Windowed xvfb capture of Heavy wood Pass 2: nest drop-in, 1-kill collapse, 3-kill collapse.
## Real art via main boot. Writes PNG frame dirs + ~640px GIFs under design/audit-shots/cursor/.
## Run:
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/heavy_wood_pass2_capture.gd
## Prints HEAVY_WOOD_PASS2_CAPTURE_OK or FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const FPS := 30
const GIF_W := 640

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
	## Real-time capture (not FAST) so nest/collapse timings match play.
	if not await lib.boot(self):
		push_error("main boot failed")
		print("HEAVY_WOOD_PASS2_CAPTURE_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = FPS
	paused = false
	## Hide playtest chrome overlays.
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.home_cabin != null:
		main.home_cabin.visible = false
	if main.campaign_map != null and main.campaign_map.has_method("hide_map"):
		main.campaign_map.hide_map()
	main._playtest_boot = false
	## Stage a delve wheel with 6 empty seats + Sprout, locked fight size.
	main.in_delve = true
	main.in_tutorial = false
	main.phase = "draft"
	main._empty_wheel(6)
	if main.wheel_view:
		main.wheel_view.hub_sprout_on = true
		main.wheel_view.hub_parade_hide = false
		if main.wheel_view.has_method("play_hero"):
			main.wheel_view.play_hero("idle", 0)
		main.wheel_view.set_slices(main.wheel, -1, "none")
	main._unlock_wheel_layout()
	main._layout_play_field()
	main._capture_wheel_lock()
	for _i in 20:
		await process_frame

	await _capture_nest(abs_out)
	await _capture_collapse(abs_out, 1, "heavy_wood_collapse_1kill")
	await _capture_collapse(abs_out, 3, "heavy_wood_collapse_3kill")

	if _failed:
		print("HEAVY_WOOD_PASS2_CAPTURE_FAIL")
		quit(1)
	else:
		print("HEAVY_WOOD_PASS2_CAPTURE_OK")
		quit(0)


func _capture_nest(abs_out: String) -> void:
	var dir: String = abs_out.path_join("heavy_wood_nest_frames")
	DirAccess.make_dir_recursive_absolute(dir)
	_clear_dir(dir)
	if main.wheel_view == null:
		_failed = true
		return
	main._unlock_wheel_layout()
	main._wheel_nest_offset = 0.0
	if main.wheel_view.has_method("reset_nest_visual"):
		main.wheel_view.reset_nest_visual()
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main._layout_play_field()
	var side: float = maxf(120.0, main.wheel_view.size.y)
	var rest_y: float = main.wheel_view.global_position.y
	var start_off: float = -(rest_y + side + 24.0)
	if start_off > -side:
		start_off = -side - 24.0
	## Pose through nest at 30fps samples (1.20s → 37 frames).
	var total_s := 1.20
	var nframes: int = int(ceil(total_s * float(FPS))) + 1
	for fi in nframes:
		var t: float = minf(float(fi) / float(FPS), total_s)
		main._nest_pose(t, start_off)
		## Seed seat pops near the end so the GIF shows clockwise seating if filled.
		if t >= 0.66 and main._nest_filled_seat_count() == 0:
			## Fill six monsters once for the pop demo, then pop.
			for si in 6:
				var mid: String = "goblin"
				if main.monsters_by_id.has("slime"):
					mid = ["goblin", "slime", "ogre", "wizard", "golem", "fairy"][si % 6]
				if main.has_method("_seat_opener"):
					main.wheel[si] = main._make_monster(mid) if main.has_method("_make_monster") else {"kind": "monster", "card_id": mid, "name": mid, "hp": 2, "atk": 1}
					main.wheel[si]["slot"] = main.SLOT_ORDER[si] if "SLOT_ORDER" in main else str(si)
			main._stamp_atk_variants()
			main.wheel_view.set_slices(main.wheel, -1, "none")
			for si2 in 6:
				main.wheel_view.seat_pop[si2] = 0.0
			if main.wheel_view.has_method("play_heavy_seat_pops"):
				main.wheel_view.play_heavy_seat_pops()
		## Advance seat_pop visually if tween not running under stepped time.
		if not main.wheel_view.seat_pop.is_empty() and t >= 0.66:
			var elapsed: float = t - 0.66
			for si3 in 6:
				var local: float = clampf((elapsed - float(si3) * 0.075) / 0.20, 0.0, 1.0)
				## Approximate BACK ease.
				var u: float = local
				u = u * u * ((1.7 + 1.0) * u - 1.7)
				u = clampf(u, 0.0, 1.2)
				main.wheel_view.seat_pop[si3] = clampf(u, 0.0, 1.0)
			main.wheel_view.queue_redraw()
		await process_frame
		await process_frame
		await _save_frame(dir, fi)
	main._wheel_nest_offset = 0.0
	if main.wheel_view.has_method("reset_nest_visual"):
		main.wheel_view.reset_nest_visual()
	main.wheel_view.seat_pop.clear()
	main._layout_play_field()
	_make_gif(dir, abs_out.path_join("heavy_wood_nest.gif"))
	print("NEST_GIF -> ", abs_out.path_join("heavy_wood_nest.gif"))


func _capture_collapse(abs_out: String, kills: int, stem: String) -> void:
	var dir: String = abs_out.path_join("%s_frames" % stem)
	DirAccess.make_dir_recursive_absolute(dir)
	_clear_dir(dir)
	if main.wheel_view == null:
		_failed = true
		return
	## Empty wood seats; configure kill order.
	main._empty_wheel(6)
	main._stamp_atk_variants()
	main.wheel_view.set_slices(main.wheel, -1, "none")
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.fold = 0.0
	var kill_order: Array[int] = []
	for k in kills:
		kill_order.append(k)
	var dur: float = main.wheel_view.wood_collapse_duration_for(kills)
	main.wheel_view.configure_wood_collapse(kill_order, dur)
	## Parade overlay for Sprout at hub size (no gold flash / punch).
	var parade = load("res://scripts/cabin/clear_parade.gd").new()
	main.add_child(parade)
	parade.set_collapse_kills(kill_order)
	parade.in_place = true
	## Drive pose manually (deterministic frames).
	parade._wheel = main.wheel_view
	parade._art = main.art
	parade._retarget_timings(dur)
	parade._scale_hub = parade.hub_sprout_scale()
	var hub: Vector2 = main.wheel_view.rim_global() if main.wheel_view.has_method("rim_global") else Vector2(840, 300)
	if main.wheel_view.has_method("hub_sprout_rect_local"):
		var sprout_r: Rect2 = main.wheel_view.hub_sprout_rect_local()
		parade._feet0 = main.wheel_view.get_global_transform() * sprout_r.position
	else:
		var sz: float = parade.hub_sprout_draw_px()
		parade._feet0 = (hub + Vector2(-sz * 0.5, -sz * 0.5)).round()
	parade._hub_x = parade._feet0.x
	parade._victory = parade._sprout_victory(main.art)
	parade._layer = CanvasLayer.new()
	parade._layer.layer = 40
	parade.add_child(parade._layer)
	parade._hero = parade._make_hero(parade._first(parade._victory), parade._feet0, 4)
	parade._build_aura(hub)
	parade._cache_chrome()
	main._hide_clear_resolve_chrome()
	## Capture collapse + proud hold (in_place ends before crouch).
	var end_t: float = parade.T_CROUCH_START - 0.02
	var nframes: int = int(ceil(end_t * float(FPS))) + 1
	for fi in nframes:
		var t: float = minf(float(fi) / float(FPS), end_t)
		parade._pose(t)
		await process_frame
		await process_frame
		await _save_frame(dir, fi)
	if is_instance_valid(parade):
		parade.queue_free()
	main.wheel_view.fold = 0.0
	main.wheel_view.hub_parade_hide = false
	_make_gif(dir, abs_out.path_join("%s.gif" % stem))
	print("COLLAPSE_GIF %dk -> %s" % [kills, abs_out.path_join("%s.gif" % stem)])


func _save_frame(dir: String, fi: int) -> void:
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = root.get_viewport().get_texture()
	if tex == null:
		_failed = true
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		_failed = true
		return
	## Crop to wheel band (center-left) then we'll scale in ffmpeg.
	var path := "%s/frame_%04d.png" % [dir, fi]
	img.save_png(path)


func _make_gif(frame_dir: String, gif_path: String) -> void:
	## ffmpeg palette GIF ~640px wide.
	var pattern := frame_dir.path_join("frame_%04d.png")
	var args := PackedStringArray([
		"-y", "-hide_banner", "-loglevel", "error",
		"-framerate", str(FPS),
		"-i", pattern,
		"-vf", "scale=%d:-1:flags=neighbor,split[s0][s1];[s0]palettegen=max_colors=64[p];[s1][p]paletteuse=dither=bayer" % GIF_W,
		"-loop", "0",
		gif_path,
	])
	var out: Array = []
	var err: Array = []
	var code: int = OS.execute("ffmpeg", args, out, true, false)
	if code != 0:
		push_error("ffmpeg gif failed (%s): %s" % [gif_path, str(err)])
		## Non-fatal if frames exist — still mark for inspection.
		print("FFMPEG_WARN ", gif_path, " code=", code)


func _clear_dir(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if not d.current_is_dir() and name.begins_with("frame_"):
			d.remove(name)
		name = d.get_next()
	d.list_dir_end()
