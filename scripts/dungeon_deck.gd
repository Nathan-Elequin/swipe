extends Control
## Dungeon Deck: the campaign monster deck beside the wheel.
## Batch 5 Visual Picker Option B: tactile stacked card shoe + glowing crimson wax-seal
## remaining-cards counter anchored on top. Pixel's card art is 32x44 native, shipped 4x;
## drawn at exactly 3x here. Wheel layout is never owned by this node.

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
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const BACK := Color("1a1410")
const RIM := Color("c4a574")
const GOLD := Color("e8c36a")
const INK := Color("f0e6d8")
const WARN := Color("e07040")
const EMPTY := Color("8b1e1e")
const OUTLINE := Color("100e0c")
const WAX_SEAL_PATH := "res://assets/dungeon/home/overlays/wax_seal.png"
## Glowing crimson wax for the remaining-cards seal (Batch 5 Option B).
const WAX_CRIMSON := Color("9a1a1a")
const WAX_CRIMSON_HOT := Color("e04040")
const WAX_CRIMSON_GLOW := Color("c41e1e")

const NATIVE := Vector2i(32, 44)
const PX := 3                                   # screen px per native px
const CARD := Vector2(96, 132)                  # NATIVE * PX
## Top card of the shoe. Wax seal stamps on the side/corner (Batch 5 Option B proportions).
const CARD_POS := Vector2(8, 18)
## Visible shoe thickness: thicker stacked silhouette so the shoe reads at a glance.
## Footprint still fits 168×196 clear of the wheel / Endless plaque / Pick-2.
const STACK_STEP := Vector2(12, 12)
## Locked combat footprint (main.gd pins this size every layout).
const FOOTPRINT := Vector2(168, 196)
# Native-pixel rects on card_front.png (see design/visual/sizes/new-content-batch12-deck.sizes.json).
const WINDOW_N := Rect2i(7, 7, 18, 17)          # monster window interior
const LOWER_N := Rect2i(5, 28, 22, 11)          # plain lower third: name + Minion/Elite/Boss plate
## Callout-matched card chrome — copper-brown Minion, silver/steel-blue Elite, glowing crimson Boss.
const CARD_FILL := [Color("2a1610"), Color("0e1830"), Color("2a0c0c")]
const CARD_RIM := [Color("c08050"), Color("3A6EA5"), Color("C41E1E")]
const CARD_AURA := [
	Color(0.545, 0.412, 0.078, 0.25),
	Color(0.227, 0.431, 0.647, 0.55),
	Color(0.769, 0.118, 0.118, 0.85),
]
## Rank plate under the name (same callout language).
const PLATE_FILL := [Color("24160e"), Color("0e1830"), Color("2a0c0c")]
const PLATE_RIM := [Color("c08050"), Color("c5cdd8"), Color("C41E1E")]
const PLATE_AURA := [
	Color(0.545, 0.412, 0.078, 0.0),
	Color(0.227, 0.431, 0.647, 0.55),
	Color(0.769, 0.118, 0.118, 0.85),
]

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
var _wax_seal: Texture2D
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
	clip_contents = false
	custom_minimum_size = FOOTPRINT
	size = FOOTPRINT
	## Above combat log (7) and outer chrome; stays clear of the right callout (14+).
	z_index = 16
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
	_wax_seal = _crimson_wax_seal()
	texture_filter = TEXTURE_FILTER_NEAREST
	_shimmer_mat = RANK_SHIMMER.make_mat(1, 2, FOOTPRINT)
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


## Red wax seal recolored to a hotter crimson so the remaining-cards badge reads as glowing wax.
func _crimson_wax_seal() -> Texture2D:
	if not ResourceLoader.exists(WAX_SEAL_PATH):
		return null
	var src: Texture2D = load(WAX_SEAL_PATH) as Texture2D
	if src == null:
		return null
	var img: Image = src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var p: Color = img.get_pixel(x, y)
			if p.a <= 0.0:
				continue
			if p.s > 0.28:
				var lit: float = clampf(p.v * 1.2, 0.0, 1.0)
				var wax: Color = WAX_CRIMSON.lerp(WAX_CRIMSON_HOT, minf(1.0, lit * 1.15))
				wax = wax.lerp(Color("fff0e8"), maxf(0.0, lit - 0.78) * 1.6)
				img.set_pixel(x, y, Color(wax.r, wax.g, wax.b, p.a))
	return ImageTexture.create_from_image(img)


