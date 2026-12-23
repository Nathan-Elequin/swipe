extends RefCounted
class_name GameFonts
## Curated global font pair (Nathan F5 review, Wave 1 Batch 3).
## Display / headers: EB Garamond SemiBold. Body / UI: Open Sans Regular (+ SemiBold).

const DISPLAY := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
const DISPLAY_REG := "res://assets/ui/fonts/eb_garamond/EBGaramond-Regular.ttf"
const BODY := "res://assets/ui/fonts/open_sans/OpenSans-Regular.ttf"
const BODY_SEMI := "res://assets/ui/fonts/open_sans/OpenSans-SemiBold.ttf"
const THEME_PATH := "res://themes/swipe_theme.tres"

static var _display: Font
static var _display_reg: Font
static var _body: Font
static var _body_semi: Font
static var _theme: Theme


static func display() -> Font:
	if _display == null and ResourceLoader.exists(DISPLAY):
		_display = load(DISPLAY) as Font
	return _display if _display != null else ThemeDB.fallback_font


static func display_regular() -> Font:
	if _display_reg == null and ResourceLoader.exists(DISPLAY_REG):
		_display_reg = load(DISPLAY_REG) as Font
	return _display_reg if _display_reg != null else display()


static func body() -> Font:
	if _body == null and ResourceLoader.exists(BODY):
		_body = load(BODY) as Font
	return _body if _body != null else ThemeDB.fallback_font


static func body_semi() -> Font:
	if _body_semi == null and ResourceLoader.exists(BODY_SEMI):
		_body_semi = load(BODY_SEMI) as Font
	return _body_semi if _body_semi != null else body()


## Theme with Open Sans as the default UI face and Garamond wired for titles when callers ask.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	if _theme == null:
		_theme = Theme.new()
	var b: Font = body()
	var bs: Font = body_semi()
	var d: Font = display()
	if b != null:
		_theme.default_font = b
		_theme.set_font("font", "Label", b)
		_theme.set_font("font", "Button", bs if bs != null else b)
		_theme.set_font("font", "LineEdit", b)
		_theme.set_font("font", "TextEdit", b)
		_theme.set_font("normal_font", "RichTextLabel", b)
		_theme.set_font("bold_font", "RichTextLabel", bs if bs != null else b)
	if d != null:
		## Optional title role — callers that want display type use dress_title().
		_theme.set_font("font", "Header", d)
	_theme.default_font_size = 16
	return _theme


static func dress_title(c: Control, px: int = 28) -> void:
	if c == null:
		return
	c.add_theme_font_override("font", display())
	c.add_theme_font_size_override("font_size", px)


static func dress_body(c: Control, px: int = 16, semi: bool = false) -> void:
	if c == null:
		return
	c.add_theme_font_override("font", body_semi() if semi else body())
	c.add_theme_font_size_override("font_size", px)


static func dress_rtl(rtl: RichTextLabel, px: int = 16) -> void:
	if rtl == null:
		return
	rtl.add_theme_font_override("normal_font", body())
	rtl.add_theme_font_override("bold_font", body_semi())
	rtl.add_theme_font_size_override("normal_font_size", px)
	rtl.add_theme_font_size_override("bold_font_size", px)
