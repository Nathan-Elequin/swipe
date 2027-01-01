extends Control
## Grandpa's Will on screen: a small scroll in the top-right corner. Between fights it
## slides in, gold sparks fly to it, the bar fills with a rising note, and it tucks away.
## Mid-run, a full seal stamps, teases the notch, then rolls over toward the next. In the
## rest room and the cabin it stays, with the outlines of what its next notch holds.
##
## It only draws. main.gd says where to stand and what to show; the rules are in
## scripts/will_rules.gd. Full-road colours come from unlock_reveal_model.timeline.

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

## Tall enough for title, Unlock count, a full status line, pip gap, bar, and road.
## Width stays 330 so Rest dock (x 924) clears the Boss list at x 1266 (924+330=1254).
const SIZE := Vector2(330, 154)
const PAPER := Color("e9dcc0")
const PAPER_SHADE := Color("cdb98f")
const EDGE := Color("3a2414")
const INK := Color("3a2414")
const TROUGH := Color("8f7a55")
const GOLD := Color("f2c14e")
const GOLD_HOT := Color("fff0b0")
const SEAL := "res://assets/dungeon/home/overlays/wax_seal.png"
const ROLL_W := 14.0
## Right column reserved for the wax seal + next-item silhouettes (bar row only).
const SEAL_COL := 88.0
## Design viewport (matches cabin / playtest shots).
const VIEW_W := 1680.0
## Comfortable right-edge breathing room so seals/icons never clip.
const EDGE_MARGIN := 40.0
## Off the right edge of the 1680 wide screen.
const AWAY_X := VIEW_W + 40.0
const SPARKS := 9
## The bar is four stretches with a checkpoint at the end of each, and small ticks between.
const LEGS := 4
const TICKS_PER_LEG := 5

## The Rest Area's place: between the ladder (its click strip ends at x 921) and the
## Boss list over the portal (starts at x 1266).
const REST_X := 924.0
const REST_Y := 12.0

## Dock X keeps the full strip (incl. wax seal / next icons) inside VIEW_W − EDGE_MARGIN.
static func dock_x() -> float:
	return VIEW_W - SIZE.x - EDGE_MARGIN

## Where each place keeps it. "off" is out of sight.
## X is computed so the strip sits inside 1680 with clean right-edge margin (was 1334 → clipped).
static func docks() -> Dictionary:
	var x: float = dock_x()
	return {
		"fight": Vector2(x, 122),
		"endless": Vector2(x, 242),
		## Wave 3 Batch 4: in the Rest Area the top-right wall belongs to the Bosses waiting
		## below (boss_preview, 400 wide from x 1266). The scroll hangs just left of them,
		## right of the ladder, so it never covers a Boss or a word of its rule.
		"rest": Vector2(REST_X, REST_Y),
		"cabin": Vector2(x, 40),
	}

var _share: float = 0.0
var _shown_share: float = 0.0
var _gold: bool = false
var _done: bool = false
var _progress: String = ""
var _next_line: String = ""
var _item_tex: Texture2D
var _monster_tex: Texture2D
var _seal_tex: Texture2D
var _gold_tex: Texture2D
var _font: Font
var _glow: float = 0.0
var _seal_kick: float = 0.0
var _stamp: float = 0.0
var _crack: float = 0.0
var _dock: String = "off"
var _tw: Tween
var _sparks: Array = [] ## {from, to, bend, t0, dur}
var _clock: float = 0.0
## How far each checkpoint's pop has to go, 1 to 0.
var _pops: Array = [0.0, 0.0, 0.0, 0.0]
## Dock resting place while visible (shake always restores here).
var _rest_pos: Vector2 = Vector2.ZERO
var _shake_tw: Tween
## Test hooks: counts of small-tick / checkpoint / impact callbacks this session.
var tick_sfx_hooks: int = 0
var checkpoint_hooks: int = 0
var impact_hooks: int = 0
var stamp_hooks: int = 0
var rollover_hooks: int = 0
var area_burst_hooks: int = 0
## Optional host that owns floating +N labels (usually main).
var fx_host: Node = null
## Comfort: juice_ui.reduce_motion_enabled walks parents for this flag.
var reduce_motion: bool = false
## Waiting-to-open pips (reached mid-run, not opened at home).
var _waiting: int = 0
## Thin full-road under the bar.
var _road_segments: Array = []
var _road_share: float = 0.0
## Fill colour for the current notch's area stretch (falls back to gold).
var _fill_color: Color = GOLD
var _fill_hot: Color = GOLD_HOT


