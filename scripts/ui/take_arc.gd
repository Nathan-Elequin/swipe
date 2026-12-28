extends Button
## H3-B2 cream Take arc under the wheel exterior.
## One click target for end-combat / Take net damage.
## Split ~1/3 | divider | ~2/3. Left = Block shield (always, including 0).
## Right = locked player-copy Take / Safe + damage burst.
##
## Sweep is LEFT → RIGHT in screen space. Godot angles grow counterclockwise
## with +Y down, so the bottom-left is a larger angle than the bottom-right.
## Parameter t=0 is the visual left tip; t=1 is the visual right tip.
##
## Ends are square radial cuts (no oval disk caps).
## Take word stays arced (per-glyph along the curve). Burst + Block icons sit at
## their arc-mid centers upright at native 1× (no fractional scale).
## Outer ink + inner highlight bevel; short engraved ticks at the square corners.
## Take letters: dark ink fill, no dark outline, 1px cream letterpress.
## Burst: crisp 2px Manhattan ink outline (no scaled ink/gold halos).

## Double burst is 56 tall; +2px clearance each side of the mid-band.
const BODY_W := 60.0
## Largest native icon edge we draw at 1× (double burst is 64×56).
const ICON_MAX := 64.0
## Spin button ink / hover / press.
const WORD_INK := Color("1c120c")
const WORD_HOVER := Color("100e0c")
const WORD_PRESS := Color("4a0808")
## Idle Safe on the stone arc — cream fill + dark outline so it does not wash out.
const SAFE_INK := Color("f4ebe0")
const SAFE_LETTERPRESS := Color("100e0c")
## 1px letterpress under each arced glyph (radially outward in local +Y).
const WORD_LETTERPRESS := Color("f0e6d0")
const WORD_FS := 26
## Match ItemFace.make_number (FONT_HOTBAR / OUTLINE / OUTLINE_SIZE).
const NUM_FS := 22
const NUM_OUTLINE := 4
const NUM_FILL := Color("f0e6d8")
const NUM_OUTLINE_COL := Color("100e0c")
const BURST_INK := Color("100e0c")
## Extra outer radius on hover so the rim reads as a thicker / slightly larger band.
const HOVER_GROW := 3.0
## Bevel stroke widths (px). Outer ink sits on the rim; highlight sits just inside.
const BEVEL_INK := 2.5
const BEVEL_HI := 1.6
const SPLIT_T := 0.34
## Bottom-centered sweep (radians). 60% of the prior 1.32 (about 40% narrower)
## so the band sits tighter under the wheel. Half-sweep stays inside the
## move-arrow start (0.88). Selftest allows ~0.74–0.86.
const SWEEP := 0.792
## Gap from gold rim to the inner edge of this arc.
const RIM_GAP_DEFAULT := 10.0
## Content sits on the band midline. Keep at 0 so native icons do not spill.
const CONTENT_OUTWARD := 0.0
## Icons (burst + shield) draw upright; Take word stays arced.
const ICONS_UPRIGHT := true
## Same path as ItemFace.SHIELD — keep as a string so headless selftest can load
## this script without relying on global class_name registration.
const SHIELD_PATH := "res://assets/ui/icons/pips/pip_block_s24_2x.png"
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

var guide_c: Vector2 = Vector2.ZERO
var guide_r: float = 180.0
## Gap from rim to the inner edge of this arc.
var rim_gap: float = RIM_GAP_DEFAULT
var block_n: int = 0
var take_n: int = 0
var take_word: String = "Take"
var show_burst: bool = true
var burst_tex: Texture2D
var burst_pip: String = ""
var block_tex: Texture2D
var word_font: Font
var mystery_take: bool = false
## True when Take would drop Sprout to 0 HP (same math as Scary Mask / Death Ask).
var lethal_warn: bool = false
## Idle Safe on the stone arc: use high-contrast cream lettering.
var safe_contrast: bool = false
## Wastebasket live preview: Block that will be gained if Take confirms (≥1 when picks ≥1).
var block_preview_gain: int = 0
## Slice 7: hover preview when Block would fully soak the facing hit (no state change).
var full_block_preview: bool = false
## A used item still waiting to act (Rubber Vest): its picture rides the top-right
## corner of the Block shield until it resolves. Null = nothing waiting.
var pending_tex: Texture2D
const PENDING_SIDE := 32.0
var _down: bool = false
var _pop_tw: Tween
## Extra outer radius during the land pop. Layout/hit-test ignore this (inner rim stays put).
var _pop_grow: float = 0.0
var _crack_spr: AnimatedSprite2D
var _full_block_spr: AnimatedSprite2D
var _lethal_pulse: float = 0.0
var _preview_pulse: float = 0.0
var _full_block_pulse: float = 0.0


