extends "res://scripts/ui/parchment_card.gd"
## Run Postcard — Dark-Oak Heirloom Keepsake Card (Visual Picker Option B, core-only).
## Locked Dec 24–25 2026: framed dark-oak & brass keepsake, panoramic biome vista,
## centered glowing gold score plaque, 2-column Bosses / Left Behind (gray slash),
## core highlight chips, Copy / Save / Close. Silly postcard extras (wish-you-were-here
## quotes, Sprout celebration, sign-off fluff, novelty postage) are tabled — not shown.
## Does not change haul math, victory codes, unlocks, or save writes.
## Fonts: Nunito for UI / scores / chips / buttons; Crimson Pro Bold only for boss titles.

signal copied(text: String)
signal picture_saved(where: String)

const COPY := preload("res://scripts/player_copy.gd")
const RECORD := preload("res://scripts/run_record.gd")
const PICTURE := preload("res://scripts/ui/postcard_picture.gd")
const BESTS := preload("res://scripts/run_bests.gd")
const HAUL := preload("res://scripts/haul_score.gd")
const WILL := preload("res://scripts/will_tally.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const RANK := preload("res://scripts/ui/rank_colors.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

## Near-full keepsake on 1680×1040 with margin for dim + buttons.
const CARD_SIZE := Vector2(1180, 920)
const SCORE_BADGE := Vector2(440, 128)
const ITEM_CELL := Vector2(72, 72)
const BOSS_CELL := Vector2(88, 110)
const VISTA_H := 360.0

## Dark-oak & brass keepsake palette (matches hearthside / rest chrome).
const OAK := Color("24180f")
const OAK_DEEP := Color("1a120c")
const OAK_LIP := Color("3a2818")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("8a693e")
const CREAM := Color("f4ede3")
const GOLD_GLOW := Color("ffd84a")
const INK_GOLD := Color("6e4a12")

var _btn_copy: Button
var _btn_picture: Button
var _saving: bool = false
var _btn_close: Button
var _rec: Dictionary = {}
var _visual: Control
var _keepsake: PanelContainer
var _score_badge: PanelContainer
var _score_cap: Label
var _score_val: Label
## Alias used by older outing selftests — points at the big score numeral.
var _score_lbl: Label
var _landscape: TextureRect
var _boss_col: VBoxContainer
var _boss_row: HBoxContainer
var _item_col: VBoxContainer
var _item_row: HBoxContainer
var _hi_row: HBoxContainer
var _route: Label
var _section_items: Label
var _section_bosses: Label
var _section_hi: Label
var _columns: HBoxContainer
var _catalog_by_name: Dictionary = {} ## lower name → {id, tier, kind}


func setup() -> void:
	if _built:
		return
	build_card("PostcardCard", CARD_SIZE)
	_body.visible = false
	## Dec 25 Batch A: near-opaque oak wash so combat HUD never peeks above/around the card.
	var dim: ColorRect = get_node_or_null("ModalDim") as ColorRect
	if dim != null:
		dim.color = Color("100e0cf0")
	## Dark-oak & brass heirloom frame (replaces parchment dialog plate).
	_panel.add_theme_stylebox_override("panel", _keepsake_frame_style())
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameFonts.dress_title(_title, 28)
	_title.add_theme_color_override("font_color", CREAM)
	_build_visual()
	_btn_copy = add_button("", _on_copy)
	_btn_picture = add_button("", _on_picture)
	_btn_close = add_button("", close_card)
	for b in [_btn_copy, _btn_picture, _btn_close]:
		if b:
			b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 180.0), 56.0)
			b.add_theme_font_override("font", GameFonts.body_semi())
			b.add_theme_font_size_override("font_size", 20)


func _keepsake_frame_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.border_width_left = 6
	sb.border_width_top = 6
	sb.border_width_right = 6
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.75)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	return sb


