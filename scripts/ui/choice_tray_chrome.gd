extends RefCounted
## Anchored Tabletop Choice Tray chrome (Visual Picker Option A, compacted Dec 25 2026).
## Slim dark-oak + brass tray for Net / Knife / Magnet item-choice pop-ups.
## Header: small icon + Crimson Pro Bold item name only. Rows: keycap + Nunito label.
## No rarity plaque, no prompt subtitle. Presentation only.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Dark oak / brass palette (1680×1040).
const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const OAK_ROW := Color("2e2016")
const OAK_ROW_HOT := Color("3f2c1c")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const INK_CREAM := Color("f0e6d8")
const KEYCAP_FACE := Color("1a120c")
## Soft dim only — the oak tray itself stays fully opaque (Dec 24 audit).
const SCRIM := Color(0.04, 0.03, 0.02, 0.28)

const TITLE_FS := 18
const ROW_LABEL_FS := 15
const KEYCAP_FS := 13
const ICON_HEAD := 28.0
const KEYCAP := Vector2(24.0, 22.0)


static func tray_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func row_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus", "active":
			sb.bg_color = OAK_ROW_HOT
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(2)
			sb.shadow_color = Color(0.9, 0.75, 0.35, 0.22)
			sb.shadow_size = 4
			sb.shadow_offset = Vector2(0, 1)
		"pressed":
			sb.bg_color = OAK_DEEP
			sb.border_color = BRASS
			sb.set_border_width_all(2)
		_:
			sb.bg_color = OAK_ROW
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func knife_tile_style(state: String = "normal") -> StyleBoxFlat:
	## Compact side-by-side Knife targets — same padding as rows.
	return row_style(state)


static func keycap_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = KEYCAP_FACE
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	return sb


static func icon_tile_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_DIM
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	return sb


static func make_brass_caret_tex(w: int = 18, h: int = 10) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var half := int(round(float(y + 1) * float(w) / float(h) * 0.5))
		var x0 := w / 2 - half
		var x1 := w / 2 + half
		for x in range(maxi(x0, 0), mini(x1 + 1, w)):
			var edge := x == x0 or x == x1 or y == h - 1
			## Brass fill with darker tip outline.
			img.set_pixel(x, y, BRASS_DIM if edge else BRASS)
	return ImageTexture.create_from_image(img)


static func dress_item_title(lab: Label, px: int = TITLE_FS) -> void:
	GameFonts.dress_card_title(lab, px)
	lab.add_theme_color_override("font_color", INK_CREAM)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 2)


static func dress_row_label(lab: Label, px: int = ROW_LABEL_FS) -> void:
	GameFonts.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", INK_CREAM)


static func dress_keycap(lab: Label, px: int = KEYCAP_FS) -> void:
	GameFonts.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", BRASS_BRIGHT)