func _ready() -> void:
	text = ""
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("hover", empty)
	add_theme_stylebox_override("pressed", empty)
	add_theme_stylebox_override("focus", empty)
	add_theme_stylebox_override("disabled", empty)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(_set_down.bind(true))
	button_up.connect(_set_down.bind(false))


func _set_down(on: bool) -> void:
	_down = on
	queue_redraw()


func set_guide(c_local: Vector2, radius: float, gap: float = -1.0) -> void:
	guide_c = c_local
	guide_r = radius
	if gap >= 0.0:
		rim_gap = gap
	queue_redraw()


func reset_pop() -> void:
	if _pop_tw != null and is_instance_valid(_pop_tw):
		_pop_tw.kill()
	_pop_tw = null
	_pop_grow = 0.0
	scale = Vector2.ONE
	pivot_offset = Vector2.ZERO
	self_modulate = Color.WHITE
	queue_redraw()


func _set_pop_grow(v: float) -> void:
	_pop_grow = v
	queue_redraw()


## Fade + inflate the outer edge after Spin. Does not scale the Control
## (that was baking a higher seat into layout).
func play_pop() -> void:
	if not is_inside_tree():
		return
	if _pop_tw != null and is_instance_valid(_pop_tw):
		_pop_tw.kill()
	scale = Vector2.ONE
	pivot_offset = Vector2.ZERO
	_pop_grow = -16.0
	self_modulate = Color(1, 1, 1, 0)
	queue_redraw()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	tw.set_parallel(true)
	tw.tween_property(self, "self_modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_pop_grow, -16.0, 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.04)
	_pop_tw = tw


func set_safe_contrast(on: bool) -> void:
	safe_contrast = on
	queue_redraw()


func set_combat(block_amt: int, net_take: int, word: String, burst: Texture2D, pip: String, blk_tex: Texture2D, font: Font, mystery: bool = false, lethal: bool = false) -> void:
	## Live Take clears the Safe high-contrast path unless the word is still Safe.
	if word.strip_edges().to_lower() != "safe":
		safe_contrast = false
	block_n = maxi(block_amt, 0)
	take_n = maxi(net_take, 0)
	take_word = word
	burst_tex = burst
	burst_pip = pip
	block_tex = blk_tex
	word_font = font
	mystery_take = mystery
	lethal_warn = lethal
	show_burst = burst != null and (mystery or net_take >= 0)
	set_process(lethal_warn or block_preview_gain > 0)
	queue_redraw()


## Pin (or with null, remove) the waiting item's picture on the Block shield's corner.
func set_pending_badge(tex: Texture2D) -> void:
	if tex == pending_tex:
		return
	pending_tex = tex
	queue_redraw()


func has_pending_badge() -> bool:
	return pending_tex != null


## Where the waiting item's picture sits, in this control's own space.
func pending_badge_rect(press: Vector2 = Vector2.ZERO) -> Rect2:
	var tex: Texture2D = _block_texture()
	var sz: Vector2 = _icon_draw_size(tex) if tex != null else Vector2(48.0, 48.0)
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * (SPLIT_T * 0.5)
	var at: Vector2 = guide_c + Vector2.from_angle(ang) * _content_radius() + press
	at = Vector2(floor(at.x), floor(at.y))
	var c := at + Vector2(floor(sz.x * 0.5) - 4.0, -floor(sz.y * 0.5) + 2.0)
	return Rect2(c - Vector2(PENDING_SIDE, PENDING_SIDE) * 0.5, Vector2(PENDING_SIDE, PENDING_SIDE))


func pending_badge_global_rect() -> Rect2:
	var r: Rect2 = pending_badge_rect()
	var xf: Transform2D = get_global_transform()
	return Rect2(xf * r.position, r.size * xf.get_scale())


func _draw_pending_badge(press: Vector2) -> void:
	if pending_tex == null:
		return
	var r: Rect2 = pending_badge_rect(press)
	var c: Vector2 = r.position + r.size * 0.5
	## Dark coin with a warm rim so the small picture reads on the cream arc.
	draw_circle(c, r.size.x * 0.5 + 4.0, Color("100e0c"))
	draw_circle(c, r.size.x * 0.5 + 2.5, Color("e8c36a"))
	draw_circle(c, r.size.x * 0.5 + 1.0, Color("2a1d14"))
	draw_texture_rect(pending_tex, r, false)


## Live "+N" over the Block shield while Wastebasket picks are queued (0 clears).
func set_block_preview(gain: int) -> void:
	var next: int = maxi(0, gain)
	if next == block_preview_gain:
		set_process(lethal_warn or block_preview_gain > 0 or full_block_preview)
		return
	block_preview_gain = next
	set_process(lethal_warn or block_preview_gain > 0 or full_block_preview)
	queue_redraw()


## Slice 7 Full-Block hover: shield-shatter highlight on the Block pip. Preview only.
func set_full_block_preview(on: bool) -> void:
	if on == full_block_preview:
		set_process(lethal_warn or block_preview_gain > 0 or full_block_preview)
		return
	full_block_preview = on
	if not on:
		_clear_full_block_spr()
	elif _full_block_spr == null or not is_instance_valid(_full_block_spr):
		_spawn_full_block_spr()
	set_process(lethal_warn or block_preview_gain > 0 or full_block_preview)
	queue_redraw()


func _spawn_full_block_spr() -> void:
	var juice := preload("res://scripts/fx/juice_combat.gd")
	if juice.reduce_motion_on(self):
		return
	var frames: Array = juice.fx_frames(null, "shield_shatter")
	if frames.is_empty():
		frames = juice.fx_frames(null, "hub_shield_crack")
	if frames.is_empty():
		return
	var host: Node = get_tree().current_scene if get_tree() != null else self
	var at: Vector2 = block_pip_global()
	_full_block_spr = FX_ONESHOT.play(host, frames, at + Vector2(-8.0, -8.0), 1.65, 10.0, true, 54)
	if _full_block_spr != null:
		_full_block_spr.centered = true
		_full_block_spr.modulate = Color(0.75, 0.92, 1.0, 0.85)


func _clear_full_block_spr() -> void:
	if _full_block_spr != null and is_instance_valid(_full_block_spr):
		_full_block_spr.queue_free()
	_full_block_spr = null


func _process(delta: float) -> void:
	if not lethal_warn and block_preview_gain <= 0 and not full_block_preview:
		set_process(false)
		return
	if lethal_warn:
		_lethal_pulse = fmod(_lethal_pulse + delta * 3.2, TAU)
	if block_preview_gain > 0:
		_preview_pulse = fmod(_preview_pulse + delta * 2.6, TAU)
	if full_block_preview:
		_full_block_pulse = fmod(_full_block_pulse + delta * 3.0, TAU)
		if _full_block_spr != null and is_instance_valid(_full_block_spr):
			_full_block_spr.global_position = block_pip_global() + Vector2(-8.0, -8.0)
			var a: float = 0.55 + 0.35 * absf(sin(_full_block_pulse))
			_full_block_spr.modulate = Color(0.75, 0.92, 1.0, a)
	queue_redraw()


func inner_radius() -> float:
	return guide_r + rim_gap


func outer_radius() -> float:
	return inner_radius() + BODY_W


## Top of the Take arc in local space (y of the inner edge at bottom).
func top_y_local() -> float:
	return guide_c.y + inner_radius()


## Inner edge of the Take band, toward the wheel, so a beam can stop
## before the word and the damage icon.
func threat_line_end_global() -> Vector2:
	var span: Vector2 = _arc_span()
	var mid_t: float = SPLIT_T + (1.0 - SPLIT_T) * 0.5
	var ang: float = span.x + span.y * mid_t
	var p: Vector2 = guide_c + Vector2.from_angle(ang) * inner_radius()
	return get_global_transform() * p


## Screen point of the Take damage burst (the number on the right third).
func take_burst_global() -> Vector2:
	var mid_t: float = SPLIT_T + (1.0 - SPLIT_T) * 0.5
	var span: Vector2 = _arc_span()
	var mid_ang: float = span.x + span.y * mid_t
	var r: float = maxf(_content_radius(), 1.0)
	var font: Font = word_font if word_font != null else ThemeDB.fallback_font
	var text_w := 0.0
	if font != null and take_word != "":
		text_w = font.get_string_size(take_word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_FS).x
	var icon_w := 0.0
	if show_burst and burst_tex != null:
		icon_w = _icon_draw_size(burst_tex).x
	var total: float = text_w + (6.0 + icon_w if icon_w > 0.0 else 0.0)
	var burst_off: float = total * 0.5 - icon_w * 0.5
	var burst_ang: float = mid_ang - burst_off / r
	if icon_w <= 0.0:
		burst_ang = mid_ang
	var bp: Vector2 = guide_c + Vector2.from_angle(burst_ang) * r
	bp = Vector2(floor(bp.x), floor(bp.y))
	return get_global_transform() * bp


func block_pip_global() -> Vector2:
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * (SPLIT_T * 0.5)
	var mid: Vector2 = guide_c + Vector2.from_angle(ang) * _content_radius()
	mid = Vector2(floor(mid.x), floor(mid.y))
	var xf: Transform2D = get_global_transform()
	return xf * mid


## Block shield draws every combat frame, including block_n == 0.
func should_draw_block() -> bool:
	return _block_texture() != null


## Always 1.0 — icons draw at native size, never a fractional resample.
func icon_draw_scale(_tex: Texture2D) -> float:
	return 1.0


func icons_upright() -> bool:
	return ICONS_UPRIGHT


func arc_global_rect() -> Rect2:
	if guide_r < 8.0:
		return Rect2()
	var pts: PackedVector2Array = _band_outline()
	var mn := Vector2(1.0e9, 1.0e9)
	var mx := Vector2(-1.0e9, -1.0e9)
	var xf: Transform2D = get_global_transform()
	for p in pts:
		var g: Vector2 = xf * p
		mn.x = minf(mn.x, g.x)
		mn.y = minf(mn.y, g.y)
		mx.x = maxf(mx.x, g.x)
		mx.y = maxf(mx.y, g.y)
	if mx.x < mn.x:
		return Rect2()
	## Hover grow + press offset. Square ends — no cap-disc padding.
	return Rect2(mn, mx - mn).grow(HOVER_GROW + 4.0)


func _has_point(point: Vector2) -> bool:
	if guide_r < 8.0:
		return false
	var d: float = point.distance_to(guide_c)
	var inn: float = inner_radius()
	var out: float = outer_radius()
	if d < inn - 2.0 or d > out + HOVER_GROW + 2.0:
		return false
	var ang: float = (point - guide_c).angle()
	var span: Vector2 = _arc_span()
	var a0: float = span.x
	var a1: float = span.x + span.y
	var lo: float = minf(a0, a1)
	var hi: float = maxf(a0, a1)
	if ang < lo - 0.01 or ang > hi + 0.01:
		return false
	return true


func _arc_span() -> Vector2:
	## Start at visual LEFT (larger angle past six-o'clock), sweep toward
	## visual RIGHT (decreasing angle). t=0 left, t=1 right.
	var a0: float = PI * 0.5 + SWEEP * 0.5
	return Vector2(a0, -SWEEP)


## Chord width of the outer rim at the current guide (for layout spacers).
func outer_chord_width() -> float:
	return 2.0 * outer_radius() * sin(SWEEP * 0.5)


func _chord_point(t: float) -> Vector2:
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * clampf(t, 0.0, 1.0)
	var rad: float = (inner_radius() + outer_radius()) * 0.5
	return guide_c + Vector2.from_angle(ang) * rad


func _band_mid_radius() -> float:
	return (inner_radius() + outer_radius()) * 0.5


func _band_outline() -> PackedVector2Array:
	var span: Vector2 = _arc_span()
	var inn: float = inner_radius()
	var out: float = outer_radius()
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var t: float = float(i) / float(n)
		pts.append(guide_c + Vector2.from_angle(span.x + span.y * t) * out)
	for i in n + 1:
		var t: float = 1.0 - float(i) / float(n)
		pts.append(guide_c + Vector2.from_angle(span.x + span.y * t) * inn)
	return pts


## Native 1× size. Never scale by a fraction (ICON_MAX is a fit guard only).
func _icon_draw_size(tex: Texture2D) -> Vector2:
	if tex == null:
		return Vector2.ZERO
	return Vector2(float(tex.get_width()), float(tex.get_height()))


func _fitted_icon_size(tex: Texture2D) -> Vector2:
	## Kept name for callers; always native 1× now.
	return _icon_draw_size(tex)


func _block_texture() -> Texture2D:
	if block_tex != null:
		return block_tex
	if ResourceLoader.exists(SHIELD_PATH):
		return load(SHIELD_PATH) as Texture2D
	return null


func _palette(live: bool, hot: bool) -> Dictionary:
	if not live:
		return {
			"ink": Color("100e0c"),
			"wood": Color("5c564c"),
			"hi": Color("9a9286"),
			"trim": Color("6a6258"),
			"face": Color("8a8274"),
			"shade": Color("6e675c"),
			"lip": Color("4a4640"),
			"deep": Color("3a3834"),
		}
	var face := Color("d9c79c")
	var hi := Color("f0e6d0")
	var shade := Color("b8a47a")
	var trim := Color("b08a3c")
	var wood := Color("7a5232")
	if hot and not _down:
		face = Color("f8f0d0")
		hi = Color("fffaf0")
		shade = Color("e2d09a")
		trim = Color("f0cc5c")
		wood = Color("d49a4c")
	if _down:
		face = face.darkened(0.10)
		hi = face
		trim = trim.darkened(0.08)
		wood = wood.darkened(0.08)
	return {
		"ink": Color("100e0c"),
		"wood": wood,
		"hi": hi,
		"trim": trim,
		"face": face,
		"shade": shade,
		"lip": Color("5a3a22"),
		"deep": Color("3a2416"),
	}


func _draw() -> void:
	if guide_r < 8.0:
		return
	var live: bool = not disabled
	var hot: bool = live and is_hovered()
	var press := Vector2(0, 2) if live and _down else Vector2.ZERO
	var pal: Dictionary = _palette(live, hot)
	## Lethal Take: force a hot crimson palette so the End Combat button is unmistakable.
	if lethal_warn and live:
		pal = _lethal_palette(hot)
	var grow := 0.0
	var rim_extra := 0.0
	if live and hot and not _down:
		grow = HOVER_GROW
		rim_extra = 0.05
	elif live and _down:
		rim_extra = 0.04
	grow += _pop_grow
	if lethal_warn and live:
		grow += 1.5 + 1.5 * absf(sin(_lethal_pulse))
		rim_extra = maxf(rim_extra, 0.06)
	_draw_band(pal, press, grow, rim_extra)
	_draw_bevel(pal, press, grow)
	_draw_corner_ticks(pal, press, grow)
	_draw_divider(pal, press, grow)
	## Always-on Block shield (item-card pip), including at 0.
	_draw_block_pip(press)
	_draw_pending_badge(press)
	_draw_take_side(press)
	if lethal_warn and live:
		_draw_lethal_skull(press)


func _lethal_palette(hot: bool) -> Dictionary:
	var face := Color("d07060")
	var hi := Color("f0b0a0")
	var shade := Color("a04838")
	var trim := Color("e07a7a")
	var wood := Color("6a2018")
	if hot and not _down:
		face = Color("e88878")
		hi = Color("ffd0c4")
		trim = Color("ff9090")
	if _down:
		face = face.darkened(0.10)
		hi = face
		trim = trim.darkened(0.08)
		wood = wood.darkened(0.08)
	return {
		"ink": Color("100e0c"),
		"wood": wood,
		"hi": hi,
		"trim": trim,
		"face": face,
		"shade": shade,
		"lip": Color("4a1810"),
		"deep": Color("2a0e0a"),
	}


## Blinking skull on the Take third — same pip art the wheel uses for lethal previews.
func _draw_lethal_skull(press: Vector2) -> void:
	const PIP_SKULL := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
	var tex: Texture2D = null
	if ResourceLoader.exists(PIP_SKULL):
		tex = load(PIP_SKULL) as Texture2D
	var mid_t: float = SPLIT_T + (1.0 - SPLIT_T) * 0.5
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * mid_t
	var at: Vector2 = guide_c + Vector2.from_angle(ang) * (_content_radius() + 18.0) + press
	at = Vector2(floor(at.x), floor(at.y - 10.0))
	var blink: float = 0.45 + 0.55 * absf(sin(_lethal_pulse))
	var tint := Color(1.0, 0.92, 0.88, blink)
	var side := 22.0
	if tex != null:
		draw_texture_rect(tex, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false, tint)
		return
	draw_circle(at, side * 0.42, Color(0.95, 0.9, 0.85, tint.a))
	draw_circle(at + Vector2(-side * 0.15, -side * 0.02), side * 0.1, Color(0.1, 0.05, 0.05, tint.a))
	draw_circle(at + Vector2(side * 0.15, -side * 0.02), side * 0.1, Color(0.1, 0.05, 0.05, tint.a))


func _draw_band(pal: Dictionary, press: Vector2, grow: float = 0.0, rim_extra: float = 0.0) -> void:
	var span: Vector2 = _arc_span()
	var inn: float = _draw_inn(grow)
	var out: float = outer_radius() + grow
	var ink_in: float = 0.05 + rim_extra
	var wood_in: float = 0.10 + rim_extra
	var hi_in: float = 0.16 + rim_extra
	var face_out: float = 0.84 - rim_extra
	var bands: Array = [
		[0.00, pal["ink"]],
		[ink_in, pal["wood"]],
		[wood_in, pal["hi"]],
		[hi_in, pal["face"]],
		[face_out, pal["face"]],
		[0.90, pal["shade"]],
		[0.95, pal["lip"]],
		[1.00, pal["ink"]],
	]
	var n := 28
	var outer_pts: Array = []
	var inner_pts: Array = []
	for i in n + 1:
		var t: float = float(i) / float(n)
		var ang: float = span.x + span.y * t
		var dir: Vector2 = Vector2.from_angle(ang)
		outer_pts.append(guide_c + dir * out + press)
		inner_pts.append(guide_c + dir * inn + press)
	for b in bands.size() - 1:
		var t0: float = float(bands[b][0])
		var t1: float = float(bands[b + 1][0])
		var col: Color = bands[b][1] as Color
		for i in n:
			var a0: Vector2 = (outer_pts[i] as Vector2).lerp(inner_pts[i], t0)
			var a1: Vector2 = (outer_pts[i + 1] as Vector2).lerp(inner_pts[i + 1], t0)
			var b0: Vector2 = (outer_pts[i] as Vector2).lerp(inner_pts[i], t1)
			var b1: Vector2 = (outer_pts[i + 1] as Vector2).lerp(inner_pts[i + 1], t1)
			draw_colored_polygon(PackedVector2Array([a0, a1, b1, b0]), col)


func _rim_pts(rad: float, press: Vector2) -> PackedVector2Array:
	var span: Vector2 = _arc_span()
	var pts := PackedVector2Array()
	var n := 28
	for i in n + 1:
		var t: float = float(i) / float(n)
		var ang: float = span.x + span.y * t
		pts.append(guide_c + Vector2.from_angle(ang) * rad + press)
	return pts


func _end_inward_tang(t_end: float) -> Vector2:
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * t_end
	var dir: Vector2 = Vector2.from_angle(ang)
	## +t follows span.y. Interior from t=0 is +t; from t=1 is −t.
	var side: float = 1.0 if t_end < 0.5 else -1.0
	var ccw := Vector2(-dir.y, dir.x)
	var tang: Vector2 = ccw * span.y * side
	if tang.length_squared() < 0.0001:
		return Vector2.RIGHT
	return tang.normalized()


func _draw_inn(grow: float) -> float:
	if grow > 0.0:
		return inner_radius() - grow * 0.35
	return inner_radius()


func _draw_bevel(pal: Dictionary, press: Vector2, grow: float = 0.0) -> void:
	## 2-tone metal rim: outer ink, gold just inside, inner cream highlight.
	var aa: bool = not OS.has_feature("web")
	var inn: float = _draw_inn(grow)
	var out: float = outer_radius() + grow
	var outer_pts: PackedVector2Array = _rim_pts(out, press)
	var gold_pts: PackedVector2Array = _rim_pts(out - BEVEL_INK - 0.4, press)
	var inner_pts: PackedVector2Array = _rim_pts(inn, press)
	var inner_hi: PackedVector2Array = _rim_pts(inn + BEVEL_HI + 0.4, press)
	draw_polyline(outer_pts, pal["ink"], BEVEL_INK, aa)
	draw_polyline(gold_pts, pal["trim"], 1.5, aa)
	draw_polyline(inner_pts, pal["hi"], BEVEL_HI, aa)
	draw_polyline(inner_hi, pal["wood"], 1.1, aa)
	var span: Vector2 = _arc_span()
	for t_end in [0.0, 1.0]:
		var ang: float = span.x + span.y * t_end
		var dir: Vector2 = Vector2.from_angle(ang)
		var a: Vector2 = guide_c + dir * inn + press
		var b: Vector2 = guide_c + dir * out + press
		draw_line(a, b, pal["ink"], BEVEL_INK, aa)
		var tang: Vector2 = _end_inward_tang(t_end)
		draw_line(a + tang * 2.0, b + tang * 2.0, pal["hi"], 1.4, aa)
		draw_line(a + tang * 3.2, b + tang * 3.2, pal["trim"], 1.0, aa)


func _draw_corner_ticks(pal: Dictionary, press: Vector2, grow: float = 0.0) -> void:
	## Short engraved L at each square corner. Stays on the rim, off the pip / Take word.
	var aa: bool = not OS.has_feature("web")
	var inn: float = _draw_inn(grow)
	var out: float = outer_radius() + grow
	var span: Vector2 = _arc_span()
	var tick := 4.5
	for t_end in [0.0, 1.0]:
		var ang: float = span.x + span.y * t_end
		var dir: Vector2 = Vector2.from_angle(ang)
		var tang: Vector2 = _end_inward_tang(t_end)
		for rad in [inn + 1.2, out - 1.2]:
			var p: Vector2 = guide_c + dir * rad + press
			## Along the square cut toward the cream (not off the band).
			var along_end: Vector2 = dir * (-2.8 if rad > (inn + out) * 0.5 else 2.8)
			draw_line(p, p + tang * tick, pal["ink"], 1.6, aa)
			draw_line(p, p + along_end, pal["ink"], 1.6, aa)
			draw_line(p + tang * 0.8 + along_end.normalized() * 0.8, p + tang * (tick - 0.6), pal["hi"], 1.0, aa)


func _draw_divider(pal: Dictionary, press: Vector2, grow: float = 0.0) -> void:
	var span: Vector2 = _arc_span()
	var ang: float = span.x + span.y * SPLIT_T
	var dir: Vector2 = Vector2.from_angle(ang)
	var inn: float = _draw_inn(grow)
	var out: float = outer_radius() + grow
	var a: Vector2 = guide_c + dir * (inn + 5.0) + press
	var b: Vector2 = guide_c + dir * (out - 5.0) + press
	var aa: bool = not OS.has_feature("web")
	## Engraved split: ink groove with a cream highlight on the Take side.
	## Take is to the right of the split (t > SPLIT_T), same +t as from the left end.
	var toward_take: Vector2 = Vector2(-dir.y, dir.x) * signf(span.y)
	if toward_take.length_squared() > 0.0001:
		toward_take = toward_take.normalized()
	draw_line(a, b, pal["ink"], 2.2, aa)
	draw_line(a + toward_take * 1.6, b + toward_take * 1.6, pal["hi"], 1.2, aa)
	draw_line(a - toward_take * 1.2, b - toward_take * 1.2, pal["lip"], 1.0, aa)


## Per-glyph along the arc. No dark outline (fill is already dark ink).
## Letterpress: same glyph in WORD_LETTERPRESS at +1px local Y (radially out).
func _draw_arc_text(font: Font, txt: String, fs: int, center_ang: float, r: float, fill: Color, letterpress: Color) -> void:
	if font == null or txt == "":
		return
	var advances: PackedFloat32Array = PackedFloat32Array()
	var total := 0.0
	for i in txt.length():
		var ch: String = txt.substr(i, 1)
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		advances.append(w)
		total += w
	var s: float = -total * 0.5
	## span.y is negative (left→right): larger angle = visual left.
	## a = center_ang - arc_s / r keeps left chars at higher angles.
	for i in txt.length():
		var w: float = advances[i]
		var a: float = center_ang - (s + w * 0.5) / r
		var p: Vector2 = guide_c + Vector2.from_angle(a) * r
		p = Vector2(floor(p.x), floor(p.y))
		draw_set_transform(p, a - PI * 0.5, Vector2.ONE)
		var ch: String = txt.substr(i, 1)
		var local := Vector2(floor(-w * 0.5), floor(float(fs) * 0.32))
		## Cream letterpress first, 1px radially outward (local +Y after arc rotate).
		draw_char(font, local + Vector2(0, 1), ch, fs, letterpress)
		draw_char(font, local, ch, fs, fill)
		s += w
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _content_radius() -> float:
	## Mid-band plus a small outward bias so letters/burst clear the rim.
	return _band_mid_radius() + CONTENT_OUTWARD


func _draw_block_pip(press: Vector2) -> void:
	## Center of the left third (t = SPLIT_T * 0.5). Upright ItemFace.SHIELD at 1×.
	var tex: Texture2D = _block_texture()
	if tex == null:
		return
	var span: Vector2 = _arc_span()
	var t_mid: float = SPLIT_T * 0.5
	var ang: float = span.x + span.y * t_mid
	var rad: float = _content_radius()
	var at: Vector2 = guide_c + Vector2.from_angle(ang) * rad + press
	at = Vector2(floor(at.x), floor(at.y))
	var sz: Vector2 = _icon_draw_size(tex)
	var origin := Vector2(floor(-sz.x * 0.5), floor(-sz.y * 0.5))
	## Shield already has its own outline — no extra rim, no tint at 0.
	draw_texture_rect(tex, Rect2(at + origin, sz), false)
	var font: Font = word_font if word_font != null else ThemeDB.fallback_font
	if font == null:
		return
	_draw_pip_num(font, at, str(block_n))
	if full_block_preview:
		_draw_full_block_highlight(at, sz)
	if block_preview_gain > 0:
		_draw_block_preview(font, at, sz)


func _draw_block_preview(font: Font, shield_at: Vector2, shield_sz: Vector2) -> void:
	## Crisp "+N" parked just above the Block shield so Wastebasket gain is unmistakable.
	var label := "+%d" % block_preview_gain
	var fs: int = 20
	var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pulse: float = 0.55 + 0.45 * absf(sin(_preview_pulse))
	var lift: float = 18.0 + pulse * 2.0
	var p := Vector2(floor(shield_at.x - tw * 0.5), floor(shield_at.y - shield_sz.y * 0.5 - lift))
	var fill := Color("5FD3A0").lerp(Color("b8ffe0"), pulse * 0.45)
	var ink := Color("100e0c")
	for ox in [-2, -1, 0, 1, 2]:
		for oy in [-2, -1, 0, 1, 2]:
			if ox == 0 and oy == 0:
				continue
			draw_string(font, p + Vector2(ox, oy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	draw_string(font, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)


## Ice-blue shatter ring around the Block shield while Full-Block hover is live.
func _draw_full_block_highlight(shield_at: Vector2, shield_sz: Vector2) -> void:
	var pulse: float = 0.55 + 0.45 * absf(sin(_full_block_pulse))
	var rad: float = maxf(shield_sz.x, shield_sz.y) * 0.62 + 4.0 + pulse * 3.0
	var rim := Color(0.55, 0.85, 1.0, 0.35 + 0.35 * pulse)
	var core := Color(0.85, 0.95, 1.0, 0.18 + 0.22 * pulse)
	draw_circle(shield_at, rad, core)
	draw_arc(shield_at, rad + 2.0, 0.0, TAU, 28, rim, 2.8 + pulse, true)


## Ice-blue crack when Block absorbs a hit and drops to 0.
## PR-A #33: shield_shatter + arc splits 2 halves falling 12px, fades 0.25s.
func play_shield_crack() -> void:
	if _crack_spr != null and is_instance_valid(_crack_spr) and _crack_spr.is_playing():
		return
	var juice := preload("res://scripts/fx/juice_combat.gd")
	var frames: Array = juice.fx_frames(null, "shield_shatter")
	if frames.is_empty():
		frames = juice.fx_frames(null, "hub_shield_crack")
	var at: Vector2 = block_pip_global()
	var host: Node = get_tree().current_scene if get_tree() != null else self
	if not frames.is_empty():
		_crack_spr = FX_ONESHOT.play(host, frames, at + Vector2(-8.0, -8.0), 2.0, 12.0, false, 55)
		if _crack_spr != null:
			_crack_spr.centered = true
	if juice.reduce_motion_on(self):
		return
	# Arc halves fall 12px and fade.
	var base_y: float = position.y
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", base_y + 12.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(func() -> void:
		position.y = base_y
		modulate.a = 1.0
	)


func _draw_take_side(press: Vector2) -> void:
	var mid_t: float = SPLIT_T + (1.0 - SPLIT_T) * 0.5
	var span: Vector2 = _arc_span()
	var mid_ang: float = span.x + span.y * mid_t
	var r: float = _content_radius()
	## Press shifts the guide for content so the arc body and labels stay locked.
	var saved_c: Vector2 = guide_c
	guide_c = guide_c + press
	var font: Font = word_font if word_font != null else ThemeDB.fallback_font
	if font == null:
		font = ThemeDB.fallback_font
	var fs: int = WORD_FS
	var word: String = take_word
	var text_w := 0.0
	if font != null and word != "":
		text_w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var icon_w := 0.0
	var icon_h := 0.0
	if show_burst and burst_tex != null:
		var isz: Vector2 = _icon_draw_size(burst_tex)
		icon_w = isz.x
		icon_h = isz.y
	var gap := 6.0
	var total: float = text_w + (gap + icon_w if icon_w > 0.0 else 0.0)
	## Arc-length offsets from the Take-third mid (left→right). Angle = mid - s/r.
	var word_off: float = -total * 0.5 + text_w * 0.5
	var burst_off: float = total * 0.5 - icon_w * 0.5
	if font != null and word != "":
		var ink: Color
		var press_hi: Color = WORD_LETTERPRESS
		if safe_contrast or (disabled and word.strip_edges().to_lower() == "safe"):
			## High-contrast Safe: cream fill + dark letterpress so it pops on stone.
			ink = SAFE_INK
			press_hi = SAFE_LETTERPRESS
		elif disabled:
			ink = Color("4a4640")
			press_hi = Color("9a9286")
		elif _down:
			ink = WORD_PRESS
		elif is_hovered():
			ink = WORD_HOVER
		else:
			ink = WORD_INK
		var word_ang: float = mid_ang - word_off / r
		_draw_arc_text(font, word, fs, word_ang, r, ink, press_hi)
	if show_burst and burst_tex != null:
		var burst_ang: float = mid_ang - burst_off / r
		var bp: Vector2 = guide_c + Vector2.from_angle(burst_ang) * r
		bp = Vector2(floor(bp.x), floor(bp.y))
		var origin := Vector2(floor(-icon_w * 0.5), floor(-icon_h * 0.5))
		## Upright at native 1×; crisp 2px Manhattan ink outline, no gold/halo.
		_draw_burst_ink_outline(burst_tex, bp + origin, Vector2(icon_w, icon_h))
		draw_texture_rect(burst_tex, Rect2(bp + origin, Vector2(icon_w, icon_h)), false)
		_draw_pip_num(font, bp, "?" if mystery_take else str(take_n))
		if burst_pip != "" and font != null:
			var pip_fs := 13
			draw_string(font, bp + origin + Vector2(icon_w - 2.0, 12.0), burst_pip, HORIZONTAL_ALIGNMENT_LEFT, -1, pip_fs, NUM_OUTLINE_COL)
			draw_string(font, bp + origin + Vector2(icon_w, 10.0), burst_pip, HORIZONTAL_ALIGNMENT_LEFT, -1, pip_fs, NUM_FILL)
	guide_c = saved_c


## Crisp 2px pixel outline: solid ink copies at integer (dx, dy) with |dx|+|dy| ≤ 2.
func _draw_burst_ink_outline(tex: Texture2D, top_left: Vector2, sz: Vector2) -> void:
	if tex == null:
		return
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			if absi(dx) + absi(dy) > 2:
				continue
			draw_texture_rect(tex, Rect2(top_left + Vector2(dx, dy), sz), false, BURST_INK)


## Numbers match ItemFace.make_number: outline size 4 in #100e0c, fill #f0e6d8 at 22.
func _draw_pip_num(font: Font, center: Vector2, txt: String) -> void:
	if font == null or txt == "":
		return
	var fs: int = NUM_FS
	var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := Vector2(floor(center.x - tsz.x * 0.5), floor(center.y + float(fs) * 0.36))
	draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NUM_OUTLINE, NUM_OUTLINE_COL)
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NUM_FILL)
