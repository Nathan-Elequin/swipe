extends RefCounted
class_name GameFonts
## Wave 2 Priority 1 (Nathan swap): Nunito sans for all UI; Crimson Pro Bold only on
## key item / monster titles. Do not use Grenze / Crimson as the global body pair.

const BODY := "res://assets/ui/fonts/Nunito-Regular.ttf"
const BODY_SEMI := "res://assets/ui/fonts/Nunito-SemiBold.ttf"
const BODY_BOLD := "res://assets/ui/fonts/Nunito-Bold.ttf"
const BODY_EXTRA := "res://assets/ui/fonts/Nunito-ExtraBold.ttf"
## Serif for item & monster name titles only (never general UI / dialogue / HUD).
const CARD_TITLE := "res://assets/ui/fonts/crimson_pro/CrimsonPro-Bold.ttf"
const THEME_PATH := "res://themes/swipe_theme.tres"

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


static func body() -> Font:
	if _body == null and ResourceLoader.exists(BODY):
		_body = load(BODY) as Font
	return _body if _body != null else ThemeDB.fallback_font


static func body_semi() -> Font:
	if _body_semi == null and ResourceLoader.exists(BODY_SEMI):
		_body_semi = load(BODY_SEMI) as Font
	return _body_semi if _body_semi != null else body()


static func body_bold() -> Font:
	if _body_bold == null and ResourceLoader.exists(BODY_BOLD):
		_body_bold = load(BODY_BOLD) as Font
	return _body_bold if _body_bold != null else body_semi()


static func body_extra() -> Font:
	if _body_extra == null and ResourceLoader.exists(BODY_EXTRA):
		_body_extra = load(BODY_EXTRA) as Font
	return _body_extra if _body_extra != null else body_bold()


## Sans display face (Nunito Bold). Use for menus, buttons, HUD headers — not card names.
static func display() -> Font:
	return body_bold()


static func display_regular() -> Font:
	return body_semi()


## Serif face for item / monster / boss name titles only.
static func card_title() -> Font:
	if _card_title == null and ResourceLoader.exists(CARD_TITLE):
		_card_title = load(CARD_TITLE) as Font
	return _card_title if _card_title != null else body_bold()


## Theme with Nunito as the default UI face.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	if _theme == null:
		_theme = Theme.new()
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
