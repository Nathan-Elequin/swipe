extends RefCounted
## Shared Visual Picker chrome for New Unlocks (Items & Monsters / Biomes).
## Heirloom Trunk (items), Looming Spotlight Stage (monsters), Portal Ignition (biomes).
## Presentation only — no unlock math. Never shows the word "Tier".

const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const UX := preload("res://scripts/ux_style.gd")
const FILTER := preload("res://scripts/cabin/journal_filter.gd")
const KW := preload("res://scripts/keyword_defs.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")

## Prefer the UI unlock trunk (pixel-art, 168×112); cabin props path is the fallback.
const TRUNK_OPEN_UI := "res://assets/ui/unlock/trunk_open.png"
const TRUNK_OPEN := "res://assets/dungeon/home/props/trunk_open.png"
const ATK_ICON := "res://assets/ui/icons/atk_burst_single_s24_2x.png"

## Cabin warmth for the heirloom trunk panel.
const TRUNK_WOOD := Color("3a2414")
const TRUNK_WOOD_LIT := Color("5a3a24")
const TRUNK_PAPER := Color("f0e6d8")
const TRUNK_INK := Color("3a2414")
const TRUNK_MUTED := Color("5a3a22")
const TRUNK_GOLD := Color("c9a227")

## Looming spotlight stage (monsters).
const STAGE_VOID := Color("0a0810")
const STAGE_INK := Color("f0e6d8")
const STAGE_MUTED := Color("a89888")
const STAGE_SPOT := Color(0.95, 0.82, 0.45, 0.22)

## Portal Ignition cinemascope.
const PORTAL_FRAME := Color("1a1014")
const STIRRING_INK := Color("e6d7c4")


static func item_rank_name(tier: int) -> String:
	return COPY.item_rank_name(clampi(tier, 1, 3))


static func monster_rank_name(tier: int) -> String:
	return COPY.monster_rank_name(clampi(tier, 1, 3))


static func metal(tier: int) -> Color:
	return RANKS.metal(clampi(tier, 1, 3))


