extends RefCounted
## Cabin slice 3: the small cozy motion in the rooms. Drifting motes, a breathing glow,
## a gentle sway, a little bob, and the readable name plaques on the doors.
##
## Everything here is decoration: it never takes the mouse, it draws in whole 4 px art
## pixels, the counts are small, and with Reduce Motion it stands still (or, for smoke
## and sparks, is not drawn at all).

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const ART_PX := 4.0


## True when the cabin, the settings or anything above `node` asks for no motion.
static func motion_off(node: Node, cabin) -> bool:
	if cabin != null and is_instance_valid(cabin) and bool(cabin.get("reduce_motion")):
		return true
	return JuiceUi.reduce_motion_enabled(node)


## Light that adds to what is behind it (motes in a beam, glows, sparks).
static func additive() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


## --- drifting specks: dust, moonlight motes, sawdust, sparks, candle smoke ---

class Motes extends Control:
	const JU := preload("res://scripts/fx/juice_ui.gd")

	func _off() -> bool:
		if cabin != null and is_instance_valid(cabin) and bool(cabin.get("reduce_motion")):
			return true
		return JU.reduce_motion_enabled(self)

	var cabin
	## Where specks are born, in this node's own coordinates.
	var spawn: Rect2 = Rect2(0, 0, 100, 100)
	## How many are kept alive (steady kinds), or the most allowed at once (burst kinds).
	var count: int = 10
	var vel: Vector2 = Vector2.ZERO
	var vel_jitter: Vector2 = Vector2.ZERO
	var gravity: Vector2 = Vector2.ZERO
	var sway_px: float = 0.0
	var sway_hz: float = 0.2
	## Seconds a speck lives (min, max).
	var life: Vector2 = Vector2(6.0, 10.0)
	var color_from: Color = Color.WHITE
	var color_to: Color = Color.WHITE
	## Brightest alpha a speck reaches (min, max); it fades in and out over its life.
	var alpha: Vector2 = Vector2(0.2, 0.4)
	var twinkle_hz: float = 0.0
	## Side of one speck in screen px (4 = one art pixel).
	var dot: float = ART_PX
	## Burst kinds: how many are thrown at once (min, max) and the wait between throws.
	var burst: Vector2i = Vector2i.ZERO
	var burst_gap: Vector2 = Vector2(2.0, 4.0)
	## Steady kinds wrap around `spawn` instead of drifting away.
	var wrap: bool = true
	## With Reduce Motion: true = shown standing still, false = not shown.
	var still_show: bool = true

	var _parts: Array = []
	var _rng := RandomNumberGenerator.new()
	var _next_burst: float = 0.0
	var _still: bool = false
	var _moved: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rng.seed = 7

	func _ready() -> void:
		_rng.seed = hash(str(name)) + 7
		_next_burst = _rng.randf_range(0.4, burst_gap.x)
		if burst.x <= 0:
			for i in count:
				var p: Dictionary = _fresh()
				## Start mid-life, so the room is not empty for the first seconds.
				p["age"] = _rng.randf() * float(p["life"])
				_parts.append(p)

	func _fresh() -> Dictionary:
		return {
			"pos": Vector2(_rng.randf_range(spawn.position.x, spawn.end.x), _rng.randf_range(spawn.position.y, spawn.end.y)),
			"vel": vel + Vector2(_rng.randf_range(-vel_jitter.x, vel_jitter.x), _rng.randf_range(-vel_jitter.y, vel_jitter.y)),
			"age": 0.0,
			"life": _rng.randf_range(life.x, life.y),
			"peak": _rng.randf_range(alpha.x, alpha.y),
			"phase": _rng.randf() * TAU,
		}

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var off: bool = _off()
		if off:
			if not _still:
				_still = true
				queue_redraw()
			return
		_still = false
		var dt: float = minf(delta, 0.1)
		if burst.x > 0:
			_next_burst -= dt
			if _next_burst <= 0.0:
				_next_burst = _rng.randf_range(burst_gap.x, burst_gap.y)
				for i in _rng.randi_range(burst.x, burst.y):
					if _parts.size() < count:
						_parts.append(_fresh())
		var keep: Array = []
		for p in _parts:
			p["age"] = float(p["age"]) + dt
			if float(p["age"]) >= float(p["life"]):
				if burst.x > 0:
					continue
				p = _fresh()
			var v: Vector2 = p["vel"]
			v += gravity * dt
			p["vel"] = v
			var step: Vector2 = v * dt
			var pos: Vector2 = (p["pos"] as Vector2) + step
			_moved += step.length()
			if wrap and burst.x <= 0:
				pos.x = spawn.position.x + fposmod(pos.x - spawn.position.x, maxf(1.0, spawn.size.x))
				pos.y = spawn.position.y + fposmod(pos.y - spawn.position.y, maxf(1.0, spawn.size.y))
			p["pos"] = pos
			keep.append(p)
		_parts = keep
		queue_redraw()

	func _draw() -> void:
		if _still and not still_show:
			return
		var t: float = Time.get_ticks_msec() / 1000.0
		for p in _parts:
			var k: float = clampf(float(p["age"]) / maxf(0.01, float(p["life"])), 0.0, 1.0)
			## Fade in over the first fifth, out over the last third.
			var fade: float = minf(k / 0.2, (1.0 - k) / 0.33)
			if _still:
				fade = 0.7
			var a: float = float(p["peak"]) * clampf(fade, 0.0, 1.0)
			if twinkle_hz > 0.0 and not _still:
				a *= 0.7 + 0.3 * sin(t * TAU * twinkle_hz + float(p["phase"]))
			if a <= 0.01:
				continue
			var pos: Vector2 = p["pos"]
			if sway_px > 0.0 and not _still:
				pos.x += sin(t * TAU * sway_hz + float(p["phase"])) * sway_px
			## Whole art pixels only: specks never sit between two pixels.
			pos = (pos / ART_PX).floor() * ART_PX
			var c: Color = color_from.lerp(color_to, k)
			c.a *= a
			draw_rect(Rect2(pos, Vector2(dot, dot)), c)

	func live_count() -> int:
		return _parts.size()

	## True while specks are moving (false with Reduce Motion).
	func is_animating() -> bool:
		return not _still

	## Total distance every speck has travelled, in px. Stays put with Reduce Motion.
	func moved_px() -> float:
		return _moved

	## Throw one burst now (for pictures and tests).
	func burst_now() -> void:
		_next_burst = 0.0


