extends RefCounted
class_name GameFonts
## Wave 2 Priority 1 (Nathan swap): Nunito sans for all UI; Crimson Pro Bold only on
## key item / monster titles. Do not use Grenze / Crimson as the global body pair.
## Every loaded face gets ArrowGlyphs (+ ThemeDB.fallback_font) on Font.fallbacks so
## ← → ↔ never tofu on the hotbar / draft / combat log after the Nunito swap.

const BODY := "res://assets/ui/fonts/Nunito-Regular.ttf"
const BODY_SEMI := "res://assets/ui/fonts/Nunito-SemiBold.ttf"
const BODY_BOLD := "res://assets/ui/fonts/Nunito-Bold.ttf"
const BODY_EXTRA := "res://assets/ui/fonts/Nunito-ExtraBold.ttf"
## Serif for item & monster name titles only (never general UI / dialogue / HUD).
const CARD_TITLE := "res://assets/ui/fonts/crimson_pro/CrimsonPro-Bold.ttf"
const THEME_PATH := "res://themes/swipe_theme.tres"
const ARROW_GLYPHS := preload("res://scripts/ui/arrow_glyphs.gd")

## Back-compat path aliases — display/body resolve to Nunito (sans).
const DISPLAY := BODY_BOLD
const DISPLAY_REG := BODY_SEMI

static var _body: Font
static var _body_semi: Font
static var _body_bold: Font
static var _body_extra: Font
static var _card_title: Font
static var _theme: Theme


static func body_path() -> String:
	return BODY


static func body_semi_path() -> String:
	return BODY_SEMI


static func body_bold_path() -> String:
	return BODY_BOLD


static func display_path() -> String:
	## Sans display (Nunito Bold) — general titles / buttons / headers.
	return BODY_BOLD


static func display_regular_path() -> String:
	return BODY_SEMI


static func card_title_path() -> String:
	return CARD_TITLE


## Attach bundled ← → ↔ glyphs (and ThemeDB.fallback_font) so Nunito never shows tofu.
static func _with_symbol_fallbacks(font: Font) -> Font:
	if font == null:
		return ThemeDB.fallback_font
	var arrows: Font = ARROW_GLYPHS.ensure()
	var next: Array[Font] = []
	if arrows != null and arrows != font:
		next.append(arrows)
	var sys: Font = ThemeDB.fallback_font
	if sys != null and sys != font and sys != arrows:
		next.append(sys)
	for f in font.fallbacks:
		if f is Font and f != font and f != arrows and f != sys and not next.has(f):
			next.append(f)
	font.fallbacks = next
	## Also keep ThemeDB.fallback_font's own chain aware of the bundle.
	ARROW_GLYPHS.ensure()
	return font


static func body() -> Font:
	if _body == null and ResourceLoader.exists(BODY):
		_body = _with_symbol_fallbacks(load(BODY) as Font)
	return _body if _body != null else ThemeDB.fallback_font


static func body_semi() -> Font:
	if _body_semi == null and ResourceLoader.exists(BODY_SEMI):
		_body_semi = _with_symbol_fallbacks(load(BODY_SEMI) as Font)
	return _body_semi if _body_semi != null else body()


static func body_bold() -> Font:
	if _body_bold == null and ResourceLoader.exists(BODY_BOLD):
		_body_bold = _with_symbol_fallbacks(load(BODY_BOLD) as Font)
	return _body_bold if _body_bold != null else body_semi()


static func body_extra() -> Font:
	if _body_extra == null and ResourceLoader.exists(BODY_EXTRA):
		_body_extra = _with_symbol_fallbacks(load(BODY_EXTRA) as Font)
	return _body_extra if _body_extra != null else body_bold()


## Sans display face (Nunito Bold). Use for menus, buttons, HUD headers — not card names.
static func display() -> Font:
	return body_bold()


static func display_regular() -> Font:
	return body_semi()


## Serif face for item / monster / boss name titles only.
static func card_title() -> Font:
	if _card_title == null and ResourceLoader.exists(CARD_TITLE):
		_card_title = _with_symbol_fallbacks(load(CARD_TITLE) as Font)
	return _card_title if _card_title != null else body_bold()


## Theme with Nunito as the default UI face (symbol fallbacks already on each face).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	if _theme == null:
		_theme = Theme.new()
	## Ensure ArrowGlyphs is on every face before the theme hands them out.
	var b: Font = body()
	var bs: Font = body_semi()
	var bb: Font = body_bold()
	if b != null:
		_theme.default_font = b
		_theme.set_font("font", "Label", b)
		_theme.set_font("font", "Button", bs if bs != null else b)
		_theme.set_font("font", "LineEdit", b)
		_theme.set_font("font", "TextEdit", b)
		_theme.set_font("normal_font", "RichTextLabel", b)
		_theme.set_font("bold_font", "RichTextLabel", bb if bb != null else (bs if bs != null else b))
	if bb != null:
		_theme.set_font("font", "Header", bb)
	_theme.default_font_size = 16
	return _theme


## True when body/card_title (with ArrowGlyphs fallbacks) can draw `code`.
static func stack_has_char(code: int) -> bool:
	return ARROW_GLYPHS.stack_has(body(), code) or ARROW_GLYPHS.stack_has(card_title(), code)


static func dress_title(c: Control, px: int = 28) -> void:
	## General UI title — Nunito Bold (sans).
	if c == null:
		return
	c.add_theme_font_override("font", display())
	c.add_theme_font_size_override("font_size", px)


static func dress_card_title(c: Control, px: int = 28) -> void:
	## Item / monster / boss name only — Crimson Pro Bold (serif).
	if c == null:
		return
	c.add_theme_font_override("font", card_title())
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
	rtl.add_theme_font_override("bold_font", body_bold())
	rtl.add_theme_font_size_override("normal_font_size", px)
	rtl.add_theme_font_size_override("bold_font_size", px)
