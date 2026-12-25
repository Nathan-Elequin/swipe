extends Button
class_name FitButton
## Same shrink / wrap / ellipsis rules as FitLabelBox. Keeps the theme font.
## Godot 4.3: @warning_ignore_start is 4.4+ only — keep this script parseable headless.

@export var min_font_size: int = 16
@export var max_font_size: int = 22

var _last: String = ""
var _last_sz: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_text = true
	## Title / curated faces set `keep_font_override` so Grenze (etc.) survives fit.
	if has_theme_font_override("font") and not bool(get_meta("keep_font_override", false)):
		remove_theme_font_override("font")
	_apply()
	resized.connect(_apply)


func _process(_delta: float) -> void:
	if text != _last or size != _last_sz:
		_apply()


func _apply() -> void:
	_last = text
	_last_sz = size
	var keep: bool = bool(get_meta("keep_font_override", false))
	if has_theme_font_override("font") and not keep:
		remove_theme_font_override("font")
	## fit_button also strips overrides unless we preserve first.
	var kept: Font = null
	if keep and has_theme_font_override("font"):
		kept = get_theme_font("font")
	FitLabelBox.fit_button(self, max_font_size, min_font_size)
	if kept != null:
		add_theme_font_override("font", kept)