func setup() -> void:
	name = "WillStrip"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 110
	custom_minimum_size = SIZE
	size = SIZE
	clip_contents = true
	position = Vector2(AWAY_X, docks()["fight"].y)
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## Background HUD — ModalDim drops alpha while any `key_modal` is open.
	add_to_group("modal_dim_bg")
	if ResourceLoader.exists(SEAL):
		_seal_tex = load(SEAL) as Texture2D
		_gold_tex = gold_seal()
	## Nunito for HUD body / labels (Crimson stays on folio document titles only).
	_font = GAME_FONTS.body_semi()
	if _font == null:
		_font = get_theme_default_font()


## The red wax seal, recoloured to gold wax: same shading, no second picture to keep.
static func gold_seal() -> Texture2D:
	if not ResourceLoader.exists(SEAL):
		return null
	var img: Image = (load(SEAL) as Texture2D).get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var p: Color = img.get_pixel(x, y)
			if p.a > 0.0 and p.s > 0.35:
				var lit: float = clampf(p.v * 1.15, 0.0, 1.0)
				var wax: Color = Color("6b4210").lerp(GOLD, minf(1.0, lit * 1.25)).lerp(GOLD_HOT, maxf(0.0, lit - 0.8) * 2.0)
				img.set_pixel(x, y, Color(wax.r, wax.g, wax.b, p.a))
	return ImageTexture.create_from_image(img)


## What it says: {share: 0..1, gold: the next notch opens an area, done: nothing left,
## item, monster: pictures of what comes next}. `now` jumps the bar there.
func show_state(s: Dictionary, now: bool = true) -> void:
	_share = clampf(float(s.get("share", 0.0)), 0.0, 1.0)
	_gold = bool(s.get("gold", false))
	_done = bool(s.get("done", false))
	_item_tex = s.get("item", null)
	_monster_tex = s.get("monster", null)
	_progress = str(s.get("progress", ""))
	_next_line = str(s.get("next", ""))
	_waiting = maxi(0, int(s.get("waiting", 0)))
	_road_segments = s.get("road_segments", []) if typeof(s.get("road_segments", [])) == TYPE_ARRAY else []
	_road_share = clampf(float(s.get("road_share", 0.0)), 0.0, 1.0)
	if s.has("fill_color") and typeof(s.get("fill_color")) == TYPE_COLOR:
		_fill_color = s.get("fill_color") as Color
		## Area stretches keep their own hue (no wash toward gold). Gold notches stay gold-hot.
		## Boost value so the stretch colour stays obvious on parchment (and in darkened captures).
		if _fill_color.is_equal_approx(GOLD):
			_fill_hot = GOLD_HOT
		else:
			var lit := Color.from_hsv(_fill_color.h, maxf(_fill_color.s * 0.85, 0.28), maxf(_fill_color.v, 0.92))
			_fill_hot = lit.lightened(0.2)
	elif not s.has("fill_color"):
		_fill_color = GOLD
		_fill_hot = GOLD_HOT
	if now:
		_shown_share = _share
	queue_redraw()


func share_shown() -> float:
	return _shown_share


func waiting_pips() -> int:
	return _waiting


func road_share_shown() -> float:
	return _road_share


func fill_color_shown() -> Color:
	return _fill_color


func dock() -> String:
	return _dock


