extends RefCounted
class_name GameFonts
## Wave 2 Priority 1 font pair. Change ACTIVE_PAIR to 1 / 2 / 3 to retarget the game.
## Pair 1: Cinzel + Alegreya Sans · Pair 2 (shipped): Grenze + Crimson Pro · Pair 3: IM Fell + Bitter
## Do not use the reverted Wave 1 pair (EB Garamond + Open Sans).

## Morning swap: set to 1, 2, or 3. Pair-2 files are always shipped; 1/3 need their TTFs present.
const ACTIVE_PAIR := 2

const PAIR_PATHS := {
	1: {
		"display": "res://assets/ui/fonts/cinzel/Cinzel-Bold.ttf",
		"display_reg": "res://assets/ui/fonts/cinzel/Cinzel-Bold.ttf",
		"body": "res://assets/ui/fonts/alegreya_sans/AlegreyaSans-Regular.ttf",
		"body_semi": "res://assets/ui/fonts/alegreya_sans/AlegreyaSans-Medium.ttf",
		"body_bold": "res://assets/ui/fonts/alegreya_sans/AlegreyaSans-Bold.ttf",
	},
	2: {
		"display": "res://assets/ui/fonts/grenze/Grenze-Bold.ttf",
		"display_reg": "res://assets/ui/fonts/grenze/Grenze-SemiBold.ttf",
		"body": "res://assets/ui/fonts/crimson_pro/CrimsonPro-Regular.ttf",
		"body_semi": "res://assets/ui/fonts/crimson_pro/CrimsonPro-SemiBold.ttf",
		"body_bold": "res://assets/ui/fonts/crimson_pro/CrimsonPro-Bold.ttf",
	},
	3: {
		"display": "res://assets/ui/fonts/im_fell/IMFellEnglishSC-Regular.ttf",
		"display_reg": "res://assets/ui/fonts/im_fell/IMFellEnglishSC-Regular.ttf",
		"body": "res://assets/ui/fonts/bitter/Bitter-Regular.ttf",
		"body_semi": "res://assets/ui/fonts/bitter/Bitter-Medium.ttf",
		"body_bold": "res://assets/ui/fonts/bitter/Bitter-Bold.ttf",
	},
}

## Path aliases — always resolve through ACTIVE_PAIR (call display_path() from new code).
const DISPLAY := "res://assets/ui/fonts/grenze/Grenze-Bold.ttf"
const DISPLAY_REG := "res://assets/ui/fonts/grenze/Grenze-SemiBold.ttf"
const BODY := "res://assets/ui/fonts/crimson_pro/CrimsonPro-Regular.ttf"
const BODY_SEMI := "res://assets/ui/fonts/crimson_pro/CrimsonPro-SemiBold.ttf"
const BODY_BOLD := "res://assets/ui/fonts/crimson_pro/CrimsonPro-Bold.ttf"
const THEME_PATH := "res://themes/swipe_theme.tres"

static var _display: Font
static var _display_reg: Font
static var _body: Font
static var _body_semi: Font
static var _body_bold: Font
static var _theme: Theme
static var _pair_loaded: int = -1


static func _pair() -> Dictionary:
	var p: Dictionary = PAIR_PATHS.get(ACTIVE_PAIR, {})
	if p.is_empty():
		return PAIR_PATHS[2]
	return p


static func _reset_if_pair_changed() -> void:
	if _pair_loaded == ACTIVE_PAIR:
		return
	_display = null
	_display_reg = null
	_body = null
	_body_semi = null
	_body_bold = null
	_theme = null
	_pair_loaded = ACTIVE_PAIR


static func display_path() -> String:
	return str(_pair().get("display", DISPLAY))


static func display_regular_path() -> String:
	return str(_pair().get("display_reg", DISPLAY_REG))


static func body_path() -> String:
	return str(_pair().get("body", BODY))


static func body_semi_path() -> String:
	return str(_pair().get("body_semi", BODY_SEMI))


static func body_bold_path() -> String:
	return str(_pair().get("body_bold", BODY_BOLD))


static func display() -> Font:
	_reset_if_pair_changed()
	var path: String = display_path()
	if _display == null and ResourceLoader.exists(path):
		_display = load(path) as Font
	return _display if _display != null else ThemeDB.fallback_font


static func display_regular() -> Font:
	_reset_if_pair_changed()
	var path: String = display_regular_path()
	if _display_reg == null and ResourceLoader.exists(path):
		_display_reg = load(path) as Font
	return _display_reg if _display_reg != null else display()


static func body() -> Font:
	_reset_if_pair_changed()
	var path: String = body_path()
	if _body == null and ResourceLoader.exists(path):
		_body = load(path) as Font
	return _body if _body != null else ThemeDB.fallback_font


static func body_semi() -> Font:
	_reset_if_pair_changed()
	var path: String = body_semi_path()
	if _body_semi == null and ResourceLoader.exists(path):
		_body_semi = load(path) as Font
	return _body_semi if _body_semi != null else body()


static func body_bold() -> Font:
	_reset_if_pair_changed()
	var path: String = body_bold_path()
	if _body_bold == null and ResourceLoader.exists(path):
		_body_bold = load(path) as Font
	return _body_bold if _body_bold != null else body_semi()


## Theme with the active body face as default UI, display wired for titles.
static func theme() -> Theme:
	_reset_if_pair_changed()
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	if _theme == null:
		_theme = Theme.new()
	var b: Font = body()
	var bs: Font = body_semi()
	var bb: Font = body_bold()
	var d: Font = display()
	if b != null:
		_theme.default_font = b
		_theme.set_font("font", "Label", b)
		## Primary buttons use display (Grenze); body stays Crimson Pro.
		_theme.set_font("font", "Button", d if d != null else (bs if bs != null else b))
		_theme.set_font("font", "LineEdit", b)
		_theme.set_font("font", "TextEdit", b)
		_theme.set_font("normal_font", "RichTextLabel", b)
		_theme.set_font("bold_font", "RichTextLabel", bb if bb != null else (bs if bs != null else b))
	if d != null:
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
	rtl.add_theme_font_override("bold_font", body_bold())
	rtl.add_theme_font_size_override("normal_font_size", px)
	rtl.add_theme_font_size_override("bold_font_size", px)
