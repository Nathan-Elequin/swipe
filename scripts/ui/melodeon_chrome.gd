extends RefCounted
## Snatchwick Melodeon — Storybook Tavern Jukebox chrome (Visual Picker Option C,
## locked Batch 4). Warm dark oak + brass + firefly glow. Presentation only.
## Nunito for track list / dials / UI; Crimson Pro Bold for jukebox + track titles.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Tavern palette (1680×1040).
const GROUND := Color("0c0907")
const OAK := Color("1a120e")
const OAK_LIT := Color("2a1c14")
const OAK_RIM := Color("3d2818")
const BRASS := Color("c9a45c")
const BRASS_HOT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const BRASS_PIPE := Color("a67c3a")
const FIREFLY := Color("d6ff6a")
const FIREFLY_GLOW := Color("9ad43a")
const PARCHMENT := Color("f0e6d8")
const INK := Color("3a2414")
const CREAM := Color("fff3d6")
const CREAM_SOFT := Color("e8d9b8")
const TRACK_IDLE := Color("241810")
const TRACK_HOT := Color("3a2818")
const TRACK_GLOW := Color("4a3810")

const DESIGN := Vector2(1680.0, 1040.0)
## Main oak cabinet on the play surface — full panel + Done stay inside 1680×1040.
const CAB_POS := Vector2(120.0, 48.0)
const CAB_SIZE := Vector2(1440.0, 920.0)
## Firefly lantern well (left of the track list).
const JAR_RECT := Rect2(48.0, 160.0, 220.0, 300.0)
## Brass conduit from jar to the track mechanism.
const CONDUIT_FROM := Vector2(268.0, 300.0)
const CONDUIT_TO := Vector2(420.0, 300.0)
## Track card column.
const TRACK_POS := Vector2(440.0, 140.0)
const TRACK_SIZE := Vector2(520.0, 380.0)
const TRACK_ROW_H := 80.0
const TRACK_GAP := 10.0
## Volume dials sit clear below now-playing + station strip (no title/volume overlap).
const DIAL_ROW_Y := 700.0
## Done tag (choice_tag 80×16 → 320×64) inset from the oak right/bottom rim.
const DONE_INSET := Vector2(340.0, 80.0)


## Outer oak cabinet with brass rim (storybook tavern body).
## Fully opaque fill — Trophy Wall must never read through the plate.
static func cabinet_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OAK.r, OAK.g, OAK.b, 1.0)
	sb.border_color = BRASS
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.7)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 10)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


## Inner recessed oak panel (track well / dial bay).
static func recess_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OAK_LIT.r, OAK_LIT.g, OAK_LIT.b, 1.0)
	sb.border_color = OAK_RIM
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## Glass lantern / jar around Gloria.
static func jar_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.06, 0.55)
	sb.border_color = BRASS_HOT
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(110)
	sb.shadow_color = Color(FIREFLY.r, FIREFLY.g, FIREFLY.b, 0.35)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(0, 0)
	return sb


## Glowing track card — idle / hover / selected / muted (music at 0).
static func track_style(state: String = "idle") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"selected":
			sb.bg_color = TRACK_GLOW
			sb.border_color = FIREFLY
			sb.set_border_width_all(3)
			sb.shadow_color = Color(FIREFLY.r, FIREFLY.g, FIREFLY.b, 0.45)
			sb.shadow_size = 10
			sb.shadow_offset = Vector2(0, 0)
		"hover":
			sb.bg_color = TRACK_HOT
			sb.border_color = BRASS_HOT
			sb.set_border_width_all(3)
			sb.shadow_color = Color(BRASS_HOT.r, BRASS_HOT.g, BRASS_HOT.b, 0.28)
			sb.shadow_size = 6
			sb.shadow_offset = Vector2(0, 2)
		"muted":
			sb.bg_color = Color("18120e")
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
		_:
			sb.bg_color = TRACK_IDLE
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


## Brass plaque step button (+ / −).
static func plaque_button_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus":
			sb.bg_color = Color("3a2818")
			sb.border_color = BRASS_HOT
		"pressed":
			sb.bg_color = Color("2a1c14")
			sb.border_color = BRASS
		"disabled":
			sb.bg_color = Color("1a120e")
			sb.border_color = BRASS_DIM
		_:
			sb.bg_color = Color("2a1c14")
			sb.border_color = BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


## Crimson Pro Bold — jukebox headline / now-playing track title only.
static func dress_jukebox_title(lab: Label, font_px: int = 42) -> void:
	if lab == null:
		return
	GameFonts.dress_card_title(lab, font_px)
	lab.add_theme_color_override("font_color", CREAM)
	lab.add_theme_color_override("font_shadow_color", Color("100e0c"))
	lab.add_theme_constant_override("shadow_offset_x", 0)
	lab.add_theme_constant_override("shadow_offset_y", 4)
	lab.add_theme_constant_override("outline_size", 0)


## Nunito for track rows, dials, Done, tips.
static func dress_ui(c: Control, font_px: int = 22, bold: bool = false) -> void:
	if c == null:
		return
	if bold:
		GameFonts.dress_title(c, font_px)
	else:
		GameFonts.dress_body(c, font_px, true)
	c.add_theme_color_override("font_color", CREAM)
	c.add_theme_color_override("font_outline_color", Color("100e0c"))
	c.add_theme_constant_override("outline_size", 4)


static func dress_ui_button(b: Button, font_px: int = 22) -> void:
	if b == null:
		return
	dress_ui(b, font_px, true)
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color("6b5a48"))
	b.add_theme_stylebox_override("normal", plaque_button_style("normal"))
	b.add_theme_stylebox_override("hover", plaque_button_style("hover"))
	b.add_theme_stylebox_override("pressed", plaque_button_style("pressed"))
	b.add_theme_stylebox_override("disabled", plaque_button_style("disabled"))
	b.add_theme_stylebox_override("focus", plaque_button_style("focus"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