func _build_visual() -> void:
	_visual = VBoxContainer.new()
	_visual.name = "VisualPostcard"
	_visual.add_theme_constant_override("separation", 8)
	_visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visual.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.get_parent().add_child(_visual)
	_body.get_parent().move_child(_visual, _body.get_index())

	## Inner lip plate so the vista sits inside the oak frame.
	_keepsake = PanelContainer.new()
	_keepsake.name = "KeepsakeInner"
	_keepsake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keepsake.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lip := StyleBoxFlat.new()
	lip.bg_color = OAK_DEEP
	lip.border_color = OAK_LIP
	lip.set_border_width_all(2)
	lip.set_corner_radius_all(6)
	lip.content_margin_left = 10
	lip.content_margin_right = 10
	lip.content_margin_top = 8
	lip.content_margin_bottom = 10
	_keepsake.add_theme_stylebox_override("panel", lip)
	_visual.add_child(_keepsake)

	var stack := VBoxContainer.new()
	stack.name = "KeepsakeStack"
	stack.add_theme_constant_override("separation", 0)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_keepsake.add_child(stack)

	## --- Panoramic biome vista (top half) ---
	var vista_wrap := Control.new()
	vista_wrap.name = "VistaWrap"
	vista_wrap.custom_minimum_size = Vector2(0, VISTA_H)
	vista_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista_wrap.clip_contents = true
	stack.add_child(vista_wrap)

	_landscape = TextureRect.new()
	_landscape.name = "BiomeLandscape"
	_landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_landscape.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista_wrap.add_child(_landscape)

	## Soft brass rim over the vista edge (pixel-framed, no postage clutter).
	var vista_rim := Panel.new()
	vista_rim.name = "VistaRim"
	vista_rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim_sb := StyleBoxFlat.new()
	rim_sb.bg_color = Color(0, 0, 0, 0)
	rim_sb.border_color = BRASS_DIM
	rim_sb.set_border_width_all(2)
	rim_sb.set_corner_radius_all(4)
	vista_rim.add_theme_stylebox_override("panel", rim_sb)
	vista_wrap.add_child(vista_rim)

	## --- Centered glowing gold score plaque (overlaps vista seam) ---
	var plaque_row := CenterContainer.new()
	plaque_row.name = "ScorePlaqueRow"
	plaque_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	## Pull the plaque up over the vista seam.
	plaque_row.custom_minimum_size = Vector2(0, SCORE_BADGE.y * 0.55)
	stack.add_child(plaque_row)

	_score_badge = PanelContainer.new()
	_score_badge.name = "HaulScoreBadge"
	_score_badge.custom_minimum_size = SCORE_BADGE
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("2a1c14f5")
	badge_sb.border_color = GOLD_GLOW
	badge_sb.set_border_width_all(4)
	badge_sb.set_corner_radius_all(14)
	badge_sb.shadow_color = Color(0.95, 0.75, 0.25, 0.45)
	badge_sb.shadow_size = 14
	badge_sb.shadow_offset = Vector2(0, 2)
	badge_sb.content_margin_left = 28
	badge_sb.content_margin_right = 28
	badge_sb.content_margin_top = 12
	badge_sb.content_margin_bottom = 12
	_score_badge.add_theme_stylebox_override("panel", badge_sb)
	## Negative top margin via position after layout: CenterContainer centers; pull up.
	_score_badge.position = Vector2(0, -SCORE_BADGE.y * 0.55)
	plaque_row.add_child(_score_badge)

	var score_col := VBoxContainer.new()
	score_col.add_theme_constant_override("separation", 2)
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_badge.add_child(score_col)

	_score_cap = Label.new()
	_score_cap.name = "ScoreCaption"
	_score_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_cap.add_theme_font_override("font", GameFonts.body_semi())
	_score_cap.add_theme_font_size_override("font_size", 18)
	_score_cap.add_theme_color_override("font_color", CREAM)
	_score_cap.text = COPY.text("postcard.score", "Haul score: {n}").split(":")[0].strip_edges()
	score_col.add_child(_score_cap)

	_score_val = Label.new()
	_score_val.name = "DelveScore"
	_score_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	## Scores stay Nunito — Crimson is reserved for boss / item titles.
	_score_val.add_theme_font_override("font", GameFonts.body_extra())
	_score_val.add_theme_font_size_override("font_size", 52)
	_score_val.add_theme_color_override("font_color", GOLD_GLOW)
	_score_val.add_theme_color_override("font_outline_color", Color("100e0c"))
	_score_val.add_theme_constant_override("outline_size", 6)
	score_col.add_child(_score_val)
	_score_lbl = _score_val

	## Outcome / biome header (existing player-facing labels via RECORD).
	_route = Label.new()
	_route.name = "RouteHeader"
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route.add_theme_font_override("font", GameFonts.body())
	_route.add_theme_font_size_override("font_size", 18)
	_route.add_theme_color_override("font_color", CREAM)
	stack.add_child(_route)

	## --- Clean 2-column split: Bosses | Left Behind ---
	_columns = HBoxContainer.new()
	_columns.name = "TrophySplit"
	_columns.add_theme_constant_override("separation", 24)
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_columns)

	_boss_col = VBoxContainer.new()
	_boss_col.name = "BossColumn"
	_boss_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_col.add_theme_constant_override("separation", 8)
	_columns.add_child(_boss_col)

	_section_bosses = _section_label(COPY.text("postcard.bosses_title", "Bosses beaten"))
	_section_bosses.name = "BossesTitle"
	_boss_col.add_child(_section_bosses)
	_boss_row = HBoxContainer.new()
	_boss_row.name = "BossesRow"
	_boss_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_row.add_theme_constant_override("separation", 12)
	_boss_col.add_child(_boss_row)

	_item_col = VBoxContainer.new()
	_item_col.name = "LeftBehindColumn"
	_item_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_col.add_theme_constant_override("separation", 8)
	_columns.add_child(_item_col)

	_section_items = _section_label(COPY.text("postcard.left_behind", "Left Behind"))
	_section_items.name = "ItemsTitle"
	_item_col.add_child(_section_items)
	_item_row = HBoxContainer.new()
	_item_row.name = "ItemsRow"
	_item_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_item_row.add_theme_constant_override("separation", 10)
	_item_col.add_child(_item_row)

	## --- Core highlight chips ---
	_section_hi = _section_label(COPY.text("postcard.highlights", "Highlights"))
	_section_hi.name = "HighlightsTitle"
	stack.add_child(_section_hi)
	_hi_row = HBoxContainer.new()
	_hi_row.name = "HighlightsRow"
	_hi_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hi_row.add_theme_constant_override("separation", 10)
	stack.add_child(_hi_row)


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", GameFonts.body_semi())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", BRASS_BRIGHT)
	return l