## Wax-seal remaining-cards badge: stamped on the side/corner of the shoe. Pops + gleam on tick-down.
const BADGE_R := 18.0
var _badge_pop: float = 0.0
var _badge_spin: float = 0.0
var _badge_gleam: float = 0.0


func _badge_center() -> Vector2:
	## Side/corner stamp on the shoe stack (not perched thinly on the top edge).
	## Sits on the right face of the top card so the stacked silhouette stays clear.
	return Vector2(
		CARD_POS.x + CARD.x - 2.0,
		CARD_POS.y + CARD.y * 0.42
	)


func count_global_rect() -> Rect2:
	var c: Vector2 = _badge_center()
	var local := Rect2(c - Vector2(BADGE_R, BADGE_R) - Vector2(4, 4), Vector2(BADGE_R, BADGE_R) * 2.0 + Vector2(8, 8))
	return Rect2(global_position + local.position, local.size)


func face_global_rect() -> Rect2:
	return Rect2(global_position + CARD_POS, CARD)


## How many under-cards are drawn for a given remaining under-count (top card separate).
## Thicker shoe when many remain; visibly thinner as the deck nears the Boss.
static func depth_for(under: int) -> int:
	if under >= 7:
		return 4
	if under >= 5:
		return 3
	if under >= 3:
		return 2
	if under >= 1:
		return 1
	return 0


## Visible stack thickness in local px (for selftests / layout audits).
func stack_thickness_px() -> float:
	if count <= 0:
		return 0.0
	var under: int = _depth_hold if _depth_hold >= 0 else depth_for(count - 1)
	return float(under) * STACK_STEP.y


## Callout-matched rim color for the top face (Minion copper / Elite steel-blue / Boss crimson).
func card_rim_for_tier(tier: int) -> Color:
	var ti: int = clampi(tier, 1, 3) - 1
	return CARD_RIM[ti]


func set_count(n: int) -> void:
	var next: int = maxi(0, n)
	if next != count:
		if next < count:
			_pulse_wax_tick()
		else:
			_badge_pop = 1.0
	count = next
	if count <= 0:
		_face_up = false
		_awaiting_face = false
		_depth_hold = -1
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


## Crisp wax-seal tick-down: expanding pop-ring + scale pulse + gleam.
func _pulse_wax_tick() -> void:
	_badge_pop = 1.0
	_badge_gleam = 1.0
	set_process(true)


