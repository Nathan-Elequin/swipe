extends Node2D
## Spinheritance 2D "AAA look" dungeon FX (mockup set).
## Master switch: AAA_FX_ENABLED. When false, attach() adds nothing and the
## dungeon screen matches pre-PR layout. See docs/aaa-fx-undo.md.

const JUICE := preload("res://scripts/fx/juice_combat.gd")
const VIGNETTE_SHADER := preload("res://shaders/aaa_vignette.gdshader")
const GRADE_SHADER := preload("res://shaders/aaa_grade.gdshader")
const RIM_OUTLINE_SHADER := preload("res://shaders/aaa_rim_outline.gdshader")
const OUTLINE_SHADER := preload("res://shaders/tier_outline.gdshader")

## Flip false (or ProjectSettings aaa_fx/enabled=false) to restore the old look.
const AAA_FX_ENABLED := true
const LAYER_NAME := "AaaFxLayer"
const FIELD_W := 1680.0
const FIELD_H := 1040.0

const Z_GRADE := -7
const Z_VIGNETTE := -7
const Z_FOG := -6
const Z_SHAFTS := -5
const Z_POOLS := -4
const Z_BLOOM := -4
const Z_DUST := -3
const Z_WHEEL_SHADOW := -1

const FOG_FPS := 8.0
const SHAFT_FPS := 8.0
const DUST_MAX := 40
const CANDLE_L := Vector2(352.0, 792.0)
const CANDLE_R := Vector2(1326.0, 792.0)
const SHAFT_POS := [Vector2(300.0, -40.0), Vector2(720.0, -20.0), Vector2(1140.0, -40.0)]
## SPEC: Screen ~30% side / 13% center. gl_compatibility ADD blows out to pale
## slabs, so shafts use MIX with a cool blue-grey tint at those opacities.
## Loop PNGs are already 4× (512x768 from native 128x192) — scale ~1, not ×4.
const SHAFT_ALPHA := [0.30, 0.13, 0.30]
const SHAFT_SCALE := [Vector2(1.05, 1.0), Vector2(1.25, 0.90), Vector2(1.05, 1.0)]
const SHAFT_TINT := Color(0.70, 0.78, 0.88, 1.0)
## Candle pools: SPEC Screen outer ~26% / warm core ~34%. MIX keeps the warm
## glow without the bright tan wash ADD caused on Compatibility.
const POOL_ALPHA := 0.28
const POOL_ALPHA_MIN := 0.22
const POOL_ALPHA_MAX := 0.34
const BLOOM_ALPHA := 0.06
const BLOOM_ALPHA_MIN := 0.04
const BLOOM_ALPHA_MAX := 0.09
## Fog texture already bands alpha; keep modulate modest so the lower BG
## stays dark/readable (mockup floor does not wash to tan).
const FOG_MODULATE_A := 0.34
## Wheel backing shadow: dark cool RGB with baked alpha (MIX). Peak ~30% just
## outside the rim; fully transparent before the sprite edge (no black box).
const SHADOW_RGB := Color(0.05, 0.05, 0.07, 1.0)
const SHADOW_PEAK_A := 0.30
const RIM_MONSTER := Color("f0e6d2")
const RIM_HERO := Color("bfe6ff")
const RIM_TYRANT := Color("ffb088")

var _field_size := Vector2(FIELD_W, FIELD_H)
var _enabled: bool = true
var _built: bool = false
var _reduce_motion: bool = false
var _t: float = 0.0
var _fog_i: int = 0
var _shaft_i: int = 0
var _anim_acc: float = 0.0
var _wheel_ref: WeakRef
var _combat_stage_ref: WeakRef

var _grade: ColorRect
var _vignette: ColorRect
var _fog: Sprite2D
var _shafts: Array = [] ## Sprite2D
var _pools: Array = [] ## Sprite2D
var _blooms: Array = [] ## Sprite2D
var _dust: CPUParticles2D
var _wheel_shadow: Sprite2D
var _fog_frames: Array = [] ## Texture2D
var _shaft_frames: Array = [] ## Texture2D
var _pool_tex: Texture2D
var _dust_tex: Texture2D

static var _rim_cache: Dictionary = {} ## key -> ImageTexture


