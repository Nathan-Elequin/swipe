extends Control
## Grandpa's Will as a piece of furniture: a tall open ledger on two short legs, standing
## on the Front Room floor where the radio used to be, just left of Nib (cabin slice 2,
## Option B). Its parchment face shows the Will at a glance, from the real Will data:
## whether new unlocks are waiting, how far the next area seal is, and how many unlocks
## are open. A click opens the Will. Coming home with new progress lights it up for a
## while, with a small "New progress" tag.
##
## It only draws and reports clicks. The cabin says what is true (`will_ledger_facts`)
## and whether there is news (`will_ledger_news`); it asks twice a second while on screen.

signal activated
signal hovered(hit: Control)
signal unhovered

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const SEAL := "res://assets/dungeon/home/overlays/wax_seal.png"

## Room pixels. The body (frame, page, legs) fills this box exactly; the glow, the wax
## seal's corner and the news tag may draw a little outside it.
const AT := Vector2(580, 432)
const BODY := Vector2(232, 424)
## Everything is laid out on the room's 4 px art grid.
const U := 4.0
const BOARD_H := 372.0
const PAGE := Rect2(16, 20, 200, 336)
const ROW_X := 24.0
const ROW_W := 184.0
const ROW_H := 60.0
const ROW_Y := [100.0, 168.0, 236.0]
const BAR := Rect2(28, 316, 176, 16)
const TAG := Rect2(-12, -22, 148, 32)

const GOLD := Color("d9a441")
const GOLD_HOT := Color("ffe08a")
const WOOD_DARK := Color("3a2012")
const WOOD := Color("6b4226")
const WOOD_LIT := Color("8a5a34")
const PAPER := Color("ecdfbd")
const PAPER_LIT := Color("f7edd0")
const PAPER_SHADE := Color("d3c193")
const PLATE := Color("dcc898")
const PLATE_EDGE := Color("8a5a34")
const INK := Color("4a240e")
const INK_SOFT := Color("7a4a26")
const TROUGH := Color("9a8358")

var cabin
var _facts: Dictionary = {}
var _news: bool = false
var _hover: bool = false
var _pressing: bool = false
var _clock: float = 0.0
var _poll: float = 0.0
var _seal_tex: Texture2D
var _title_font: Font
var _row_font: Font
var _sub_font: Font
var _lift_tw: Tween


func setup(p_cabin) -> void:
	cabin = p_cabin
	name = "WillLedger"
	position = AT
	size = BODY
	custom_minimum_size = BODY
	pivot_offset = Vector2(BODY.x * 0.5, BODY.y)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	## Below Nib and the walking hero (z 5), above the wall props.
	z_index = 4
	if ResourceLoader.exists(SEAL):
		_seal_tex = load(SEAL) as Texture2D
	_title_font = GAME_FONTS.card_title()
	_row_font = GAME_FONTS.body_bold()
	_sub_font = GAME_FONTS.body_semi()
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	gui_input.connect(_on_gui)
	visible = false


## What the page says. {} hides the ledger (the Will is switched off).
func set_facts(f: Dictionary) -> void:
	if f.hash() == _facts.hash() and visible == (not f.is_empty()):
		return
	_facts = f.duplicate(true)
	visible = not _facts.is_empty()
	queue_redraw()


func facts() -> Dictionary:
	return _facts


## New progress came home: glow and tag on, until the cabin says it has been seen.
func set_news(on: bool) -> void:
	if on == _news:
		return
	_news = on
	queue_redraw()


func news_on() -> bool:
	return _news and visible


## True while the glow is breathing (never with Reduce Motion).
func news_moves() -> bool:
	return news_on() and not _rm()


func is_hovering() -> bool:
	return _hover


## The solid furniture, in room pixels (no glow, no tag).
func body_rect() -> Rect2:
	return Rect2(AT, BODY)


## The three lines on the page, top to bottom.
func row_texts() -> Array:
	return [_row_waiting(), _row_seal(), _row_collection()]