func _consume_one() -> void:
	_depth_hold = depth_for(count - 1)
	count = maxi(0, count - 1)
	_pulse_wax_tick()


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
	_consume_one()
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
	_consume_one()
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
## Reduce Motion: snap (or a brief fade) — no flight across the board. Item still lands;
## awaits still complete.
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
	_consume_one()
	_face_up = false
	_slide_t = 0.0
	set_process(true)
	var still: bool = JUICE.reduce_motion_on(self)
	if still:
		## Snap to the seat — no cubic flight. One frame so redraw + awaiters settle.
		_slide_t = 1.0
		queue_redraw()
		if is_inside_tree():
			await get_tree().process_frame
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
		return
	# Deck pile compresses 2px on each deal.
	var pile := create_tween()
	pile.tween_property(self, "scale", Vector2(1.0, 0.96), 0.05)
	pile.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := _begin_motion()
	tw.tween_property(self, "_slide_t", 1.0, maxf(0.18, dur)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await AwaitUtil.bound_tween(self, tw)
	# Landing squash + card_land puff at destination.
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
	if _badge_gleam > 0.0:
		_badge_gleam = maxf(0.0, _badge_gleam - delta * 2.4)
	if show_count and count > 0:
		_badge_spin = fmod(_badge_spin + delta * 0.9, TAU)
	if _animating() or warn or _padlock_telegraph or _badge_pop > 0.0 or _badge_gleam > 0.0 or (show_count and count > 0):
		queue_redraw()
	if warn:
		_warn_t += delta * 5.0
	else:
		_warn_t = 0.0
	if _padlock_telegraph:
		_padlock_t += delta * 7.0
	else:
		_padlock_t = 0.0
		if not _animating() and peek_name == "" and not warn and _badge_pop <= 0.0 and _badge_gleam <= 0.0 and not (show_count and count > 0 and is_visible_in_tree()):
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
	## Batch 5 Option B: wax-seal count on top of the shoe (no loot bags; no reroll icon).
	if not show_count:
		return
	_draw_count_badge()


func _draw_count_badge() -> void:
	var font: Font = GAME_FONTS.body_extra()
	if font == null:
		font = GAME_FONTS.body_bold()
	if font == null:
		font = ThemeDB.fallback_font
	var lab := str(count)
	var ink: Color = Color("fff4e8")
	if count <= 0:
		ink = Color("f0b0b0")
	elif count <= 2:
		ink = Color("ffe0c0")
	var c: Vector2 = _badge_center()
	var pop: float = _badge_pop * _badge_pop
	var warn_breath: float = (0.5 + 0.5 * sin(_warn_t)) if (count > 0 and count <= 2) else 0.0
	var r: float = BADGE_R * (1.0 + 0.38 * pop + 0.07 * warn_breath)
	## Soft crimson glow halo under the seal.
	var glow_a: float = 0.35 + 0.45 * pop + 0.25 * _badge_gleam + 0.1 * warn_breath
	draw_circle(c + Vector2(1.5, 2.5), r + 3.0, Color(0, 0, 0, 0.45))
	draw_circle(c, r + 5.0, Color(WAX_CRIMSON_GLOW.r, WAX_CRIMSON_GLOW.g, WAX_CRIMSON_GLOW.b, glow_a * 0.35))
	draw_circle(c, r + 2.0, Color(WAX_CRIMSON_HOT.r, WAX_CRIMSON_HOT.g, WAX_CRIMSON_HOT.b, glow_a * 0.45))
	if _wax_seal != null:
		var side: float = r * 2.15
		var seal_r := Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side))
		draw_texture_rect(_wax_seal, seal_r, false)
	else:
		draw_circle(c, r, WAX_CRIMSON)
		draw_circle(c, r - 3.0, Color(WAX_CRIMSON_HOT.r * 0.55, WAX_CRIMSON_HOT.g * 0.2, WAX_CRIMSON_HOT.b * 0.2, 1.0))
		draw_arc(c, r - 1.5, 0.0, TAU, 40, WAX_CRIMSON_HOT, 2.5, true)
	## Expanding pop-ring on tick-down.
	if pop > 0.01:
		var ring_r: float = r + 3.0 + 14.0 * (1.0 - _badge_pop)
		draw_arc(c, ring_r, 0.0, TAU, 48, Color(WAX_CRIMSON_HOT.r, WAX_CRIMSON_HOT.g, WAX_CRIMSON_HOT.b, pop * 0.9), 2.4, true)
		draw_arc(c, ring_r + 5.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.7, pop * 0.45), 1.6, true)
	## Gleam sweep across the seal when the count ticks down.
	if count > 0 or _badge_gleam > 0.05:
		var gleam_a: float = 0.55 + 0.45 * _badge_gleam
		draw_arc(c, r - 2.0, _badge_spin, _badge_spin + 0.85, 14, Color(1.0, 0.95, 0.88, gleam_a), 2.4, true)
	var fs: int = 20 if lab.length() < 2 else 17
	var tsz: Vector2 = font.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := Vector2(c.x - tsz.x * 0.5, c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5).round()
	draw_string_outline(font, p, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
	draw_string(font, p, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _tick_shimmer() -> void:
	if _shimmer_mat == null:
		return
	var t: int = peek_tier if peek_tier > 0 else 1
	RANK_SHIMMER.apply(_shimmer_mat, t, 2, 0.0, 0.0, _shimmer_clock, size if size.x > 8.0 else FOOTPRINT)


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
		## Soft drop shadow so under-cards separate from dark brick (Dec 25 shoe read).
		draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35 * tint.a), true)
		if _back != null:
			draw_texture_rect(_back, r, false, tint)
		else:
			draw_rect(r, BACK * tint, true)
			draw_rect(r, RIM * tint, false, 2.0)
			if art_tex != null:
				draw_texture_rect(art_tex, Rect2(r.position + (r.size - Vector2(32, 32)) * 0.5, Vector2(32, 32)), false, tint)
		## Bright brass lip on the peeking edges so the stacked shoe reads at a glance.
		var lip := Color(RIM.r, RIM.g, RIM.b, 0.85 * tint.a)
		draw_rect(r, lip, false, 2.5)
		draw_line(r.position, r.position + Vector2(r.size.x, 0), Color(1, 0.92, 0.75, 0.55 * tint.a), 1.5, true)
		return
	## Face-up: base art, then callout-matched fill wash + glowing rim so rank reads on the shoe.
	if _front != null:
		draw_texture_rect(_front, r, false, tint)
	else:
		draw_rect(r, Color("3a2e22") * tint, true)
		draw_rect(r, RIM * tint, false, 2.0)
	if tier > 0:
		_draw_rank_chrome(r, tier, tint)
	if tex != null:
		var win := Rect2(pos + Vector2(WINDOW_N.position * PX), Vector2(WINDOW_N.size * PX))
		var ts: Vector2 = tex.get_size()
		var k: float = minf(win.size.x / maxf(ts.x, 1.0), win.size.y / maxf(ts.y, 1.0))
		var ds: Vector2 = (ts * k).floor()
		draw_texture_rect(tex, Rect2((win.position + (win.size - ds) * 0.5).round(), ds), false, tint)
	_draw_lower(Rect2(pos + Vector2(LOWER_N.position * PX), Vector2(LOWER_N.size * PX)), who, tier, tint)


