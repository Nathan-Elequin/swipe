extends RefCounted
## Storybook Framed Vista chrome (Visual Picker Option A, locked Dec 24 2026).
## Shared by the Title Screen and Opening Cutscene: warm matte, gilt rim, parchment
## buttons, Nunito body / Crimson Pro key titles only. Presentation only — no save /
## cutscene trigger changes.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Warm storybook palette (1680×1040).
const GROUND := Color("120e0b")
const MATTE := Color("1c1510")
const MATTE_INNER := Color("241c15")
const GILT := Color("c9a45c")
const GILT_BRIGHT := Color("e8c36a")
const GILT_DIM := Color("8a693e")
const PARCHMENT := Color("f0e6d8")
const PARCHMENT_DEEP := Color("e4d4b8")
const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")
const TITLE_CREAM := Color("fff3d6")
const CAPTION_CREAM := Color("f4ede3")

## Title screen layout (viewport px).
const DESIGN := Vector2(1680.0, 1040.0)
## Outer matte inset from the viewport edge.
const MATTE_INSET := 20.0
## Living vista window inside the matte (left of the button stack so the scene breathes).
const VISTA_RECT := Rect2(56, 156, 1120, 700)
## Crisp Spinheritance wordmark (Crimson Pro) above the framed vista.
## Height matches Crimson Pro Bold at TITLE_FONT_PX (Label min size ~107).
const TITLE_RECT := Rect2(56, 36, 1120, 110)
const TITLE_FONT_PX := 78
## Parchment / gilt button stack on the right matte.
## Tall enough for four parchment rows (New/Continue + Settings + Matchup + Feedback).
const MENU_RECT := Rect2(1220, 180, 400, 460)
const MENU_ROW_H := 88.0
const MENU_ROW_GAP := 14.0
const TAG_SIZE := Vector2(360, 68)


## Outer storybook page / matte (fills most of the viewport).
static func matte_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = MATTE
	sb.border_color = GILT_DIM
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.65)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


## Ornate gilt frame around the living vista (title) or cutscene plate.
static func vista_frame_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = MATTE_INNER
	sb.border_color = GILT
	sb.border_width_left = 6
	sb.border_width_top = 6
	sb.border_width_right = 6
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.7)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 6)
	## Inner parchment lip so the plate reads as a storybook window.
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## Warm parchment + gilt button (idle / hover / press / focus).
static func button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = PARCHMENT
			sb.border_color = GILT_BRIGHT
			sb.set_border_width_all(3)
		"pressed":
			sb.bg_color = PARCHMENT_DEEP
			sb.border_color = GILT
			sb.set_border_width_all(3)
		"disabled":
			sb.bg_color = Color("8f8575")
			sb.border_color = GILT_DIM
			sb.set_border_width_all(2)
		_:
			sb.bg_color = PARCHMENT
			sb.border_color = GILT
			sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	if state == "hover" or state == "focus":
		sb.shadow_color = Color(0.9, 0.75, 0.35, 0.28)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 2)
	return sb


## Dress a title-menu / cutscene chrome button as parchment + gilt (Nunito Bold).
static func dress_parchment_button(b: Button, font_px: int = 26) -> void:
	if b == null:
		return
	b.add_theme_stylebox_override("normal", button_style("normal"))
	b.add_theme_stylebox_override("hover", button_style("hover"))
	b.add_theme_stylebox_override("pressed", button_style("pressed"))
	b.add_theme_stylebox_override("disabled", button_style("disabled"))
	b.add_theme_stylebox_override("focus", button_style("focus"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameFonts.dress_title(b, font_px)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("6b5a48"))


## Opening-cutscene caption bar: parchment plate with gilt rim (Nunito, high contrast).
static func caption_bar_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f2")
	sb.border_color = GILT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb


## Dress cutscene caption RichTextLabel: Nunito + cream ink + outline for legibility.
static func dress_caption(rtl: RichTextLabel, font_px: int = 42) -> void:
	if rtl == null:
		return
	GameFonts.dress_rtl(rtl, font_px)
	rtl.add_theme_color_override("default_color", CAPTION_CREAM)
	rtl.add_theme_constant_override("outline_size", 3)
	rtl.add_theme_color_override("font_outline_color", Color("100e0c"))
	rtl.clip_contents = true


## Key title only — Crimson Pro Bold "Spinheritance".
static func dress_game_title(lab: Label, font_px: int = TITLE_FONT_PX) -> void:
	if lab == null:
		return
	GameFonts.dress_card_title(lab, font_px)
	lab.add_theme_color_override("font_color", TITLE_CREAM)
	lab.add_theme_color_override("font_shadow_color", Color("100e0c"))
	lab.add_theme_constant_override("shadow_offset_x", 0)
	lab.add_theme_constant_override("shadow_offset_y", 5)
	lab.add_theme_constant_override("outline_size", 0)
