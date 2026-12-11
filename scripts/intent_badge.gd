extends Control
## One claw badge: raw hit number, lit/burst/blocked/flame, optional chip.

const AwaitUtil := preload("res://scripts/await_util.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")

const SIZE_ON := Vector2(64, 64)
const ANIM := "res://assets/ui/anim/"
const FRAME_MS := 0.040
const BLUE := Color("6ec8e8")
const INK := Color("f0e6d8")
const OUTLINE := Color("100e0c")
const SPENT_A := 0.55

var n_raw: int = 0
var soaked: bool = false
var pierce: bool = false
var poison: bool = false
var overflow: bool = false
var spent: bool = false
var is_next: bool = false
var chip_kind: String = ""
var neighbour_tex: Texture2D
var ghost_mode: bool = false
var n_old: int = -1
var range_lo: int = -1
var range_hi: int = -1
var ghost_plus: bool = false
var kill_dim: bool = false
var lethal: bool = false

var _face: AnimatedSprite2D
var _burst: AnimatedSprite2D
var _num: Label
var _chip: TextureRect
var _pulse_tw: Tween
var _flash_tw: Tween
var _dissolve_tw: Tween



func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


func _ready() -> void:
	custom_minimum_size = SIZE_ON
	size = SIZE_ON
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	pivot_offset = SIZE_ON * 0.5
	_face = AnimatedSprite2D.new()
	_face.name = "Face"
	_face.centered = true
	_face.position = SIZE_ON * 0.5
	_face.scale = Vector2(4, 4)
	_face.texture_filter = TEXTURE_FILTER_NEAREST
	_face.sprite_frames = _build_frames()
	add_child(_face)
	_burst = AnimatedSprite2D.new()
	_burst.name = "Burst"
	_burst.centered = true
	_burst.position = SIZE_ON * 0.5
	_burst.scale = Vector2(4, 4)
	_burst.texture_filter = TEXTURE_FILTER_NEAREST
	_burst.sprite_frames = _face.sprite_frames
	_burst.visible = false
	_burst.z_index = 1
	add_child(_burst)
	_num = Label.new()
	_num.name = "Num"
	_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_num.add_theme_color_override("font_color", INK)
	_num.add_theme_color_override("font_outline_color", OUTLINE)
	_num.add_theme_constant_override("outline_size", 3)
	add_child(_num)
	_chip = TextureRect.new()
	_chip.name = "Chip"
	_chip.custom_minimum_size = Vector2(32, 32)
	_chip.size = Vector2(32, 32)
	_chip.position = Vector2(SIZE_ON.x - 28, SIZE_ON.y - 28)
	_chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chip.texture_filter = TEXTURE_FILTER_NEAREST
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.visible = false
	add_child(_chip)
	_show_idle()
	_apply_num()
	_apply_chip()
	set_process(false)


func setup(hit: Dictionary) -> void:
	n_raw = int(hit.get("n_raw", 0))
	soaked = bool(hit.get("soaked", false))
	pierce = bool(hit.get("pierce", false))
	poison = bool(hit.get("poison", false))
	overflow = bool(hit.get("overflow", false))
	chip_kind = str(hit.get("chip", ""))
	neighbour_tex = hit.get("neighbour_tex", null)
	ghost_mode = bool(hit.get("ghost_mode", false)) or bool(hit.get("ghost", false))
	ghost_plus = bool(hit.get("ghost_plus", false))
	kill_dim = bool(hit.get("kill_dim", false))
	lethal = bool(hit.get("lethal", false))
	n_old = int(hit.get("n_old", -1))
	range_lo = int(hit.get("range_lo", -1))
	range_hi = int(hit.get("range_hi", -1))
	spent = false
	is_next = false
	set_meta("_lethal_pulse", false)
	if is_inside_tree():
		_show_idle()
		_apply_num()
		_apply_chip()
		if kill_dim:
			modulate = Color(0.45, 0.45, 0.48, 0.50)
			position.y = 4.0
		elif ghost_mode:
			modulate = Color(1, 1, 1, 0.5)
			position.y = 0.0
		else:
			modulate = Color.WHITE
			position.y = 0.0
		scale = Vector2.ONE
		queue_redraw()