func open_postcard(rec: Dictionary) -> void:
	setup()
	if rec.is_empty():
		return
	_rec = rec
	_ensure_catalog()
	_title.text = RECORD.title(rec)
	GameFonts.dress_title(_title, 28)
	_title.add_theme_color_override("font_color", CREAM)
	_fill_visual(rec)
	set_foot(str(rec.get("when", "")))
	_btn_copy.text = COPY.text("postcard.copy", "Copy to share")
	_btn_picture.text = COPY.text("postcard.picture", "Save picture")
	_btn_close.text = COPY.text("postcard.close", "Close")
	show_card()


func _fill_visual(rec: Dictionary) -> void:
	var slug := _biome_slug(rec)
	var splash_path := "res://assets/ui/biome_splash/bg_%s.png" % slug
	if ResourceLoader.exists(splash_path):
		_landscape.texture = load(splash_path) as Texture2D
	## Will outings keep Grandpa's Will points; otherwise the real Dungeon Delve Score.
	var n: int = WILL.total(rec) if WILL.has(rec) else HAUL.total(rec)
	_score_val.text = str(n)
	_score_val.tooltip_text = RECORD.score_breakdown(rec)
	_score_badge.tooltip_text = RECORD.score_line(rec)
	_score_cap.text = _score_caption(rec)
	## Core route / outcome header only — no sign-off or quip flavor.
	var rows: Array[String] = RECORD.lines(rec)
	_route.text = ""
	for row in rows:
		var s: String = str(row).strip_edges()
		if s == "" or s == RECORD.score_line(rec):
			continue
		if _route.text != "":
			_route.text += "\n"
		_route.text += s
	_fill_items(rec)
	_fill_bosses(rec)
	_fill_highlights(rec)


