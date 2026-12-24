extends Control
## Grandpa's Will on screen: a small scroll in the top-right corner. Between fights it
## slides in, gold sparks fly to it, the bar fills with a rising note, and it tucks away.
## In the rest room and the cabin it stays, with the outlines of what its next notch holds.
##
## It only draws. main.gd says where to stand and what to show; the rules are in
## scripts/will_rules.gd.

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

const SIZE := Vector2(330, 92)
const PAPER := Color("e9dcc0")
const PAPER_SHADE := Color("cdb98f")
const EDGE := Color("3a2414")
const INK := Color("3a2414")
const TROUGH := Color("8f7a55")
const GOLD := Color("f2c14e")
const GOLD_HOT := Color("fff0b0")
const SEAL := "res://assets/dungeon/home/overlays/wax_seal.png"
const ROLL_W := 14.0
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
		"rest": Vector2(x, 40),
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
var _dock: String = "off"
var _tw: Tween
var _sparks: Array = [] ## {from, to, bend, t0, dur}
var _clock: float = 0.0
## How far each checkpoint's pop has to go, 1 to 0.
var _pops: Array = [0.0, 0.0, 0.0, 0.0]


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
	if now:
		_shown_share = _share
	queue_redraw()


func share_shown() -> float:
	return _shown_share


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
	if still:
		position = at
		visible = true
		return
	if was == "off" or not visible:
		position = Vector2(AWAY_X, at.y)
	visible = true
	_tw = _tween()
	_tw.tween_property(self, "position", at, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Points came in: sparks from where they were earned, then the bar grows to `s`.
## `note` is called as the sparks land, `checkpoint` (with 1 to 4) as each quarter is passed.
func tick(s: Dictionary, from: Vector2, note: Callable, checkpoint: Callable = Callable()) -> void:
	var before: float = _shown_share
	show_state(s, false)
	if JUICE.reduce_motion_enabled(self):
		_shown_share = _share
		note.call()
		if checkpoint.is_valid() and legs_done(_share) > legs_done(before):
			checkpoint.call(legs_done(_share))
		queue_redraw()
		await _wait(0.5)
		return
	_shown_share = before
	var home: Vector2 = get_global_transform().affine_inverse() * from
	for i in SPARKS:
		_sparks.append({
			"from": home + Vector2(randf_range(-26, 26), randf_range(-26, 26)),
			"to": _bar_rect().position + Vector2(_bar_rect().size.x * maxf(0.04, before), _bar_rect().size.y * 0.5),
			"bend": Vector2(randf_range(-70, 70), randf_range(-150, -60)),
			"t0": _clock + i * 0.035,
			"dur": randf_range(0.42, 0.55),
		})
	await _wait(0.5)
	if not is_inside_tree():
		return
	note.call()
	_glow = 1.0
	var tw: Tween = _tween()
	tw.tween_method(func(v: float) -> void:
		var was: int = legs_done(_shown_share)
		_shown_share = v
		for leg in range(was + 1, legs_done(v) + 1):
			_pops[leg - 1] = 1.0
			if checkpoint.is_valid():
				checkpoint.call(leg)
	, before, _share, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _wait(0.47)
	_shown_share = _share
	if _share >= 1.0:
		_seal_kick = 1.0
		await _wait(0.35)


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
	var live: bool = _glow > 0.0 or _seal_kick > 0.0 or not _sparks.is_empty() or _shown_share != _share
	_glow = maxf(0.0, _glow - step * 1.8)
	_seal_kick = maxf(0.0, _seal_kick - step * 2.2)
	for i in LEGS:
		live = live or _pops[i] > 0.0
		_pops[i] = maxf(0.0, _pops[i] - step * 2.4)
	_sparks = _sparks.filter(func(p): return _clock < float(p.t0) + float(p.dur))
	if live:
		queue_redraw()


func _bar_rect() -> Rect2:
	var y: float = 58.0 if (_progress != "" or _next_line != "") else 52.0
	return Rect2(ROLL_W + 14.0, y, SIZE.x - ROLL_W * 2.0 - 28.0 - (0.0 if _done else 100.0), 20.0)


func _draw() -> void:
	var paper := Rect2(ROLL_W, 7.0, SIZE.x - ROLL_W * 2.0, SIZE.y - 14.0)
	draw_rect(paper.grow_individual(0, 3, 0, 3), EDGE)
	draw_rect(paper, PAPER)
	draw_rect(Rect2(paper.position, Vector2(paper.size.x, 5)), PAPER_SHADE)
	draw_rect(Rect2(paper.position + Vector2(0, paper.size.y - 5), Vector2(paper.size.x, 5)), PAPER_SHADE)
	for x in [0.0, SIZE.x - ROLL_W]:
		draw_rect(Rect2(x, 0, ROLL_W, SIZE.y), EDGE)
		draw_rect(Rect2(x + 3, 3, ROLL_W - 6, SIZE.y - 6), PAPER_SHADE)
		draw_rect(Rect2(x + 3, 3, 3, SIZE.y - 6), PAPER)
	var title: String = COPY.text("will.strip.title", "Grandpa's Will")
	draw_string(_font, Vector2(ROLL_W + 14, 37), title, HORIZONTAL_ALIGNMENT_LEFT, _bar_rect().size.x + 8.0, 21, INK)
	if _progress != "" or _next_line != "":
		var hint: String = _progress if _next_line == "" else (_progress + "  " + _next_line if _progress != "" else _next_line)
		draw_string(_font, Vector2(ROLL_W + 14, 50), hint, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - ROLL_W * 2.0 - 28.0, 12, INK)
	var bar: Rect2 = _bar_rect()
	draw_rect(bar.grow(3), EDGE)
	draw_rect(bar, TROUGH)
	var fill := Rect2(bar.position, Vector2(bar.size.x * (1.0 if _done else _shown_share), bar.size.y))
	if fill.size.x > 0.5:
		draw_rect(fill, GOLD.lerp(GOLD_HOT, _glow))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 5)), GOLD_HOT)
	_draw_track(bar)
	if not _done:
		_draw_next(bar)
	for p in _sparks:
		var t: float = clampf((_clock - float(p.t0)) / float(p.dur), 0.0, 1.0)
		if _clock < float(p.t0):
			continue
		var ease_t: float = t * t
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
		draw_rect(Rect2(x - 1.0, bar.end.y - 6.0, 2.0, 6.0), Color(EDGE, 0.55))
	var share: float = 1.0 if _done else _shown_share
	for leg in range(1, LEGS + 1):
		## The last checkpoint is the wax seal itself, while there is one.
		if leg == LEGS and not _done:
			continue
		var at := Vector2(roundf(bar.position.x + bar.size.x * leg / float(LEGS)), bar.get_center().y)
		draw_rect(Rect2(at.x - 1.5, bar.position.y, 3.0, bar.size.y), EDGE)
		var on: bool = legs_done(share) >= leg
		var r: float = 8.0 * (1.0 + 0.9 * sin(PI * float(_pops[leg - 1])))
		_stud(at, r + 3.0, EDGE)
		_stud(at, r, GOLD_HOT if on else TROUGH.lightened(0.25))
		if on:
			_stud(at, r * 0.5, GOLD)


func _stud(at: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), col)


## The wax seal at the end of the bar, and the outlines of what it holds.
func _draw_next(bar: Rect2) -> void:
	var c := Vector2(bar.end.x + 4.0, bar.get_center().y)
	var spots: Array = [[_item_tex, Vector2(SIZE.x - ROLL_W - 68.0, 36.0)], [_monster_tex, Vector2(SIZE.x - ROLL_W - 28.0, 44.0)]]
	for s in spots:
		var tex: Texture2D = s[0]
		if tex == null:
			continue
		var side: float = 44.0
		var scale_f: float = side / maxf(1.0, maxf(tex.get_width(), tex.get_height()))
		var d: Vector2 = tex.get_size() * scale_f
		draw_texture_rect(tex, Rect2((s[1] as Vector2) - d * 0.5, d), false, Color(0.13, 0.08, 0.04, 0.82))
	if _seal_tex != null:
		var r: float = (34.0 if _gold else 28.0) * (1.0 + 0.45 * sin(PI * _seal_kick))
		draw_texture_rect(_gold_tex if _gold and _gold_tex != null else _seal_tex, Rect2(c - Vector2(r, r) * 0.5, Vector2(r, r)), false)
