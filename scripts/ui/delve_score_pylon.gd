extends Control
## Batch 5 Visual Picker Option A — Mechanical Brass Odometer Pylon.
## Ornate dark-oak + brass flipping-drum scorekeeper on the far-left Rest Area wooden
## pylon. Shows the live running Dungeon Delve Score (soup pips banked this outing).
## Fed by main via set_score(); knows nothing about soup rules itself.
## Numerals: Nunito ExtraBold on brass drum tiles. Title: Nunito (player-copy).

const COPY := preload("res://scripts/player_copy.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")

## Far-left wooden post beside the soup pot (screen space).
const BOX := Rect2(24, 400, 168, 300)
const TITLE := "Dungeon Delve Score"
const DIGIT_COUNT := 4
const DRUM := Vector2(28, 40)
const DRUM_GAP := 4.0
const INK := Color("1c120c")
const CREAM := Color("fff3d6")
const GOLD := Color("ffd84a")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const WOOD := Color("5a3a24")
const WOOD_EDGE := Color("2a180c")
const DRUM_FACE := Color("1a120c")
const FLIP_S := 0.14

var _title: Label
var _housing: Panel
var _drums: Array = [] ## Control hosts, left→right
var _digit_vals: Array = [] ## int 0..9 per drum
var _shown: int = 0
var _pulse: float = 0.0
var _flip_busy: bool = false
var _built: bool = false


func _ready() -> void:
	name = "DelveScorePylon"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 14
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	## Wooden pylon post behind the odometer housing.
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

	## Ornate dark-oak housing with brass rim.
	_housing = Panel.new()
	_housing.name = "OdometerHousing"
	_housing.position = Vector2(6, 28)
	_housing.size = Vector2(size.x - 12, 188)
	_housing.add_theme_stylebox_override("panel", _housing_style())
	_housing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_housing)

	## Brass corner caps (visual only).
	for i in 4:
		var cap := ColorRect.new()
		cap.name = "BrassCap%d" % i
		cap.color = BRASS_BRIGHT
		cap.size = Vector2(10, 10)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match i:
			0:
				cap.position = Vector2(4, 4)
			1:
				cap.position = Vector2(_housing.size.x - 14, 4)
			2:
				cap.position = Vector2(4, _housing.size.y - 14)
			_:
				cap.position = Vector2(_housing.size.x - 14, _housing.size.y - 14)
		_housing.add_child(cap)

	_title = Label.new()
	_title.name = "Title"
	_title.text = COPY.text("delve.score.title", TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	FONTS.dress_body(_title, 16, true)
	_title.add_theme_color_override("font_color", CREAM)
	_title.add_theme_color_override("font_outline_color", INK)
	_title.add_theme_constant_override("outline_size", 4)
	_title.position = Vector2(10, 12)
	_title.size = Vector2(_housing.size.x - 20, 48)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing.add_child(_title)

	## Brass window recess holding the digit drums.
	var window := Panel.new()
	window.name = "DrumWindow"
	var total_w: float = DIGIT_COUNT * DRUM.x + (DIGIT_COUNT - 1) * DRUM_GAP
	window.position = Vector2((_housing.size.x - total_w) * 0.5 - 8.0, 72)
	window.size = Vector2(total_w + 16.0, DRUM.y + 16.0)
	window.add_theme_stylebox_override("panel", _window_style())
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing.add_child(window)

	_drums.clear()
	_digit_vals.clear()
	var x := 8.0
	for i in DIGIT_COUNT:
		var drum := _make_drum(i)
		drum.position = Vector2(x, 8.0)
		window.add_child(drum)
		_drums.append(drum)
		_digit_vals.append(0)
		x += DRUM.x + DRUM_GAP

	## Small brass plaque under the drums (decorative rivets).
	var rivet_row := HBoxContainer.new()
	rivet_row.name = "Rivets"
	rivet_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rivet_row.add_theme_constant_override("separation", 18)
	rivet_row.position = Vector2(16, window.position.y + window.size.y + 10)
	rivet_row.size = Vector2(_housing.size.x - 32, 12)
	rivet_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for _r in 5:
		var rivet := ColorRect.new()
		rivet.custom_minimum_size = Vector2(6, 6)
		rivet.color = BRASS_DIM
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rivet_row.add_child(rivet)
	_housing.add_child(rivet_row)

	## Apply whatever score was queued before _ready (do not force 0 over a live value).
	_apply_digits(_digits_of(_shown), false)


func _housing_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _window_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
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
	lab.add_theme_font_size_override("font_size", 28)
	lab.add_theme_color_override("font_color", GOLD)
	lab.add_theme_color_override("font_outline_color", INK)
	lab.add_theme_constant_override("outline_size", 4)
	lab.text = "0"
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lab)

	## Thin brass top/bottom rails so the drum reads as a flipping tile.
	var top_rail := ColorRect.new()
	top_rail.name = "TopRail"
	top_rail.color = BRASS
	top_rail.position = Vector2(0, 0)
	top_rail.size = Vector2(DRUM.x, 2)
	top_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(top_rail)
	var bot_rail := ColorRect.new()
	bot_rail.name = "BotRail"
	bot_rail.color = BRASS_DIM
	bot_rail.position = Vector2(0, DRUM.y - 2)
	bot_rail.size = Vector2(DRUM.x, 2)
	bot_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bot_rail)
	return wrap


