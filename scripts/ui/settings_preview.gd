extends Control
## The little picture under the Video settings: what the switch you are pointing at does,
## playing as it is set right now. Drawn, not built from nodes, so it costs nothing while
## hidden and always shows the live value.

const COPY := preload("res://scripts/player_copy.gd")
const COMFORT := preload("res://scripts/comfort.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

const PAPER := Color("e7d5ac")
const PAPER_EDGE := Color("7a4e2b")
const INK := Color("2a1a0e")
const SOFT := Color("7a6040")
const GOLD := Color("d99a2b")
const RED := Color("a8362a")
const PICTURE_W := 300.0

## Set by the panel: which switch, and its value in the terms below.
var which: String = ""
var value: Variant = null
var fight_speed: float = 1.0

var _clock: float = 0.0
var _item: Texture2D
var _monster: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	clip_contents = true


func show_for(p_which: String, p_value: Variant) -> void:
	if p_which != which or p_value != value:
		_clock = 0.0
	which = p_which
	value = p_value
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	queue_redraw()


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER_EDGE)
	draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), PAPER)
	if _item == null:
		_item = _tex("res://assets/dungeon/items/crossbow.png")
		_monster = _tex("res://assets/dungeon/anim/player/sprout_idle_f0.png")
	if which == "":
		_words(Rect2(24, 0, size.x - 48, size.y), COPY.text("settings.preview.none", "Point at a setting to see what it does."), 20, INK, true)
		return
	## Words on the right, the moving picture on the left.
	var x := PICTURE_W + 24.0
	_words(Rect2(x, 0, size.x - x - 20.0, size.y), COPY.text("settings.preview." + which, ""), 18, INK, false)
	draw_line(Vector2(PICTURE_W, 14), Vector2(PICTURE_W, size.y - 14), Color(PAPER_EDGE, 0.5), 2.0)
	if has_method("_pic_" + which):
		call("_pic_" + which, Vector2(PICTURE_W * 0.5, size.y * 0.5))


## Wrapped words, centred up and down in `box`.
func _words(box: Rect2, text: String, px: int, col: Color, centre: bool) -> void:
	var f: Font = GameFonts.body_semi()
	var align := HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT
	var sz: Vector2 = f.get_multiline_string_size(text, align, box.size.x, px)
	var y: float = box.position.y + (box.size.y - sz.y) * 0.5 + f.get_ascent(px)
	draw_multiline_string(f, Vector2(box.position.x, y), text, align, box.size.x, px, -1, col)


func _line(at: Vector2, text: String, px: int, col: Color = INK) -> void:
	var f: Font = GameFonts.body_semi()
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, at + Vector2(-w * 0.5, float(px) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _pic(tex: Texture2D, centre: Vector2, side: float, tint: Color = Color.WHITE) -> void:
	if tex != null:
		draw_texture_rect(tex, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), false, tint)


func _cap(centre: Vector2, text: String, w: float = 26.0) -> void:
	var r := Rect2(centre - Vector2(w * 0.5, 13), Vector2(w, 26))
	draw_rect(r.grow(2), INK)
	draw_rect(r, Color("f4ead0"))
	_line(centre, text, 16)


func _pic_text_size(c: Vector2) -> void:
	_line(c, COPY.text("settings.preview.sample", "Take 2 damage."), COMFORT.scaled_px(22, COMFORT.text_scale(int(value))))


func _pic_hover_text(c: Vector2) -> void:
	var k: float = 1.35 if bool(value) else 1.0
	var r := Rect2(c + Vector2(-34, -30) * k, Vector2(150, 60) * k)
	r.position.y = c.y - r.size.y * 0.5
	_pic(_item, Vector2(46, c.y), 56)
	draw_rect(r.grow(3), INK)
	draw_rect(r, Color("f6ecd4"))
	_line(r.get_center(), COPY.text("settings.preview.sample", "Take 2 damage."), int(16 * k))


func _pic_item_words(c: Vector2) -> void:
	_pic(_item, c + Vector2(0, -12 if str(value) != "off" else 0), 60)
	if str(value) != "off":
		_line(c + Vector2(0, 36), COPY.text("settings.preview.item_words.sample", "Deal 2"), 18)