func set_number(n: int) -> void:
	if n == n_raw:
		return
	var old: String = _num.text if _num else str(n_raw)
	n_raw = n
	_apply_num()
	if _num == null:
		return
	if _dissolve_tw != null and is_instance_valid(_dissolve_tw):
		_dissolve_tw.kill()
	_num.modulate.a = 0.0
	_num.text = old
	_dissolve_tw = create_tween()
	_dissolve_tw.tween_property(_num, "modulate:a", 0.0, 0.10)
	_dissolve_tw.tween_callback(func() -> void:
		_apply_num()
		_num.modulate.a = 0.0
	)
	_dissolve_tw.tween_property(_num, "modulate:a", 1.0, 0.10)


func set_next(on: bool) -> void:
	is_next = on and not spent
	set_process(is_next)
	if not is_next:
		scale = Vector2.ONE
		if _pulse_tw != null and is_instance_valid(_pulse_tw):
			_pulse_tw.kill()
			_pulse_tw = null
		return
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
	_pulse_tw = create_tween().set_loops()
	_pulse_tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.25).set_trans(Tween.TRANS_SINE)
	_pulse_tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)


func fire(blocked: bool, pierce_hit: bool, release_early: bool = false) -> void:
	await fire_with_shot(blocked, pierce_hit, "", Callable(), release_early)


## Same as fire(), but optionally captures a screenshot +60ms into lit/blue flash.
## release_early: after the lit/blue tell, return so Take HP overlaps the burst.
func fire_with_shot(blocked: bool, pierce_hit: bool, shot_name: String, capturer: Callable, release_early: bool = false) -> void:
	set_next(false)
	spent = true
	if blocked or soaked:
		if shot_name != "" and capturer.is_valid():
			await _flash_blue_with_shot(shot_name, capturer)
		else:
			await _flash_blue()
		_show_chip("shield")
		# Full soak (incoming == 0): cream/steel spark, never the red hit burst.
		if blocked and not pierce_hit:
			await _play_named_burst("soak")
			_mark_spent()
			return
		if release_early:
			_mark_spent()
			return
	if pierce_hit:
		pierce = true
	if release_early and not (blocked or soaked):
		await _play_lit_snap(pierce_hit, shot_name, capturer)
		_finish_burst_async(pierce_hit)
		_mark_spent()
		return
	if shot_name != "" and capturer.is_valid() and not (blocked or soaked):
		await _play_lit_burst_with_shot(pierce_hit, shot_name, capturer)
	else:
		await _play_lit_burst(pierce_hit)
	_mark_spent()


func pop_in(delay: float = 0.0) -> void:
	scale = Vector2.ZERO
	modulate.a = 1.0
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(self, "scale", Vector2(1.15, 1.15), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.06)
	# PR-A #39: lethal hit → red pulse 0.6s loop + 2px tremble; normal unchanged.
	if lethal:
		tw.tween_callback(_start_lethal_pulse)


func _start_lethal_pulse() -> void:
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self):
		return
	set_process(true)
	set_meta("_lethal_pulse", true)
	set_meta("_lethal_t", 0.0)


func _process(delta: float) -> void:
	if not bool(get_meta("_lethal_pulse", false)):
		return
	var t: float = float(get_meta("_lethal_t", 0.0)) + delta
	set_meta("_lethal_t", t)
	var pulse: float = 0.5 + 0.5 * sin(t * (TAU / 0.6))
	modulate = Color(1.0, 0.35 + 0.25 * pulse, 0.35 + 0.25 * pulse, 1.0)
	position.x = sin(t * 28.0) * 2.0


func shrink_out() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.12)
	await _await_bound_tween(tw)
	queue_free()


func _mark_spent() -> void:
	spent = true
	modulate = Color(0.55, 0.55, 0.55, SPENT_A)
	_show_idle()
	if _burst:
		_burst.visible = false


