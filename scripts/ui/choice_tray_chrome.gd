extends RefCounted
## Anchored Tabletop Choice Tray chrome (Visual Picker Option A, locked Dec 24 2026).
## Compact dark-oak + brass tray for Net / Knife / Magnet item-choice pop-ups.
## Crimson Pro Bold on the item title only; Nunito elsewhere. Rarity plaque uses
## Common / Uncommon / Rare only (no banned rank label). Presentation only.

const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const RankColors := preload("res://scripts/ui/rank_colors.gd")
const COPY := preload("res://scripts/player_copy.gd")

## Dark oak / brass palette (1680×1040).
const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const OAK_ROW := Color("2e2016")
const OAK_ROW_HOT := Color("3f2c1c")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const INK_CREAM := Color("f0e6d8")
const INK_SOFT := Color("d4c4a8")
const KEYCAP_FACE := Color("1a120c")
const SCRIM := Color(0.04, 0.03, 0.02, 0.42)

const TITLE_FS := 22
const PROMPT_FS := 14
const ROW_LABEL_FS := 17
const KEYCAP_FS := 15
const RIBBON_W := 56.0
const RIBBON_H := 16.0
const RIBBON_FS := 9
const ICON_HEAD := 40.0
const KEYCAP := Vector2(28.0, 26.0)


static func tray_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.65)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func row_style(state: String = "normal") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match state:
		"hover", "focus", "active":
			sb.bg_color = OAK_ROW_HOT
			sb.border_color = BRASS_BRIGHT
			sb.set_border_width_all(3)
			sb.shadow_color = Color(0.9, 0.75, 0.35, 0.28)
			sb.shadow_size = 6
			sb.shadow_offset = Vector2(0, 2)
		"pressed":
			sb.bg_color = OAK_DEEP
			sb.border_color = BRASS
			sb.set_border_width_all(3)
		_:
			sb.bg_color = OAK_ROW
			sb.border_color = BRASS_DIM
			sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func knife_tile_style(state: String = "normal") -> StyleBoxFlat:
	## Slightly taller padding for side-by-side Knife targets.
	var sb := row_style(state)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func keycap_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = KEYCAP_FACE
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


static func icon_tile_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_DIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(7)
	return sb


static func rank_caps(rank: int) -> String:
	## COMMON / UNCOMMON / RARE — player-facing rarity words only.
	return COPY.item_rank_name(clampi(rank, 1, 3)).to_upper()


static func metal(tier: int) -> Color:
	return RankColors.metal(clampi(tier, 1, 3))


static func make_rarity_plaque(tier: int) -> Control:
	## Small inner rarity plaque matching Wave 2 item-callout ribbon language.
	var chip := Control.new()
	chip.name = "RarityPlaque"
	chip.custom_minimum_size = Vector2(RIBBON_W, RIBBON_H)
	chip.size = Vector2(RIBBON_W, RIBBON_H)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("rank_caps", rank_caps(tier))
	chip.set_meta("metal", metal(tier))
	chip.draw.connect(_paint_rarity_plaque.bind(chip))
	return chip


static func _paint_rarity_plaque(chip: Control) -> void:
	var rect := Rect2(Vector2.ZERO, chip.size)
	if rect.size.x < 4.0:
		return
	var m: Color = chip.get_meta("metal", RankColors.BOSS)
	var caps: String = str(chip.get_meta("rank_caps", ""))
	chip.draw_rect(rect, m, true)
	chip.draw_rect(rect.grow(-1.0), m.darkened(0.18), false, 1.0)
	chip.draw_line(
		rect.position + Vector2(2, 2),
		rect.position + Vector2(rect.size.x - 2, 2),
		m.lightened(0.35),
		1.5
	)
	var gleam := Color(1.0, 0.95, 0.7, 0.45)
	chip.draw_rect(
		Rect2(rect.position.x + rect.size.x * 0.15, rect.position.y + 3.0, rect.size.x * 0.22, rect.size.y - 6.0),
		gleam,
		true
	)
	var font: Font = GameFonts.body_bold()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null or caps == "":
		return
	var fs := RIBBON_FS
	var tsz := font.get_string_size(caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var origin := Vector2(
		(rect.size.x - tsz.x) * 0.5,
		(rect.size.y - font.get_height(fs)) * 0.5 + font.get_ascent(fs)
	)
	var dark := Color("1a1008")
	chip.draw_string(font, origin + Vector2(1, 1), caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)
	chip.draw_string(font, origin, caps, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)


static func make_brass_caret_tex(w: int = 22, h: int = 12) -> Texture2D:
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


static func dress_prompt(lab: Label, px: int = PROMPT_FS) -> void:
	GameFonts.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", INK_SOFT)


static func dress_row_label(lab: Label, px: int = ROW_LABEL_FS) -> void:
	GameFonts.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", INK_CREAM)


static func dress_keycap(lab: Label, px: int = KEYCAP_FS) -> void:
	GameFonts.dress_body(lab, px, true)
	lab.add_theme_color_override("font_color", BRASS_BRIGHT)