## --- a soft glow that breathes: the hearth, the firefly jar, the hatch ---

class Glow extends Control:
	const JU := preload("res://scripts/fx/juice_ui.gd")

	func _off() -> bool:
		if cabin != null and is_instance_valid(cabin) and bool(cabin.get("reduce_motion")):
			return true
		return JU.reduce_motion_enabled(self)

	var cabin
	var color: Color = Color(1.0, 0.6, 0.25)
	## Alpha of each band at rest. More bands = softer edge.
	var band_alpha: float = 0.05
	var bands: int = 4
	## How far the glow swells and dims around its rest level (0.4 = ±40 %).
	var breath: float = 0.35
	var period: float = 3.6
	## A little unevenness on top of the breath, like a fire.
	var flicker: float = 0.0
	## Height of one drawn row in px (8 = two art pixels).
	var row: float = 8.0
	## "oval" fills the node's box with stepped ovals; "rise" is brighter toward the bottom.
	var shape: String = "oval"

	var _t: float = 0.0
	var _noise: float = 0.0
	var _noise_to: float = 0.0
	var _level: float = 1.0
	var _still: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		if _off():
			if not _still or not is_equal_approx(_level, 1.0):
				_still = true
				_level = 1.0
				modulate.a = 1.0
			return
		_still = false
		_t += minf(delta, 0.1)
		if flicker > 0.0:
			if absf(_noise - _noise_to) < 0.02:
				_noise_to = randf_range(-1.0, 1.0)
			_noise = lerpf(_noise, _noise_to, clampf(delta * 5.0, 0.0, 1.0))
		_level = 1.0 + breath * sin(_t * TAU / maxf(0.1, period)) + flicker * _noise
		modulate.a = clampf(_level, 0.0, 2.0)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if shape == "rise":
			var rows: int = maxi(1, int(h / row))
			for i in rows:
				var k: float = float(i + 1) / float(rows)
				draw_rect(Rect2(0, i * row, w, row), Color(color, band_alpha * float(bands) * k * k))
			return
		for b in bands:
			var shrink: float = float(b) / float(bands)
			var rx: float = w * 0.5 * (1.0 - shrink * 0.72)
			var ry: float = h * 0.5 * (1.0 - shrink * 0.72)
			var y: float = -ry
			while y < ry:
				var mid: float = (y + row * 0.5) / ry
				var half: float = rx * sqrt(maxf(0.0, 1.0 - mid * mid))
				half = floorf(half / row) * row
				if half > 0.0:
					draw_rect(Rect2(w * 0.5 - half, h * 0.5 + y, half * 2.0, row), Color(color, band_alpha))
				y += row

	## 1.0 at rest; rises and falls as it breathes.
	func level() -> float:
		return _level

	func is_animating() -> bool:
		return not _still