func title_text() -> String:
	return COPY.text("will.strip.title", "Grandpa's Will").to_upper()


func tag_text() -> String:
	return COPY.text("will.ledger.new", "New progress")


func _waiting_now() -> bool:
	return int(_facts.get("waiting", 0)) > 0 or int(_facts.get("fresh", 0)) > 0


func _row_waiting() -> String:
	if _waiting_now():
		return COPY.text("will.ledger.waiting", "New unlocks waiting")
	## Points an outing earned that the player has not looked at here yet.
	var gain: int = int(_facts.get("gain", 0))
	if gain > 0:
		var why: String = str(_facts.get("why", "")).strip_edges()
		if why != "":
			return COPY.fill("will.ledger.gain", {"n": gain}, "+{n} points earned") + " — " + why
		return COPY.fill("will.ledger.gain", {"n": gain}, "+{n} points earned")
	return COPY.text("will.ledger.none", "Nothing new waiting")


func _row_seal() -> String:
	if bool(_facts.get("done", false)):
		return COPY.text("will.ledger.done", "Every unlock is open")
	var left: int = int(_facts.get("left", -1))
	if left < 0:
		return COPY.text("will.ledger.seals_done", "Every seal is broken")
	var area: String = str(_facts.get("area", "")).strip_edges()
	if area != "" and left == 1:
		return COPY.fill("will.ledger.seal_one", {"area": area}, "Next seal: {area} in 1")
	if area != "":
		return COPY.fill("will.ledger.seal", {"n": left, "area": area}, "Next seal: {area} in {n}")
	return COPY.fill("will.ledger.seal_plain", {"n": left}, "Next seal in {n}")


func _row_collection() -> String:
	var reward: String = str(_facts.get("next_reward", "")).strip_edges()
	if reward != "":
		return reward
	return COPY.fill(
		"will.ledger.collection",
		{"n": int(_facts.get("shown", 0)), "total": int(_facts.get("total", 0))},
		"Collection {n} of {total}"
	)


func _rm() -> bool:
	return JUICE.reduce_motion_enabled(self)


func _process(delta: float) -> void:
	if not is_inside_tree() or cabin == null:
		return
	var step: float = delta / maxf(0.01, Engine.time_scale)
	_poll -= step
	if _poll <= 0.0:
		_poll = 0.4
		if cabin.has_method("will_ledger_facts"):
			set_facts(cabin.will_ledger_facts())
		if cabin.has_method("will_ledger_news"):
			set_news(bool(cabin.will_ledger_news(0.4)))
	if not is_visible_in_tree():
		return
	if _news and not _rm():
		_clock += step
		queue_redraw()


func _on_enter() -> void:
	_hover = true
	queue_redraw()
	if cabin != null and cabin.get("sfx") != null and cabin.sfx.has_method("play_event"):
		cabin.sfx.play_event(&"cabin.hover")
	_lift(1.03)
	hovered.emit(self)


func _on_exit() -> void:
	_hover = false
	_pressing = false
	queue_redraw()
	_lift(1.0)
	unhovered.emit()


