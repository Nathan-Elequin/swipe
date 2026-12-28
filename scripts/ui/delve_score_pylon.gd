extends Control
## The Dungeon Delve Score on the far-left wooden post of the Rest Area.
##
## Wave 3 Batch 4 (#28): a magical two-number jackpot. The score never passes two digits,
## so it is two big gold reels in a midnight-blue enchanted window, under a glowing gem,
## with stars twinkling round it. It does NOT move when the room opens or when the game
## banks the points: the pot is clicked, the soup bursts, gold sparks fly over and the
## reels roll up one point at a time as they land (arm, feed, settle).
##
## Fed by the rest room; knows nothing about soup rules itself.
## Numerals: Nunito ExtraBold. Title: Nunito (player-copy).

## One point rolled onto the reels (the room plays the tick).
signal ticked(shown: int)
## The roll reached the full score.
signal landed(shown: int)

const COPY := preload("res://scripts/player_copy.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")

## Far-left wooden post beside the soup pot (screen space).
const BOX := Rect2(24, 400, 168, 300)
const TITLE := "Dungeon Delve Score"
const DIGIT_COUNT := 2
## The most two reels can say.
const SHOWN_MAX := 99
const DRUM := Vector2(54, 76)
const DRUM_GAP := 6.0
const INK := Color("1c120c")
const CREAM := Color("fff3d6")
const GOLD := Color("ffd84a")
const GOLD_HOT := Color("fff0b0")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const WOOD := Color("5a3a24")
const WOOD_EDGE := Color("2a180c")
## The enchanted window: night sky behind the numbers.
const NIGHT := Color("1a1240")
const NIGHT_DEEP := Color("0d0826")
const ARCANE := Color("8a6cff")
const ARCANE_SOFT := Color("b9a6ff")
const FLIP_S := 0.14
## A whole roll takes about this long however many points it is, within these tick speeds.
const ROLL_S := 1.1
const TICK_MIN := 0.03
const TICK_MAX := 0.09
## Twinkling stars round the window: [x, y, size, beat offset], in housing space.
const STARS := [
	[12.0, 70.0, 5.0, 0.0], [148.0, 78.0, 4.0, 1.7], [12.0, 164.0, 4.0, 3.1],
	[148.0, 170.0, 5.0, 0.9], [44.0, 62.0, 3.0, 2.3], [116.0, 62.0, 3.0, 4.0],
	[80.0, 177.0, 3.0, 5.2],
]

var _title: Label
var _housing: Panel
var _window: Panel
var _sparkles: Control
var _drums: Array = [] ## Control hosts, left→right
var _digit_vals: Array = [] ## int 0..9 per drum
## The true score (what the game has banked).
var _target: int = 0
## The number on the reels right now.
var _shown: int = 0
## The number the reels are rolling toward.
var _goal: int = 0
## Waiting for the pot: the reels hold `_base` until fed.
var _armed: bool = false
var _base: int = 0
var _rolled: bool = false
var _tick_s: float = TICK_MAX
var _acc: float = 0.0
var _pulse: float = 0.0
var _burst: float = 0.0
var _clock: float = 0.0
var _built: bool = false
## How many points have been rolled onto the reels one at a time (tests).
var roll_ticks: int = 0