func _pic_talk_speed(c: Vector2) -> void:
	var line := COPY.text("settings.preview.talk.sample", "Mind the moss, kid.")
	var cps: float = COMFORT.talk_cps(22.0, int(value))
	var t: float = fmod(_clock, float(line.length()) / minf(cps, 400.0) + 1.4)
	var shown := line.left(int(t * cps))
	var f: Font = GameFonts.body_semi()
	var w: float = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(f, c + Vector2(-w * 0.5, 8), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)


func _pic_fullscreen(c: Vector2) -> void:
	var screen := Rect2(c - Vector2(66, 40), Vector2(132, 74))
	draw_rect(screen.grow(5), INK)
	draw_rect(screen, Color("6f8a96"))
	draw_rect(Rect2(c + Vector2(-20, 39), Vector2(40, 8)), INK)
	var game := screen if bool(value) else Rect2(c - Vector2(38, 26), Vector2(76, 46))
	draw_rect(game, Color("3a2414"))
	_pic(_monster, game.get_center(), game.size.y * 0.8)


func _pic_shake(c: Vector2) -> void:
	var t: float = fmod(_clock, 1.6)
	var off := Vector2.ZERO
	if bool(value) and t < 0.45:
		off = Vector2(sin(t * 70.0), cos(t * 57.0)) * 7.0 * (1.0 - t / 0.45)
	var r := Rect2(c - Vector2(62, 38) + off, Vector2(124, 76))
	draw_rect(r.grow(3), INK)
	draw_rect(r, Color("5a3a24"))
	_pic(_monster, r.get_center(), 62)
	if t < 0.3:
		_line(r.get_center() + Vector2(44, -22), "-2", 22, Color("ffd0c0"))


func _pic_sparkles(c: Vector2) -> void:
	var r := Rect2(c - Vector2(40, 42), Vector2(80, 84))
	draw_rect(r.grow(4), GOLD)
	draw_rect(r, Color("4a3020"))
	_pic(_item, c, 60)
	if not bool(value):
		return
	## One bar of light crosses the card, kept inside its frame.
	var x: float = r.position.x - 30.0 + fmod(_clock, 1.5) / 0.7 * (r.size.x + 60.0)
	var pts := PackedVector2Array()
	for p in [Vector2(x, r.position.y), Vector2(x + 20, r.position.y), Vector2(x - 4, r.end.y), Vector2(x - 24, r.end.y)]:
		pts.append(Vector2(clampf(p.x, r.position.x, r.end.x), p.y))
	if absf(pts[0].x - pts[1].x) > 1.0 and absf(pts[2].x - pts[3].x) > 1.0:
		draw_colored_polygon(pts, Color(1, 0.95, 0.75, 0.6))


func _pic_key_labels(c: Vector2) -> void:
	_pic(_item, c + Vector2(-52, 0), 60)
	var r := Rect2(c + Vector2(4, -20), Vector2(96, 40))
	draw_rect(r.grow(3), INK)
	draw_rect(r, GOLD)
	_line(r.get_center(), COPY.text("settings.preview.spin", "Spin"), 20)
	if bool(value):
		_cap(c + Vector2(-78, -28), "1")
		_cap(Vector2(r.end.x - 4, r.position.y - 6), COPY.text("keys.space", "Space"), 58.0)


func _pic_invert(c: Vector2) -> void:
	## The wheel turns down; the page goes one way or the other.
	var t: float = fmod(_clock, 1.6) / 1.6
	var way: float = 1.0 if bool(value) else -1.0
	var r := Rect2(c + Vector2(4, -40), Vector2(96, 80))
	draw_rect(r.grow(3), INK)
	draw_rect(r, Color("f6ecd4"))
	for i in range(-2, 7):
		var y: float = r.position.y + 10.0 + float(i) * 20.0 + way * t * 20.0
		if y > r.position.y + 2.0 and y < r.end.y - 8.0:
			draw_rect(Rect2(r.position.x + 10, y, 76 - absf(float((i % 2) * 20)), 6), SOFT)
	var m := Rect2(c + Vector2(-88, -34), Vector2(46, 68))
	draw_rect(m.grow(3), INK)
	draw_rect(m, Color("cdbb92"))
	draw_rect(Rect2(m.get_center() + Vector2(-5, -26 + t * 14.0), Vector2(10, 16)), RED)