static func trunk_panel_style(tier: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1c14")
	sb.border_color = metal(tier)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func stage_panel_style(tier: int, boss: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("14101a")
	sb.border_color = Color("c41e1e") if boss else metal(tier)
	sb.set_border_width_all(5 if boss or tier >= 3 else 4)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.02, 0.0, 0.05, 0.7)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	return sb


static func rarity_badge(kind: String, tier: int) -> PanelContainer:
	## Common / Uncommon / Rare or Minion / Elite / Boss — never "Tier".
	var label_s := item_rank_name(tier) if kind == "item" else monster_rank_name(tier)
	var rim: Color = metal(tier)
	var wrap := PanelContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(rim.r, rim.g, rim.b, 0.22)
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	wrap.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = label_s
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(lab, 14, true)
	lab.add_theme_color_override("font_color", rim.lightened(0.15))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	wrap.add_child(lab)
	return wrap


static func keyword_chips_bb(ability: String, for_item: bool = true, on_paper: bool = false) -> String:
	## `for_item` kept for call-site clarity; keyword scan is the same either way.
	## `on_paper`: parchment tags use brown paper inks. Unlock dark cards must stay false
	## so Attack / Keep read as bright chips (not #6A3C00 on brown wood).
	if for_item:
		pass
	var row := {"ability": ability}
	var kids: Array = FILTER.keywords_in_row(row)
	var pills: PackedStringArray = PackedStringArray()
	for kid in kids:
		var title: String = KW.title_of(str(kid))
		var ink: String = UX.ALWAYS
		match str(kid):
			"attack":
				ink = UX.ATK
			"block":
				ink = UX.BLK
			"hp":
				ink = UX.HP
			"spin", "on_spin", "spin_me":
				ink = UX.SPIN
			"defeated":
				ink = UX.VAR
			"heal":
				ink = UX.HEAL
			_:
				ink = UX.ALWAYS
		pills.append(UX.chip_bbcode(title, str(kid), ink, on_paper, true))
	return "  ".join(pills)


static func painted_ability(ability: String, for_item: bool = true, on_paper: bool = false) -> String:
	## Unlock dark panels (Will / Pool / codesigner): on_paper=false → bright Option B inks.
	## Parchment tags (trophy board): pass on_paper=true.
	## Do not pass for_item as UX.paint's paper_inks — that painted Attack/Keep brown.
	if for_item:
		pass
	var line := ability.strip_edges()
	if line == "" or line == "---":
		return ""
	return UX.paint(
		resolve_step_markers(line),
		true,
		"#E07A7A",
		"",
		false,
		true,
		false,
		PackedStringArray(),
		PackedStringArray(),
		on_paper
	)


## Abacus / cycle cards author `(1), (2)…` or `{1} then {2}…` as step markers.
## Journal and inspect must never leak raw `{1}` / `(1)` template tokens.
static func resolve_step_markers(text: String) -> String:
	var out := text
	## Brace templates first: {1} → 1
	var brace := RegEx.new()
	if brace.compile("\\{(\\d+)\\}") == OK:
		out = brace.sub(out, "$1", true)
	## Parenthetical step markers: (1), (2) → 1, 2 (leave other parens alone when not a lone digit).
	var paren := RegEx.new()
	if paren.compile("\\((\\d+)\\)") == OK:
		out = paren.sub(out, "$1", true)
	return out


static func make_ability_rtl(px: int = 16, ink: Color = TRUNK_INK, dark_panel: bool = false) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.add_theme_color_override("default_color", ink)
	## Dark unlock wood / void panels: outline so body + chips stay readable.
	if dark_panel:
		rtl.add_theme_color_override("font_outline_color", Color("100e0c"))
		rtl.add_theme_constant_override("outline_size", 4)
	GAME_FONTS.dress_rtl(rtl, px)
	return rtl


static func fill_ability_block(rtl: RichTextLabel, ability: String, for_item: bool, chips_rtl: RichTextLabel = null, on_paper: bool = false) -> void:
	var chips := keyword_chips_bb(ability, for_item, on_paper)
	if chips_rtl != null:
		chips_rtl.bbcode_enabled = true
		chips_rtl.text = chips
		chips_rtl.visible = chips.strip_edges() != ""
	rtl.bbcode_enabled = true
	rtl.text = painted_ability(ability, for_item, on_paper)


static func trunk_texture() -> Texture2D:
	if ResourceLoader.exists(TRUNK_OPEN_UI):
		return load(TRUNK_OPEN_UI) as Texture2D
	if ResourceLoader.exists(TRUNK_OPEN):
		return load(TRUNK_OPEN) as Texture2D
	return null


static func atk_texture() -> Texture2D:
	if ResourceLoader.exists(ATK_ICON):
		return load(ATK_ICON) as Texture2D
	return null


static func is_boss_id(card_id: String, tier: int) -> bool:
	var id := card_id.to_lower()
	return tier >= 3 or id in ["dragon", "slime_boss", "vampire"]


## Draw a soft spotlight ellipse into a Control's `_draw` (caller supplies canvas).
static func draw_spotlight(ci: CanvasItem, center: Vector2, reach: float, pulse: float = 0.5) -> void:
	ci.draw_circle(center, reach, Color(STAGE_SPOT.r, STAGE_SPOT.g, STAGE_SPOT.b, 0.10 + 0.08 * pulse))
	ci.draw_circle(center, reach * 0.55, Color(1.0, 0.92, 0.7, 0.08 + 0.06 * pulse))
	ci.draw_arc(center, reach * 0.9, 0, TAU, 64, Color(0.91, 0.72, 0.32, 0.18 + 0.1 * pulse), 2.5, true)


## Subtle per-plaque spotlight for the Pool1 bucket monsters panel.
## One narrow cone centered on the card + a small low-alpha floor ellipse (~card width).
## No concentric rings / blob pools — cards and stats stay readable.
static func draw_plaque_spotlight(
	ci: CanvasItem,
	floor_center: Vector2,
	card_w: float,
	beam_h: float,
	pulse: float = 0.5
) -> void:
	var w: float = maxf(40.0, card_w)
	var top := Vector2(floor_center.x, maxf(4.0, floor_center.y - beam_h))
	## Narrow cone — tip above the plaque, base ~card width at the floor.
	var half_top := 3.5 + 1.2 * pulse
	var half_bot := w * 0.38
	var col := Color(0.98, 0.90, 0.62, 0.14 + 0.05 * pulse)
	var hot := Color(1.0, 0.95, 0.78, 0.18 + 0.06 * pulse)
	ci.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-half_top, 0),
		top + Vector2(half_top, 0),
		floor_center + Vector2(half_bot, 2),
		floor_center + Vector2(-half_bot, 2),
	]), col)
	ci.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-half_top * 0.4, 0),
		top + Vector2(half_top * 0.4, 0),
		floor_center + Vector2(half_bot * 0.35, 1),
		floor_center + Vector2(-half_bot * 0.35, 1),
	]), hot)
	## Small floor ellipse under the card bottom (~card width, low alpha). No rings.
	var rx: float = w * 0.42
	var ry: float = maxf(7.0, w * 0.11)
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = TAU * float(i) / 24.0
		pts.append(floor_center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, Color(1.0, 0.95, 0.80, 0.10 + 0.04 * pulse))