func _ready() -> void:
	name = "DelveScorePylon"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## Over the soup's dimmer, under its flying sparks: the roll is part of the show.
	z_index = 36
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	## Wooden pylon post behind the housing.
	var post := ColorRect.new()
	post.name = "Post"
	post.color = WOOD
	post.position = Vector2(52, 0)
	post.size = Vector2(64, size.y)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(post)
	var edge := ColorRect.new()
	edge.name = "PostEdge"
	edge.color = WOOD_EDGE
	edge.position = Vector2(52, 0)
	edge.size = Vector2(8, size.y)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)

	## Dark-oak housing with a gold rim, like the room's other woodwork.
	_housing = Panel.new()
	_housing.name = "JackpotHousing"
	_housing.position = Vector2(4, 28)
	_housing.size = Vector2(size.x - 8, 186)
	_housing.add_theme_stylebox_override("panel", _housing_style())
	_housing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_housing)

	_title = Label.new()
	_title.name = "Title"
	_title.text = COPY.text("delve.score.title", TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	FONTS.dress_body(_title, 16, true)
	_title.add_theme_color_override("font_color", CREAM)
	_title.add_theme_color_override("font_outline_color", INK)
	_title.add_theme_constant_override("outline_size", 4)
	_title.add_theme_constant_override("line_spacing", -2)
	_title.position = Vector2(10, 10)
	_title.size = Vector2(_housing.size.x - 20, 44)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing.add_child(_title)

	## The enchanted window holding the two reels.
	_window = Panel.new()
	_window.name = "ReelWindow"
	var total_w: float = DIGIT_COUNT * DRUM.x + (DIGIT_COUNT - 1) * DRUM_GAP
	_window.position = Vector2((_housing.size.x - total_w) * 0.5 - 10.0, 74)
	_window.size = Vector2(total_w + 20.0, DRUM.y + 20.0)
	_window.add_theme_stylebox_override("panel", _window_style())
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing.add_child(_window)

	_drums.clear()
	_digit_vals.clear()
	var x := 10.0
	for i in DIGIT_COUNT:
		var drum := _make_drum(i)
		drum.position = Vector2(x, 10.0)
		_window.add_child(drum)
		_drums.append(drum)
		_digit_vals.append(0)
		x += DRUM.x + DRUM_GAP

	## Gem, stars and the glow round the window, drawn over the woodwork.
	_sparkles = Control.new()
	_sparkles.name = "Sparkles"
	_sparkles.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparkles.draw.connect(_draw_sparkles)
	_housing.add_child(_sparkles)

	## Apply whatever score was queued before _ready (do not force 0 over a live value).
	_apply_digits(_digits_of(_shown), false)


func _housing_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _window_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = NIGHT_DEEP
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.55)
	sb.shadow_size = 7
	return sb


func _make_drum(index: int) -> Control:
	var wrap := Control.new()
	wrap.name = "Drum%d" % index
	wrap.size = DRUM
	wrap.clip_contents = true
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.set_meta("digit", 0)

	var face := Panel.new()
	face.name = "Face"
	face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	face.add_theme_stylebox_override("panel", _drum_face_style())
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(face)

	var lab := Label.new()
	lab.name = "Digit"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	lab.add_theme_font_override("font", FONTS.body_extra())
	lab.add_theme_font_size_override("font_size", 56)
	lab.add_theme_color_override("font_color", GOLD)
	lab.add_theme_color_override("font_outline_color", INK)
	lab.add_theme_constant_override("outline_size", 6)
	lab.add_theme_color_override("font_shadow_color", Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.7))
	lab.add_theme_constant_override("shadow_outline_size", 10)
	lab.add_theme_constant_override("shadow_offset_x", 0)
	lab.add_theme_constant_override("shadow_offset_y", 0)
	lab.text = "0"
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lab)

	## The reel curves away at the top and bottom: two soft shades over the number.
	for top in [true, false]:
		var shade := ColorRect.new()
		shade.name = "ShadeTop" if top else "ShadeBottom"
		shade.color = Color(NIGHT_DEEP.r, NIGHT_DEEP.g, NIGHT_DEEP.b, 0.6)
		shade.position = Vector2(0, 0.0 if top else DRUM.y - 9.0)
		shade.size = Vector2(DRUM.x, 9)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(shade)
	return wrap


func _drum_face_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = NIGHT
	sb.border_color = Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb


## The room says what the score is. While the pot's show is running toward this same
## number it is left alone; anything else is shown at once (or rolled, with animate).
func set_score(n: int, animate: bool = true) -> void:
	var next: int = maxi(0, n)
	if _armed or _goal != _shown:
		if next == _target:
			return
	_armed = false
	_target = next
	## SceneTree scripts may call set_score in _init before _ready builds the reels.
	if _drums.is_empty():
		_shown = next
		_goal = next
		return
	if animate and next > _shown and not JUICE.reduce_motion_enabled(self):
		_start_roll(next)
	else:
		_snap(next)


## The true score.
func score() -> int:
	return _target


## The number on the reels right now.
func shown_number() -> int:
	return _shown


## The two numbers on the reels, left to right.
func digits() -> Array:
	return _digits_of(_shown)


func drum_count() -> int:
	return _drums.size()