func _score_caption(rec: Dictionary) -> String:
	var line: String = RECORD.score_line(rec)
	var cut: int = line.find(":")
	if cut > 0:
		return line.substr(0, cut).strip_edges()
	return COPY.text("postcard.score", "Haul score: {n}").split(":")[0].strip_edges()


func _biome_slug(rec: Dictionary) -> String:
	var area: String = str(rec.get("area", "")).to_lower()
	for slug in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if area.find(slug) >= 0:
			return slug
	var start: String = str(rec.get("start", "")).to_lower()
	for slug2 in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if start.find(slug2) >= 0:
			return slug2
	return "verdant"


func _clear_row(row: HBoxContainer) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()


func _fill_items(rec: Dictionary) -> void:
	_clear_row(_item_row)
	var home: bool = RECORD.came_home(rec)
	if home:
		var items_n: int = (rec.get("items", []) as Array).size() if typeof(rec.get("items", null)) == TYPE_ARRAY else 0
		var items_line: String = COPY.fill("postcard.score.items", {"n": items_n, "pts": items_n}, "Items home ({n}): {pts}")
		_section_items.text = items_line.split("(")[0].strip_edges().rstrip(":").strip_edges()
	else:
		_section_items.text = COPY.text("postcard.left_behind", "Left Behind")
	var items: Array = rec.get("items", []) if typeof(rec.get("items", null)) == TYPE_ARRAY else []
	var fresh: Array = rec.get("new", []) if typeof(rec.get("new", null)) == TYPE_ARRAY else []
	if items.is_empty():
		_item_row.add_child(_empty_item_slot())
		return
	var left_fresh: Array = fresh.duplicate()
	var added := 0
	for i in mini(items.size(), 8):
		var nm: String = str(items[i]).strip_edges()
		if nm == "" or nm == "—":
			continue
		var meta: Dictionary = _lookup_item(nm)
		var tier: int = int(meta.get("tier", 1))
		var id: String = str(meta.get("id", ""))
		## Skip blank / unresolved mounts — never leave a solid yellow empty tile.
		var tex: Texture2D = _item_tex(id, nm)
		if tex == null:
			continue
		var is_new: bool = false
		var fi: int = left_fresh.find(nm)
		if fi >= 0:
			left_fresh.remove_at(fi)
			is_new = true
		var cell: Control = _item_cell(nm, id, tier, home, is_new)
		## Reuse the resolved texture so _item_cell does not miss a race.
		var icon: TextureRect = cell.get_node_or_null("Icon") as TextureRect
		if icon == null:
			for c in cell.get_children():
				if c is TextureRect:
					icon = c
					break
		if icon != null:
			icon.texture = tex
		_item_row.add_child(cell)
		added += 1
	if added == 0:
		_item_row.add_child(_empty_item_slot())


## Styled empty oak mount (not a solid yellow / gold void tile).
func _empty_item_slot() -> Control:
	var cell := PanelContainer.new()
	cell.name = "EmptyItemSlot"
	cell.custom_minimum_size = ITEM_CELL
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_DIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	cell.add_theme_stylebox_override("panel", sb)
	var dash := Label.new()
	dash.text = "—"
	dash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dash.add_theme_color_override("font_color", BRASS_DIM)
	dash.add_theme_font_override("font", GameFonts.body_semi())
	dash.add_theme_font_size_override("font_size", 18)
	dash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dash.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cell.add_child(dash)
	return cell