static func master_enabled() -> bool:
	if ProjectSettings.has_setting("aaa_fx/enabled"):
		return bool(ProjectSettings.get_setting("aaa_fx/enabled"))
	return AAA_FX_ENABLED


static func is_active() -> bool:
	return master_enabled()


## One-call hook from Main._build_ui. Returns null when the switch is off.
## Pass `after_node` (usually dungeon_bg) so the layer stays behind the wheel/UI.
static func attach(host: Node, field_size: Vector2 = Vector2(FIELD_W, FIELD_H), after_node: Node = null) -> Node2D:
	if host == null or not is_instance_valid(host):
		return null
	var existing: Node = host.get_node_or_null(LAYER_NAME)
	if existing != null:
		existing.free()
	if not master_enabled():
		return null
	var script: GDScript = load("res://scripts/fx/aaa_fx.gd") as GDScript
	var layer: Node2D = script.new() as Node2D
	layer.name = LAYER_NAME
	host.add_child(layer)
	if after_node != null and is_instance_valid(after_node) and after_node.get_parent() == host:
		host.move_child(layer, after_node.get_index() + 1)
	layer.setup(field_size)
	return layer


static func rim_color_for(card_id: String, is_hero: bool = false) -> Color:
	if is_hero:
		return RIM_HERO
	var id := str(card_id)
	if id == "tyrant" or id.begins_with("tyrant"):
		return RIM_TYRANT
	return RIM_MONSTER


## Cached top-edge rim bake for Control._draw sprites (wheel seats / hub).
static func rim_lit_texture(src: Texture2D, rim: Color) -> Texture2D:
	if src == null or not master_enabled():
		return src
	var key := "%s:%s" % [src.get_rid().get_id(), rim.to_html(false)]
	if _rim_cache.has(key):
		return _rim_cache[key] as Texture2D
	var img: Image = src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 2 or h < 2:
		return src
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, w, h), Vector2i.ZERO)
	var outline_max := 0.12
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.08:
				continue
			var luma: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if luma <= outline_max:
				continue
			var a_up := 0.0
			var a_up2 := 0.0
			if y > 0:
				a_up = img.get_pixel(x, y - 1).a
			if y > 1:
				a_up2 = img.get_pixel(x, y - 2).a
			var rim_w := 0.0
			if a_up < 0.08:
				rim_w = 0.64
			elif a_up2 < 0.08:
				rim_w = 0.32
			if rim_w <= 0.0:
				continue
			out.set_pixel(x, y, c.lerp(rim, rim_w))
	var tex := ImageTexture.create_from_image(out)
	_rim_cache[key] = tex
	return tex


static func combat_stage_material(outline_color: Color = Color("c08050")) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if master_enabled():
		mat.shader = RIM_OUTLINE_SHADER
		mat.set_shader_parameter("outline_color", outline_color)
		mat.set_shader_parameter("rim_color", RIM_MONSTER)
		mat.set_shader_parameter("rim_enabled", 1.0)
	else:
		mat.shader = OUTLINE_SHADER
		mat.set_shader_parameter("outline_color", outline_color)
	return mat


static func clear_rim_cache() -> void:
	_rim_cache.clear()


func setup(field_size: Vector2) -> void:
	_field_size = Vector2(
		maxf(8.0, field_size.x if field_size.x > 0.0 else FIELD_W),
		maxf(8.0, field_size.y if field_size.y > 0.0 else FIELD_H)
	)
	z_as_relative = false
	z_index = Z_FOG
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_load_assets()
	_build_layers()
	_enabled = true
	_built = true
	visible = true
	set_process(true)
	_sync_reduce_motion()


func bind_wheel(wheel: Node) -> void:
	_wheel_ref = weakref(wheel) if wheel != null else null
	_layout_wheel_shadow()


func bind_combat_stage(stage: Node) -> void:
	_combat_stage_ref = weakref(stage) if stage != null else null
	_apply_combat_stage_rim()


func set_enabled(on: bool) -> void:
	_enabled = on
	visible = on and _built
	if _dust != null:
		_dust.emitting = on and not _reduce_motion
	set_process(on and _built)


func is_enabled() -> bool:
	return _enabled and _built


func clear() -> void:
	set_process(false)
	for c in get_children():
		c.free()
	_grade = null
	_vignette = null
	_fog = null
	_shafts.clear()
	_pools.clear()
	_blooms.clear()
	_dust = null
	_wheel_shadow = null
	_built = false
	visible = false


