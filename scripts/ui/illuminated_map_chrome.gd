extends RefCounted
## Illuminated Parchment Chart chrome (Visual Picker Option A, locked Dec 24 2026).
## Grandpa's Map / Lantern Route presentation only — warm aged folio, gilt cartographic
## flourishes, lantern-stop glows, parchment hover capsules with Option B keyword chips.
## Navigation, unlock math, and player-facing copy stay elsewhere.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const UX := preload("res://scripts/ux_style.gd")

## Warm aged parchment folio (1680×1040).
const SCRIM := Color("1a1410")
const PARCHMENT := Color("f0e6d8")
const PARCHMENT_DEEP := Color("e4d4b8")
const PARCHMENT_SHADE := Color("d8c4a0")
const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")
const GILT := Color("c9a45c")
const GILT_BRIGHT := Color("e8c36a")
const GILT_DIM := Color("8a693e")
const LANTERN_CORE := Color("ffc24a")
const LANTERN_HALO := Color("ffd88a")
const LANTERN_DIM := Color("a89c88")
const TITLE_CREAM := Color("fff3d6")

## Folio frame inset from the 1680×1040 sheet edge.
const FOLIO_INSET := 14.0
const FOLIO_BORDER := 5.0
const COMPASS_AT := Vector2(1510, 900)
const COMPASS_R := 46.0

## Hover capsule (boss / Deadly walker) sizing.
const CAPSULE_RADIUS := 10
const CAPSULE_PAD_X := 12
const CAPSULE_PAD_Y := 10


## Outer gilt folio rim drawn over the held plate (look only).
static func folio_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = GILT
	sb.set_border_width_all(int(FOLIO_BORDER))
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


## Inner parchment lip just inside the gilt rim.
static func folio_lip_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = PARCHMENT_SHADE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb


## Boss / Deadly hover ability capsule — warm parchment + gilt (not the old dark inspect).
static func capsule_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, 0.97)
	sb.border_color = GILT
	sb.set_border_width_all(3)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.4)
	sb.content_margin_left = CAPSULE_PAD_X
	sb.content_margin_right = CAPSULE_PAD_X
	sb.content_margin_top = CAPSULE_PAD_Y
	sb.content_margin_bottom = CAPSULE_PAD_Y
	sb.set_corner_radius_all(CAPSULE_RADIUS)
	return sb


## Small name plaque inside the capsule (Crimson Pro title sits on this).
static func title_plaque_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCHMENT_DEEP
	sb.border_color = GILT_DIM
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.set_corner_radius_all(8)
	return sb


## Stamp tip / route label chrome — parchment plate, Nunito body.
static func tip_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, 0.96)
	sb.border_color = GILT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


## Route ink colours (clear cartographic dash).
static func route_ink_color() -> Color:
	return INK


static func route_gilt_color() -> Color:
	return GILT_DIM


## Lantern-stop glow for unlocked / active / cleared / locked.
static func stop_core(kind: String) -> Color:
	match kind:
		"active":
			return LANTERN_CORE
		"cleared":
			return Color("e8b85a")
		"unlocked":
			return Color("d4a85c")
		_:
			return LANTERN_DIM


static func stop_halo_alpha(kind: String) -> float:
	match kind:
		"active":
			return 0.42
		"cleared":
			return 0.28
		"unlocked":
			return 0.22
		_:
			return 0.08


## Dress biome / boss name — Crimson Pro Bold only.
static func dress_biome_title(lab: Label, font_px: int = 22) -> void:
	if lab == null:
		return
	GameFonts.dress_card_title(lab, font_px)
	lab.add_theme_color_override("font_color", INK)
	lab.add_theme_color_override("font_outline_color", PARCHMENT)
	lab.add_theme_constant_override("outline_size", 3)


## Dress route labels / UI chrome / hover body — Nunito.
static func dress_route_label(lab: Control, font_px: int = 16, soft: bool = false) -> void:
	if lab == null:
		return
	GameFonts.dress_body(lab, font_px, true)
	var ink: Color = INK_SOFT if soft else INK
	lab.add_theme_color_override("font_color", ink)
	lab.add_theme_color_override("font_outline_color", PARCHMENT)
	if lab.get_theme_constant("outline_size", "Label") < 2:
		lab.add_theme_constant_override("outline_size", 3)


## Paint ability body with Option B tinted keyword chips (paper inks for parchment).
static func paint_ability(plain: String) -> String:
	var raw: String = plain.strip_edges()
	if raw == "" or raw == "---":
		return ""
	return UX.paint(raw, true, "#C45A4A", "", false, true, false, PackedStringArray(), PackedStringArray(), true)


## Dress a RichTextLabel for capsule ability body (Nunito + dark ink on parchment).
static func dress_ability_rtl(rtl: RichTextLabel, font_px: int = 16) -> void:
	if rtl == null:
		return
	GameFonts.dress_rtl(rtl, font_px)
	rtl.add_theme_color_override("default_color", INK)
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