func _draw_rank_chrome(r: Rect2, tier: int, tint: Color) -> void:
	var ti: int = clampi(tier, 1, 3) - 1
	var fill: Color = CARD_FILL[ti] * tint
	fill.a = 0.42 * tint.a
	draw_rect(r.grow(-3.0), fill, true)
	var aura: Color = CARD_AURA[ti] * tint
	if aura.a > 0.05:
		draw_rect(r.grow(3.0), Color(aura.r, aura.g, aura.b, aura.a * 0.28), true)
		draw_rect(r.grow(1.5), Color(aura.r, aura.g, aura.b, aura.a * 0.7), false, 2.5)
	var rim: Color = CARD_RIM[ti] * tint
	draw_rect(r, rim, false, 3.0)
	draw_rect(r.grow(-2.0), Color(rim.r, rim.g, rim.b, 0.55 * tint.a), false, 1.5)


func _draw_lower(box: Rect2, who: String, tier: int, tint: Color) -> void:
	## Monster titles: Crimson Pro Bold only. Rank plate / UI numerals stay Nunito.
	var title_font: Font = GAME_FONTS.card_title()
	if title_font == null:
		title_font = ThemeDB.fallback_font
	var ui_font: Font = GAME_FONTS.body_bold()
	if ui_font == null:
		ui_font = ThemeDB.fallback_font
	if who != "":
		var wfs := 13
		var wsz: Vector2 = title_font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs)
		while wsz.x > box.size.x - 2.0 and wfs > 9:
			wfs -= 1
			wsz = title_font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs)
		var top_h: float = box.size.y if tier <= 0 else box.size.y * 0.5
		var wp := Vector2(box.position.x + (box.size.x - wsz.x) * 0.5, box.position.y + (top_h + title_font.get_ascent(wfs) - title_font.get_descent(wfs)) * 0.5).round()
		draw_string(title_font, wp + Vector2(1, 1), who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs, OUTLINE * tint)
		draw_string(title_font, wp, who, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs, INK * tint)
	if tier <= 0:
		return
	var ti: int = clampi(tier, 1, 3) - 1
	var word: String = PLAYER_COPY.monster_rank_name(tier)
	var pfs := 10
	var psz: Vector2 = ui_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs)
	var pw: float = minf(box.size.x, float(ceili((psz.x + 10.0) / PX)) * PX)
	var ph: float = 15.0
	var plate := Rect2((Vector2(box.position.x + (box.size.x - pw) * 0.5, box.end.y - ph - 1.0)).round(), Vector2(pw, ph))
	## Boss crimson aura + dark glowing border; elite silver/blue; bronze stays matte.
	var aura: Color = PLATE_AURA[ti] * tint
	if aura.a > 0.05:
		draw_rect(plate.grow(3.0), Color(aura.r, aura.g, aura.b, aura.a * 0.35), true)
		draw_rect(plate.grow(1.5), Color(aura.r, aura.g, aura.b, aura.a * 0.7), false, 2.0)
	draw_rect(plate, OUTLINE * tint, true)
	draw_rect(plate.grow(-1.0), PLATE_RIM[ti] * tint, true)
	draw_rect(plate.grow(-2.0), PLATE_FILL[ti] * tint, true)
	var tp := Vector2(plate.position.x + (pw - psz.x) * 0.5, plate.position.y + (ph + ui_font.get_ascent(pfs) - ui_font.get_descent(pfs)) * 0.5).round()
	draw_string(ui_font, tp, word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, INK * tint)
