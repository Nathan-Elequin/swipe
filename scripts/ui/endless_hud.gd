extends CanvasLayer
## Top-right Endless dungeon counter. Current floor is large; best is faint.
## Floor number + best sit centered inside the wooden plaque's opaque inner bounds.

const COPY := preload("res://scripts/player_copy.gd")
const GOLD := Color("e8c36a")
const MUTED := Color("a8946c")

## Design canvas 1680×1040. Plaque sits under the BuildStamp band (stamp y≈4–22).
const PLAQUE_POS := Vector2(1320, 28)
const PLAQUE_SIZE := Vector2(320, 96)
## Native art 96×48; opaque bbox (10,7)–(86,41) → display inner after non-uniform scale.
const INNER_L := 10.0 * 320.0 / 96.0
const INNER_T := 7.0 * 96.0 / 48.0
const INNER_R := (96.0 - 86.0) * 320.0 / 96.0
const INNER_B := (48.0 - 41.0) * 96.0 / 48.0

var _root: Control
var _plaque: TextureRect
var _n: Label
var _best: Label
var _skull: AnimatedSprite2D
var _sfx
var _shown_n: int = 0
var _tick_count: int = 0
var _glint_tw: Tween
var _bump_tw: Tween


func _ready() -> void:
	layer = 72
	name = "EndlessHud"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Background Endless plaque — ModalDim drops alpha while a modal is open.
	_root.add_to_group("modal_dim_bg")
	add_child(_root)
	if ResourceLoader.exists("res://assets/ui/endless/endless_plaque.png"):
		_plaque = TextureRect.new()
		_plaque.name = "EndlessPlaque"
		_plaque.texture = load("res://assets/ui/endless/endless_plaque.png") as Texture2D
		_plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_plaque.stretch_mode = TextureRect.STRETCH_SCALE
		_plaque.position = PLAQUE_POS
		_plaque.size = PLAQUE_SIZE
		_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plaque.z_index = 0
		_root.add_child(_plaque)
	_n = Label.new()
	_n.name = "DungeonN"
	_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_n.add_theme_font_override("font", ThemeDB.fallback_font)
	_n.add_theme_font_size_override("font_size", 48)
	_n.add_theme_color_override("font_color", GOLD)
	_n.add_theme_color_override("font_outline_color", Color("100e0c"))
	_n.add_theme_constant_override("outline_size", 8)
	_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_n.z_index = 1
	_root.add_child(_n)
	var skull_sf := SpriteFrames.new()
	skull_sf.add_animation("flip")
	skull_sf.set_animation_speed("flip", 10.0)
	skull_sf.set_animation_loop("flip", true)
	var skull_ok := false
	for i in 5:
		var path := "res://assets/ui/endless/skull_coin_flip_f%d.png" % i
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex:
			skull_sf.add_frame("flip", tex)
			skull_ok = true
	if skull_ok:
		_skull = AnimatedSprite2D.new()
		_skull.name = "SkullCoin"
		_skull.sprite_frames = skull_sf
		_skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_skull.centered = true
		_skull.scale = Vector2(2.0, 2.0)
		_skull.z_index = 1
		_root.add_child(_skull)
		_skull.play("flip")
	_best = Label.new()
	_best.name = "Best"
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_best.add_theme_font_override("font", ThemeDB.fallback_font)
	_best.add_theme_font_size_override("font_size", 18)
	_best.add_theme_color_override("font_color", Color(MUTED.r, MUTED.g, MUTED.b, 0.72))
	_best.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best.z_index = 1
	_root.add_child(_best)
	_layout_inside_plaque()
	visible = false


## Opaque wood panel inside the plaque art, in Root-local coords.
func plaque_inner_rect() -> Rect2:
	return Rect2(
		PLAQUE_POS + Vector2(INNER_L, INNER_T),
		Vector2(PLAQUE_SIZE.x - INNER_L - INNER_R, PLAQUE_SIZE.y - INNER_T - INNER_B)
	)


func plaque_rect() -> Rect2:
	return Rect2(PLAQUE_POS, PLAQUE_SIZE)


func _layout_inside_plaque() -> void:
	var inner: Rect2 = plaque_inner_rect()
	## Keep a 2px pad so outline glyphs stay inside the carved wood.
	inner = inner.grow_individual(-2.0, -2.0, -2.0, -2.0)
	## Skull coin hugs the left of the inner wood; number + best share the rest, centered.
	var skull_reserve := 52.0
	if _skull != null:
		_skull.position = Vector2(inner.position.x + 26.0, inner.get_center().y)
	else:
		skull_reserve = 0.0
	var text_x: float = inner.position.x + skull_reserve
	var text_w: float = maxf(80.0, inner.size.x - skull_reserve)
	var text_h: float = inner.size.y
	var n_h: float = text_h * 0.58
	var best_h: float = text_h - n_h
	if _n != null:
		_n.position = Vector2(text_x, inner.position.y)
		_n.size = Vector2(text_w, n_h)
		_n.custom_minimum_size = Vector2(text_w, n_h)
		_n.clip_text = true
		_n.pivot_offset = Vector2(text_w * 0.5, n_h * 0.5)
	if _best != null:
		_best.position = Vector2(text_x, inner.position.y + n_h)
		_best.size = Vector2(text_w, best_h)
		_best.custom_minimum_size = Vector2(text_w, best_h)
		_best.clip_text = true


