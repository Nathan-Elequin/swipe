extends Control
## Grandpa's Will on the Unlock Reveal screen: the whole road on one long scroll. Each
## area has its own stretch of the bar in its own colour and pattern, with a wax stud
## where it opens. Under the scroll sit two small counters, items and monsters, that go
## up by one as each card is turned over.
##
## It only draws. The numbers come from scripts/ui/unlock_reveal_model.gd `timeline`.

const COPY := preload("res://scripts/player_copy.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const MODEL := preload("res://scripts/ui/unlock_reveal_model.gd")

const SIZE := Vector2(1440, 172)
const PAPER := Color("e9dcc0")
const PAPER_SHADE := Color("cdb98f")
const EDGE := Color("3a2414")
const INK := Color("3a2414")
const GOLD := Color("f2c14e")
const GOLD_HOT := Color("fff0b0")
const ROLL_W := 26.0
const PAPER_H := 114.0
const TRACK := Rect2(70, 50, 1300, 28)
## Small fill ticks heard while one notch fills.
const TICKS_PER_NOTCH := 6
const BADGE_SIZE := Vector2(232, 44)

var _tl: Dictionary = {}
var _segments: Array = []
var _legs: Array = []
var _total: int = 0
## Notches filled, as drawn (a fraction while it is moving).
var _fill: float = 0.0
var _glow: float = 0.0
var _pops: Dictionary = {} ## pool: 1 to 0, the stud's bounce when its area opens
var _clock: float = 0.0
var _title_font: Font
var _body_font: Font
var _bold_font: Font
var _fill_tw: Tween
var _progress_line: String = ""
var _callout: String = ""

var item_badge: Badge
var monster_badge: Badge
## Test hooks: fill ticks and studs passed since the timeline was set.
var tick_hooks: int = 0
var checkpoint_hooks: int = 0


func _init() -> void:
	name = "UnlockWillBar"
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_title_font = GAME_FONTS.card_title()
	_body_font = GAME_FONTS.body_semi()
	_bold_font = GAME_FONTS.body_bold()
	item_badge = Badge.new()
	item_badge.name = "ItemCounter"
	item_badge.position = Vector2(ROLL_W + 18.0, PAPER_H + 6.0)
	add_child(item_badge)
	monster_badge = Badge.new()
	monster_badge.name = "MonsterCounter"
	monster_badge.position = Vector2(SIZE.x - ROLL_W - 18.0 - BADGE_SIZE.x, PAPER_H + 6.0)
	add_child(monster_badge)


## `tl` is MODEL.timeline(...). `item_icon` / `monster_icon` are small pictures for the
## two counters. The bar starts one notch short: `fill_to` brings it up to this notch.
func show_timeline(tl: Dictionary, item_icon: Texture2D = null, monster_icon: Texture2D = null) -> void:
	_tl = tl
	_segments = tl.get("segments", [])
	_legs = []
	for seg in _segments:
		if int(seg["to"]) > int(seg["from"]):
			_legs.append(seg)
	_total = int(tl.get("total", 0))
	_kill_fill()
	_fill = float(maxi(0, int(tl.get("n", 0)) - 1))
	_glow = 0.0
	_pops = {}
	tick_hooks = 0
	checkpoint_hooks = 0
	_progress_line = COPY.fill("will.reveal.progress", {"n": int(tl.get("n", 0)), "total": _total}, "Unlock {n} of {total}.") if _total > 0 else ""
	_callout = callout_of(tl)
	item_badge.show_count("item", int(tl.get("items_before", 0)), int(tl.get("items_total", 0)), item_icon)
	monster_badge.show_count("monster", int(tl.get("monsters_before", 0)), int(tl.get("monsters_total", 0)), monster_icon)
	item_badge.visible = int(tl.get("items_total", 0)) > 0
	monster_badge.visible = int(tl.get("monsters_total", 0)) > 0
	queue_redraw()


## "8 more unlocks until Cinder Forge." Says so plainly when the area opens right now,
## and when there is no area left to open.
static func callout_of(tl: Dictionary) -> String:
	var area: String = str(tl.get("area", ""))
	var left: int = int(tl.get("left", -1))
	if int(tl.get("total", 0)) <= 0:
		return ""
	if area != "" and left == 0:
		return COPY.fill("will.reveal.area", {"area": area}, "{area} is open!")
	if area != "" and left == 1:
		return COPY.fill("will.reveal.next_biome_one", {"area": area}, "1 more unlock until {area}.")
	if area != "" and left > 1:
		return COPY.fill("will.reveal.next_biome", {"n": left, "area": area}, "{n} more unlocks until {area}.")
	return COPY.text("will.reveal.next_biome_done", "Every area is open.")


func callout_text() -> String:
	return _callout


func progress_text() -> String:
	return _progress_line


func fill_shown() -> float:
	return _fill


## One colour per area stretch, in order (the first area's cap included).
func segment_colors() -> Array:
	var out: Array = []
	for seg in _segments:
		out.append(seg["color"])
	return out


func segment_names() -> Array:
	var out: Array = []
	for seg in _segments:
		out.append(str(seg["name"]))
	return out


## Where the filled tip of the bar is on screen: the summoning sparks leave from here.
func tip_global() -> Vector2:
	return get_global_transform() * Vector2(_x_of(_fill), TRACK.get_center().y)


## The same spot inside this bar.
func tip_local() -> Vector2:
	return Vector2(_x_of(_fill), TRACK.get_center().y)


func _x_of(k: float) -> float:
	return TRACK.position.x + TRACK.size.x * MODEL.share_at(_segments, k)


func _kill_fill() -> void:
	if _fill_tw != null and _fill_tw.is_valid():
		_fill_tw.kill()
	_fill_tw = null


## Jump the bar to `k` notches with no sound (Reduce motion, or a hurried reveal).
func set_fill(k: float) -> void:
	_kill_fill()
	_fill = clampf(k, 0.0, float(_total))
	for seg in _segments:
		if int(seg["opens_i"]) >= 0 and _fill >= float(int(seg["opens_i"]) + 1):
			seg["open"] = true
	queue_redraw()


## Grow the bar smoothly to `k` notches. `on_tick(i)` is called for each small step on the
## way (i counts up from 1), `on_checkpoint(pool)` as an area's stud is reached. Returns
## when the bar has arrived.
func fill_to(k: float, dur: float, on_tick: Callable = Callable(), on_checkpoint: Callable = Callable()) -> void:
	_kill_fill()
	var from: float = _fill
	var to: float = clampf(k, 0.0, float(_total))
	if to <= from or not is_inside_tree() or JUICE.reduce_motion_enabled(self):
		_step_marks(from, to, on_tick, on_checkpoint)
		set_fill(to)
		_glow = 1.0
		return
	var at: Array = [from]
	_fill_tw = create_tween()
	_fill_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fill_tw.set_ignore_time_scale(true)
	_fill_tw.tween_method(func(v: float) -> void:
		_step_marks(float(at[0]), v, on_tick, on_checkpoint)
		at[0] = v
		_fill = v
		queue_redraw()
	, from, to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(dur + 0.02, true, false, true).timeout
	## A tween that was cut short still owes its last marks.
	if _fill_tw != null:
		_step_marks(float(at[0]), to, on_tick, on_checkpoint)
		_fill = to
		_fill_tw = null
	_glow = 1.0
	queue_redraw()


func _step_marks(from: float, to: float, on_tick: Callable, on_checkpoint: Callable) -> void:
	var a: int = int(floor(from * TICKS_PER_NOTCH + 0.0001))
	var b: int = int(floor(to * TICKS_PER_NOTCH + 0.0001))
	for m in range(a + 1, b + 1):
		tick_hooks += 1
		if on_tick.is_valid():
			on_tick.call(tick_hooks)
	for seg in _segments:
		var gate: float = float(int(seg["opens_i"]) + 1)
		if int(seg["opens_i"]) >= 0 and from < gate and to >= gate:
			seg["open"] = true
			_pops[str(seg["pool"])] = 1.0
			checkpoint_hooks += 1
			if on_checkpoint.is_valid():
				on_checkpoint.call(str(seg["pool"]))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step: float = delta / maxf(0.01, Engine.time_scale)
	_clock += step
	var live: bool = _glow > 0.0
	_glow = maxf(0.0, _glow - step * 1.6)
	for pool in _pops.keys():
		live = live or float(_pops[pool]) > 0.0
		_pops[pool] = maxf(0.0, float(_pops[pool]) - step * 2.2)
	if live:
		queue_redraw()


func _draw() -> void:
	## The scroll: paper between two rolled ends.
	var paper := Rect2(ROLL_W, 6.0, SIZE.x - ROLL_W * 2.0, PAPER_H - 12.0)
	draw_rect(paper.grow_individual(0, 4, 0, 4), EDGE)
	draw_rect(paper, PAPER)
	draw_rect(Rect2(paper.position, Vector2(paper.size.x, 7)), PAPER_SHADE)
	draw_rect(Rect2(paper.position + Vector2(0, paper.size.y - 7), Vector2(paper.size.x, 7)), PAPER_SHADE)
	for x in [0.0, SIZE.x - ROLL_W]:
		draw_rect(Rect2(x, 0, ROLL_W, PAPER_H), EDGE)
		draw_rect(Rect2(x + 4, 4, ROLL_W - 8, PAPER_H - 8), PAPER_SHADE)
		draw_rect(Rect2(x + 4, 4, 5, PAPER_H - 8), PAPER)
	var title: String = COPY.text("will.strip.title", "Grandpa's Will")
	draw_string(_title_font, Vector2(TRACK.position.x, 40), title, HORIZONTAL_ALIGNMENT_LEFT, 300, 28, INK)
	if _progress_line != "":
		draw_string(_body_font, Vector2(TRACK.end.x - 300, 38), _progress_line, HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, INK)
	## How far the next area is, in the middle of the scroll's top line.
	if _callout != "":
		draw_string(_bold_font, Vector2(TRACK.position.x + 300.0, 38), _callout, HORIZONTAL_ALIGNMENT_CENTER, TRACK.size.x - 600.0, 21, INK)
	if _legs.is_empty():
		return
	## The bar, one stretch per area.
	draw_rect(TRACK.grow(4), EDGE)
	var leg_w: float = TRACK.size.x / float(_legs.size())
	for j in _legs.size():
		var seg: Dictionary = _legs[j]
		var col: Color = seg["color"]
		var r := Rect2(TRACK.position.x + leg_w * j, TRACK.position.y, leg_w, TRACK.size.y)
		draw_rect(r, col.darkened(0.62))
		var done: float = clampf((_fill - float(seg["from"])) / float(int(seg["to"]) - int(seg["from"])), 0.0, 1.0)
		if done > 0.0:
			var lit := Rect2(r.position, Vector2(r.size.x * done, r.size.y))
			var hot: Color = col.lightened(0.18).lerp(GOLD_HOT, _glow * 0.5)
			draw_rect(lit, hot)
			draw_rect(Rect2(lit.position, Vector2(lit.size.x, 6)), col.lightened(0.5))
			draw_rect(Rect2(lit.position + Vector2(0, lit.size.y - 5), Vector2(lit.size.x, 5)), col.darkened(0.25))
		_draw_pattern(str(seg["pool"]), r, col, done)
		## A mark for every notch of this area.
		var many: int = int(seg["to"]) - int(seg["from"])
		for i in range(1, many):
			var x: float = roundf(r.position.x + r.size.x * i / float(many))
			draw_rect(Rect2(x - 1.0, r.end.y - 8.0, 2.0, 8.0), Color(EDGE, 0.6))
		if j > 0:
			draw_rect(Rect2(r.position.x - 2.0, r.position.y, 4.0, r.size.y), EDGE)
		## Its name under its stretch, in its own colour.
		var open: bool = bool(seg["open"])
		var ink: Color = col.darkened(0.45) if open else Color(INK, 0.62)
		draw_string(_bold_font, Vector2(r.position.x, TRACK.end.y + 22.0), str(seg["name"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, ink)
	## The moving tip.
	if _fill > 0.0 and _fill < float(_total):
		var tip := Vector2(_x_of(_fill), TRACK.get_center().y)
		draw_rect(Rect2(tip.x - 2.0, TRACK.position.y - 3.0, 4.0, TRACK.size.y + 6.0), GOLD_HOT)
		draw_circle(tip, 9.0 + 5.0 * _glow, Color(GOLD_HOT, 0.35 + 0.4 * _glow))
	## A stud where each area opens: its own wax, gold-rimmed once open. The first area
	## is the cap at the start of the bar.
	for seg in _segments:
		var at := Vector2(TRACK.position.x, TRACK.get_center().y)
		if int(seg["opens_i"]) >= 0:
			at.x = _x_of(float(int(seg["opens_i"]) + 1))
		var pop: float = float(_pops.get(str(seg["pool"]), 0.0))
		var rad: float = 13.0 * (1.0 + 0.8 * sin(PI * pop))
		var lit_stud: bool = bool(seg["open"])
		_stud(at, rad + 4.0, EDGE)
		_stud(at, rad + 1.0, GOLD if lit_stud else PAPER_SHADE.darkened(0.25))
		_stud(at, rad - 3.0, (seg["color"] as Color) if lit_stud else (seg["color"] as Color).darkened(0.55))
		if lit_stud:
			_stud(at + Vector2(-2, -3), rad * 0.3, (seg["color"] as Color).lightened(0.55))


func _stud(at: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)


## A quiet repeating mark so each stretch reads as its place even without colour:
## leaves, crystals, gravestones, embers, stars.
func _draw_pattern(pool: String, r: Rect2, col: Color, done: float) -> void:
	var step := 44.0
	var n: int = int(r.size.x / step)
	for i in n:
		var c := Vector2(r.position.x + step * (i + 0.5), r.get_center().y + 1.0)
		var lit: bool = (c.x - r.position.x) / r.size.x <= done
		var ink: Color = Color(col.darkened(0.5), 0.55) if lit else Color(col.lightened(0.25), 0.3)
		match pool:
			"b2": ## crystal: a tall facet
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5, 0), c + Vector2(0, 8), c + Vector2(-5, 0)]), ink)
			"b3": ## crypt: a gravestone
				draw_rect(Rect2(c + Vector2(-4, -3), Vector2(8, 10)), ink)
				draw_circle(c + Vector2(0, -3), 4.0, ink)
			"b4": ## forge: an ember
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(-6, 6)]), ink)
			"b5": ## abyss: a four-point star
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(2, -2), c + Vector2(8, 0), c + Vector2(2, 2), c + Vector2(0, 8), c + Vector2(-2, 2), c + Vector2(-8, 0), c + Vector2(-2, -2)]), ink)
			_: ## hollow: a leaf
				draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -5), c + Vector2(8, 0), c + Vector2(0, 5)]), ink)


