extends Control
## The little key cap that sits on a button for good (Undo and Redo), for mouse players too.

## Wave 2 Priority 1: key tags prefer GameFonts body (Crimson Pro), else ThemeDB fallback.
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

var word: String = ""
var rim: Color = Color("8a7d6c")
var _sfx


static func put_on(b: BaseButton, p_word: String, p_rim: Color, sfx) -> Control:
	var t: Control = load("res://scripts/keys/key_tag.gd").new()
	t.name = "KeyTag"
	t.word = p_word
	t.rim = p_rim
	t._sfx = sfx
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	b.draw.connect(t.sync)
	t.sync()
	return t


## Phones have no keys to show.
static func wanted(sfx) -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return false
	return sfx == null or not ("key_labels" in sfx) or bool(sfx.key_labels)


func sync() -> void:
	visible = wanted(_sfx)
	queue_redraw()


func _draw() -> void:
	var b := get_parent() as BaseButton
	if b == null:
		return
	cap(self, Vector2(-3.0, b.size.y * 0.5), word, rim, 15, 0.4 if b.disabled else 1.0)


## One key cap, centred on `at`. Returns its box.
static func cap(ci: CanvasItem, at: Vector2, text: String, edge: Color, px: int, alpha: float = 1.0) -> Rect2:
	var font: Font = GAME_FONTS.body()
	if font == null:
		font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Vector2(maxf(px + 8.0, w + 12.0), px + 8.0)
	var r := Rect2((at - box * 0.5).round(), box)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Color("14100c"), 0.93 * alpha)
	sb.border_color = Color(edge, alpha)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(5)
	ci.draw_style_box(sb, r)
	ci.draw_string(font, r.position + Vector2((box.x - w) * 0.5, px + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Color("f6ecd9"), alpha))
	return r
