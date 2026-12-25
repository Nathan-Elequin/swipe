extends Control
## Spiral portal behind Rope Exit GateFrame (Crypt Classic).
## Layer siblings: cavern BG → this (void + spiral + floor shadow) → GateFrame on top
## so posts/lintel alpha-clip the swirl. CPUParticles2D only (GL Compatibility / web).
## Palette from BiomeAmbient.BIOMES (b1–b5). Empty next id → dim sealed (no bright swirl).
## Visual Picker 2026-12-24 Option A: biome-tinted storybook rim inside the aperture
## (look only — selection / soup / rest interactions unchanged).

const AMBIENT := preload("res://scripts/fx/biome_ambient.gd")
const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")

## Idle vs delve-hover spiral feel.
const IDLE_SPEED := 1.0
const HOT_SPEED := 2.35
const IDLE_AMOUNT := 18
const HOT_AMOUNT := 36
const SEALED_AMOUNT := 0
const TWEEN_S := 0.22

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const DEAD_MIST_FPS := 7.0
## Alive rectangular portal fill — per-biome loops when Pixel delivers them; crystal fallback.
## Wave 2 Batch D: Crystal Cavern / Ashen Crypt / Cinderforge / Shadow Abyss texture hooks.
const ALIVE_FILL_FPS := 7.0
const ALIVE_FILL_NATIVE := Vector2(256, 448)
## next biome id → fill stem under overlays/. Missing frames fall back to crystal.
const FILL_STEM := {
	"b2": "rest_portal_fill_crystal",
	"b3": "rest_portal_fill_ashen",
	"b4": "rest_portal_fill_cinder",
	"b5": "rest_portal_fill_shadow",
}
const FILL_FALLBACK := "rest_portal_fill_crystal"
const HOT_SPEED_MULT := 3.0
const HOT_RAMP_S := 0.20
const HOT_CORE_SCALE := 1.25
const HOT_BLOOM_S := 0.25

var _biome_id: String = ""
var _hot: bool = false
## Alive = swirling vortex (lever pulled). Dead = dark stone + cold mist, no swirl.
var _alive: bool = false
var _void: TextureRect
var _core: TextureRect
var _floor_shadow: TextureRect
var _spiral: CPUParticles2D
var _mist: CPUParticles2D
## Final dead-portal plate + 6-frame mist loop (behind GateFrame, in GATE_APERTURE).
var _dead_plate: TextureRect
var _dead_mist: AnimatedSprite2D
## Opaque rectangular fill for the awake deeper-delve portal (Wave 1.5).
var _alive_fill: AnimatedSprite2D
## Option A storybook rim — biome-wax lip drawn over the alive fill (under GateFrame).
var _story_rim: Control
var _story_tint: Color = Color("EFE0B6")
var _hot_tw: Tween
var _dot_tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = false
	_dot_tex = _make_dot(3)
	_build_stack()
	set_next_biome("")
	set_alive(false)


## aperture: screen-space fill inside the posts. floor_shadow: soft contact on room floor.
func configure(aperture: Rect2, floor_shadow: Rect2) -> void:
	position = aperture.position
	size = aperture.size
	if _floor_shadow:
		# Shadow is parented here but positioned in parent (rope_exit) space via
		# absolute offsets relative to this control's origin.
		_floor_shadow.position = floor_shadow.position - aperture.position
		_floor_shadow.size = floor_shadow.size
	_layout_inner()


## next_id: "b1"…"b5". Used for swirl palette + per-biome fill frames when alive.
## Empty → sealed palette. Crystal/Ashen/Cinder/Shadow fills swap when present on disk.
func set_next_biome(next_id: String) -> void:
	_biome_id = str(next_id).strip_edges()
	_story_tint = BIOME_COLORS.of_id(_biome_id) if BIOME_COLORS.has_id(_biome_id) else Color("EFE0B6")
	if _alive_fill != null:
		var playing: bool = _alive_fill.visible and _alive_fill.is_playing()
		_alive_fill.sprite_frames = _fill_frames_for(_biome_id)
		if playing and _alive_fill.sprite_frames and _alive_fill.sprite_frames.get_frame_count("fill") > 0:
			_alive_fill.play("fill")
	_layout_inner()
	_apply_biome_look()
	_apply_hot_visual(false, true)


## Option A storybook wax tint (tests / callers). Look only.
func storybook_tint() -> Color:
	return _story_tint