## Stand somewhere, or "off". Sliding is quick, and instant with Reduce motion.
func go(where: String, instant: bool = false) -> void:
	if where == _dock and visible == (where != "off"):
		return
	var was: String = _dock
	_dock = where
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_kill_shake(true)
	var still: bool = instant or JUICE.reduce_motion_enabled(self)
	if where == "off":
		if still or not visible:
			visible = false
			return
		_tw = _tween()
		_tw.tween_property(self, "position:x", AWAY_X, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_tw.tween_callback(func() -> void: visible = false)
		return
	var places: Dictionary = docks()
	var at: Vector2 = places.get(where, places["fight"])
	_rest_pos = at
	if still:
		position = at
		visible = true
		return
	if was == "off" or not visible:
		position = Vector2(AWAY_X, at.y)
	visible = true
	_tw = _tween()
	_tw.tween_property(self, "position", at, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Global center of the filled tip of the bar — shelf sparks fly here.
func bar_target_global() -> Vector2:
	var bar: Rect2 = _bar_rect()
	var tip := Vector2(bar.position.x + bar.size.x * clampf(_shown_share, 0.04, 1.0), bar.get_center().y)
	return get_global_transform() * tip


## Exact dock resting position for the current place (or cabin if off).
func rest_dock_pos() -> Vector2:
	if _rest_pos != Vector2.ZERO:
		return _rest_pos
	var places: Dictionary = docks()
	return places.get(_dock if _dock != "off" else "cabin", places["cabin"])


## Snappy damped micro-shake; always restores exact dock position.
func impact_shake(dur: float = 0.3) -> void:
	impact_hooks += 1
	_glow = 1.0
	if JUICE.reduce_motion_enabled(self):
		position = rest_dock_pos()
		queue_redraw()
		return
	_kill_shake(false)
	var home: Vector2 = rest_dock_pos()
	position = home
	_shake_tw = _tween()
	var steps: int = 8
	for i in steps:
		var amp: float = lerpf(5.0, 0.6, float(i) / float(steps))
		var jitter := Vector2(randf_range(-amp, amp), randf_range(-amp * 0.55, amp * 0.55))
		_shake_tw.tween_property(self, "position", home + jitter, dur / float(steps)).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_property(self, "position", home, 0.04)
	queue_redraw()


## Soft glow pulse without a full tick (combat +1/+2/+3 feel).
func pulse_glow(amount: float = 1.0) -> void:
	_glow = maxf(_glow, clampf(amount, 0.0, 1.0))
	queue_redraw()


func _kill_shake(snap: bool) -> void:
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_shake_tw = null
	if snap and _dock != "off":
		position = rest_dock_pos()


## How many of the 20 small tick marks sit at or below `share`.
static func marks_done(share: float) -> int:
	var many: int = LEGS * TICKS_PER_LEG
	return clampi(int(floor(clampf(share, 0.0, 1.0) * many + 0.0001)), 0, many)


## Points came in: sparks from where they were earned, then the bar grows to `s`.
## `note` fires as sparks land (legacy once-per-gain). `mark` fires once per small tick
## crossed. `checkpoint` (1..4) fires as each quarter is passed.
func tick(s: Dictionary, from: Vector2, note: Callable, checkpoint: Callable = Callable(), mark: Callable = Callable()) -> void:
	var before: float = _shown_share
	show_state(s, false)
	if JUICE.reduce_motion_enabled(self):
		_fire_marks(before, _share, mark)
		_shown_share = _share
		if note.is_valid():
			note.call()
		if checkpoint.is_valid() and legs_done(_share) > legs_done(before):
			for leg in range(legs_done(before) + 1, legs_done(_share) + 1):
				_pops[leg - 1] = 1.0
				checkpoint_hooks += 1
				checkpoint.call(leg)
		_glow = 1.0
		queue_redraw()
		await _wait(0.5)
		return
	_shown_share = before
	var home: Vector2 = get_global_transform().affine_inverse() * from
	var spark_n: int = SPARKS if SPARKS > 0 else 1
	## Richer burst for larger share jumps (shelf +8/+12/+16 reads bigger than a kill).
	var jump: float = maxf(0.0, _share - before)
	spark_n = clampi(SPARKS + int(round(jump * 28.0)), SPARKS, 28)
	for i in spark_n:
		_sparks.append({
			"from": home + Vector2(randf_range(-26, 26), randf_range(-26, 26)),
			"to": _bar_rect().position + Vector2(_bar_rect().size.x * maxf(0.04, before), _bar_rect().size.y * 0.5),
			"bend": Vector2(randf_range(-70, 70), randf_range(-150, -60)),
			"t0": _clock + i * 0.028,
			"dur": randf_range(0.42, 0.58),
		})
	await _wait(0.5)
	## Always emit crossed marks even if the tree/tween path cannot run (headless edge).
	var emit_marks := func(from_share: float, to_share: float) -> void:
		_fire_marks(from_share, to_share, mark)
		var was_legs: int = legs_done(from_share)
		for leg in range(was_legs + 1, legs_done(to_share) + 1):
			_pops[leg - 1] = 1.0
			checkpoint_hooks += 1
			if checkpoint.is_valid():
				checkpoint.call(leg)
	if not is_inside_tree():
		if note.is_valid():
			note.call()
		emit_marks.call(before, _share)
		_shown_share = _share
		_glow = 1.0
		queue_redraw()
		return
	if note.is_valid():
		note.call()
	_glow = 1.0
	var fill_dur: float = clampf(0.38 + jump * 0.55, 0.38, 0.95)
	## Watermark so headless / jumped tweens still emit every crossed mark once.
	var mark_at: Array = [marks_done(before)]
	var leg_at: Array = [legs_done(before)]
	var tw: Tween = _tween()
	tw.tween_method(func(v: float) -> void:
		_shown_share = v
		var now_marks: int = marks_done(v)
		for m in range(int(mark_at[0]) + 1, now_marks + 1):
			tick_sfx_hooks += 1
			if mark.is_valid():
				mark.call(m)
		mark_at[0] = now_marks
		var now_legs: int = legs_done(v)
		for leg in range(int(leg_at[0]) + 1, now_legs + 1):
			_pops[leg - 1] = 1.0
			checkpoint_hooks += 1
			if checkpoint.is_valid():
				checkpoint.call(leg)
		leg_at[0] = now_legs
		queue_redraw()
	, before, _share, fill_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _wait(fill_dur + 0.02)
	## Final catch-up if the tween jumped straight to the end without intermediates.
	_shown_share = _share
	for m in range(int(mark_at[0]) + 1, marks_done(_share) + 1):
		tick_sfx_hooks += 1
		if mark.is_valid():
			mark.call(m)
	for leg in range(int(leg_at[0]) + 1, legs_done(_share) + 1):
		_pops[leg - 1] = 1.0
		checkpoint_hooks += 1
		if checkpoint.is_valid():
			checkpoint.call(leg)
	if _share >= 1.0:
		_seal_kick = 1.0
		await _wait(0.18)


## Press the wax stamp on a full seal (mid-run rollover).
func stamp_press() -> void:
	stamp_hooks += 1
	_stamp = 1.0
	_seal_kick = 1.0
	_glow = 1.0
	queue_redraw()
	if JUICE.reduce_motion_enabled(self) or not is_inside_tree():
		await _wait(0.12)
		_stamp = 0.0
		return
	await _wait(0.28)
	_stamp = 0.0
	queue_redraw()


## After a seal: snap the fill back and show the next notch's leftover share.
func rollover_to(s: Dictionary) -> void:
	rollover_hooks += 1
	show_state(s, false)
	if JUICE.reduce_motion_enabled(self) or not is_inside_tree():
		_shown_share = _share
		queue_redraw()
		await _wait(0.08)
		return
	_shown_share = 0.0
	queue_redraw()
	await _wait(0.08)
	var tw: Tween = _tween()
	var to: float = _share
	tw.tween_method(func(v: float) -> void:
		_shown_share = v
		queue_redraw()
	, 0.0, to, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _wait(0.24)
	_shown_share = to
	queue_redraw()


## Area-opening seal: crack the wax, recolour the fill to the new stretch, keep the line.
func area_seal_burst(s: Dictionary) -> void:
	area_burst_hooks += 1
	_crack = 1.0
	_seal_kick = 1.0
	_glow = 1.0
	show_state(s, true)
	queue_redraw()
	if JUICE.reduce_motion_enabled(self) or not is_inside_tree():
		await _wait(0.2)
		_crack = 0.0
		return
	await _wait(0.55)
	_crack = 0.0
	queue_redraw()


func _fire_marks(before: float, after: float, mark: Callable) -> void:
	var a: int = marks_done(before)
	var b: int = marks_done(after)
	for m in range(a + 1, b + 1):
		tick_sfx_hooks += 1
		if mark.is_valid():
			mark.call(m)


## Bold floating +N over a global point (shelf ring-out). Returns the label node.
## Clamps into the host / viewport so an off-carousel trophy slot never parks +N at x≈3000.
## Optional `label_text` replaces the default "+N" (shelf first-time home line).
## Shelf lines use parchment + ink — the same contrast as Grandpa's Will strip title —
## so "+N First time home!" stays readable on the dark Hall shelf.
func spawn_float_plus(pts: int, at_global: Vector2, punchy: bool = true, label_text: String = "") -> Label:
	var host: Node = fx_host if fx_host != null else get_parent()
	var l := Label.new()
	var msg: String = label_text.strip_edges()
	var shelf_line: bool = msg != ""
	l.text = msg if shelf_line else ("+%d" % pts)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = z_index + 20
	l.add_theme_font_size_override("font_size", 28 if shelf_line else (42 if punchy else 26))
	if _font != null:
		l.add_theme_font_override("font", _font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	## Review / cleanup can find leftover shelf floats without guessing at Label text.
	l.set_meta("will_float_plus", true)
	var motion: Control = l
	var wide: float = 360.0 if shelf_line else 160.0
	var tall: float = 48.0 if shelf_line else 56.0
	if shelf_line:
		## Parchment plate + dark ink (matches Will strip title / Unlock count).
		l.add_theme_color_override("font_color", INK)
		l.add_theme_constant_override("outline_size", 0)
		var wrap := PanelContainer.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.z_index = z_index + 20
		wrap.set_meta("will_float_plus", true)
		var style := StyleBoxFlat.new()
		style.bg_color = PAPER
		style.border_color = EDGE
		style.set_border_width_all(2)
		style.set_corner_radius_all(4)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		wrap.add_theme_stylebox_override("panel", style)
		wrap.add_child(l)
		if host != null:
			host.add_child(wrap)
		wrap.reset_size()
		if wrap.size.x < 8.0:
			wrap.custom_minimum_size = Vector2(wide, tall)
			wrap.reset_size()
		motion = wrap
		l.set_meta("will_float_wrap", wrap)
	else:
		l.add_theme_color_override("font_color", GOLD_HOT if punchy else GOLD)
		l.add_theme_color_override("font_outline_color", EDGE)
		l.add_theme_constant_override("outline_size", 8 if punchy else 5)
		l.size = Vector2(wide, tall)
		if host != null:
			host.add_child(l)
	var at: Vector2 = at_global
	var view := Rect2(Vector2.ZERO, Vector2(1680, 1040))
	if is_inside_tree() and get_viewport() != null:
		view = get_viewport().get_visible_rect()
	elif host is Control and (host as Control).size.x > 8.0:
		view = Rect2((host as Control).global_position, (host as Control).size)
	var half: Vector2 = motion.size * 0.5
	if half.x < 8.0:
		half = Vector2(wide * 0.5, tall * 0.5)
	at.x = clampf(at.x, view.position.x + half.x, view.position.x + view.size.x - half.x)
	at.y = clampf(at.y, view.position.y + half.y, view.position.y + view.size.y - half.y)
	motion.global_position = at - half
	motion.pivot_offset = motion.size * 0.5
	motion.scale = Vector2.ONE * (1.2 if shelf_line else (1.35 if punchy else 1.1))
	var tw: Tween = motion.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(motion, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(motion, "global_position:y", motion.global_position.y - (70.0 if punchy else 42.0), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	## Hold readable longer for shelf lines before the fade.
	var fade_delay: float = 0.35 if shelf_line else 0.18
	tw.parallel().tween_property(motion, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).set_delay(fade_delay)
	tw.tween_callback(motion.queue_free)
	return l


## Small parchment stamp/tag for zero-point shelf landings (repeat / paid in dungeon).
## Placeholder styling — Pixel can replace with final art later.
func spawn_shelf_stamp(text: String, at_global: Vector2) -> Control:
	var host: Node = fx_host if fx_host != null else get_parent()
	var wrap := PanelContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.z_index = z_index + 18
	wrap.set_meta("will_shelf_stamp", true)
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	wrap.add_theme_stylebox_override("panel", style)
	var l := Label.new()
	l.text = text.strip_edges()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 18)
	if _font != null:
		l.add_theme_font_override("font", _font)
	l.add_theme_color_override("font_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrap.add_child(l)
	if host != null:
		host.add_child(wrap)
	## Size after enter tree so the panel hugs the label.
	wrap.reset_size()
	var at: Vector2 = at_global
	var view := Rect2(Vector2.ZERO, Vector2(1680, 1040))
	if is_inside_tree() and get_viewport() != null:
		view = get_viewport().get_visible_rect()
	elif host is Control and (host as Control).size.x > 8.0:
		view = Rect2((host as Control).global_position, (host as Control).size)
	var half: Vector2 = wrap.size * 0.5
	if half.x < 8.0:
		half = Vector2(90, 16)
	at.x = clampf(at.x, view.position.x + half.x, view.position.x + view.size.x - half.x)
	at.y = clampf(at.y, view.position.y + half.y, view.position.y + view.size.y - half.y)
	wrap.global_position = at - half
	wrap.pivot_offset = wrap.size * 0.5
	wrap.scale = Vector2.ONE * 1.12
	var tw: Tween = wrap.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(wrap, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(wrap, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).set_delay(0.35)
	tw.tween_callback(wrap.queue_free)
	return wrap


## Compact combat +N near the strip (subtle; not the shelf ring-out).
func spawn_combat_plus(pts: int) -> void:
	if pts <= 0:
		return
	var at: Vector2 = global_position + Vector2(SIZE.x * 0.42, 18.0)
	spawn_float_plus(pts, at, false)


## Checkpoints passed at `share` of the way, 0 to 4.
static func legs_done(share: float) -> int:
	return clampi(int(floor(share * LEGS + 0.0001)), 0, LEGS)


func _tween() -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, true, false, true).timeout


func _process(_delta: float) -> void:
	if not visible:
		_sparks.clear()
		return
	var step: float = _delta / maxf(0.01, Engine.time_scale)
	_clock += step
	var live: bool = _glow > 0.0 or _seal_kick > 0.0 or _stamp > 0.0 or _crack > 0.0 or not _sparks.is_empty() or _shown_share != _share
	_glow = maxf(0.0, _glow - step * 1.8)
	_seal_kick = maxf(0.0, _seal_kick - step * 2.2)
	_stamp = maxf(0.0, _stamp - step * 2.8)
	_crack = maxf(0.0, _crack - step * 1.6)
	for i in LEGS:
		live = live or _pops[i] > 0.0
		_pops[i] = maxf(0.0, _pops[i] - step * 2.4)
	_sparks = _sparks.filter(func(p): return _clock < float(p.t0) + float(p.dur))
	if live:
		queue_redraw()


## Full paper ink width (silhouettes sit on the bar row only, so status may use the whole line).
func _text_width() -> float:
	return SIZE.x - ROLL_W * 2.0 - 24.0


func _bar_rect() -> Rect2:
	## Title (22) + Unlock count (36) + status (50) + pip gap sit above the bar.
	var y: float = 84.0 if (_progress != "" or _next_line != "") else 62.0
	return Rect2(ROLL_W + 14.0, y, SIZE.x - ROLL_W * 2.0 - 28.0 - (0.0 if _done else SEAL_COL + 12.0), 18.0)


func _road_rect() -> Rect2:
	var bar: Rect2 = _bar_rect()
	return Rect2(bar.position.x, bar.end.y + 6.0, bar.size.x + (0.0 if _done else SEAL_COL + 12.0), 8.0)


func _draw() -> void:
	var paper := Rect2(ROLL_W, 5.0, SIZE.x - ROLL_W * 2.0, SIZE.y - 12.0)
	draw_rect(paper.grow_individual(0, 3, 0, 3), EDGE)
	draw_rect(paper, PAPER)
	draw_rect(Rect2(paper.position, Vector2(paper.size.x, 5)), PAPER_SHADE)
	draw_rect(Rect2(paper.position + Vector2(0, paper.size.y - 5), Vector2(paper.size.x, 5)), PAPER_SHADE)
	for x in [0.0, SIZE.x - ROLL_W]:
		draw_rect(Rect2(x, 0, ROLL_W, SIZE.y), EDGE)
		draw_rect(Rect2(x + 3, 3, ROLL_W - 6, SIZE.y - 6), PAPER_SHADE)
		draw_rect(Rect2(x + 3, 3, 3, SIZE.y - 6), PAPER)
	var title: String = COPY.text("will.strip.title", "Grandpa's Will")
	var tw: float = _text_width()
	draw_string(_font, Vector2(ROLL_W + 14, 22), title, HORIZONTAL_ALIGNMENT_LEFT, tw, 18, INK)
	## Unlock count always under the title — never shares a row with the silhouettes.
	if _progress != "":
		draw_string(_font, Vector2(ROLL_W + 14, 36), _progress, HORIZONTAL_ALIGNMENT_LEFT, tw, 12, INK)
	## Status / go-home line on its own row with full ink width (silhouettes live on the bar row).
	if _next_line != "":
		draw_string(_font, Vector2(ROLL_W + 14, 50), _next_line, HORIZONTAL_ALIGNMENT_LEFT, tw, 11, INK)
	var bar: Rect2 = _bar_rect()
	draw_rect(bar.grow(3), EDGE)
	draw_rect(bar, TROUGH)
	var fill := Rect2(bar.position, Vector2(bar.size.x * (1.0 if _done else _shown_share), bar.size.y))
	if fill.size.x > 0.5:
		## Area fills keep their stretch hue (same wax as the road / map); gold notches flash gold-hot.
		if _fill_color.is_equal_approx(GOLD):
			var col: Color = _fill_color.lerp(_fill_hot, _glow)
			draw_rect(fill, col)
			draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4)), GOLD_HOT)
		else:
			## Obvious stretch recolour: same hue as the road model, high value so it can't read as gold.
			var body: Color = Color.from_hsv(_fill_color.h, maxf(_fill_color.s * 0.75, 0.3), clampf(_fill_color.v + 0.35 + 0.1 * _glow, 0.0, 1.0))
			draw_rect(fill, body)
			draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4)), _fill_hot)
			draw_rect(Rect2(fill.position + Vector2(0, fill.size.y - 3), Vector2(fill.size.x, 3)), body.darkened(0.12))
	_draw_track(bar)
	_draw_road()
	_draw_waiting_pips(bar)
	if not _done:
		_draw_next(bar)
	for p in _sparks:
		var t: float = clampf((_clock - float(p.t0)) / float(p.dur), 0.0, 1.0)
		if _clock < float(p.t0):
			continue
		## Smoothstep: weighty arc into the bar (was linear-squared).
		var ease_t: float = t * t * (3.0 - 2.0 * t)
		var at: Vector2 = (p.from as Vector2).lerp(p.to, ease_t) + (p.bend as Vector2) * sin(PI * ease_t)
		var px: float = lerpf(10.0, 5.0, t)
		draw_rect(Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), GOLD)
		draw_rect(Rect2(at - Vector2(px, px) * 0.25, Vector2(px, px) * 0.5), GOLD_HOT)


