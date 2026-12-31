extends Control
## Heart or Attack burst with its number drawn inside the icon.
## Shared by Unlock Reveal (Will + bucket). Presentation only.

const HEARTS := preload("res://scripts/ui/hearts.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const BURST := "res://assets/ui/icons/atk_burst_single_s24_2x.png"

const SIDE := 76.0

var is_heart: bool = true
var num_text: String = ""
var _tex: Texture2D
var _region := Rect2()
var _font: Font


func _init() -> void:
	size = Vector2(SIDE, SIDE)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_stat(heart: bool, text: String) -> void:
	is_heart = heart
	num_text = text
	_font = GAME_FONTS.body_bold()
	if heart:
		_tex = HEARTS.full()
	elif ResourceLoader.exists(BURST):
		_tex = load(BURST) as Texture2D
	if _tex != null:
		_region = Rect2(Vector2.ZERO, _tex.get_size())
		var img: Image = _tex.get_image()
		if img != null:
			var used: Rect2i = img.get_used_rect()
			if used.size.x >= 1 and used.size.y >= 1:
				_region = Rect2(used)
	queue_redraw()


func number_px() -> int:
	return 32 if num_text.length() <= 1 else (26 if num_text.length() == 2 else 20)


func _draw() -> void:
	var px: float = SIDE - 8.0
	var rect := Rect2((size - Vector2(px, px)) * 0.5, Vector2(px, px))
	if _tex != null:
		for k in 8:
			var o := Vector2.from_angle(float(k) * TAU / 8.0) * 3.0
			draw_texture_rect_region(_tex, Rect2(rect.position + o, rect.size), _region, Color("100e0c"))
		draw_texture_rect_region(_tex, rect, _region, Color.WHITE)
	if _font == null or num_text == "":
		return
	var fs: int = number_px()
	var tsz: Vector2 = _font.get_string_size(num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var mid: Vector2 = size * 0.5 + Vector2(0, -3.0 if is_heart else 0.0)
	var at := Vector2(mid.x - tsz.x * 0.5, mid.y + fs * 0.35)
	draw_string_outline(_font, at, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color("100e0c"))
	draw_string(_font, at, num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