## --- a gentle sway: hanging door signs, the Workshop lamp ---

class Sway extends Node:
	const JU := preload("res://scripts/fx/juice_ui.gd")

	func _off() -> bool:
		if cabin != null and is_instance_valid(cabin) and bool(cabin.get("reduce_motion")):
			return true
		return JU.reduce_motion_enabled(self)

	var cabin
	var target: Control
	var degrees: float = 2.0
	var period: float = 3.8
	var phase: float = 0.0
	var _t: float = 0.0
	var _still: bool = false

	func _process(delta: float) -> void:
		if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
			return
		if _off():
			_still = true
			if target.rotation != 0.0:
				target.rotation = 0.0
			return
		_still = false
		_t += minf(delta, 0.1)
		target.rotation = deg_to_rad(degrees) * sin(_t * TAU / maxf(0.1, period) + phase)

	func is_animating() -> bool:
		return not _still


## Hang `target` from `pivot` (in its own coordinates) and let it sway a few degrees.
static func sway(target: Control, pivot: Vector2, degrees: float, period: float, phase: float, cabin) -> Node:
	var old: Node = target.get_node_or_null("Sway")
	if old != null:
		return old
	target.pivot_offset = pivot
	var s := Sway.new()
	s.name = "Sway"
	s.cabin = cabin
	s.target = target
	s.degrees = degrees
	s.period = period
	s.phase = phase
	target.add_child(s)
	return s


## --- a small pixel chevron that bobs the way it points ---