func storybook_rim_visible() -> bool:
	return _story_rim != null and is_instance_valid(_story_rim) and _story_rim.visible


## Prefer biome-matched rest_portal_fill_<stem>_f0..f5; fall back to crystal.
func _fill_frames_for(biome_id: String) -> SpriteFrames:
	var stem: String = str(FILL_STEM.get(biome_id, FILL_FALLBACK))
	var rels: Array = []
	var ok := true
	for i in 6:
		var rel := "overlays/%s_f%d.png" % [stem, i]
		if KIT.load_tex(rel) == null:
			ok = false
			break
		rels.append(rel)
	if not ok:
		rels.clear()
		for i in 6:
			rels.append("overlays/%s_f%d.png" % [FILL_FALLBACK, i])
	return KIT.frames(rels, "fill", ALIVE_FILL_FPS, true)


## Dead portal: dark stone arch interior + faint cold mist, NO swirl.
## Alive: existing swirling vortex (requires a known biome id).
func set_alive(on: bool) -> void:
	_alive = on
	_layout_inner()
	_apply_biome_look()
	_apply_hot_visual(false, true)


func is_alive() -> bool:
	return _alive


func _layout_inner() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if _spiral:
		_spiral.position = size * 0.5
		# Orbit stays inside the posts; sphere radius scales with aperture.
		_spiral.emission_sphere_radius = clampf(minf(size.x, size.y) * 0.08, 12.0, 28.0)
	if _dead_mist:
		_dead_mist.position = Vector2.ZERO
		## Frames are already 256×448 shipped — scale to aperture if needed.
		if size.x > 0.0 and size.y > 0.0:
			_dead_mist.scale = Vector2(size.x / 256.0, size.y / 448.0)
	if _alive_fill:
		_alive_fill.position = Vector2.ZERO
		if size.x > 0.0 and size.y > 0.0:
			_alive_fill.scale = Vector2(size.x / ALIVE_FILL_NATIVE.x, size.y / ALIVE_FILL_NATIVE.y)
	if _core:
		var sealed := not AMBIENT.BIOMES.has(_biome_id)
		var core_size := Vector2(96, 120) if not sealed else Vector2(64, 80)
		_core.size = core_size
		_core.position = (size - core_size) * 0.5


func set_hot(on: bool) -> void:
	if _hot == on:
		return
	_hot = on
	_apply_hot_visual(on, false)


