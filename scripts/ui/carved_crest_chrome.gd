extends RefCounted
## Carved Tabletop Crest Menu chrome (Visual Picker Option A, locked Dec 24 2026).
## Warm carved oak tabletop panel + beveled brass/gilt crest header + parchment/slate
## inset + Nunito button stack. Crimson Pro Bold only on the crest title.
## Presentation only — pause / Give Up / Settings / Esc behavior unchanged.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Carved oak / brass / parchment palette (1680×1040).
const OAK := Color("5a3a24")
const OAK_DEEP := Color("3a2414")
const OAK_LIP := Color("7a5234")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const SLATE := Color("2a241c")
const PARCHMENT := Color("f0e6d8")
const PARCHMENT_DEEP := Color("e4d4b8")
const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")
const TITLE_CREAM := Color("fff3d6")
## Destructive confirm (Give up Yes) — ember / blood, still gilt-rimmed.
const DANGER := Color("6e241c")
const DANGER_HOVER := Color("8a2e24")
const DANGER_PRESS := Color("541810")
const DANGER_INK := Color("fff3d6")
const SAFE_INK := Color("3a2414")

## Board layout inside the 800×720 pause plate (board-local px).
const BOARD_SIZE := Vector2(800.0, 720.0)
const CREST_RECT := Rect2(48, 18, 704, 78)
const INSET_RECT := Rect2(40, 108, 720, 560)
const CREST_TITLE_FONT_PX := 36
const MENU_BTN_FONT_PX := 26
const CONFIRM_ASK_FONT_PX := 28


## Outer carved oak tabletop shell (fills the pause board).
static func oak_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS_DIM
	sb.border_width_left = 5
	sb.border_width_top = 5
	sb.border_width_right = 5
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.7)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 10)
	## Bevel lip (lighter top / darker bottom read via border + inner margin).
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


## Beveled brass / gilt crest header band.
static func crest_header_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("4a3220")
	sb.border_color = BRASS
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.9, 0.75, 0.35, 0.22)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Warm parchment / slate inner inset where the button stack sits.
static func inset_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2e2620")
	sb.border_color = OAK_LIP
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	## Soft parchment wash over slate.
	sb.shadow_color = Color(0.94, 0.9, 0.84, 0.08)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 0)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


## Standard menu button — parchment face, brass rim, Nunito.
static func menu_button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = PARCHMENT
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(3)
			sb.shadow_color = Color(0.9, 0.75, 0.35, 0.28)
			sb.shadow_size = 6
			sb.shadow_offset = Vector2(0, 2)
		"pressed":
			sb.bg_color = PARCHMENT_DEEP
			sb.border_color = BRASS
			sb.set_border_width_all(3)
		"disabled":
			sb.bg_color = Color("8f8575")
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
		_:
			sb.bg_color = PARCHMENT
			sb.border_color = BRASS
			sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	return sb


## Destructive confirm (Give up Yes) — ember fill, gilt rim, cream Nunito.
static func danger_button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = DANGER_HOVER
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(3)
			sb.shadow_color = Color(0.85, 0.25, 0.15, 0.35)
			sb.shadow_size = 8
			sb.shadow_offset = Vector2(0, 2)
		"pressed":
			sb.bg_color = DANGER_PRESS
			sb.border_color = BRASS
			sb.set_border_width_all(3)
		"disabled":
			sb.bg_color = Color("5a4038")
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
		_:
			sb.bg_color = DANGER
			sb.border_color = BRASS
			sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	return sb


## Matching carved-crest confirmation card (Give Up ask).
static func confirm_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.75)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 28
	sb.content_margin_bottom = 28
	return sb


## Dress crest header title: Crimson Pro Bold + cream ink.
static func dress_crest_title(box) -> void:
	if box == null:
		return
	## FitLabelBox path (pause board title).
	if box.has_method("set_card_title_face"):
		box.font_color = TITLE_CREAM
		box.set_card_title_face(true, CREST_TITLE_FONT_PX)
		if box.has_method("set_outline"):
			box.set_outline(Color("100e0c"), 2)
		return
	## Plain Label fallback.
	if box is Label or box is Button:
		GameFonts.dress_card_title(box, CREST_TITLE_FONT_PX)
		box.add_theme_color_override("font_color", TITLE_CREAM)
		box.add_theme_color_override("font_outline_color", Color("100e0c"))
		box.add_theme_constant_override("outline_size", 2)


## Dress a pause-menu button: parchment + brass + Nunito Bold (survives FitButton).
static func dress_menu_button(b: Button, font_px: int = MENU_BTN_FONT_PX) -> void:
	if b == null:
		return
	b.set_meta("keep_font_override", true)
	b.set_meta("carved_crest", true)
	b.add_theme_stylebox_override("normal", menu_button_style("normal"))
	b.add_theme_stylebox_override("hover", menu_button_style("hover"))
	b.add_theme_stylebox_override("pressed", menu_button_style("pressed"))
	b.add_theme_stylebox_override("disabled", menu_button_style("disabled"))
	b.add_theme_stylebox_override("focus", menu_button_style("focus"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameFonts.dress_title(b, font_px)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("6b5a48"))
	## Clear wood-tag cream outline from slim_tag if it was applied earlier.
	b.add_theme_constant_override("outline_size", 0)


## Dress Give Up Yes as destructive; Nunito cream on ember.
static func dress_danger_button(b: Button, font_px: int = MENU_BTN_FONT_PX) -> void:
	if b == null:
		return
	b.set_meta("keep_font_override", true)
	b.set_meta("carved_crest", true)
	b.set_meta("carved_danger", true)
	b.add_theme_stylebox_override("normal", danger_button_style("normal"))
	b.add_theme_stylebox_override("hover", danger_button_style("hover"))
	b.add_theme_stylebox_override("pressed", danger_button_style("pressed"))
	b.add_theme_stylebox_override("disabled", danger_button_style("disabled"))
	b.add_theme_stylebox_override("focus", danger_button_style("focus"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameFonts.dress_title(b, font_px)
	b.add_theme_color_override("font_color", DANGER_INK)
	b.add_theme_color_override("font_hover_color", DANGER_INK)
	b.add_theme_color_override("font_pressed_color", DANGER_INK)
	b.add_theme_color_override("font_focus_color", DANGER_INK)
	b.add_theme_color_override("font_disabled_color", Color("a89888"))
	b.add_theme_constant_override("outline_size", 0)


## Dress Give Up No / cancel as the safe parchment sibling.
static func dress_safe_button(b: Button, font_px: int = MENU_BTN_FONT_PX) -> void:
	dress_menu_button(b, font_px)
	b.set_meta("carved_safe", true)