## Small ticks along the bar, and a stud at each checkpoint that turns gold once passed.
func _draw_track(bar: Rect2) -> void:
	var many: int = LEGS * TICKS_PER_LEG
	for i in range(1, many):
		if i % TICKS_PER_LEG == 0:
			continue
		var x: float = roundf(bar.position.x + bar.size.x * i / float(many))
		draw_rect(Rect2(x - 1.0, bar.end.y - 5.0, 2.0, 5.0), Color(EDGE, 0.55))
	var share: float = 1.0 if _done else _shown_share
	for leg in range(1, LEGS + 1):
		## The last checkpoint is the wax seal itself, while there is one.
		if leg == LEGS and not _done:
			continue
		var at := Vector2(roundf(bar.position.x + bar.size.x * leg / float(LEGS)), bar.get_center().y)
		draw_rect(Rect2(at.x - 1.5, bar.position.y, 3.0, bar.size.y), EDGE)
		var on: bool = legs_done(share) >= leg
		var r: float = 7.0 * (1.0 + 0.9 * sin(PI * float(_pops[leg - 1])))
		_stud(at, r + 3.0, EDGE)
		_stud(at, r, GOLD_HOT if on else TROUGH.lightened(0.25))
		if on:
			_stud(at, r * 0.5, GOLD)