func housing_visible() -> bool:
	return _housing != null and is_instance_valid(_housing) and visible


## The pot was clicked: `n` is the score once this cook is counted. The reels hold.
func arm(n: int) -> void:
	_target = maxi(0, n)
	_base = _shown
	_goal = _shown
	_armed = true
	_rolled = false
	_acc = 0.0


## A spark from the soup landed: roll up by `k` (never past the true score).
func feed(k: int) -> void:
	if k <= 0 or (not _armed and _goal == _target):
		return
	if _drums.is_empty() or JUICE.reduce_motion_enabled(self):
		_goal = mini(_target, _goal + k)
		_snap(_goal)
		_rolled = true
		return
	_start_roll(mini(_target, _goal + k))


## The pot has sent everything: roll the rest of the way, or just show it.
func settle(instant: bool = false) -> void:
	var was_armed: bool = _armed
	_armed = false
	if instant or _drums.is_empty() or JUICE.reduce_motion_enabled(self):
		var moved: bool = _shown != _target
		_snap(_target)
		if (moved or _rolled) and was_armed:
			_land()
		return
	if _goal != _target:
		_start_roll(_target)
	elif _shown == _target and _rolled:
		_land()


## How much the waiting cook adds (0 when nothing is waiting).
func owed() -> int:
	return maxi(0, _target - _base) if _armed else 0


func is_armed() -> bool:
	return _armed


func is_rolling() -> bool:
	return _shown != _goal


## Middle of the two reels on screen: where the soup's sparks fly to.
func window_center() -> Vector2:
	if _window == null or not is_instance_valid(_window):
		return global_position + size * 0.5
	return _window.global_position + _window.size * 0.5


func _start_roll(to: int) -> void:
	if to <= _shown:
		_goal = _shown
		return
	_goal = to
	_rolled = true
	_tick_s = clampf(ROLL_S / float(maxi(1, _goal - _shown)), TICK_MIN, TICK_MAX)


func _snap(n: int) -> void:
	_shown = n
	_goal = n
	_acc = 0.0
	_apply_digits(_digits_of(_shown), false)