class Chevron extends Control:
	const JU := preload("res://scripts/fx/juice_ui.gd")

	func _off() -> bool:
		if cabin != null and is_instance_valid(cabin) and bool(cabin.get("reduce_motion")):
			return true
		return JU.reduce_motion_enabled(self)

	const BLOCK := 4.0
	var cabin
	var dir: Vector2 = Vector2.DOWN
	var ink: Color = Color("1a100a")
	var paint: Color = Color("fff3d6")
	var bob_px: float = 4.0
	var period: float = 1.3
	var _rest: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _has_rest: bool = false
	var _still: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(28, 28)

	func set_rest(p: Vector2) -> void:
		_rest = p
		_has_rest = true
		position = p

	func _process(delta: float) -> void:
		if not _has_rest or not is_visible_in_tree():
			return
		if _off():
			_still = true
			position = _rest
			return
		_still = false
		_t += minf(delta, 0.1)
		var k: float = 0.5 + 0.5 * sin(_t * TAU / maxf(0.1, period))
		## Whole art pixels, so the chevron steps rather than smears.
		position = _rest + dir * roundf(k * bob_px / 2.0) * 2.0

	func _draw() -> void:
		var cells: Array[Vector2] = [Vector2(-2, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(2, -1)]
		var mid: Vector2 = size * 0.5
		var rects: Array[Rect2] = []
		for c in cells:
			var v: Vector2 = c
			if dir.y < 0.0:
				v = Vector2(c.x, -c.y)
			elif dir.x > 0.0:
				v = Vector2(c.y, c.x)
			elif dir.x < 0.0:
				v = Vector2(-c.y, c.x)
			rects.append(Rect2(mid + v * BLOCK - Vector2(BLOCK, BLOCK) * 0.5, Vector2(BLOCK, BLOCK)))
		for r in rects:
			draw_rect(r.grow(2.0), ink)
		for r in rects:
			draw_rect(r, paint)

	func is_animating() -> bool:
		return not _still


## --- a door's name plaque: dark wood, brass edge, cream words ---

class Plaque extends Control:
	const PAD := Vector2(12, 4)
	var _arrow: Vector2 = Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func words() -> String:
		var lab: Label = get_node_or_null("Words") as Label
		return lab.text if lab != null else ""

	func font_px() -> int:
		var lab: Label = get_node_or_null("Words") as Label
		return lab.get_theme_font_size("font_size") if lab != null else 0

	## The words alone, as a box on screen (for "does anything cover the words" checks).
	func words_rect() -> Rect2:
		var lab: Label = get_node_or_null("Words") as Label
		return lab.get_global_rect() if lab != null else Rect2()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 4, w, h - 8), Color("1a100a"))
		draw_rect(Rect2(4, 0, w - 8, h), Color("1a100a"))
		draw_rect(Rect2(4, 4, w - 8, h - 8), Color("d9a441"))
		draw_rect(Rect2(8, 8, w - 16, h - 16), Color("3d2412"))
		draw_rect(Rect2(8, 8, w - 16, 4), Color("5a3a22"))


## A plaque sized to its words. `arrow` adds a small chevron after the words (the hatch).
static func plaque(text: String, font_px: int = 18, arrow: Vector2 = Vector2.ZERO, cabin = null) -> Control:
	var p := Plaque.new()
	p.name = "Plaque"
	var lab := Label.new()
	lab.name = "Words"
	lab.text = text
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_body(lab, font_px, true)
	lab.add_theme_color_override("font_color", Color("fff3d6"))
	lab.add_theme_color_override("font_outline_color", Color("1a100a"))
	lab.add_theme_constant_override("outline_size", 4)
	var font: Font = lab.get_theme_font("font")
	var text_sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px) if font != null else Vector2(float(text.length()) * font_px * 0.6, font_px)
	var arrow_w: float = 36.0 if arrow != Vector2.ZERO else 0.0
	var w: float = ceilf((text_sz.x + Plaque.PAD.x * 2.0 + arrow_w + 8.0) / ART_PX) * ART_PX
	var h: float = ceilf((float(font_px) + 14.0) / ART_PX) * ART_PX
	p.size = Vector2(w, h)
	p.custom_minimum_size = p.size
	lab.position = Vector2(8, 0)
	lab.size = Vector2(w - 16.0 - arrow_w, h)
	p.add_child(lab)
	if arrow != Vector2.ZERO:
		var ch := Chevron.new()
		ch.name = "Arrow"
		ch.cabin = cabin
		ch.dir = arrow
		ch.bob_px = 4.0
		p.add_child(ch)
		ch.set_rest(Vector2(w - 8.0 - arrow_w + 2.0, (h - ch.size.y) * 0.5 - 2.0))
	return p
