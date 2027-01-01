extends Control
## Dungeon-start telescope fan + keystone intro (concept A).
## Overlays the live wheel; the wheel Control rect never moves or resizes.
## Wedges are live captures of the current dungeon seats (not a static PNG).

const JUICE := preload("res://scripts/fx/juice_combat.gd")
const FAN_SHADER := preload("res://shaders/wheel_intro_fan.gdshader")

const DURATION_S := 2.0
const HOLD_AFTER_S := 0.05
const WHEEL_SIDE := 594.0
const HUB_DRAW_PX := 137.0
## Preview wedge windows [start, end] seconds.
const WEDGE_T: Array = [
	[0.04, 0.18],
	[0.32, 0.46],
	[0.56, 0.70],
	[0.80, 0.93],
	[0.98, 1.12],
	[1.20, 1.35],
]
const BRASS_T := [1.46, 1.84]
const HUB_T := [1.66, 1.82]
const DUST_T := [1.82, 2.00]
const SLIDE_T: Array = [0.04, 0.32, 0.56, 0.80, 0.98, 1.20]
const CHINK_T: Array = [0.18, 0.46, 0.70, 0.93, 1.12, 1.35]
const DUST_DIR := "res://assets/fx/wheel/victory_seal/"
const DUST_OFFSETS: Array = [
	Vector2(-70, -30), Vector2(60, -40), Vector2(-40, 50),
	Vector2(70, 40), Vector2(0, -70), Vector2(0, 60),
]

## Closest existing cues (no new audio). Gaps listed in selftest / PR.
const SFX_SLIDE := &"board.slide" ## gap: wooden slide, not bright metal
const SFX_CHINK := &"board.land.silver"
const SFX_RIVET := &"wheel.tick"
const SFX_HUB := &"anchor_use_thunk"

var main: Node = null
var wheel: Control = null
var pending_seats: Array[int] = []

var _hubless_tex: ImageTexture = null
var _hub_tex: ImageTexture = null
var _fan: ColorRect = null
var _fan_mat: ShaderMaterial = null
var _hub_spr: Sprite2D = null
var _glint_root: Node2D = null
var _glints: Array = [] ## Sprite2D
var _dust_root: Node2D = null
var _dust_frames: Array = [] ## Texture2D
var _dust_sprs: Array = []
var _sfx_fired: Dictionary = {}
var _rivet_fired: Dictionary = {}
var _t0_ms: int = 0
var _playing: bool = false
var _finished: bool = false
## True while snapshotting the live wheel (capture harness should drop these frames).
var capturing_live: bool = false
## Dev/capture: wedge seat index + msec when each wedge starts (visual index 0..5).
var launch_log: Array = []


func play(host: Node, wheel_view: Control, pending: Array[int]) -> void:
	main = host
	wheel = wheel_view
	pending_seats = pending.duplicate()
	launch_log.clear()
	_sfx_fired.clear()
	_rivet_fired.clear()
	_finished = false
	if wheel == null or main == null:
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 90
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = wheel.size
	if size.x < 8.0:
		size = Vector2(WHEEL_SIDE, WHEEL_SIDE)
	if get_parent() != wheel:
		wheel.add_child(self)
	## Reduce-motion: snap to seated end.
	if JUICE.reduce_motion_on(main):
		await _snap_end()
		return
	capturing_live = true
	await _capture_live_slices()
	capturing_live = false
	if _hubless_tex == null:
		await _snap_end()
		return
	_build_nodes()
	## Hide the live wheel draw while the overlay fans in.
	if "intro_blank" in wheel:
		wheel.intro_blank = true
	wheel.queue_redraw()
	_playing = true
	_t0_ms = Time.get_ticks_msec()
	set_process(true)
	while _playing and not _finished:
		await get_tree().process_frame
	set_process(false)
	await _finish_to_seated()


func _process(_dt: float) -> void:
	if not _playing:
		return
	var t: float = float(Time.get_ticks_msec() - _t0_ms) / 1000.0
	_apply_t(t)
	if t >= DURATION_S + HOLD_AFTER_S:
		_playing = false
		_finished = true