func bind_sfx(sfx) -> void:
	_sfx = sfx


func hide_hud() -> void:
	visible = false
	_shown_n = 0
	_tick_count = 0


func shown_n() -> int:
	return _shown_n


func tick_count() -> int:
	return _tick_count


func counter_global_center() -> Vector2:
	if _n == null:
		return PLAQUE_POS + PLAQUE_SIZE * 0.5
	return _n.get_global_rect().get_center()


## Keep the old floor on screen before the +1 lands (no fly, no tick).
func hold_floor(n: int, best: int) -> void:
	visible = true
	_layout_inside_plaque()
	_n.text = COPY.fill("endless.hud.n", {"n": n}, str(n))
	var best_n: int = maxi(best, 0)
	_best.text = COPY.fill("endless.hud.best", {"n": maxi(best_n, n)}, "best %s" % maxi(best_n, n))
	_n.scale = Vector2.ONE
	_n.modulate = Color(GOLD.r, GOLD.g, GOLD.b, 1.0)
	_shown_n = n


func show_floor(n: int, best: int, fly: bool) -> void:
	visible = true
	_layout_inside_plaque()
	## If the tally already applied this value, do not re-fly or re-tick.
	if n == _shown_n and _n.text == COPY.fill("endless.hud.n", {"n": n}, str(n)):
		var best_n: int = maxi(best, n)
		_best.text = COPY.fill("endless.hud.best", {"n": best_n}, "best %s" % best_n)
		return
	_n.text = COPY.fill("endless.hud.n", {"n": n}, str(n))
	var best_n2: int = maxi(best, n)
	_best.text = COPY.fill("endless.hud.best", {"n": best_n2}, "best %s" % best_n2)
	if fly and n != _shown_n:
		_fly_in()
	_shown_n = n


## Called when the flying +1 arrives. Increments exactly once per clear.
func receive_tally(n: int, best: int, new_best: bool, reduce_motion: bool = false) -> void:
	visible = true
	_layout_inside_plaque()
	if n == _shown_n and _tick_count > 0 and _n.text == COPY.fill("endless.hud.n", {"n": n}, str(n)):
		return
	_n.text = COPY.fill("endless.hud.n", {"n": n}, str(n))
	_best.text = COPY.fill("endless.hud.best", {"n": best}, "best %s" % best)
	_shown_n = n
	_tick_count += 1
	_bump_counter(reduce_motion)
	if new_best:
		_glint_best(reduce_motion)


func _bump_counter(reduce_motion: bool) -> void:
	if _n == null:
		return
	if _bump_tw:
		_bump_tw.kill()
	_n.pivot_offset = Vector2(_n.size.x * 0.5, _n.size.y * 0.5)
	_n.scale = Vector2.ONE
	_n.modulate = Color(1.15, 1.05, 0.75, 1.0)
	_bump_tw = create_tween()
	_bump_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if reduce_motion:
		_bump_tw.tween_property(_n, "modulate", GOLD, 0.12)
		return
	_bump_tw.tween_property(_n, "scale", Vector2(1.3, 1.3), 0.1)
	_bump_tw.tween_property(_n, "scale", Vector2.ONE, 0.14)
	_bump_tw.parallel().tween_property(_n, "modulate", GOLD, 0.2)


func _glint_best(reduce_motion: bool) -> void:
	if _best == null:
		return
	if _glint_tw:
		_glint_tw.kill()
	_glint_tw = create_tween()
	_glint_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var bright := Color(1.0, 1.0, 1.0, 1.0)
	var rest := Color(MUTED.r, MUTED.g, MUTED.b, 0.72)
	_best.modulate = bright
	if reduce_motion:
		_glint_tw.tween_property(_best, "modulate", rest, 0.2)
		return
	_glint_tw.tween_property(_best, "modulate", bright, 0.08)
	_glint_tw.tween_property(_best, "modulate", Color(1.0, 0.95, 0.7, 1.0), 0.12)
	_glint_tw.tween_property(_best, "modulate", rest, 0.22)


func _fly_in() -> void:
	if _n == null:
		return
	_n.scale = Vector2(2.4, 2.4)
	_n.modulate.a = 0.0
	_n.pivot_offset = Vector2(_n.size.x * 0.5, _n.size.y * 0.5)
	## Confirm tick only. Do not fire sting.clear — that cue ducks the Music bus
	## −12 dB, and campaign never stings on dungeon enter.
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play("confirm_big", -4.0)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_n, "scale", Vector2.ONE, 0.42)
	tw.parallel().tween_property(_n, "modulate:a", 1.0, 0.18)