func resize_field(field_size: Vector2) -> void:
	_field_size = Vector2(
		maxf(8.0, field_size.x if field_size.x > 0.0 else FIELD_W),
		maxf(8.0, field_size.y if field_size.y > 0.0 else FIELD_H)
	)
	_layout_all()


func _load_assets() -> void:
	_fog_frames.clear()
	_shaft_frames.clear()
	for i in 16:
		var fp := "res://assets/fx/aaa/fx_fog_loop_%02d.png" % i
		var sp := "res://assets/fx/aaa/fx_shaft_loop_%02d.png" % i
		if ResourceLoader.exists(fp):
			_fog_frames.append(load(fp))
		if ResourceLoader.exists(sp):
			_shaft_frames.append(load(sp))
	var pool_path := "res://assets/fx/aaa/fx_light_pool_candle_px.png"
	if not ResourceLoader.exists(pool_path):
		pool_path = "res://assets/fx/aaa/fx_light_pool_candle.png"
	if ResourceLoader.exists(pool_path):
		_pool_tex = load(pool_path)
	var dust_path := "res://assets/fx/aaa/fx_dust_mote_frames.png"
	if ResourceLoader.exists(dust_path):
		_dust_tex = load(dust_path)


func _build_layers() -> void:
	clear()
	_built = false
	_make_grade()
	_make_vignette()
	_make_fog()
	_make_shafts()
	_make_pools()
	_make_blooms()
	_make_dust()
	_make_wheel_shadow()
	_ignore_mouse(self)
	_layout_all()
	_built = true
	_apply_reduce_motion_visuals()


func _make_grade() -> void:
	_grade = ColorRect.new()
	_grade.name = "AaaGrade"
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.z_as_relative = false
	_grade.z_index = Z_GRADE
	var mat := ShaderMaterial.new()
	mat.shader = GRADE_SHADER ## render_mode blend_mul in the shader
	_grade.material = mat
	add_child(_grade)


func _make_vignette() -> void:
	_vignette = ColorRect.new()
	_vignette.name = "AaaVignette"
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.z_as_relative = false
	_vignette.z_index = Z_VIGNETTE
	var mat := ShaderMaterial.new()
	mat.shader = VIGNETTE_SHADER
	_vignette.material = mat
	add_child(_vignette)


func _make_fog() -> void:
	_fog = Sprite2D.new()
	_fog.name = "AaaFog"
	_fog.centered = false
	_fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fog.z_as_relative = false
	_fog.z_index = Z_FOG
	if not _fog_frames.is_empty():
		_fog.texture = _fog_frames[8] if _fog_frames.size() > 8 else _fog_frames[0]
	_fog.modulate = Color(1, 1, 1, FOG_MODULATE_A)
	add_child(_fog)


func _make_shafts() -> void:
	_shafts.clear()
	for i in 3:
		var s := Sprite2D.new()
		s.name = "AaaShaft%d" % i
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_as_relative = false
		s.z_index = Z_SHAFTS
		## MIX (not ADD): Compatibility ADD turned shafts into pale slabs.
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
		s.material = mat
		if not _shaft_frames.is_empty():
			s.texture = _shaft_frames[8] if _shaft_frames.size() > 8 else _shaft_frames[0]
		s.modulate = Color(SHAFT_TINT.r, SHAFT_TINT.g, SHAFT_TINT.b, float(SHAFT_ALPHA[i]))
		add_child(s)
		_shafts.append(s)


func _make_pools() -> void:
	_pools.clear()
	for i in 2:
		var s := Sprite2D.new()
		s.name = "AaaCandlePool%d" % i
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_as_relative = false
		s.z_index = Z_POOLS
		## MIX (not ADD): ADD + opaque amber cores washed the lower BG to tan.
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
		s.material = mat
		s.texture = _pool_tex
		s.modulate = Color(1, 1, 1, POOL_ALPHA)
		## Pool PNGs are already display-sized (135x87 @ x4 → 540x348). Do not
		## scale x4 again — that made two screen-wide tan washes over the floor.
		s.scale = Vector2(1.0, 1.0)
		add_child(s)
		_pools.append(s)