func _ease_out_cubic(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_out_back(x: float, s: float = 1.4) -> float:
	x = clampf(x, 0.0, 1.0)
	x -= 1.0
	return 1.0 + (s + 1.0) * x * x * x + s * x * x


func _wedge_progress(t: float, i: int) -> float:
	if i < 0 or i >= WEDGE_T.size():
		return 0.0
	var s: float = float(WEDGE_T[i][0])
	var e: float = float(WEDGE_T[i][1])
	if t < s:
		return 0.0
	if t >= e:
		return 1.0
	return _ease_out_cubic((t - s) / maxf(e - s, 0.001))


func _apply_t(t: float) -> void:
	if _fan_mat != null:
		for i in 6:
			var p: float = _wedge_progress(t, i)
			_fan_mat.set_shader_parameter("progress_%d" % i, p)
		var bs: float = float(BRASS_T[0])
		var be: float = float(BRASS_T[1])
		if t < bs:
			_fan_mat.set_shader_parameter("brass_u", -1.0)
			_fan_mat.set_shader_parameter("brass_fade", 0.0)
		else:
			var u: float = clampf((t - bs) / maxf(be - bs, 0.001), 0.0, 1.2)
			var fade: float = 1.0
			if u > 0.82:
				fade = maxf(0.0, 1.0 - (u - 0.82) / 0.18)
			_fan_mat.set_shader_parameter("brass_u", u)
			_fan_mat.set_shader_parameter("brass_fade", fade)
			_update_glints(u, fade)
	_update_hub(t)
	_update_dust(t)
	## SFX on motion-JSON cue times (once each).
	for i in SLIDE_T.size():
		if t >= float(SLIDE_T[i]) and not _sfx_fired.has("slide_%d" % i):
			_sfx_fired["slide_%d" % i] = true
			launch_log.append({"wedge": i, "ms": Time.get_ticks_msec(), "seat": _seat_for_wedge(i)})
			_play_sfx(SFX_SLIDE, {"db_offset": -4.0, "pitch_mul": 1.0 + 0.02 * float(i)})
	for i2 in CHINK_T.size():
		if t >= float(CHINK_T[i2]) and not _sfx_fired.has("chink_%d" % i2):
			_sfx_fired["chink_%d" % i2] = true
			_play_sfx(SFX_CHINK, {"db_offset": -6.0, "pitch_mul": 1.0 + 0.015 * float(i2)})


func _seat_for_wedge(wedge_i: int) -> int:
	## Best-effort: map visual wedge to a pending seat via mid-angle near 60*i deg.
	if wheel == null or not wheel.has_method("seat_mid_angle"):
		return wedge_i if wedge_i < pending_seats.size() else -1
	var want: float = deg_to_rad(float(wedge_i) * 60.0)
	## Preview 0° is 12 o'clock; boss_wheel mid uses Godot angles (0 = east).
	## Compare against seat outward dirs instead.
	if wheel.has_method("seat_outward_dir") and wheel.has_method("_order_seats_clockwise_from_top"):
		var ordered: Array = wheel._order_seats_clockwise_from_top(pending_seats)
		if wedge_i >= 0 and wedge_i < ordered.size():
			return int(ordered[wedge_i])
	return -1


func _update_glints(u: float, fade: float) -> void:
	if _glints.is_empty():
		return
	var front: float = u * 360.0 * 1.15
	for k in _glints.size():
		var ra: float = float(k) * 30.0
		var d: float = front - ra
		var spr: Sprite2D = _glints[k]
		if d < -8.0 or d > 70.0 or fade <= 0.001:
			spr.visible = false
			continue
		var s: float = 0.0
		if d < 10.0:
			s = clampf((d + 8.0) / 18.0, 0.0, 1.0)
		else:
			s = clampf(1.0 - (d - 10.0) / 60.0, 0.0, 1.0)
		s *= fade
		spr.visible = s > 0.02
		spr.modulate = Color(1.0, 0.92, 0.55, s)
		if s > 0.35 and not _rivet_fired.has(k):
			_rivet_fired[k] = true
			_play_sfx(SFX_RIVET, {"db_offset": -10.0, "pitch_mul": 1.0 + 0.01 * float(k % 3)})


func _update_hub(t: float) -> void:
	if _hub_spr == null:
		return
	var hs: float = float(HUB_T[0])
	var he: float = float(HUB_T[1])
	if t < hs:
		_hub_spr.visible = false
		return
	_hub_spr.visible = true
	var u: float = clampf((t - hs) / maxf(he - hs, 0.001), 0.0, 1.0)
	var sc: float = lerpf(0.35, 1.0, _ease_out_back(u, 1.4))
	var dy: float = lerpf(-18.0, 0.0, _ease_out_back(u, 1.4))
	_hub_spr.scale = Vector2(sc, sc)
	_hub_spr.position = size * 0.5 + Vector2(0.0, dy)
	if t >= he and not _sfx_fired.has("hub_land"):
		_sfx_fired["hub_land"] = true
		_play_sfx(SFX_HUB, {"db_offset": -2.0, "pitch_mul": 0.96})


func _update_dust(t: float) -> void:
	if _dust_sprs.is_empty():
		return
	var ds: float = float(DUST_T[0])
	var de: float = float(DUST_T[1])
	if t < ds or t >= de:
		for spr in _dust_sprs:
			(spr as CanvasItem).visible = false
		return
	var age: float = (t - ds) / maxf(de - ds, 0.001)
	var fi: int = mini(5, int(age * 6.0))
	var fade: float = 1.0 if age < 0.7 else maxf(0.0, 1.0 - (age - 0.7) / 0.3)
	var c: Vector2 = size * 0.5
	for k in _dust_sprs.size():
		var spr: Sprite2D = _dust_sprs[k]
		var tex_i: int = (fi + k) % _dust_frames.size()
		spr.texture = _dust_frames[tex_i]
		spr.position = c + DUST_OFFSETS[k]
		spr.modulate = Color(1, 1, 1, fade)
		spr.visible = fade > 0.02


func _build_nodes() -> void:
	_clear_kids()
	_fan_mat = ShaderMaterial.new()
	_fan_mat.shader = FAN_SHADER
	_fan_mat.set_shader_parameter("hubless_tex", _hubless_tex)
	var side: float = float(_hubless_tex.get_width())
	_fan_mat.set_shader_parameter("tex_size", Vector2(side, side))
	_fan_mat.set_shader_parameter("R_px", side * 0.5)
	_fan_mat.set_shader_parameter("hub_r_px", side * 0.34)
	_fan_mat.set_shader_parameter("brass_u", -1.0)
	_fan = ColorRect.new()
	_fan.name = "TelescopeFan"
	_fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fan.material = _fan_mat
	_fan.color = Color(1, 1, 1, 1)
	add_child(_fan)

	_glint_root = Node2D.new()
	_glint_root.name = "RivetGlints"
	add_child(_glint_root)
	_glints.clear()
	var c: Vector2 = size * 0.5
	var rim_r: float = minf(size.x, size.y) * 0.5 - 9.0
	var gmat := CanvasItemMaterial.new()
	gmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in 12:
		var spr := Sprite2D.new()
		spr.centered = true
		spr.texture_filter = TEXTURE_FILTER_NEAREST
		spr.material = gmat
		spr.texture = _make_glint_tex()
		spr.scale = Vector2(1.5, 1.5)
		var ang: float = float(k) * 30.0
		var r := deg_to_rad(ang)
		spr.position = c + Vector2(sin(r), -cos(r)) * rim_r
		spr.visible = false
		_glint_root.add_child(spr)
		_glints.append(spr)

	_hub_spr = Sprite2D.new()
	_hub_spr.name = "HubKeystone"
	_hub_spr.centered = true
	_hub_spr.texture_filter = TEXTURE_FILTER_NEAREST
	_hub_spr.texture = _hub_tex
	_hub_spr.visible = false
	_hub_spr.z_index = 2
	add_child(_hub_spr)
	if _hub_tex != null:
		var hs: float = float(_hub_tex.get_width())
		var want: float = HUB_DRAW_PX
		if hs > 1.0:
			_hub_spr.scale = Vector2(want / hs, want / hs)

	_ensure_dust_frames()
	_dust_root = Node2D.new()
	_dust_root.name = "StoneDust"
	_dust_root.z_index = 3
	add_child(_dust_root)
	_dust_sprs.clear()
	for k in 6:
		var dspr := Sprite2D.new()
		dspr.centered = true
		dspr.texture_filter = TEXTURE_FILTER_NEAREST
		dspr.scale = Vector2(2, 2)
		dspr.visible = false
		_dust_root.add_child(dspr)
		_dust_sprs.append(dspr)


func _make_glint_tex() -> ImageTexture:
	var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 7:
		for x in 7:
			var dx: float = float(x) - 3.0
			var dy: float = float(y) - 3.0
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= 2.6:
				var a: float = clampf(1.0 - d / 2.6, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 0.95, 0.7, a * a))
	return ImageTexture.create_from_image(img)