func _pic_reduce_motion(c: Vector2) -> void:
	var hop: float = 0.0 if bool(value) else -absf(sin(_clock * 5.0)) * 22.0
	draw_rect(Rect2(c + Vector2(-60, 38), Vector2(120, 4)), SOFT)
	_pic(_monster, c + Vector2(0, 6 + hop), 68)


func _pic_speed(c: Vector2) -> void:
	var t: float = fmod(_clock * float(value), 1.4) / 1.4
	var go: float = sin(clampf(t * 2.0, 0.0, 1.0) * PI)
	_pic(_monster, c + Vector2(-58 + go * 58.0, 0), 66)
	_pic(_item, c + Vector2(66 + go * 10.0, 0), 50, Color(1, 1, 1, 1) if go < 0.9 else Color(1, 0.6, 0.5))


func _pic_death_ask(c: Vector2) -> void:
	if not bool(value):
		_pic(_monster, c, 64, Color(0.55, 0.5, 0.5))
		_line(c + Vector2(70, -10), COPY.text("settings.preview.death.gone", "Oops."), 20, RED)
		return
	var r := Rect2(c - Vector2(110, 34), Vector2(220, 68))
	draw_rect(r.grow(3), INK)
	draw_rect(r, Color("f6ecd4"))
	_line(c + Vector2(0, -14), COPY.text("settings.preview.death.ask", "That ends your run. Sure?"), 16)
	draw_rect(Rect2(c + Vector2(-70, 6), Vector2(60, 20)), RED)
	draw_rect(Rect2(c + Vector2(10, 6), Vector2(60, 20)), GOLD)


func _pic_manual_spin(c: Vector2) -> void:
	var on := bool(value)
	var turn: float = 0.0
	if not on:
		turn = smoothstep(0.0, 1.0, fmod(_clock, 1.8) / 1.0) * TAU / 6.0
	var hub := c + Vector2(-46, 0)
	draw_circle(hub, 43.0, INK)
	for i in 6:
		var pts := PackedVector2Array([hub])
		for j in 7:
			pts.append(hub + Vector2.RIGHT.rotated(turn + (float(i) + float(j) / 6.0) * TAU / 6.0) * 39.0)
		draw_colored_polygon(pts, Color("8a5a34") if i % 2 == 0 else Color("b98c5a"))
	if on:
		var press: float = 3.0 if fmod(_clock, 1.2) < 0.25 else 0.0
		var r := Rect2(c + Vector2(20, -20 + press), Vector2(96, 40))
		draw_rect(r.grow(3), INK)
		draw_rect(r, GOLD)
		_line(r.get_center(), COPY.text("settings.preview.spin", "Spin"), 20)
	else:
		_line(c + Vector2(66, 0), COPY.text("settings.preview.spin.auto", "by itself"), 18, SOFT)


func _pic_help_level(c: Vector2) -> void:
	## Quiet Nib lamp in the corner: brighter / dimmer / gone by Help Level.
	var lv := str(value).to_lower()
	if lv == "" or lv == "auto":
		lv = "minimal"
	var glow := 0.0
	match lv:
		"full":
			glow = 0.55 + 0.35 * absf(sin(_clock * 3.0))
		"minimal":
			glow = 0.25 + 0.15 * absf(sin(_clock * 1.2))
		_:
			glow = 0.0
	var lamp := c + Vector2(48, 18)
	if glow > 0.01:
		draw_circle(lamp, 28.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.2 + glow * 0.35))
		draw_circle(lamp, 14.0, Color(1.0, 0.92, 0.55, 0.35 + glow * 0.4))
	_pic(_monster, c + Vector2(-40, 0), 58, Color(1, 1, 1, 1.0 if glow > 0.01 else 0.55))
	_line(c + Vector2(48, -28), lv.capitalize(), 18, INK if glow > 0.01 else SOFT)