func _build_stack() -> void:
	_floor_shadow = TextureRect.new()
	_floor_shadow.name = "FloorShadow"
	_floor_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_floor_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_floor_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Draw under void inside this control's children; still behind GateFrame sibling.
	_floor_shadow.z_index = -1
	add_child(_floor_shadow)

	## Dead portal static plate (256×448) — shown only when not alive.
	_dead_plate = TextureRect.new()
	_dead_plate.name = "DeadPortal"
	_dead_plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dead_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dead_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dead_plate.stretch_mode = TextureRect.STRETCH_SCALE
	_dead_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dead_plate.texture = KIT.load_tex("overlays/portal_dead.png")
	_dead_plate.z_index = 0
	add_child(_dead_plate)

	_dead_mist = AnimatedSprite2D.new()
	_dead_mist.name = "DeadMistLoop"
	_dead_mist.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dead_mist.centered = false
	_dead_mist.position = Vector2.ZERO
	_dead_mist.z_index = 1
	var mist_rels: Array = []
	for i in 6:
		mist_rels.append("overlays/portal_dead_mist_f%d.png" % i)
	_dead_mist.sprite_frames = KIT.frames(mist_rels, "mist", DEAD_MIST_FPS, true)
	add_child(_dead_mist)

	## Alive rectangular fill — opaque 256×448 loop that covers the whole aperture.
	_alive_fill = AnimatedSprite2D.new()
	_alive_fill.name = "AlivePortalFill"
	_alive_fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_alive_fill.centered = false
	_alive_fill.position = Vector2.ZERO
	_alive_fill.z_index = 2
	_alive_fill.visible = false
	_alive_fill.sprite_frames = _fill_frames_for("")
	add_child(_alive_fill)

	## Option A: biome-tinted storybook rim drawn over the fill, under GateFrame posts.
	_story_rim = _StorybookRim.new()
	_story_rim.name = "StorybookRim"
	_story_rim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_story_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_rim.z_index = 3
	_story_rim.visible = false
	add_child(_story_rim)

	_void = TextureRect.new()
	_void.name = "Void"
	_void.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_void.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_void.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_void.stretch_mode = TextureRect.STRETCH_SCALE
	_void.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_void)

	_core = TextureRect.new()
	_core.name = "CoreGlow"
	_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_core.stretch_mode = TextureRect.STRETCH_SCALE
	_core.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_core)

	_spiral = CPUParticles2D.new()
	_spiral.name = "SpiralMotes"
	_spiral.texture = _dot_tex
	_spiral.fixed_fps = 30
	_spiral.local_coords = true
	_spiral.emitting = false
	_spiral.explosiveness = 0.0
	_spiral.randomness = 0.55
	_spiral.lifetime = 3.2
	_spiral.preprocess = 3.2
	_spiral.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_spiral.emission_sphere_radius = 18.0
	_spiral.direction = Vector2(1.0, 0.0)
	_spiral.spread = 180.0
	_spiral.gravity = Vector2.ZERO
	_spiral.initial_velocity_min = 28.0
	_spiral.initial_velocity_max = 52.0
	_spiral.radial_accel_min = -14.0
	_spiral.radial_accel_max = -6.0
	_spiral.tangential_accel_min = 8.0
	_spiral.tangential_accel_max = 18.0
	_spiral.orbit_velocity_min = 0.85
	_spiral.orbit_velocity_max = 1.35
	_spiral.scale_amount_min = 1.2
	_spiral.scale_amount_max = 2.4
	_spiral.amount = IDLE_AMOUNT
	_spiral.speed_scale = IDLE_SPEED
	add_child(_spiral)

	## Cold mist for dead portal — slow upward drift, never a swirl.
	_mist = CPUParticles2D.new()
	_mist.name = "ColdMist"
	_mist.texture = _dot_tex
	_mist.fixed_fps = 20
	_mist.local_coords = true
	_mist.emitting = false
	_mist.explosiveness = 0.0
	_mist.randomness = 0.7
	_mist.lifetime = 2.8
	_mist.preprocess = 1.5
	_mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist.emission_rect_extents = Vector2(40, 8)
	_mist.direction = Vector2(0.0, -1.0)
	_mist.spread = 28.0
	_mist.gravity = Vector2(0, -6)
	_mist.initial_velocity_min = 6.0
	_mist.initial_velocity_max = 14.0
	_mist.orbit_velocity_min = 0.0
	_mist.orbit_velocity_max = 0.0
	_mist.tangential_accel_min = 0.0
	_mist.tangential_accel_max = 0.0
	_mist.scale_amount_min = 1.5
	_mist.scale_amount_max = 3.0
	_mist.amount = 10
	_mist.speed_scale = 0.55
	_mist.z_index = 1
	add_child(_mist)