func _item_cell(nm: String, id: String, tier: int, home: bool, is_new: bool) -> Control:
	var cell := PanelContainer.new()
	cell.name = "ItemCell"
	cell.custom_minimum_size = ITEM_CELL
	var sb := StyleBoxFlat.new()
	## Left Behind: desaturated gray plate; home: dark oak mount with brass rim
	## (never a solid yellow empty tile — Dec 25 Batch A).
	if home:
		sb.bg_color = Color("1a1410")
		## Brass for all home mounts; rarity still readable via art, not a gold void plate.
		sb.border_color = BRASS if tier < 3 else BRASS_BRIGHT
	else:
		sb.bg_color = Color(0.42, 0.40, 0.38, 0.9)
		sb.border_color = Color(0.55, 0.52, 0.5, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	cell.add_theme_stylebox_override("panel", sb)
	cell.tooltip_text = nm if not is_new else COPY.fill("outing.item.new", {"name": nm}, "{name} (new)")
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _item_tex(id, nm)
	if not home:
		icon.modulate = Color(0.55, 0.55, 0.55, 1.0)
	cell.add_child(icon)
	if not home:
		## Clean diagonal slash over lost items.
		var slash := ColorRect.new()
		slash.name = "Slash"
		slash.color = Color(0.72, 0.16, 0.12, 0.95)
		slash.rotation = deg_to_rad(-35)
		slash.position = Vector2(8, 32)
		slash.size = Vector2(56, 4)
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(slash)
	elif is_new:
		## Small brass corner pip — not a full yellow tile.
		var pip := ColorRect.new()
		pip.name = "NewPip"
		pip.color = BRASS_BRIGHT
		pip.size = Vector2(8, 8)
		pip.position = Vector2(4, 4)
		## The mount stretches whatever it holds: without these the pip filled the whole
		## tile and a new item showed as a blank yellow square.
		pip.custom_minimum_size = Vector2(8, 8)
		pip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pip)
	return cell


func _fill_bosses(rec: Dictionary) -> void:
	_clear_row(_boss_row)
	var bosses: Array = rec.get("bosses", []) if typeof(rec.get("bosses", null)) == TYPE_ARRAY else []
	if bosses.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", BRASS_DIM)
		_boss_row.add_child(empty)
		return
	for i in mini(bosses.size(), 6):
		var nm: String = str(bosses[i])
		var meta: Dictionary = _lookup_monster(nm)
		var mount := VBoxContainer.new()
		mount.name = "BossMount"
		mount.add_theme_constant_override("separation", 4)
		mount.custom_minimum_size = BOSS_CELL
		mount.alignment = BoxContainer.ALIGNMENT_CENTER

		var face := PanelContainer.new()
		face.custom_minimum_size = Vector2(72, 72)
		var sb := StyleBoxFlat.new()
		sb.bg_color = OAK_DEEP
		sb.border_color = RANK.BOSS
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		face.add_theme_stylebox_override("panel", sb)
		face.tooltip_text = nm
		var tex: Texture2D = _monster_tex(str(meta.get("id", "")), nm)
		if tex != null:
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(56, 56)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.texture = tex
			face.add_child(icon)
		else:
			var lab := Label.new()
			lab.text = nm.left(1).to_upper()
			lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			GameFonts.dress_card_title(lab, 22)
			lab.add_theme_color_override("font_color", BRASS_BRIGHT)
			lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			face.add_child(lab)
		mount.add_child(face)

		## Crimson Pro Bold boss title under the mount.
		var nameplate := Label.new()
		nameplate.name = "BossTitle"
		nameplate.text = nm
		nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nameplate.autowrap_mode = TextServer.AUTOWRAP_OFF
		nameplate.clip_text = true
		nameplate.custom_minimum_size = Vector2(BOSS_CELL.x, 0)
		GameFonts.dress_card_title(nameplate, 14)
		nameplate.add_theme_color_override("font_color", CREAM)
		nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mount.add_child(nameplate)

		_boss_row.add_child(mount)