func _flash_blue() -> void:
	if _flash_tw != null and is_instance_valid(_flash_tw):
		_flash_tw.kill()
	var was: Color = modulate
	_flash_tw = create_tween()
	_flash_tw.tween_property(self, "modulate", BLUE, 0.06)
	_flash_tw.tween_interval(0.06)
	_flash_tw.tween_property(self, "modulate", was, 0.06)
	await _await_bound_tween(_flash_tw)
func _flash_blue_with_shot(shot_name: String, capturer: Callable) -> void:
	if _flash_tw != null and is_instance_valid(_flash_tw):
		_flash_tw.kill()
	var was: Color = modulate
	modulate = BLUE
	await get_tree().create_timer(0.06).timeout
	if capturer.is_valid():
		await capturer.call(shot_name)
	await get_tree().create_timer(0.06).timeout
	modulate = was


func _play_named_burst(anim: String) -> void:
	if _burst == null or not is_instance_valid(_burst):
		return
	if not _burst.sprite_frames.has_animation(anim):
		return
	_burst.visible = true
	_burst.play(anim)
	await get_tree().create_timer(FRAME_MS * 4.0).timeout
	if is_instance_valid(_burst):
		_burst.visible = false


func _play_lit_burst(flame: bool) -> void:
	if _face == null:
		return
	var lit_anim := "flame_lit" if flame else "lit"
	var burst_anim := "flame_burst" if flame else "burst"
	if _face.sprite_frames.has_animation(lit_anim):
		_face.play(lit_anim)
		await get_tree().create_timer(FRAME_MS * 4.0).timeout
	await _play_named_burst(burst_anim)


## Lit tell only — used by release_early so Take HP can land during burst.
func _play_lit_snap(flame: bool, shot_name: String = "", capturer: Callable = Callable()) -> void:
	if _face == null:
		return
	var lit_anim := "flame_lit" if flame else "lit"
	if _face.sprite_frames.has_animation(lit_anim):
		_face.play(lit_anim)
		if shot_name != "" and capturer.is_valid():
			await get_tree().create_timer(0.06).timeout
			await capturer.call(shot_name)
			await get_tree().create_timer(maxf(0.0, FRAME_MS * 2.0 - 0.06)).timeout
		else:
			await get_tree().create_timer(FRAME_MS * 2.0).timeout
	elif shot_name != "" and capturer.is_valid():
		await capturer.call(shot_name)


func _finish_burst_async(flame: bool) -> void:
	if _burst == null or not is_instance_valid(_burst):
		return
	var burst_anim := "flame_burst" if flame else "burst"
	if not _burst.sprite_frames.has_animation(burst_anim):
		return
	_burst.visible = true
	_burst.play(burst_anim)
	var tree := get_tree()
	if tree == null:
		_burst.visible = false
		return
	tree.create_timer(FRAME_MS * 4.0).timeout.connect(func() -> void:
		if is_instance_valid(_burst):
			_burst.visible = false
	, CONNECT_ONE_SHOT)


func _play_lit_burst_with_shot(flame: bool, shot_name: String, capturer: Callable) -> void:
	if _face == null:
		return
	var lit_anim := "flame_lit" if flame else "lit"
	var burst_anim := "flame_burst" if flame else "burst"
	if _face.sprite_frames.has_animation(lit_anim):
		_face.play(lit_anim)
		await get_tree().create_timer(0.06).timeout
		if capturer.is_valid():
			await capturer.call(shot_name)
		await get_tree().create_timer(maxf(0.0, FRAME_MS * 4.0 - 0.06)).timeout
	elif capturer.is_valid():
		await capturer.call(shot_name)
	if _burst and _burst.sprite_frames.has_animation(burst_anim):
		_burst.visible = true
		_burst.play(burst_anim)
		await get_tree().create_timer(FRAME_MS * 4.0).timeout
		_burst.visible = false


func _show_idle() -> void:
	if _face == null:
		return
	var anim := "flame_idle" if pierce else "idle"
	if _face.sprite_frames.has_animation(anim):
		_face.animation = anim
		_face.frame = 0
		_face.pause()


