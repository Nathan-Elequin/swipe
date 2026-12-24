extends Control
## Rerolls left, shown across the wheel from the Moves badge (Nathan, 2026-12-20).
## A round badge with the rotate icon and the count. Display only: the click that
## spends one is the Reroll button on an item offer (key R).
## Stand-in look: drawn circle + the existing rotate icon. Art brief in the G06 PR.

const R := 26.0
## Wave 2 Batch C-2: prefer the pixel reroll badge everywhere; SVG is last-resort only.
const ICON_PATH := "res://assets/dungeon/home/soup/token_reroll.png"
const ICON_FALLBACK := "res://assets/icons/rotate.svg"
## Art: pixel reroll badge (sky-blue token with loop arrows), 52x52. Falls back to the drawn circle.
const BADGE_PATH := "res://assets/ui/reroll/reroll_badge.png"

var count: int = 0
var _pop: float = 1.0
var _icon: Texture2D
var _badge: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(R, R) * 2.0 + Vector2(12, 12)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(ICON_PATH):
		_icon = load(ICON_PATH)
	elif ResourceLoader.exists(ICON_FALLBACK):
		_icon = load(ICON_FALLBACK)
	if ResourceLoader.exists(BADGE_PATH):
		_badge = load(BADGE_PATH)


## Centre the badge on a global point (scale-aware: the combat HUD shows it small).
func place_at(global_center: Vector2) -> void:
	global_position = global_center - size * scale * 0.5


func set_count(n: int) -> void:
	var prev: int = count
	count = maxi(0, n)
	if count != prev and is_inside_tree() and visible:
		_pop = 1.3 if count > prev else 0.75
		var tw := create_tween()
		tw.tween_property(self, "_pop", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(queue_redraw)
	queue_redraw()


func _process(_delta: float) -> void:
	if absf(_pop - 1.0) > 0.001:
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = R * _pop
	var live: bool = count > 0
	var ink := Color("100e0c")
	var ring := Color("6bb3d9") if live else Color("5a6470")
	if _badge != null:
		var bs: float = (R + 3.0) * 2.0 * _pop
		draw_texture_rect(_badge, Rect2(c - Vector2(bs, bs) * 0.5 + Vector2(3, 4), Vector2(bs, bs)), false, Color(0.04, 0.03, 0.02, 0.55))
		draw_texture_rect(_badge, Rect2(c - Vector2(bs, bs) * 0.5, Vector2(bs, bs)), false, Color.WHITE if live else Color(0.55, 0.58, 0.62))
	else:
		_draw_stand_in(c, r, live, ink, ring)
	_draw_count(c, live, ink)


func _draw_stand_in(c: Vector2, r: float, live: bool, ink: Color, ring: Color) -> void:
	draw_circle(c + Vector2(4, 6), r, Color(0.04, 0.03, 0.02, 0.55))
	draw_circle(c, r + 3.0, ink)
	draw_circle(c, r, ring)
	draw_circle(c, r - 4.0, Color("1a120e"))
	if _icon != null:
		var isz := Vector2(r, r) * 0.9
		draw_texture_rect(_icon, Rect2(c - Vector2(r * 0.78, r * 0.62), isz), false, Color(1, 1, 1, 0.9 if live else 0.45))


func _draw_count(c: Vector2, live: bool, ink: Color) -> void:
	var r: float = R * _pop
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var txt: String = str(count)
	var fs := 24
	var p: Vector2 = c + Vector2(r * 0.12, fs * 0.55)
	for ox in range(-2, 3):
		for oy in range(-2, 3):
			if ox == 0 and oy == 0:
				continue
			draw_string(font, p + Vector2(ox, oy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff8e8") if live else Color("c5cdd8"))