func _fill_highlights(rec: Dictionary) -> void:
	_clear_row(_hi_row)
	var caps: Array = []
	## Core run facts only: moment, personal bests, biome / dungeon count chips.
	var mt: String = RECORD.moment_text(str(rec.get("moment", "")))
	if mt != "":
		caps.append(mt)
	var best: String = BESTS.postcard_line(rec.get("bests", []))
	if best != "":
		caps.append(best)
	var dn: int = int(rec.get("dungeons", 0))
	if dn > 0:
		var d_line: String = COPY.text("postcard.share.dungeons_one", "1 dungeon cleared") if dn == 1 else COPY.fill("postcard.share.dungeons", {"n": dn}, "{n} dungeons cleared")
		caps.append(d_line)
	var area: String = str(rec.get("area", "")).strip_edges()
	if area != "":
		caps.append(area)
	if caps.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", BRASS_DIM)
		_hi_row.add_child(empty)
		return
	for text in caps:
		_hi_row.add_child(_highlight_chip(str(text)))


func _highlight_chip(text: String) -> PanelContainer:
	## Option B tinted rounded keyword/stat chip — crisp, scannable, functional.
	var pill := PanelContainer.new()
	pill.name = "HighlightChip"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.91, 0.76, 0.42, 0.22)
	sb.border_color = BRASS_BRIGHT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pill.add_theme_stylebox_override("panel", sb)
	pill.tooltip_text = text
	var lab := Label.new()
	lab.text = text
	lab.add_theme_font_override("font", GameFonts.body_semi())
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", Color("fff6df"))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lab)
	return pill


## --- Catalog / art helpers ---------------------------------------------------