func _draw_road() -> void:
	var road: Rect2 = _road_rect()
	draw_rect(road.grow(2), EDGE)
	if _road_segments.is_empty():
		draw_rect(road, TROUGH.darkened(0.15))
	else:
		var legs: Array = []
		for seg in _road_segments:
			if int(seg.get("to", 0)) > int(seg.get("from", 0)):
				legs.append(seg)
		if legs.is_empty():
			draw_rect(road, TROUGH.darkened(0.15))
		else:
			var w: float = road.size.x / float(legs.size())
			for j in legs.size():
				var seg: Dictionary = legs[j]
				var col: Color = seg.get("color", TROUGH) as Color
				var r := Rect2(road.position.x + w * j, road.position.y, w, road.size.y)
				## Keep stretch hues readable (Crystal stays icy blue). Slightly muted vs the fill.
				var road_col: Color = Color.from_hsv(col.h, maxf(col.s * 0.8, 0.25), maxf(col.v * 0.72, 0.45))
				draw_rect(r, road_col)
				if j > 0:
					draw_rect(Rect2(r.position.x - 1.0, r.position.y, 2.0, r.size.y), EDGE)
	## You-are-here marker at the true point total.
	var mx: float = road.position.x + road.size.x * clampf(_road_share, 0.0, 1.0)
	draw_rect(Rect2(mx - 1.5, road.position.y - 2.0, 3.0, road.size.y + 4.0), GOLD_HOT)
	draw_circle(Vector2(mx, road.get_center().y), 3.5, GOLD)