func _apply_biome_look() -> void:
	var has_biome := AMBIENT.BIOMES.has(_biome_id)
	var alive := _alive and has_biome
	var cfg: Dictionary = AMBIENT.BIOMES.get(_biome_id, {}) if has_biome else {}
	var mist: Color = cfg.get("mist", Color("12141a")) if alive else Color("0e1218")
	var canopy: Color = cfg.get("canopy", Color("0a0c10")) if alive else Color("080a0e")
	var accent: Color = cfg.get("accent_color", Color("c8d0dc")) if alive else Color("3a4858")
	var accent_b: Color = cfg.get("accent_color_b", accent) if alive else Color("2a3848")

	# Soft vertical oval void — darker rim, deep centre (reads as depth in the arch).
	var void_a: float = 0.92 if alive else 0.78
	_void.texture = _radial_void(canopy, mist, void_a, not alive)
	_floor_shadow.texture = _floor_blob(Color(0.02, 0.02, 0.04, 0.55 if alive else 0.40))

	_core.texture = _radial_core(accent if alive else Color(0.18, 0.22, 0.28), 0.55 if alive else 0.08)
	_core.modulate = Color(1, 1, 1, 1.0 if alive else 0.22)
	_core.visible = true

	_spiral.color = accent
	_spiral.color_ramp = _mote_alpha_ramp(0.85 if alive else 0.0)
	_spiral.color_initial_ramp = _color_pair(accent, accent_b)
	if _mist:
		_mist.color = Color(0.55, 0.62, 0.72, 0.55)
		_mist.color_ramp = _mote_alpha_ramp(0.45)
		_mist.position = size * 0.5 + Vector2(0, size.y * 0.18)
		_mist.emission_rect_extents = Vector2(maxi(24.0, size.x * 0.22), 10.0)
	if alive:
		## Rectangular crystal fill owns the aperture. Spiral still emits under it
		## (selftests + hot ramp); the opaque fill covers the posts-to-posts hole.
		_spiral.visible = true
		_spiral.amount = maxi(1, IDLE_AMOUNT)
		_spiral.speed_scale = IDLE_SPEED
		_spiral.emitting = true
		if _mist:
			_mist.emitting = false
			_mist.visible = false
		if _dead_plate:
			_dead_plate.visible = false
		if _dead_mist:
			_dead_mist.visible = false
			_dead_mist.stop()
		if _alive_fill:
			_alive_fill.visible = true
			if _alive_fill.sprite_frames and _alive_fill.sprite_frames.get_frame_count("fill") > 0:
				_alive_fill.play("fill")
		## Void/core stay under the fill for hot bloom; not visible through opaque frames.
		if _void:
			_void.visible = true
		if _core:
			_core.visible = true
		_show_storybook_rim(true)
		modulate = Color(1, 1, 1, 1)
	else:
		## Dead: portal_dead plate + mist loop. No particle swirl / alive fill.
		_spiral.emitting = false
		_spiral.visible = false
		if _mist:
			## Keep a faint particle drift under the plate as secondary cold air;
			## the visible mist is the 6-frame sprite loop.
			_mist.visible = false
			_mist.emitting = false
		if _alive_fill:
			_alive_fill.visible = false
			_alive_fill.stop()
		if _dead_plate:
			_dead_plate.visible = true
		if _dead_mist:
			_dead_mist.visible = true
			if _dead_mist.sprite_frames and _dead_mist.sprite_frames.get_frame_count("mist") > 0:
				_dead_mist.play("mist")
		if _void:
			_void.visible = false
		if _core:
			_core.visible = false
		_show_storybook_rim(false)
		modulate = Color(1, 1, 1, 1)


func _apply_hot_visual(on: bool, instant: bool) -> void:
	if _hot_tw != null and _hot_tw.is_valid():
		_hot_tw.kill()
	_hot_tw = null
	var alive := _alive and AMBIENT.BIOMES.has(_biome_id)
	if not alive:
		_spiral.emitting = false
		_spiral.visible = false
		if _core:
			_core.visible = false
		if _void:
			_void.visible = false
		if _mist:
			_mist.visible = false
			_mist.emitting = false
		if _alive_fill:
			_alive_fill.visible = false
			_alive_fill.stop()
		if _dead_plate:
			_dead_plate.visible = true
		if _dead_mist:
			_dead_mist.visible = true
			if _dead_mist.sprite_frames and _dead_mist.sprite_frames.get_frame_count("mist") > 0 \
					and not _dead_mist.is_playing():
				_dead_mist.play("mist")
		_show_storybook_rim(false)
		return
	if _alive_fill:
		_alive_fill.visible = true
		if _alive_fill.sprite_frames and _alive_fill.sprite_frames.get_frame_count("fill") > 0 \
				and not _alive_fill.is_playing():
			_alive_fill.play("fill")
	_show_storybook_rim(true)
	var target_speed: float = IDLE_SPEED * HOT_SPEED_MULT if on else IDLE_SPEED
	var target_amount: int = HOT_AMOUNT if on else IDLE_AMOUNT
	var core_a: float = 1.0 if on else 0.70
	var void_mod: float = 1.18 if on else 1.0
	var target_core_scale := Vector2.ONE * (HOT_CORE_SCALE if on else 1.0)
	var reduce := JuiceUi.reduce_motion_enabled(self)
	if instant or reduce:
		_spiral.speed_scale = target_speed if on else IDLE_SPEED
		_spiral.amount = target_amount
		_spiral.emitting = true
		_spiral.visible = true
		if _core:
			_core.modulate = Color(1, 1, 1, core_a)
			_core.scale = target_core_scale
		if _void:
			_void.modulate = Color(void_mod, void_mod, void_mod, 1.0)
		return
	_spiral.amount = target_amount
	_spiral.emitting = true
	_spiral.visible = true
	if _core:
		_core.pivot_offset = _core.size * 0.5
	var ramp_s := HOT_RAMP_S if on else TWEEN_S
	var bloom_s := HOT_BLOOM_S if on else TWEEN_S
	_hot_tw = JuiceUi.process_tween(self)
	if on:
		_hot_tw.tween_property(_spiral, "speed_scale", target_speed, ramp_s)
	else:
		_hot_tw.tween_property(_spiral, "speed_scale", IDLE_SPEED, TWEEN_S)
	_hot_tw.parallel().tween_property(_core, "modulate:a", core_a, bloom_s)
	if _core:
		_hot_tw.parallel().tween_property(_core, "scale", target_core_scale, bloom_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hot_tw.parallel().tween_property(_void, "modulate", Color(void_mod, void_mod, void_mod, 1.0), bloom_s)


func _make_dot(radius: int) -> Texture2D:
	var d: int = radius * 2 + 1
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(radius, radius)
	for y in range(d):
		for x in range(d):
			if Vector2(x, y).distance_to(c) <= float(radius) + 0.15:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)