func _land() -> void:
	_rolled = false
	_burst = 1.0
	_pulse = 1.0
	if _housing != null and not JUICE.reduce_motion_enabled(self):
		_housing.pivot_offset = _housing.size * 0.5
		var tw := create_tween()
		tw.tween_property(_housing, "scale", Vector2(1.1, 1.1), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_housing, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	landed.emit(_shown)


func _digits_of(n: int) -> Array:
	var out: Array = []
	var v: int = clampi(n, 0, SHOWN_MAX)
	for i in DIGIT_COUNT:
		out.push_front(v % 10)
		v = int(v / 10.0)
	return out


func _apply_digits(want: Array, animate: bool) -> void:
	for i in mini(want.size(), _drums.size()):
		var d: int = int(want[i])
		var prev: int = int(_digit_vals[i]) if i < _digit_vals.size() else -1
		_digit_vals[i] = d
		var drum: Control = _drums[i]
		if drum == null or not is_instance_valid(drum):
			continue
		if animate and d != prev:
			_flip_drum(drum, d)
		else:
			_set_drum_digit(drum, d)


func _set_drum_digit(drum: Control, d: int) -> void:
	drum.set_meta("digit", d)
	var lab: Label = drum.get_node_or_null("Digit") as Label
	if lab != null:
		lab.text = str(clampi(d, 0, 9))
		lab.position = Vector2.ZERO
		lab.modulate = Color.WHITE


func _flip_drum(drum: Control, next_d: int) -> void:
	var lab: Label = drum.get_node_or_null("Digit") as Label
	if lab == null:
		_set_drum_digit(drum, next_d)
		return
	## The reel rolls: the old number slides up and out, the new one rises from below.
	var outgoing := lab.duplicate() as Label
	outgoing.name = "DigitOut"
	outgoing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drum.add_child(outgoing)
	drum.move_child(outgoing, lab.get_index())
	lab.text = str(clampi(next_d, 0, 9))
	lab.position = Vector2(0, DRUM.y)
	lab.modulate = Color(1, 1, 1, 0.15)
	drum.set_meta("digit", next_d)
	var dur: float = minf(FLIP_S, _tick_s * 0.95)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(outgoing, "position:y", -DRUM.y, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(outgoing, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(lab, "position:y", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lab, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(outgoing):
			outgoing.queue_free()
	)


func _process(delta: float) -> void:
	_clock += delta
	if _shown != _goal:
		if _goal < _shown:
			_snap(_goal)
		else:
			_acc += delta
			var stepped := 0
			while _acc >= _tick_s and _shown < _goal:
				_acc -= _tick_s
				_shown += 1
				stepped += 1
				roll_ticks += 1
			if stepped > 0:
				_apply_digits(_digits_of(_shown), true)
				_pulse = 1.0
				ticked.emit(_shown)
				if _shown == _goal:
					_acc = 0.0
					if not _armed and _goal == _target:
						_land()
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 2.4)
	if _burst > 0.0:
		_burst = maxf(0.0, _burst - delta * 1.3)
	queue_redraw()
	if _sparkles != null:
		_sparkles.queue_redraw()


## Behind the woodwork: a soft halo that swells with every point, and wide when it lands.
func _draw() -> void:
	if _housing == null:
		return
	var c: Vector2 = _housing.position + _housing.size * 0.5
	var breathe: float = 0.5 + 0.5 * sin(_clock * 1.6)
	var a: float = 0.10 + 0.05 * breathe + 0.22 * _pulse + (0.12 if _armed else 0.0)
	draw_circle(c, 92.0 + 10.0 * _pulse, Color(ARCANE.r, ARCANE.g, ARCANE.b, a * 0.5))
	if _burst > 0.0:
		draw_circle(c, 70.0 + (1.0 - _burst) * 90.0, Color(GOLD.r, GOLD.g, GOLD.b, _burst * 0.32))


## Over the woodwork: the gem on top, the twinkling stars, a glint across the window.
func _draw_sparkles() -> void:
	if _sparkles == null or _window == null:
		return
	## The gem: a small faceted diamond set in the rim over the window.
	var g := Vector2(_housing.size.x * 0.5, _window.position.y - 3.0)
	var glow: float = 0.55 + 0.45 * sin(_clock * 2.2) + _pulse
	_sparkles.draw_circle(g, 11.0 + 3.0 * _pulse, Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.25 * clampf(glow, 0.0, 1.5)))
	var gem := PackedVector2Array([g + Vector2(0, -8), g + Vector2(7, 0), g + Vector2(0, 8), g + Vector2(-7, 0)])
	_sparkles.draw_colored_polygon(gem, ARCANE.lerp(GOLD_HOT, clampf(_pulse, 0.0, 1.0)))
	_sparkles.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(7, 0), g]), ARCANE_SOFT)
	gem.append(gem[0])
	_sparkles.draw_polyline(gem, BRASS_BRIGHT, 2.0)
	## Stars: each on its own slow beat, all flaring together when a point lands.
	for raw in STARS:
		var at := Vector2(float(raw[0]), float(raw[1]))
		var beat: float = 0.5 + 0.5 * sin(_clock * 2.6 + float(raw[3]))
		var k: float = clampf(beat * 0.8 + _pulse * 0.8 + _burst, 0.0, 1.6)
		_star(at, float(raw[2]) * (0.6 + 0.6 * k), Color(GOLD_HOT.r, GOLD_HOT.g, GOLD_HOT.b, clampf(0.25 + 0.6 * k, 0.0, 1.0)))
	## The landing: a ring of stars thrown outward.
	if _burst > 0.0:
		var mid: Vector2 = _window.position + _window.size * 0.5
		for i in 10:
			var ang: float = TAU * float(i) / 10.0 + _clock
			var r: float = 40.0 + (1.0 - _burst) * 70.0
			_star(mid + Vector2(cos(ang), sin(ang)) * r, 3.0 + 4.0 * _burst, Color(GOLD.r, GOLD.g, GOLD.b, _burst))


## A four-point twinkle.
func _star(at: Vector2, r: float, col: Color) -> void:
	var thin: float = r * 0.28
	_sparkles.draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -r), at + Vector2(thin, -thin), at + Vector2(r, 0), at + Vector2(thin, thin),
		at + Vector2(0, r), at + Vector2(-thin, thin), at + Vector2(-r, 0), at + Vector2(-thin, -thin),
	]), col)