## One small counter: a picture, a name and "12 / 61". `bump` adds one with a hop.
class Badge extends Control:
	const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
	const COPY := preload("res://scripts/player_copy.gd")
	var kind: String = "item"
	var value: int = 0
	var total: int = 0
	var _icon: Texture2D
	var _font: Font
	var _hop: float = 0.0

	func _init() -> void:
		size = Vector2(232, 44)
		custom_minimum_size = size
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_font = GAME_FONTS.body_bold()

	func show_count(p_kind: String, p_value: int, p_total: int, icon: Texture2D) -> void:
		kind = p_kind
		value = p_value
		total = p_total
		_icon = icon
		_hop = 0.0
		queue_redraw()

	func bump() -> void:
		value = mini(value + 1, total) if total > 0 else value + 1
		_hop = 1.0
		queue_redraw()

	func set_value(v: int) -> void:
		value = v
		queue_redraw()

	## What it says, for anything that reads the screen: "Items 4 / 61".
	func text() -> String:
		var label: String = COPY.text("will.reveal.items", "Items") if kind == "item" else COPY.text("will.reveal.monsters", "Monsters")
		return "%s %d / %d" % [label, value, total]

	func _process(delta: float) -> void:
		if _hop <= 0.0:
			return
		_hop = maxf(0.0, _hop - delta / maxf(0.01, Engine.time_scale) * 3.0)
		queue_redraw()

	func _draw() -> void:
		var metal: Color = Color("e8c36a") if kind == "item" else Color("d2685a")
		var k: float = sin(PI * _hop)
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(box.grow(2.0 + 3.0 * k), Color(metal, 0.25 + 0.5 * k))
		draw_rect(box, Color("1c1218"))
		draw_rect(box, metal.lerp(Color.WHITE, k * 0.6), false, 2.0)
		if _icon != null:
			var side := 34.0 + 6.0 * k
			var d: Vector2 = _icon.get_size() * (side / maxf(1.0, maxf(_icon.get_width(), _icon.get_height())))
			draw_texture_rect(_icon, Rect2(Vector2(24, size.y * 0.5) - d * 0.5, d), false)
		var said: String = text()
		var px: int = 19 + int(round(4.0 * k))
		draw_string(_font, Vector2(48, size.y * 0.5 + px * 0.36), said, HORIZONTAL_ALIGNMENT_LEFT, size.x - 54.0, px, Color("f4ede3").lerp(Color("fff0b0"), k))