func _ensure_catalog() -> void:
	if not _catalog_by_name.is_empty():
		return
	if not FileAccess.file_exists("res://data/catalog.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for kind in ["items", "monsters"]:
		for row in (parsed as Dictionary).get(kind, []):
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var nm: String = str(row.get("name", "")).strip_edges().to_lower()
			if nm == "" or _catalog_by_name.has(nm):
				continue
			_catalog_by_name[nm] = {
				"id": str(row.get("id", "")),
				"tier": int(row.get("tier", 1)),
				"kind": "item" if kind == "items" else "monster",
			}


func _lookup_item(nm: String) -> Dictionary:
	_ensure_catalog()
	var key: String = nm.strip_edges().to_lower()
	var hit: Variant = _catalog_by_name.get(key, {})
	if typeof(hit) == TYPE_DICTIONARY and str(hit.get("kind", "")) == "item":
		return hit
	var slug: String = key.replace(" ", "_").replace("'", "")
	return {"id": slug, "tier": 1, "kind": "item"}


func _lookup_monster(nm: String) -> Dictionary:
	_ensure_catalog()
	var key: String = nm.strip_edges().to_lower()
	var hit: Variant = _catalog_by_name.get(key, {})
	if typeof(hit) == TYPE_DICTIONARY and str(hit.get("kind", "")) == "monster":
		return hit
	var slug: String = key.replace(" ", "_").replace("'", "")
	return {"id": slug, "tier": 3, "kind": "monster"}


func _item_tex(id: String, nm: String) -> Texture2D:
	if id != "" and DUNGEON_ART.ITEM_PNG.has(id):
		var path: String = str(DUNGEON_ART.ITEM_PNG[id])
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	if id != "":
		var by_id := "res://assets/dungeon/items/%s.png" % id
		if ResourceLoader.exists(by_id):
			return load(by_id) as Texture2D
	var slug: String = nm.strip_edges().to_lower().replace(" ", "_").replace("'", "")
	var by_name := "res://assets/dungeon/items/%s.png" % slug
	if ResourceLoader.exists(by_name):
		return load(by_name) as Texture2D
	return null


func _monster_tex(id: String, nm: String) -> Texture2D:
	if id != "" and DUNGEON_ART.MONSTER_PNG.has(id):
		var path: String = str(DUNGEON_ART.MONSTER_PNG[id])
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	if id != "":
		for stem in [
			"res://assets/dungeon/monsters/%s.png" % id,
			"res://assets/dungeon/monsters/%s_f0.png" % id,
		]:
			if ResourceLoader.exists(stem):
				return load(stem) as Texture2D
	var slug: String = nm.strip_edges().to_lower().replace(" ", "_").replace("'", "")
	for stem2 in [
		"res://assets/dungeon/monsters/%s.png" % slug,
		"res://assets/dungeon/monsters/%s_f0.png" % slug,
	]:
		if ResourceLoader.exists(stem2):
			return load(stem2) as Texture2D
	return null


## --- Selftest / layout probes ------------------------------------------------

func score_badge_size() -> Vector2:
	return SCORE_BADGE if _score_badge == null else _score_badge.custom_minimum_size


func postcard_card_size() -> Vector2:
	return CARD_SIZE


func fits_viewport(view: Vector2 = Vector2(1680, 1040)) -> bool:
	return CARD_SIZE.x <= view.x - 48.0 and CARD_SIZE.y <= view.y - 48.0


func has_keepsake_frame() -> bool:
	if _panel == null:
		return false
	var sb: StyleBox = _panel.get_theme_stylebox("panel")
	return sb is StyleBoxFlat and (sb as StyleBoxFlat).border_color.is_equal_approx(BRASS)


func has_panorama_vista() -> bool:
	if _landscape == null:
		return false
	var wrap: Control = _landscape.get_parent() as Control
	return wrap != null and wrap.custom_minimum_size.y >= VISTA_H - 1.0


func has_trophy_split() -> bool:
	return _columns != null and _columns.name == "TrophySplit" and _boss_row != null and _item_row != null


func has_signoff_flavor() -> bool:
	## Silly extras are tabled — no sign-off / wish-you-were-here node on the card.
	return has_node("VisualPostcard/Signoff") or (_visual != null and _visual.find_child("Signoff", true, false) != null)


func has_sprout_celebration() -> bool:
	return _visual != null and _visual.find_child("SproutVictory", true, false) != null


func highlight_chip_count() -> int:
	if _hi_row == null:
		return 0
	var n := 0
	for c in _hi_row.get_children():
		if str(c.name).begins_with("Highlight") or c is PanelContainer:
			n += 1
	return n


## The score line, underlined, with how it adds up as its hover text.
static func score_hint(rec: Dictionary) -> String:
	var how: String = COPY.text("postcard.score.how", "How it adds up:") + "\n" + RECORD.score_breakdown(rec)
	how = how.replace("\"", "'").replace("]", ")").replace("[", "(")
	return "[hint=\"%s\"][u]%s[/u][/hint]" % [how, RECORD.score_line(rec)]


func share_text() -> String:
	return RECORD.share_text(_rec)


func _on_copy() -> void:
	var text: String = share_text()
	put_on_clipboard(text)
	_btn_copy.text = COPY.text("postcard.copied", "Copied!")
	copied.emit(text)


func _on_picture() -> void:
	if _saving or _rec.is_empty():
		return
	_saving = true
	var img: Image = await PICTURE.render(self, _rec)
	var where: String = PICTURE.save(img)
	_saving = false
	if where == "":
		_btn_picture.text = COPY.text("postcard.picture.failed", "Could not save it")
		return
	if OS.has_feature("web"):
		_btn_picture.text = COPY.text("postcard.picture.downloaded", "Saved to downloads")
	else:
		_btn_picture.text = COPY.text("postcard.picture.saved", "Saved to Pictures")
	picture_saved.emit(where)


## Works in the desktop build and in a browser tab (where the page must do the copy).
static func put_on_clipboard(text: String) -> void:
	DisplayServer.clipboard_set(text)
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var lit: String = JSON.stringify(text)
		JavaScriptBridge.eval("(function(t){try{if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(t);return;}}catch(e){}try{var a=document.createElement('textarea');a.value=t;a.style.position='fixed';a.style.opacity='0';document.body.appendChild(a);a.select();document.execCommand('copy');document.body.removeChild(a);}catch(e){}})(%s);" % lit, true)