func _drum_face_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = DRUM_FACE
	sb.border_color = BRASS
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	return sb


func set_score(n: int, animate: bool = true) -> void:
	var next: int = maxi(0, n)
	if next == _shown and not _drums.is_empty():
		## Still ensure drums match (first build / no-op path).
		_apply_digits(_digits_of(_shown), false)
		return
	var prev: int = _shown
	_shown = next
	## SceneTree scripts may call set_score in _init before _ready builds drums.
	if _drums.is_empty():
		return
	var want: Array = _digits_of(_shown)
	var do_anim: bool = animate and next != prev and not JUICE.reduce_motion_enabled(self)
	_apply_digits(want, do_anim)
	if do_anim and next > prev:
		_pulse = 1.0
		if _housing != null:
			_housing.pivot_offset = _housing.size * 0.5
			var tw := create_tween()
			tw.tween_property(_housing, "scale", Vector2(1.06, 1.06), 0.10)
			tw.tween_property(_housing, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func score() -> int:
	return _shown


## Digits left→right for the odometer window (zero-padded).
func digits() -> Array:
	return _digits_of(_shown)


func drum_count() -> int:
	return _drums.size()


func housing_visible() -> bool:
	return _housing != null and is_instance_valid(_housing) and visible


func _digits_of(n: int) -> Array:
	var out: Array = []
	var v: int = maxi(0, n)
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
	## Crisp rolling tick: current digit slides up + fades; new digit rises from below.
	var outgoing := lab.duplicate() as Label
	outgoing.name = "DigitOut"
	outgoing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drum.add_child(outgoing)
	lab.text = str(clampi(next_d, 0, 9))
	lab.position = Vector2(0, DRUM.y)
	lab.modulate = Color(1, 1, 1, 0.15)
	drum.set_meta("digit", next_d)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(outgoing, "position:y", -DRUM.y, FLIP_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(outgoing, "modulate:a", 0.0, FLIP_S)
	tw.tween_property(lab, "position:y", 0.0, FLIP_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lab, "modulate:a", 1.0, FLIP_S)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(outgoing):
			outgoing.queue_free()
	)


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 1.6)
		queue_redraw()


func _draw() -> void:
	if _pulse <= 0.0 or _housing == null:
		return
	var a: float = _pulse * 0.35
	var c: Vector2 = _housing.position + _housing.size * 0.5
	draw_circle(c, 36.0 + (1.0 - _pulse) * 48.0, Color(GOLD.r, GOLD.g, GOLD.b, a))