## Downward spotlight beam + floor pool (Looming Spotlight Stage).
static func draw_spotlight_beam(ci: CanvasItem, floor_center: Vector2, beam_h: float, pulse: float = 0.5) -> void:
	var top := Vector2(floor_center.x, maxf(8.0, floor_center.y - beam_h))
	var half_top := 22.0 + 8.0 * pulse
	var half_bot := 78.0 + 20.0 * pulse
	## Soft cone — bright enough to read on STAGE_VOID, never opaque over card text.
	var col := Color(0.95, 0.86, 0.55, 0.18 + 0.08 * pulse)
	var hot := Color(1.0, 0.94, 0.72, 0.26 + 0.10 * pulse)
	ci.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-half_top, 0),
		top + Vector2(half_top, 0),
		floor_center + Vector2(half_bot, 8),
		floor_center + Vector2(-half_bot, 8),
	]), col)
	ci.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-half_top * 0.45, 0),
		top + Vector2(half_top * 0.45, 0),
		floor_center + Vector2(half_bot * 0.4, 4),
		floor_center + Vector2(-half_bot * 0.4, 4),
	]), hot)
	## Floor pool under the figure — must read as a light circle on the stage floor.
	draw_spotlight(ci, floor_center, half_bot * 1.05, pulse)
	ci.draw_circle(floor_center, half_bot * 0.55, Color(1.0, 0.95, 0.8, 0.22 + 0.08 * pulse))
	ci.draw_circle(floor_center, half_bot * 0.28, Color(1.0, 0.97, 0.85, 0.28 + 0.08 * pulse))
	ci.draw_arc(floor_center, half_bot * 0.7, 0.0, TAU, 48, Color(0.95, 0.82, 0.45, 0.38 + 0.1 * pulse), 2.8, true)


## Widescreen portal frame glow for biome ignition.
static func draw_portal_glow(ci: CanvasItem, rect: Rect2, tint: Color, pulse: float = 0.5) -> void:
	var edge := Color(tint.r, tint.g, tint.b, 0.35 + 0.15 * pulse)
	ci.draw_rect(rect.grow(10.0), Color(tint.r, tint.g, tint.b, 0.08 + 0.04 * pulse), true)
	ci.draw_rect(rect, Color(0.05, 0.03, 0.04, 0.85), true)
	## Embers along the letterbox bars.
	var bar_h: float = maxf(36.0, rect.size.y * 0.08)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, bar_h), Color(0, 0, 0, 0.92), true)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - bar_h, rect.size.x, bar_h), Color(0, 0, 0, 0.92), true)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y + bar_h - 2.0, rect.size.x, 3.0), edge, true)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - bar_h - 1.0, rect.size.x, 3.0), edge, true)


static func stirring_title() -> String:
	## Nathan's locked Visual Picker phrase for the biome forecast strip.
	return COPY.text("will.reveal.stirring_next", "Stirring Next")


static func stirring_hint() -> String:
	return COPY.text(
		"will.reveal.stirring_hint",
		"Threats the Will may reveal next — anywhere in the mountain, not only this place."
	)