func _ensure_dust_frames() -> void:
	_dust_frames.clear()
	for i in 6:
		var path: String = DUST_DIR.path_join("stone_dust_puff_%d.png" % i)
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path) as Texture2D
			if tex != null:
				_dust_frames.append(tex)
	if _dust_frames.is_empty():
		var blank := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		blank.fill(Color(0, 0, 0, 0))
		_dust_frames.append(ImageTexture.create_from_image(blank))


func _capture_live_slices() -> void:
	## Temporarily reveal pending seats, capture hubless + hub badge from the live wheel.
	if wheel == null or main == null:
		return
	var prev_blank: bool = bool(wheel.get("intro_blank")) if "intro_blank" in wheel else false
	var prev_hubless: bool = bool(wheel.get("intro_hubless_draw")) if "intro_hubless_draw" in wheel else false
	var prev_sprout: bool = bool(wheel.hub_sprout_on) if "hub_sprout_on" in wheel else true
	var prev_outline: bool = bool(wheel.nest_outline_only) if "nest_outline_only" in wheel else false
	## Reveal seats for capture without clearing enter_pending yet.
	if wheel.has_method("set_nest_outline_only"):
		wheel.set_nest_outline_only(false)
	if "intro_blank" in wheel:
		wheel.intro_blank = false
	## Feed real slices (pending still on main.wheel — use host helper if present).
	var slices: Array = []
	if main.has_method("_slices_for_wheel_view"):
		## Build revealed copy for capture.
		for s in main.wheel:
			if typeof(s) == TYPE_DICTIONARY and bool(s.get("enter_pending", false)):
				var copy: Dictionary = s.duplicate(true)
				copy.erase("enter_pending")
				slices.append(copy)
			else:
				slices.append(s)
	else:
		slices = main.wheel
	wheel.set_slices(slices, -1, "none")
	## Hubless pass.
	if "intro_hubless_draw" in wheel:
		wheel.intro_hubless_draw = true
	wheel.hub_sprout_on = false
	wheel.queue_redraw()
	await _wait_draw_frames()
	var hubless_img: Image = _crop_wheel_image()
	## Hub pass (Sprout badge).
	if "intro_hubless_draw" in wheel:
		wheel.intro_hubless_draw = false
	wheel.hub_sprout_on = true
	if wheel.has_method("play_hero"):
		wheel.play_hero("idle", 0)
	wheel.queue_redraw()
	await _wait_draw_frames()
	var full_img: Image = _crop_wheel_image()
	## Restore hidden pending seats + blank until overlay owns the look.
	if main.has_method("_slices_for_wheel_view"):
		wheel.set_slices(main._slices_for_wheel_view(), -1, "none")
	if "intro_hubless_draw" in wheel:
		wheel.intro_hubless_draw = prev_hubless
	wheel.hub_sprout_on = prev_sprout
	if wheel.has_method("set_nest_outline_only"):
		wheel.set_nest_outline_only(prev_outline)
	if "intro_blank" in wheel:
		wheel.intro_blank = true
	wheel.queue_redraw()

	if hubless_img != null and hubless_img.get_width() >= 32:
		_hubless_tex = ImageTexture.create_from_image(hubless_img)
	if full_img != null and full_img.get_width() >= 32:
		_hub_tex = ImageTexture.create_from_image(_extract_hub(full_img))
	## Silence unused.
	prev_blank = prev_blank


