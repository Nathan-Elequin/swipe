extends RefCounted
## Wide Hearthside Dialogue Banner chrome (Visual Picker Option A, locked Dec 24 2026).
## Warm dark-oak + gilt/brass frame over a wide parchment/linen strip across the lower
## vista. Shared by the new-player intro talk overlay. Presentation only — no copy,
## progression, skip/advance, save flags, or cabin handoff changes.
## Fonts: Nunito body / buttons / labels; Crimson Pro Bold only for speaker accents.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Warm hearthside palette (1680×1040).
const GROUND := Color("100e0c")
const OAK_DEEP := Color("1a120c")
const OAK := Color("24180f")
const OAK_LIP := Color("3a2818")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const LINEN := Color("f2e8d4")
const LINEN_DEEP := Color("e4d4b8")
const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")
const SPEAKER_INK := Color("6e4a12")

## Banner geometry on the design viewport.
const DESIGN := Vector2(1680.0, 1040.0)
const BANNER_MARGIN_X := 48.0
const BANNER_BOTTOM := 28.0
## Taller strip so multi-line Nib / intro lines keep bottom padding (batch 3).
const BANNER_H := 300.0
const BANNER_W := DESIGN.x - BANNER_MARGIN_X * 2.0
const PORTRAIT_WELL := Vector2(196.0, 220.0)
const PORTRAIT_FACE := Vector2(168.0, 200.0)
const BODY_FONT_PX := 28
const SPEAKER_FONT_PX := 30
const BTN_FONT_PX := 24
const BTN_SIZE := Vector2(168.0, 56.0)


## Outer dark-oak plate with gilt/brass rim (the hearthside banner).
static func banner_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.border_width_left = 5
	sb.border_width_top = 5
	sb.border_width_right = 5
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.7)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 14
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


## Inner parchment / linen dialogue strip (sits inside the oak frame).
static func linen_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = LINEN
	sb.border_color = BRASS_DIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 20
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb


## Crisp portrait housing on the left — oak well with brass lip.
static func portrait_well_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Parchment + gilt continue / skip / back button.
static func button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = LINEN
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(3)
			sb.shadow_color = Color(0.9, 0.75, 0.35, 0.28)
			sb.shadow_size = 6
			sb.shadow_offset = Vector2(0, 2)
		"pressed":
			sb.bg_color = LINEN_DEEP
			sb.border_color = BRASS
			sb.set_border_width_all(3)
		"disabled":
			sb.bg_color = Color("8f8575")
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
		_:
			sb.bg_color = LINEN
			sb.border_color = BRASS
			sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	return sb


## Dress Skip / Back / Next as parchment + gilt (Nunito Bold).
static func dress_banner_button(b: Button, font_px: int = BTN_FONT_PX) -> void:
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
	b.add_theme_color_override("font_hover_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("6b5a48"))


## Dialogue body — Nunito, ink on linen.
static func dress_body(rtl: RichTextLabel, font_px: int = BODY_FONT_PX) -> void:
	if rtl == null:
		return
	GameFonts.dress_rtl(rtl, font_px)
	rtl.add_theme_color_override("default_color", INK)
	rtl.add_theme_constant_override("outline_size", 0)
	rtl.add_theme_constant_override("line_separation", 4)


## Speaker accent — Crimson Pro Bold only (FitLabelBox.set_card_title_face).
static func dress_speaker(lab: Control, font_px: int = SPEAKER_FONT_PX) -> void:
	if lab == null:
		return
	if lab.has_method("set_card_title_face"):
		lab.call("set_card_title_face", true, font_px)
	else:
		GameFonts.dress_card_title(lab, font_px)
	if lab.get("font_color") != null:
		lab.set("font_color", SPEAKER_INK)
	lab.add_theme_color_override("font_color", SPEAKER_INK)
	if lab.has_method("set_outline"):
		## No outline on linen — keep the speaker crisp.
		lab.call("set_outline", Color(0, 0, 0, 0), 0)


## Bottom-left origin for the wide banner on a viewport size.
static func banner_rect(vp: Vector2 = DESIGN) -> Rect2:
	var w: float = mini(BANNER_W, maxf(480.0, vp.x - BANNER_MARGIN_X * 2.0))
	var x: float = (vp.x - w) * 0.5
	var y: float = maxf(BANNER_BOTTOM, vp.y - BANNER_H - BANNER_BOTTOM)
	return Rect2(x, y, w, BANNER_H)