func _apply_num() -> void:
	if _num == null:
		return
	if overflow:
		_num.text = PLAYER_COPY.fill("combat.intent_overflow", {"n": n_raw}, "×%s" % n_raw)
		_num.add_theme_color_override("font_color", INK)
	elif range_lo >= 0 and range_hi >= 0 and n_old >= 0:
		_num.text = "%s→%s…%s" % [n_old, range_lo, range_hi]
		_num.add_theme_color_override("font_color", Color("ffe6a8"))
	elif n_old >= 0 and str(n_old).length() <= 2 and str(n_raw).length() <= 2:
		_num.text = "%s→%s" % [n_old, n_raw]
		_num.add_theme_color_override("font_color", Color("ffe6a8"))
	else:
		_num.text = str(n_raw)
		_num.add_theme_color_override("font_color", Color("ffe6a8") if n_old >= 0 else INK)
	var digits: int = _num.text.length()
	_num.add_theme_font_size_override("font_size", 16 if digits >= 5 else (24 if digits >= 2 else 30))


func _apply_chip() -> void:
	if poison:
		_show_chip("drop")
	elif chip_kind != "":
		_show_chip(chip_kind)
	elif neighbour_tex != null:
		_chip.texture = neighbour_tex
		_chip.visible = true
	else:
		_chip.visible = false


func _show_chip(kind: String) -> void:
	var path := ""
	match kind:
		"shield":
			path = ANIM + "intent_chip_shield.png"
		"drop":
			path = ANIM + "intent_chip_drop.png"
		"flee":
			path = ANIM + "intent_chip_flee.png"
		"plus":
			path = ANIM + "intent_chip_plus.png"
	if ghost_plus and ResourceLoader.exists(ANIM + "intent_chip_plus.png"):
		path = ANIM + "intent_chip_plus.png"
	if path != "" and ResourceLoader.exists(path):
		_chip.texture = load(path)
		_chip.visible = true


func _draw() -> void:
	if not ghost_mode:
		return
	var col := Color("e07a7a") if ghost_plus else Color("e8c36a")
	col.a = 0.85
	var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var dash := 5.0
	var gap := 4.0
	_dash_rect(r, col, dash, gap)


func _dash_rect(r: Rect2, col: Color, dash: float, gap: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
		r.position,
	])
	for i in range(4):
		_dash_line(pts[i], pts[i + 1], col, dash, gap)


func _dash_line(a: Vector2, b: Vector2, col: Color, dash: float, gap: float) -> void:
	var d: Vector2 = b - a
	var length: float = d.length()
	if length < 1.0:
		return
	var dir: Vector2 = d / length
	var t: float = 0.0
	while t < length:
		var t2: float = minf(t + dash, length)
		draw_line(a + dir * t, a + dir * t2, col, 2.0)
		t += dash + gap


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _build_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	_add_still(sf, "idle", ANIM + "intent_claw_idle.png")
	_add_still(sf, "flame_idle", ANIM + "intent_claw_flame_idle.png")
	_add_seq(sf, "lit", ANIM + "intent_claw_lit_f%d.png", 4)
	_add_seq(sf, "burst", ANIM + "intent_claw_burst_f%d.png", 4)
	_add_seq(sf, "soak", ANIM + "intent_claw_soak_f%d.png", 4)
	_add_seq(sf, "flame_burst", ANIM + "intent_claw_flame_burst_f%d.png", 4)
	# flame lit reuses lit frames tinted via modulate at play time if needed
	_add_seq(sf, "flame_lit", ANIM + "intent_claw_lit_f%d.png", 4)
	return sf


func _add_still(sf: SpriteFrames, anim: String, path: String) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, 1.0)
	sf.set_animation_loop(anim, false)
	var t := _tex(path)
	if t:
		sf.add_frame(anim, t)


func _add_seq(sf: SpriteFrames, anim: String, pattern: String, n: int) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, 1.0 / FRAME_MS)
	sf.set_animation_loop(anim, false)
	for i in range(n):
		var t := _tex(pattern % i)
		if t:
			sf.add_frame(anim, t)