func _extract_hub(full: Image) -> Image:
	var w: int = full.get_width()
	var h: int = full.get_height()
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var hub_r: float = minf(cx, cy) * 0.34
	var out_side: int = int(ceil(hub_r * 2.0)) + 4
	var out := Image.create(out_side, out_side, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var ocx: float = float(out_side) * 0.5
	var ocy: float = float(out_side) * 0.5
	for y in out_side:
		for x in out_side:
			var dx: float = float(x) + 0.5 - ocx
			var dy: float = float(y) + 0.5 - ocy
			if dx * dx + dy * dy > hub_r * hub_r:
				continue
			var sx: int = int(floor(cx + dx))
			var sy: int = int(floor(cy + dy))
			if sx < 0 or sy < 0 or sx >= w or sy >= h:
				continue
			out.set_pixel(x, y, full.get_pixel(sx, sy))
	return out


func _wait_draw_frames() -> void:
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		await RenderingServer.frame_post_draw


func _crop_wheel_image() -> Image:
	if wheel == null:
		return null
	var vp := wheel.get_viewport()
	if vp == null:
		return null
	var vtex: ViewportTexture = vp.get_texture()
	if vtex == null:
		return null
	var full: Image = vtex.get_image()
	if full == null or full.get_width() < 8:
		return null
	var gr: Rect2 = wheel.get_global_rect()
	var vsize: Vector2 = vp.get_visible_rect().size
	if vsize.x < 1.0 or vsize.y < 1.0:
		return null
	var img_sz := Vector2(float(full.get_width()), float(full.get_height()))
	var sc: Vector2 = img_sz / vsize
	var r := Rect2i(
		Vector2i(int(floor(gr.position.x * sc.x)), int(floor(gr.position.y * sc.y))),
		Vector2i(int(ceil(gr.size.x * sc.x)), int(ceil(gr.size.y * sc.y)))
	)
	r = r.intersection(Rect2i(0, 0, full.get_width(), full.get_height()))
	if r.size.x < 16 or r.size.y < 16:
		return null
	return full.get_region(r)


func _snap_end() -> void:
	_reveal_pending_seats()
	if wheel != null:
		if "intro_blank" in wheel:
			wheel.intro_blank = false
		if wheel.has_method("set_nest_outline_only"):
			wheel.set_nest_outline_only(false)
		wheel.hub_sprout_on = true
		wheel.hub_parade_hide = false
		if wheel.has_method("clear_seat_slam_state"):
			wheel.clear_seat_slam_state()
		if main != null and main.has_method("_slices_for_wheel_view"):
			wheel.set_slices(main._slices_for_wheel_view(), -1, "none")
		wheel.queue_redraw()
	_finished = true
	_playing = false


func _finish_to_seated() -> void:
	_reveal_pending_seats()
	if wheel != null:
		if "intro_blank" in wheel:
			wheel.intro_blank = false
		if "intro_hubless_draw" in wheel:
			wheel.intro_hubless_draw = false
		if wheel.has_method("set_nest_outline_only"):
			wheel.set_nest_outline_only(false)
		wheel.hub_sprout_on = true
		wheel.hub_parade_hide = false
		if wheel.has_method("clear_seat_slam_state"):
			wheel.clear_seat_slam_state()
		if main != null and main.has_method("_slices_for_wheel_view"):
			wheel.set_slices(main._slices_for_wheel_view(), -1, "none")
		wheel.queue_redraw()
	visible = false
	_clear_kids()


func _reveal_pending_seats() -> void:
	if main == null or not ("wheel" in main):
		return
	for si in pending_seats:
		if si < 0 or si >= main.wheel.size():
			continue
		if typeof(main.wheel[si]) != TYPE_DICTIONARY:
			continue
		main.wheel[si].erase("enter_pending")


func _play_sfx(cue: StringName, opts: Dictionary = {}) -> void:
	if main == null:
		return
	var sfx = main.get("sfx") if "sfx" in main else null
	if sfx == null:
		return
	if sfx.has_method("play_event"):
		sfx.play_event(cue, opts)


func _clear_kids() -> void:
	for c in get_children():
		c.queue_free()
	_fan = null
	_fan_mat = null
	_hub_spr = null
	_glints.clear()
	_dust_sprs.clear()


func static_sfx_gaps() -> PackedStringArray:
	## Documented gaps — closest cues are wired; dedicated stems are missing.
	return PackedStringArray([
		"metallic slide → using board.slide (wooden rail; no bright metal slide)",
		"brass chink → using board.land.silver (unpack clink; ok-ish)",
		"rivet tick → using wheel.tick (detent tick; no rivet gun)",
		"brass/stone hub thunk → using anchor_use_thunk (anchor thunk; no brass hub)",
	])