func _make_blooms() -> void:
	_blooms.clear()
	## Soft bloom proxies on candles only (never on UI). MIX + low alpha so
	## Compatibility does not stack a bright tan floor wash.
	for i in 2:
		var s := Sprite2D.new()
		s.name = "AaaBloom%d" % i
		s.centered = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.z_as_relative = false
		s.z_index = Z_BLOOM
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
		s.material = mat
		s.texture = _pool_tex
		s.modulate = Color(1.0, 0.85, 0.55, BLOOM_ALPHA)
		## Slightly smaller than the pool sprite (already display-sized).
		s.scale = Vector2(0.55, 0.55)
		add_child(s)
		_blooms.append(s)


func _make_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.name = "AaaDust"
	_dust.z_as_relative = false
	_dust.z_index = Z_DUST
	_dust.amount = DUST_MAX
	_dust.lifetime = 8.0
	_dust.preprocess = 4.0
	_dust.explosiveness = 0.0
	_dust.randomness = 0.7
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(_field_size.x * 0.42, _field_size.y * 0.28)
	_dust.direction = Vector2(0.05, -1.0)
	_dust.spread = 18.0
	_dust.gravity = Vector2(0.0, -2.0)
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 10.0
	_dust.angular_velocity_min = -12.0
	_dust.angular_velocity_max = 12.0
	_dust.scale_amount_min = 1.0
	_dust.scale_amount_max = 2.0
	_dust.color = Color(0.78, 0.84, 0.90, 0.48)
	if _dust_tex != null:
		_dust.texture = _dust_tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dust.material = mat
	_dust.emitting = true
	add_child(_dust)


func _make_wheel_shadow() -> void:
	_wheel_shadow = Sprite2D.new()
	_wheel_shadow.name = "AaaWheelShadow"
	_wheel_shadow.centered = true
	_wheel_shadow.z_as_relative = false
	_wheel_shadow.z_index = Z_WHEEL_SHADOW
	_wheel_shadow.texture = _make_radial_shadow_tex(256)
	## White modulate + MIX: darkening is baked into texture alpha. The old
	## MUL + near-black modulate turned the whole quad into a black rectangle
	## on gl_compatibility (edge pixels that should be "no change" went black).
	_wheel_shadow.modulate = Color(1, 1, 1, 1)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	_wheel_shadow.material = mat
	## Default under typical wheel center; bind_wheel refines without moving the wheel.
	_wheel_shadow.position = Vector2(_field_size.x * 0.5, 312.0)
	_wheel_shadow.scale = Vector2(2.8, 2.4)
	add_child(_wheel_shadow)


func _make_radial_shadow_tex(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	var max_r: float = size * 0.5
	## Fade to fully transparent well before the quad edge so no rectangle reads.
	var fade_end := 0.90
	for y in size:
		for x in size:
			var d: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c) / max_r
			var a := 0.0
			if d < fade_end:
				## Smooth falloff: ~SHADOW_PEAK_A near center/rim zone, 0 at fade_end.
				var t: float = 1.0 - (d / fade_end)
				t = t * t * (3.0 - 2.0 * t)
				a = t * t * SHADOW_PEAK_A
			img.set_pixel(x, y, Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, a))
	return ImageTexture.create_from_image(img)


func _layout_all() -> void:
	if _grade != null:
		_grade.position = Vector2.ZERO
		_grade.size = _field_size
	if _vignette != null:
		_vignette.position = Vector2.ZERO
		_vignette.size = _field_size
	if _fog != null and _fog.texture != null:
		## Low band on the lower background only (keep upper crypt dark).
		var tw: float = float(_fog.texture.get_width())
		var th: float = float(_fog.texture.get_height())
		_fog.scale = Vector2(_field_size.x / maxf(1.0, tw), (_field_size.y * 0.36) / maxf(1.0, th))
		_fog.position = Vector2(0.0, _field_size.y - th * _fog.scale.y)
	for i in _shafts.size():
		var s: Sprite2D = _shafts[i]
		if s.texture == null:
			continue
		s.position = SHAFT_POS[i]
		s.scale = SHAFT_SCALE[i]
		s.rotation_degrees = 18.0
	if _pools.size() >= 2:
		_pools[0].position = CANDLE_L
		_pools[1].position = CANDLE_R
	if _blooms.size() >= 2:
		_blooms[0].position = CANDLE_L + Vector2(0, -18)
		_blooms[1].position = CANDLE_R + Vector2(0, -18)
	if _dust != null:
		_dust.position = Vector2(_field_size.x * 0.5, _field_size.y * 0.55)
		_dust.emission_rect_extents = Vector2(_field_size.x * 0.42, _field_size.y * 0.28)
	_layout_wheel_shadow()