func _radial_void(centre: Color, rim: Color, peak_a: float, sealed: bool) -> Texture2D:
	var g := Gradient.new()
	var mid_a: float = peak_a * (0.88 if not sealed else 0.75)
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	g.colors = PackedColorArray([
		Color(centre.r, centre.g, centre.b, peak_a),
		Color(centre.r, centre.g, centre.b, mid_a),
		Color(rim.r, rim.g, rim.b, peak_a * 0.55),
		Color(rim.r, rim.g, rim.b, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 128
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.52)
	tex.fill_to = Vector2(0.92, 0.52)
	return tex


func _radial_core(c: Color, peak_a: float) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([
		Color(c.r, c.g, c.b, peak_a),
		Color(c.r, c.g, c.b, peak_a * 0.55),
		Color(c.r, c.g, c.b, peak_a * 0.12),
		Color(c.r, c.g, c.b, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _floor_blob(c: Color) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([
		Color(c.r, c.g, c.b, c.a),
		Color(c.r, c.g, c.b, c.a * 0.45),
		Color(c.r, c.g, c.b, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 128
	tex.height = 48
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.35)
	tex.fill_to = Vector2(1.0, 0.35)
	return tex


func _mote_alpha_ramp(peak: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 0.85, 1.0])
	g.colors = PackedColorArray([
		Color(1, 1, 1, 0.0),
		Color(1, 1, 1, peak),
		Color(1, 1, 1, peak * 0.85),
		Color(1, 1, 1, peak * 0.35),
		Color(1, 1, 1, 0.0),
	])
	return g


func _color_pair(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([a, b])
	return g


func _show_storybook_rim(on: bool) -> void:
	if _story_rim == null or not is_instance_valid(_story_rim):
		return
	_story_rim.visible = on and _alive and AMBIENT.BIOMES.has(_biome_id)
	if _story_rim.has_method("set_tint"):
		_story_rim.call("set_tint", _story_tint)
	_story_rim.queue_redraw()


## Option A storybook framing: wood lip + biome-wax edge inside the aperture.
## Drawn over the fill; GateFrame posts still clip the outer swirl.
class _StorybookRim extends Control:
	var tint: Color = Color("EFE0B6")
	var _clock: float = 0.0

	func _ready() -> void:
		set_process(true)

	func set_tint(c: Color) -> void:
		tint = c
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		var pulse: float = 0.5 + 0.5 * sin(_clock * 1.35)
		var r := Rect2(Vector2.ZERO, size)
		## Biome storybook wash — opaque enough to read as a framed portal rim.
		draw_rect(r, Color(tint.r, tint.g, tint.b, 0.18 + 0.08 * pulse), true)
		## Outer wood lip (storybook plate).
		var wood := Color(0.42, 0.26, 0.12, 0.92)
		draw_rect(r.grow(-2.0), wood, false, 7.0)
		## Inner biome-wax edge.
		var edge := Color(tint.r, tint.g, tint.b, 0.78 + 0.18 * pulse)
		draw_rect(r.grow(-8.0), edge, false, 3.5)
		## Corner brackets — parchment ticks.
		var tick := Color(0.95, 0.88, 0.70, 0.88)
		var c: float = 22.0
		for corner in [
			Vector2(10, 10),
			Vector2(size.x - 10, 10),
			Vector2(10, size.y - 10),
			Vector2(size.x - 10, size.y - 10),
		]:
			var hx: float = 1.0 if corner.x < size.x * 0.5 else -1.0
			var hy: float = 1.0 if corner.y < size.y * 0.5 else -1.0
			draw_line(corner, corner + Vector2(c * hx, 0), tick, 3.0)
			draw_line(corner, corner + Vector2(0, c * hy), tick, 3.0)