## A small rise off the floor, from the feet. Reduce Motion: brighter only.
func _lift(to: float) -> void:
	if _lift_tw != null and _lift_tw.is_valid():
		_lift_tw.kill()
	if _rm():
		scale = Vector2.ONE
		return
	_lift_tw = create_tween()
	_lift_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_lift_tw.tween_property(self, "scale", Vector2.ONE * to, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_gui(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	if (event as InputEventMouseButton).pressed:
		_pressing = true
		queue_redraw()
		return
	if not _pressing:
		return
	_pressing = false
	queue_redraw()
	activated.emit()
	accept_event()


const SEAL_SLOTS := 5
const SEAL_WAX := Color("c8922e")
const SEAL_WAX_LIT := Color("f2c75a")
const SEAL_WAX_DARK := Color("8a5e1a")
const SEAL_EMPTY := Color("cdb98a")
const SEAL_EMPTY_EDGE := Color("9a8358")


## How many of the five seals are fully pressed for a share (for tests).
func seals_filled() -> int:
	var share: float = clampf(float(_facts.get("share", 0.0)), 0.0, 1.0)
	if bool(_facts.get("done", false)):
		return SEAL_SLOTS
	return int(floor(share * SEAL_SLOTS + 0.0001))


## A small round wax seal, pixel-stepped on the 4 px grid: dark rim, wax body, lit top.
func _wax_seal(c: Vector2, fill: float) -> void:
	## fill 0 = empty pressed ring, 1 = full gold seal, between = partly poured.
	var rows := [
		[-8.0, 16.0], [-12.0, 24.0], [-12.0, 24.0], [-16.0, 32.0],
		[-16.0, 32.0], [-16.0, 32.0], [-12.0, 24.0], [-12.0, 24.0], [-8.0, 16.0],
	]
	var top: float = c.y - 18.0
	## Empty pressed ring first.
	for i in rows.size():
		var x0: float = rows[i][0]
		var w: float = rows[i][1]
		var y: float = top + float(i) * 4.0
		_block(Rect2(c.x + x0, y, w, 4.0), SEAL_EMPTY_EDGE)
		if w > 8.0:
			_block(Rect2(c.x + x0 + 4.0, y, w - 8.0, 4.0), SEAL_EMPTY)
	if fill <= 0.0:
		## A faint cross pressed in the blank wax, like an unstamped seal.
		_block(Rect2(c.x - 4.0, c.y - 2.0, 8.0, 4.0), SEAL_EMPTY_EDGE)
		_block(Rect2(c.x - 2.0, c.y - 6.0, 4.0, 12.0), SEAL_EMPTY_EDGE)
		return
	## Gold wax fills from the bottom up.
	var filled_rows: int = rows.size() if fill >= 1.0 else maxi(1, int(round(fill * float(rows.size()))))
	for i in rows.size():
		if i < rows.size() - filled_rows:
			continue
		var x0: float = rows[i][0]
		var w: float = rows[i][1]
		var y: float = top + float(i) * 4.0
		_block(Rect2(c.x + x0, y, w, 4.0), SEAL_WAX_DARK)
		if w > 8.0:
			_block(Rect2(c.x + x0 + 4.0, y, w - 8.0, 4.0), SEAL_WAX)
	if fill >= 1.0:
		_block(Rect2(c.x - 8.0, top + 4.0, 12.0, 4.0), SEAL_WAX_LIT)
		## Stamped mark: a small dark cross, the Will's seal.
		_block(Rect2(c.x - 6.0, c.y - 2.0, 12.0, 4.0), SEAL_WAX_DARK)
		_block(Rect2(c.x - 2.0, c.y - 6.0, 4.0, 12.0), SEAL_WAX_DARK)


func _draw_seal_row(share: float, done: bool) -> void:
	var exact: float = float(SEAL_SLOTS) if done else share * float(SEAL_SLOTS)
	var full: int = int(floor(exact + 0.0001))
	var part: float = exact - float(full)
	## Groove the seals sit in, where the old gold bar was.
	_block(Rect2(BAR.position.x, BAR.position.y + 6.0, BAR.size.x, 4.0), Color(TROUGH, 0.55))
	var step: float = BAR.size.x / float(SEAL_SLOTS)
	for k in SEAL_SLOTS:
		var cx: float = snappedf(BAR.position.x + step * (float(k) + 0.5), 4.0)
		var cy: float = BAR.position.y + 8.0
		var fill := 0.0
		if k < full:
			fill = 1.0
		elif k == full and part > 0.08:
			fill = part
		_wax_seal(Vector2(cx, cy), fill)


func _block(r: Rect2, col: Color) -> void:
	draw_rect(r, col)


## One line, shrunk until it fits `w`, centred on `mid` (or from `mid.x` when not centred).
func _line(font: Font, text: String, mid: Vector2, w: float, px: int, col: Color, centred: bool = true) -> void:
	if font == null or text == "":
		return
	var fs: int = px
	while fs > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var x: float = roundf(mid.x - sz.x * 0.5) if centred else mid.x
	var y: float = roundf(mid.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw() -> void:
	var lit: bool = _hover or _pressing
	var breath: float = 0.5 + 0.5 * sin(_clock * 3.2) if (_news and not _rm()) else 1.0
	## Glow behind everything: stepped warm halo, so it stays pixel-crisp.
	if _news:
		for i in 4:
			var grow: float = 8.0 + float(3 - i) * 8.0
			var a: float = (0.10 + 0.07 * float(i)) * lerpf(0.55, 1.0, breath)
			_block(Rect2(0, 0, BODY.x, BOARD_H).grow(grow), Color(1.0, 0.80, 0.36, a))
	elif lit:
		_block(Rect2(0, 0, BODY.x, BOARD_H).grow(8.0), Color(1.0, 0.86, 0.5, 0.16))
	## Floor shadow under the feet.
	_block(Rect2(12, BODY.y - 12, BODY.x - 24, 12), Color(0.06, 0.03, 0.02, 0.38))
	_block(Rect2(28, BODY.y - 8, BODY.x - 56, 8), Color(0.06, 0.03, 0.02, 0.3))
	## Two short legs with feet, and a stretcher between them.
	for x in [32.0, BODY.x - 56.0]:
		_block(Rect2(x, BOARD_H - 4, 24, BODY.y - BOARD_H - 4), WOOD_DARK)
		_block(Rect2(x + 4, BOARD_H, 12, BODY.y - BOARD_H - 12), WOOD)
		_block(Rect2(x + 4, BOARD_H, 4, BODY.y - BOARD_H - 12), WOOD_LIT)
		_block(Rect2(x - 8, BODY.y - 16, 40, 12), WOOD_DARK)
		_block(Rect2(x - 4, BODY.y - 16, 32, 4), WOOD)
	_block(Rect2(56, BOARD_H + 16, BODY.x - 112, 8), WOOD_DARK)
	_block(Rect2(56, BOARD_H + 16, BODY.x - 112, 4), WOOD)
	## The board: gold outline, dark edge, wooden frame with a lit top and left.
	var gold: Color = GOLD_HOT if (lit or _news) else GOLD
	_block(Rect2(0, 4, BODY.x, BOARD_H - 4), gold)
	_block(Rect2(4, 0, BODY.x - 8, BOARD_H), gold)
	_block(Rect2(4, 4, BODY.x - 8, BOARD_H - 8), WOOD_DARK)
	_block(Rect2(8, 8, BODY.x - 16, BOARD_H - 16), WOOD)
	_block(Rect2(8, 8, BODY.x - 16, 4), WOOD_LIT)
	_block(Rect2(8, 8, 4, BOARD_H - 16), WOOD_LIT)
	_block(Rect2(8, BOARD_H - 12, BODY.x - 16, 4), WOOD_DARK)
	## Brass studs at the corners.
	for c in [Vector2(8, 8), Vector2(BODY.x - 16, 8), Vector2(8, BOARD_H - 16), Vector2(BODY.x - 16, BOARD_H - 16)]:
		_block(Rect2(c, Vector2(8, 8)), WOOD_DARK)
		_block(Rect2(c + Vector2(2, 2), Vector2(4, 4)), gold)
	## The page.
	_block(PAGE.grow(4.0), WOOD_DARK)
	_block(PAGE, PAPER_LIT if lit else PAPER)
	_block(Rect2(PAGE.position, Vector2(PAGE.size.x, 4)), PAPER_LIT)
	_block(Rect2(PAGE.position + Vector2(0, PAGE.size.y - 8), Vector2(PAGE.size.x, 8)), PAPER_SHADE)
	_block(Rect2(PAGE.position + Vector2(PAGE.size.x - 4, 0), Vector2(4, PAGE.size.y)), PAPER_SHADE)
	## A turned-up corner at the bottom right, so it reads as a page and not a panel.
	_block(Rect2(PAGE.end - Vector2(16, 16), Vector2(16, 16)), PAPER_SHADE)
	_block(Rect2(PAGE.end - Vector2(16, 16), Vector2(12, 12)), PAPER_LIT)
	_block(Rect2(PAGE.end - Vector2(16, 4), Vector2(16, 4)), WOOD_DARK)
	_block(Rect2(PAGE.end - Vector2(4, 16), Vector2(4, 16)), WOOD_DARK)
	var mid_x: float = PAGE.position.x + PAGE.size.x * 0.5
	## Title, subtitle, rule.
	_line(_title_font, title_text(), Vector2(PAGE.position.x + 8.0 + 76.0, 46), 152.0, 25, INK)
	_line(_sub_font, COPY.text("will.ledger.sub", "Since the last run"), Vector2(mid_x, 72), PAGE.size.x - 24.0, 15, INK_SOFT)
	_block(Rect2(40, 86, PAGE.size.x - 48, 2), INK_SOFT)
	_block(Rect2(mid_x - 4, 84, 8, 6), INK_SOFT)
	## Three rows.
	var rows: Array = row_texts()
	for i in 3:
		var r := Rect2(ROW_X, float(ROW_Y[i]), ROW_W, ROW_H)
		var hot: bool = i == 0 and (_waiting_now() or int(_facts.get("gain", 0)) > 0)
		_block(r, GOLD if hot else PLATE_EDGE)
		_block(r.grow(-2.0), GOLD_HOT.lerp(PAPER_LIT, 0.45) if hot else PLATE)
		_block(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 4)), PAPER_LIT)
		_block(Rect2(r.position + Vector2(2, r.size.y - 6), Vector2(r.size.x - 4, 4)), PAPER_SHADE if not hot else GOLD)
		var text_w: float = r.size.x - 20.0
		var text_mid := Vector2(r.position.x + 10.0, r.get_center().y)
		if i == 0 and int(_facts.get("fresh", 0)) > 0:
			## How many opened cards are still untried, on a small wax-red badge.
			var n: String = str(int(_facts.get("fresh", 0)))
			var bw: float = 28.0 if n.length() < 2 else 36.0
			var badge := Rect2(r.end.x - bw - 6.0, r.get_center().y - 14.0, bw, 28.0)
			_block(badge, Color("7a1d16"))
			_block(badge.grow(-2.0), Color("b5362a"))
			_line(_row_font, n, badge.get_center(), bw - 6.0, 17, PAPER_LIT)
			text_w -= bw + 4.0
		_line(_row_font, str(rows[i]), text_mid, text_w, 17, INK, false)
	## Slice 8: the way to the next unlock, as a row of wax seals pressed into the page.
	## Each seal fills with gold as the Will fills toward the next unlock (`share`, 0 to 1).
	_draw_seal_row(clampf(float(_facts.get("share", 0.0)), 0.0, 1.0), bool(_facts.get("done", false)))
	## Red wax seal on the upper right of the page, over the frame's corner.
	if _seal_tex != null:
		draw_texture_rect(_seal_tex, Rect2(BODY.x - 50, -14, 56, 56), false)
	else:
		_block(Rect2(BODY.x - 52, 4, 40, 40), Color("b5362a"))
	## "New progress": a small gold tag pinned to the top left corner.
	if _news:
		var bob: float = 0.0 if _rm() else roundf(sin(_clock * 3.2) * 3.0)
		var t := Rect2(TAG.position + Vector2(0, bob), TAG.size)
		_block(t.grow(2.0), WOOD_DARK)
		_block(t, GOLD_HOT)
		_block(Rect2(t.position + Vector2(0, t.size.y - 6), Vector2(t.size.x, 6)), GOLD)
		_block(Rect2(t.position + Vector2(8, 10), Vector2(8, 8)), Color("b5362a"))
		_line(_row_font, tag_text(), Vector2(t.position.x + 24.0, t.get_center().y - 1.0), t.size.x - 32.0, 17, INK, false)