func _draw_waiting_pips(bar: Rect2) -> void:
	if _waiting <= 0:
		return
	## Sit in the gap between the status baseline (~50) and the bar — clear of both.
	var base := Vector2(bar.position.x + 4.0, bar.position.y - 14.0)
	for i in mini(_waiting, 8):
		var at := base + Vector2(i * 10.0, 0.0)
		draw_circle(at, 3.0, EDGE)
		draw_circle(at, 2.0, GOLD)


func _stud(at: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)


## The wax seal at the end of the bar, and the outlines of what it holds.
func _draw_next(bar: Rect2) -> void:
	var c := Vector2(bar.end.x + 4.0, bar.get_center().y)
	## Silhouettes hug the seal on the bar/road row only — never the title / Unlock / status rows.
	var spots: Array = [
		[_item_tex, Vector2(SIZE.x - ROLL_W - 52.0, bar.get_center().y - 2.0)],
		[_monster_tex, Vector2(SIZE.x - ROLL_W - 22.0, bar.get_center().y + 12.0)],
	]
	for s in spots:
		var tex: Texture2D = s[0]
		if tex == null:
			continue
		var side: float = 22.0
		var scale_f: float = side / maxf(1.0, maxf(tex.get_width(), tex.get_height()))
		var d: Vector2 = tex.get_size() * scale_f
		draw_texture_rect(tex, Rect2((s[1] as Vector2) - d * 0.5, d), false, Color(0.13, 0.08, 0.04, 0.82))
	if _seal_tex != null:
		var press: float = 1.0 + 0.35 * sin(PI * _stamp) + 0.45 * sin(PI * _seal_kick)
		var r: float = (30.0 if _gold else 24.0) * press
		var tex: Texture2D = _gold_tex if _gold and _gold_tex != null else _seal_tex
		draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 0.5, Vector2(r, r)), false)
		if _crack > 0.0:
			var ink: Color = Color(EDGE, 0.85 * _crack)
			draw_line(c + Vector2(-r * 0.35, -r * 0.1), c + Vector2(r * 0.4, r * 0.25), ink, 2.0)
			draw_line(c + Vector2(-r * 0.1, -r * 0.4), c + Vector2(r * 0.15, r * 0.45), ink, 2.0)
			draw_line(c + Vector2(r * 0.05, -r * 0.35), c + Vector2(-r * 0.4, r * 0.2), ink, 1.6)
