extends Control
## Dungeon Deck: the campaign monster deck beside the wheel.
## A short stack of card backs with the next monster face up on top (face down when the next
## monster is hidden). Pixel's card art is 32x44 native, shipped 4x; drawn at exactly 3x here.

signal draw_finished
signal hovered
signal unhovered
signal edit_wanted

const AwaitUtil := preload("res://scripts/await_util.gd")
const PLAYTEST_FLAG := preload("res://scripts/playtest_flag.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const RANK_SHIMMER := preload("res://scripts/rank_shimmer.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const BACK := Color("1a1410")
const RIM := Color("c4a574")
const GOLD := Color("e8c36a")
const INK := Color("f0e6d8")
const WARN := Color("e07040")
const EMPTY := Color("8b1e1e")
const OUTLINE := Color("100e0c")

const NATIVE := Vector2i(32, 44)
const PX := 3                                   # screen px per native px
const CARD := Vector2(96, 132)                  # NATIVE * PX
const CARD_POS := Vector2(4, 8)                 # top card, top-left (local)
const STACK_STEP := Vector2(3, 3)               # 1 native px down-right per card underneath
# Native-pixel rects on card_front.png (see design/visual/sizes/new-content-batch12-deck.sizes.json).
const WINDOW_N := Rect2i(7, 7, 18, 17)          # monster window interior
const LOWER_N := Rect2i(5, 28, 22, 11)          # plain lower third: name + Minion/Elite/Boss plate
## Wave 2 Batch C-2: match monster tier callouts — bronze/silver/boss fills + glowing rims.
const PLATE_FILL := [Color("24160e"), Color("0e1830"), Color("2a0c0c")]
const PLATE_RIM := preload("res://scripts/ui/rank_colors.gd").METALS
const PLATE_AURA := [Color(0.545, 0.412, 0.078, 0.0), Color(0.227, 0.431, 0.647, 0.55), Color(0.769, 0.118, 0.118, 0.85)]

const SLIDE_S := 0.25
const FLIP_HALF_S := 0.08
const RIFFLE_S := 0.4

var count: int = 0
var art_tex: Texture2D
var peek_tex: Texture2D
var peek_name: String = ""
var peek_tier: int = 0
var shroud_top: bool = false
## Global point the drawn card slides toward (e.g. the wheel slot it lands in). INF = slide left.
var entry_global: Vector2 = Vector2.INF
## Item opening-deal stack: no loot bags, no auto face-up after shuffle.
var show_bags: bool = true
var show_count: bool = true
var auto_flip: bool = true
var interactive: bool = true

var _busy: bool = false
var _deal_full: bool = false
var _back: Texture2D
var _front: Texture2D
var _slot: Texture2D
var _sack: Texture2D
var _warn_t: float = 0.0

var _face_up: bool = false
var _awaiting_face: bool = false
var _flip_sx: float = 1.0
var _flip_sy: float = 1.0
var _flipping: bool = false
var _depth_hold: int = -1
var _slide_t: float = 0.0
var _out: Dictionary = {}
var _riffle_t: float = -1.0
var _deal_dest_size: Vector2 = Vector2.ZERO
var _motion: Tween
var _shimmer_mat: ShaderMaterial
var _shimmer_clock: float = 0.0
var _shroud_tex: Texture2D
## Padlock hover telegraph — pulse the top-deck card so the defeat target reads.
var _padlock_telegraph: bool = false
var _padlock_t: float = 0.0


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(148, 168)
	z_index = 8
	mouse_entered.connect(_on_in)
	mouse_exited.connect(_on_out)
	gui_input.connect(_on_gui)
	if ResourceLoader.exists("res://assets/dungeon/home/loot_sack_dropped.png"):
		_sack = load("res://assets/dungeon/home/loot_sack_dropped.png")
	_back = _at_3x("res://assets/ui/deck/playing_card.png")
	_front = _at_3x("res://assets/ui/deck/card_front.png")
	_slot = _at_3x("res://assets/ui/deck/card_slot_empty.png")
	if ResourceLoader.exists("res://assets/ui/deck_shroud.png"):
		_shroud_tex = load("res://assets/ui/deck_shroud.png") as Texture2D
	texture_filter = TEXTURE_FILTER_NEAREST
	_shimmer_mat = RANK_SHIMMER.make_mat(1, 2, Vector2(148, 168))
	material = _shimmer_mat


## Shipped PNGs are 4x. Nearest-sample down to native, then up to exactly 3x, so every
## native pixel is a clean 3x3 block instead of the 4x->3x drop-a-column look.
func _at_3x(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	img.resize(NATIVE.x, NATIVE.y, Image.INTERPOLATE_NEAREST)
	img.resize(NATIVE.x * PX, NATIVE.y * PX, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


## The monsters-left count is a round badge under the deck (Wave 1), not plain text. It
## pops when the number changes and its ring slowly turns; at 2 or fewer it warms up.
const BADGE_R := 17.0
var _badge_pop: float = 0.0
var _badge_spin: float = 0.0


func _badge_center() -> Vector2:
	return Vector2(55.0, size.y - BADGE_R - 2.0)


func count_global_rect() -> Rect2:
	var c: Vector2 = _badge_center()
	var local := Rect2(c - Vector2(BADGE_R, BADGE_R) - Vector2(4, 4), Vector2(BADGE_R, BADGE_R) * 2.0 + Vector2(8, 8))
	return Rect2(global_position + local.position, local.size)


func face_global_rect() -> Rect2:
	return Rect2(global_position + CARD_POS, CARD)


func set_count(n: int) -> void:
	if maxi(0, n) != count:
		_badge_pop = 1.0
	count = maxi(0, n)
	if count <= 0:
		_face_up = false
		_awaiting_face = false
	_sync_mouse()
	set_process(true)
	queue_redraw()


## who == "" means no next monster to show (deck empty, or the mode hides it): top stays face down.
func set_shroud_top(on: bool) -> void:
	shroud_top = on
	queue_redraw()


func set_peek(tex: Texture2D, who: String, tier: int = -1) -> void:
	peek_tex = tex
	peek_name = who.strip_edges()
	if tier >= 0:
		peek_tier = tier
	_sync_mouse()
	if not _busy and not _flipping:
		if peek_name == "" or count <= 0:
			_face_up = false
			_awaiting_face = false
			_depth_hold = -1
		elif _awaiting_face:
			_awaiting_face = false
			if auto_flip:
				_flip_up()
			else:
				_face_up = false
		elif not _face_up:
			_face_up = auto_flip
	if peek_name != "":
		set_process(true)
	_tick_shimmer()
	queue_redraw()


func set_peek_tier(tier: int) -> void:
	peek_tier = tier
	_tick_shimmer()
	queue_redraw()


func set_padlock_telegraph(on: bool) -> void:
	_padlock_telegraph = on
	if on:
		set_process(true)
	queue_redraw()


func _sync_mouse() -> void:
	var on: bool = interactive and count > 0 and peek_name != ""
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW


func _on_in() -> void:
	if count <= 0 or peek_name == "":
		return
	hovered.emit()


func _on_out() -> void:
	unhovered.emit()


func _on_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if (OS.has_feature("editor") or PLAYTEST_FLAG.on()) and peek_name != "":
			edit_wanted.emit()
		accept_event()


func is_busy() -> bool:
	return _busy


static func depth_for(under: int) -> int:
	if under > 6:
		return 3
	if under >= 3:
		return 2
	if under >= 1:
		return 1
	return 0


## Run start: ~0.4s riffle of backs, then the top card flips face up (if the next monster is shown).
func play_shuffle(dur: float = RIFFLE_S) -> void:
	_busy = true
	_face_up = false
	_riffle_t = 0.0
	set_process(true)
	var tw := _begin_motion()
	tw.tween_property(self, "_riffle_t", 1.0, maxf(0.12, dur)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await AwaitUtil.bound_tween(self, tw)
	_riffle_t = -1.0
	_busy = false
	if auto_flip and count > 0 and peek_name != "":
		await _flip_up()
	elif count > 0:
		_awaiting_face = true
	queue_redraw()


## A monster leaves the deck: the top card slides toward the entry point and fades (0.25s, ease out).
## The next card flips face up once main hands over its peek (set_peek), and depth updates after.
func play_draw() -> void:
	if count <= 0:
		return
	_busy = true
	_out = {"face": _face_up and peek_name != "", "tex": peek_tex, "name": peek_name, "tier": peek_tier}
	_depth_hold = depth_for(count - 1)
	count = maxi(0, count - 1)
	_face_up = false
	_slide_t = 0.0
	set_process(true)
	var tw := _begin_motion()
	tw.tween_property(self, "_slide_t", 1.0, SLIDE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await AwaitUtil.bound_tween(self, tw)
	_out = {}
	_slide_t = 0.0
	_busy = false
	if count > 0:
		_awaiting_face = true
	else:
		_depth_hold = -1
	queue_redraw()
	draw_finished.emit()


## Deck-draw FX path: consume the top card without the old slide. Count drops now; next face waits for fx_flip_next.
func fx_begin_draw() -> void:
	if count <= 0:
		return
	_busy = true
	_depth_hold = depth_for(count - 1)
	count = maxi(0, count - 1)
	_face_up = false
	_out = {}
	_slide_t = 0.0
	_awaiting_face = false
	set_process(true)
	queue_redraw()


## Deck-draw FX path: flip the new top face-up (or leave face-down when shrouded / empty peek).
func fx_flip_next() -> void:
	if count <= 0:
		_busy = false
		_depth_hold = -1
		queue_redraw()
		return
	if shroud_top or peek_name == "" or not auto_flip:
		_face_up = false
		_awaiting_face = peek_name != ""
		_busy = false
		_depth_hold = -1
		queue_redraw()
		return
	_busy = false
	_flip_up()


## Deck-draw FX path: release busy if the beat was halted mid-flight.
func fx_abort() -> void:
	_busy = false
	_out = {}
	_slide_t = 0.0
	_depth_hold = -1
	queue_redraw()


## Tutorial Back/Next restores a staged board. Drop a slide that is still in the air.
func _begin_motion() -> Tween:
	if _motion != null and is_instance_valid(_motion):
		_motion.kill()
	_motion = create_tween()
	return _motion


func halt() -> void:
	if _motion != null and is_instance_valid(_motion):
		_motion.kill()
	_motion = null
	_busy = false
	_deal_full = false
	_deal_dest_size = Vector2.ZERO
	_flipping = false
	_flip_sx = 1.0
	_flip_sy = 1.0
	_depth_hold = -1
	_slide_t = 0.0
	_riffle_t = -1.0
	_out = {}
	_awaiting_face = false
	queue_redraw()


## Face-up toss into a hotbar seat. `dest_size` lets the flying card shrink to that plate.
## PR-A #31: stagger-friendly arc, land squash + card_land puff; pile compresses 2px.
func play_deal_to(target_global: Vector2, dur: float = 0.34, dest_size: Vector2 = Vector2.ZERO) -> void:
	if count <= 0:
		return
	_busy = true
	_deal_full = true
	_deal_dest_size = dest_size
	entry_global = target_global
	_out = {
		"face": peek_name != "",
		"tex": peek_tex,
		"name": peek_name,
		"tier": peek_tier,
	}
	_depth_hold = depth_for(count - 1)
	count = maxi(0, count - 1)
	_face_up = false
	_slide_t = 0.0
	set_process(true)
	# Deck pile compresses 2px on each deal.
	if not JUICE.reduce_motion_on(self):
		var pile := create_tween()
		pile.tween_property(self, "scale", Vector2(1.0, 0.96), 0.05)
		pile.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := _begin_motion()
	tw.tween_property(self, "_slide_t", 1.0, maxf(0.18, dur)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await AwaitUtil.bound_tween(self, tw)
	# Landing squash + card_land puff at destination.
	if not JUICE.reduce_motion_on(self):
		var host: Node = get_tree().current_scene if get_tree() != null else self
		var art = null
		if host != null and "art" in host:
			art = host.get("art")
		JUICE.spawn_dust_puff(host, art, target_global, "card_land")
	_out = {}
	_slide_t = 0.0
	_deal_full = false
	_deal_dest_size = Vector2.ZERO
	_busy = false
	_awaiting_face = count > 0
	if count <= 0:
		_depth_hold = -1
	queue_redraw()
	draw_finished.emit()


func _flip_up() -> void:
	_flipping = true
	_flip_sx = 1.0
	_flip_sy = 1.0
	set_process(true)
	var tw := _begin_motion()
	tw.tween_property(self, "_flip_sx", 0.0, FLIP_HALF_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(_flip_swap)
	tw.tween_property(self, "_flip_sx", 1.0, FLIP_HALF_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_flip_sy", 1.0, FLIP_HALF_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await AwaitUtil.bound_tween(self, tw)
	_flip_sx = 1.0
	_flip_sy = 1.0
	_flipping = false
	_depth_hold = -1
	queue_redraw()


func _flip_swap() -> void:
	_face_up = peek_name != "" and count > 0
	_flip_sy = 1.05


func _animating() -> bool:
	return _busy or _flipping or _riffle_t >= 0.0 or not _out.is_empty()


func _process(delta: float) -> void:
	_shimmer_clock += delta
	_tick_shimmer()
	var warn: bool = count <= 2
	if _badge_pop > 0.0:
		_badge_pop = maxf(0.0, _badge_pop - delta * 3.2)
	if show_count and count > 0:
		_badge_spin = fmod(_badge_spin + delta * 0.9, TAU)
	if _animating() or warn or _padlock_telegraph or _badge_pop > 0.0 or (show_count and count > 0):
		queue_redraw()
	if warn:
		_warn_t += delta * 5.0
	else:
		_warn_t = 0.0
	if _padlock_telegraph:
		_padlock_t += delta * 7.0
	else:
		_padlock_t = 0.0
		if not _animating() and peek_name == "" and not warn and _badge_pop <= 0.0 and not (show_count and count > 0 and is_visible_in_tree()):
			set_process(false)


func _draw() -> void:
	if _riffle_t >= 0.0:
		_draw_riffle(_riffle_t)
	elif count <= 0:
		if _slot != null and show_bags:
			draw_texture_rect(_slot, Rect2(CARD_POS, CARD), false, Color(1, 1, 1, 0.38))
	else:
		var depth: int = _depth_hold if _depth_hold >= 0 else depth_for(count - 1)
		for k in range(depth, 0, -1):
			_draw_card(CARD_POS + STACK_STEP * float(k), false)
		var c := CARD_POS + CARD * 0.5
		draw_set_transform(c, 0.0, Vector2(_flip_sx, _flip_sy))
		var show_face: bool = _face_up and peek_name != ""
		_draw_card(-CARD * 0.5, show_face, peek_tex, peek_name, peek_tier)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if shroud_top and count > 0:
			if _shroud_tex != null:
				draw_texture_rect(_shroud_tex, Rect2(CARD_POS, CARD), false)
			else:
				draw_rect(Rect2(CARD_POS, CARD), Color(0.03, 0.02, 0.05, 0.96))
		if _padlock_telegraph and count > 0:
			var pulse: float = 0.55 + 0.45 * (0.5 + 0.5 * sin(_padlock_t))
			var rim := Color(GOLD.r, GOLD.g, GOLD.b, pulse)
			draw_rect(Rect2(CARD_POS, CARD).grow(3.0), rim, false, 3.0)
	if not _out.is_empty():
		var a: float = 1.0 if _deal_full else (1.0 - _slide_t)
		var off: Vector2 = _slide_offset().round()
		var sc: float = 1.0
		if _deal_full and _deal_dest_size.x > 8.0:
			sc = lerpf(1.0, clampf(_deal_dest_size.x / CARD.x, 0.55, 1.2), _slide_t)
		var origin := CARD_POS + CARD * 0.5 + off
		draw_set_transform(origin, 0.0, Vector2(sc, sc))
		_draw_card(-CARD * 0.5, bool(_out.get("face", false)), _out.get("tex"), str(_out.get("name", "")), int(_out.get("tier", 0)), Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	## Wave 1: no loot bags beside the deck; the count badge says how many are left.
	if not show_count:
		return
	_draw_count_badge()


func _draw_count_badge() -> void:
	var font: Font = ThemeDB.fallback_font
	var lab := str(count)
	var ink: Color = GOLD
	if count <= 0:
		ink = EMPTY
	elif count <= 2:
		ink = WARN
	var c: Vector2 = _badge_center()
	var pop: float = _badge_pop * _badge_pop
	var warn_breath: float = (0.5 + 0.5 * sin(_warn_t)) if (count > 0 and count <= 2) else 0.0
	var r: float = BADGE_R * (1.0 + 0.32 * pop + 0.06 * warn_breath)
	draw_circle(c + Vector2(1.5, 2.5), r, Color(0, 0, 0, 0.5))
	draw_circle(c, r, Color("1a1410"))
	draw_circle(c, r - 3.0, Color(ink.r * 0.28, ink.g * 0.22, ink.b * 0.16, 1.0))
	draw_arc(c, r - 1.5, 0.0, TAU, 40, ink, 2.5, true)
	if count > 0:
		## A short bright sweep turns around the ring so the badge reads as alive.
		draw_arc(c, r - 1.5, _badge_spin, _badge_spin + 0.9, 12, Color(1, 0.97, 0.85, 0.85), 2.5, true)
	if pop > 0.01:
		draw_arc(c, r + 4.0 + 8.0 * (1.0 - _badge_pop), 0.0, TAU, 40, Color(ink.r, ink.g, ink.b, pop * 0.8), 2.0, true)
	var fs: int = 20 if lab.length() < 2 else 17
	var tsz: Vector2 = font.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := Vector2(c.x - tsz.x * 0.5, c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5).round()
	draw_string_outline(font, p, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
	draw_string(font, p, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink.lightened(0.15))


func _tick_shimmer() -> void:
	if _shimmer_mat == null:
		return
	var t: int = peek_tier if peek_tier > 0 else 1
	RANK_SHIMMER.apply(_shimmer_mat, t, 2, 0.0, 0.0, _shimmer_clock, size if size.x > 8.0 else Vector2(148, 168))


func _slide_target() -> Vector2:
	var dir := Vector2(-150.0, 12.0)
	if entry_global.is_finite():
		var to: Vector2 = get_global_transform().affine_inverse() * entry_global - (CARD_POS + CARD * 0.5)
		if _deal_full:
			return to
		dir = to * 0.7
		if dir.length() > 180.0:
			dir = dir.normalized() * 180.0
	return dir


func _slide_offset() -> Vector2:
	var dest: Vector2 = _slide_target()
	var along: Vector2 = dest * _slide_t
	if _deal_full:
		var lift: float = sin(_slide_t * PI) * minf(40.0, dest.length() * 0.18)
		along += Vector2(0.0, -lift)
	return along


func _draw_riffle(t: float) -> void:
	# Two half-stacks ease apart, interleave, and square back up into one pile.
	var wave: float = sin(t * PI)
	var spread: float = wave * 14.0
	var lift: float = wave * 8.0
	var cards: int = clampi(count, 2, 6)
	for i in cards:
		var left: bool = i % 2 == 0
		var stagger: float = float(i) / float(maxi(cards - 1, 1))
		var drop: float = clampf((t - stagger * 0.22) / 0.78, 0.0, 1.0)
		drop = drop * drop * (3.0 - 2.0 * drop)
		var dx: float = (-spread if left else spread) * (1.0 - drop * 0.55)
		var dy: float = -lift * (1.0 - drop) - float(i) * 0.6
		var c := CARD_POS + CARD * 0.5 + Vector2(dx, dy)
		var rot: float = (-0.05 if left else 0.05) * wave * (1.0 - drop * 0.4)
		draw_set_transform(c, rot, Vector2.ONE)
		_draw_card(-CARD * 0.5, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_card(pos: Vector2, face: bool, tex: Texture2D = null, who: String = "", tier: int = 0, tint: Color = Color.WHITE) -> void:
	var r := Rect2(pos, CARD)
	if not face:
		if _back != null:
			draw_texture_rect(_back, r, false, tint)
		else:
			draw_rect(r, BACK * tint, true)
			draw_rect(r, RIM * tint, false, 2.0)
			if art_tex != null:
				draw_texture_rect(art_tex, Rect2(r.position + (r.size - Vector2(32, 32)) * 0.5, Vector2(32, 32)), false, tint)
		return
	if _front != null:
		draw_texture_rect(_front, r, false, tint)
	else:
		draw_rect(r, Color("3a2e22") * tint, true)
		draw_rect(r, RIM * tint, false, 2.0)
	if tex != null:
		var win := Rect2(pos + Vector2(WINDOW_N.position * PX), Vector2(WINDOW_N.size * PX))
		var ts: Vector2 = tex.get_size()
		var k: float = minf(win.size.x / maxf(ts.x, 1.0), win.size.y / maxf(ts.y, 1.0))
		var ds: Vector2 = (ts * k).floor()
		draw_texture_rect(tex, Rect2((win.position + (win.size - ds) * 0.5).round(), ds), false, tint)
	_draw_lower(Rect2(pos + Vector2(LOWER_N.position * PX), Vector2(LOWER_N.size * PX)), who, tier, tint)


func _draw_lower(box: Rect2, who: String, tier: int, tint: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	if who != "":
		var wfs := 13
		var wsz: Vector2 = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs)
		while wsz.x > box.size.x - 2.0 and wfs > 9:
			wfs -= 1
			wsz = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs)
		var top_h: float = box.size.y if tier <= 0 else box.size.y * 0.5
		var wp := Vector2(box.position.x + (box.size.x - wsz.x) * 0.5, box.position.y + (top_h + font.get_ascent(wfs) - font.get_descent(wfs)) * 0.5).round()
		draw_string(font, wp + Vector2(1, 1), who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs, OUTLINE * tint)
		draw_string(font, wp, who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs, INK * tint)
	if tier <= 0:
		return
	var ti: int = clampi(tier, 1, 3) - 1
	var word: String = PLAYER_COPY.monster_rank_name(tier)
	var pfs := 10
	var psz: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs)
	var pw: float = minf(box.size.x, float(ceili((psz.x + 10.0) / PX)) * PX)
	var ph: float = 15.0
	var plate := Rect2((Vector2(box.position.x + (box.size.x - pw) * 0.5, box.end.y - ph - 1.0)).round(), Vector2(pw, ph))
	## Boss red aura + dark glowing border; elite silver/blue; bronze stays matte.
	var aura: Color = PLATE_AURA[ti] * tint
	if aura.a > 0.05:
		draw_rect(plate.grow(3.0), Color(aura.r, aura.g, aura.b, aura.a * 0.35), true)
		draw_rect(plate.grow(1.5), Color(aura.r, aura.g, aura.b, aura.a * 0.7), false, 2.0)
	draw_rect(plate, OUTLINE * tint, true)
	draw_rect(plate.grow(-1.0), PLATE_RIM[ti] * tint, true)
	draw_rect(plate.grow(-2.0), PLATE_FILL[ti] * tint, true)
	var tp := Vector2(plate.position.x + (pw - psz.x) * 0.5, plate.position.y + (ph + font.get_ascent(pfs) - font.get_descent(pfs)) * 0.5).round()
	draw_string(font, tp, word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, INK * tint)