func _layout_wheel_shadow() -> void:
	if _wheel_shadow == null:
		return
	var wheel: Node = _wheel_ref.get_ref() if _wheel_ref != null else null
	if wheel is Control:
		var r: Rect2 = (wheel as Control).get_global_rect()
		## Convert global center into this node's local space.
		var xf: Transform2D = get_global_transform().affine_inverse()
		_wheel_shadow.position = xf * r.get_center()
		var target_w: float = maxf(280.0, r.size.x * 1.08)
		var tex_w: float = float(_wheel_shadow.texture.get_width()) if _wheel_shadow.texture else 256.0
		var sc: float = target_w / maxf(1.0, tex_w)
		_wheel_shadow.scale = Vector2(sc, sc * 0.90)


func _apply_combat_stage_rim() -> void:
	var stage: Node = _combat_stage_ref.get_ref() if _combat_stage_ref != null else null
	if stage == null or not is_instance_valid(stage):
		return
	if not ("_sprite" in stage):
		return
	var spr: Variant = stage.get("_sprite")
	if not (spr is CanvasItem):
		return
	var outline_col := Color("c08050")
	if "_outline" in stage:
		var mat: ShaderMaterial = stage.get("_outline") as ShaderMaterial
		if mat != null:
			var oc: Variant = mat.get_shader_parameter("outline_color")
			if oc is Color:
				outline_col = oc
	(spr as CanvasItem).material = combat_stage_material(outline_col)


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)


func _sync_reduce_motion() -> void:
	_reduce_motion = JUICE.reduce_motion_on(self)
	_apply_reduce_motion_visuals()


func _apply_reduce_motion_visuals() -> void:
	if not _built:
		return
	if _reduce_motion:
		if _fog != null and _fog_frames.size() > 8:
			_fog.texture = _fog_frames[8]
		for s in _shafts:
			if s is Sprite2D and _shaft_frames.size() > 8:
				(s as Sprite2D).texture = _shaft_frames[8]
		if _dust != null:
			_dust.emitting = false
			_dust.speed_scale = 0.0
		for p in _pools:
			if p is CanvasItem:
				(p as CanvasItem).modulate.a = POOL_ALPHA
	else:
		if _dust != null and _enabled:
			_dust.emitting = true
			_dust.speed_scale = 1.0


func _process(delta: float) -> void:
	if not _enabled or not _built:
		return
	var rm := JUICE.reduce_motion_on(self)
	if rm != _reduce_motion:
		_reduce_motion = rm
		_apply_reduce_motion_visuals()
	if _reduce_motion:
		_layout_wheel_shadow()
		return
	_t += delta
	_anim_acc += delta
	var frame_dt := 1.0 / FOG_FPS
	if _anim_acc >= frame_dt:
		var steps: int = int(_anim_acc / frame_dt)
		_anim_acc = fmod(_anim_acc, frame_dt)
		_fog_i = (_fog_i + steps) % maxi(1, _fog_frames.size())
		_shaft_i = (_shaft_i + steps) % maxi(1, _shaft_frames.size())
		if _fog != null and not _fog_frames.is_empty():
			_fog.texture = _fog_frames[_fog_i]
		for s in _shafts:
			if s is Sprite2D and not _shaft_frames.is_empty():
				(s as Sprite2D).texture = _shaft_frames[_shaft_i]
	## Slow candle flicker (sine, pause-safe via _process).
	var flick: float = POOL_ALPHA + 0.03 * sin(_t * 2.3) + 0.015 * sin(_t * 5.1)
	for p in _pools:
		if p is CanvasItem:
			(p as CanvasItem).modulate.a = clampf(flick, POOL_ALPHA_MIN, POOL_ALPHA_MAX)
	for b in _blooms:
		if b is CanvasItem:
			(b as CanvasItem).modulate.a = clampf(
				BLOOM_ALPHA + 0.02 * sin(_t * 2.1 + 0.7),
				BLOOM_ALPHA_MIN,
				BLOOM_ALPHA_MAX
			)
	_layout_wheel_shadow()
