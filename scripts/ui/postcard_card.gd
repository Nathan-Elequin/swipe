extends "res://scripts/ui/parchment_card.gd"
## Dungeon Postcard — Victory / Dungeon Clear & Homecoming Haul (Visual Picker Option B
## pivoted into a postcard, locked Dec 24 2026).
## Large Haul Score seal at the top, cleared-dungeon backdrop, Sprout celebrating
## (uniform aspect — no horizontal squash), Boss trophies, brought-home items with
## Common copper / Uncommon silver / Rare gold borders. Copy / Save picture / Close stay.
## Does not change haul math, victory codes, unlocks, or save writes.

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

## Near-full postcard on 1680×1040 with margin for dim + buttons.
const CARD_SIZE := Vector2(1180, 920)
const SCORE_BADGE := Vector2(420, 132)
const SPROUT_DRAW := Vector2(160, 160)
const ITEM_CELL := Vector2(72, 72)
const BOSS_CELL := Vector2(72, 72)
const WAX_SEAL := "res://assets/dungeon/home/overlays/wax_seal.png"
const SPROUT_VICTORY := "res://assets/dungeon/anim/player/sprout_victory_f2.png"
## Parent parchment_card already owns INK / INK_SOFT.
const INK_GOLD := Color("6e4a12")
const CREAM := Color("f4ede3")

var _btn_copy: Button
var _btn_picture: Button
var _saving: bool = false
var _btn_close: Button
var _rec: Dictionary = {}
var _visual: Control
var _score_badge: PanelContainer
var _score_cap: Label
var _score_val: Label
var _score_seal: TextureRect
var _landscape: TextureRect
var _sprout: TextureRect
var _scene_row: HBoxContainer
var _boss_row: HBoxContainer
var _item_row: HBoxContainer
var _parts_box: VBoxContainer
var _hi_row: HBoxContainer
var _signoff: Label
var _route: Label
var _section_items: Label
var _section_bosses: Label
var _section_hi: Label
var _catalog_by_name: Dictionary = {} ## lower name → {id, tier, kind}


func setup() -> void:
	if _built:
		return
	build_card("PostcardCard", CARD_SIZE)
	_body.visible = false
	GameFonts.dress_card_title(_title, 36)
	_title.add_theme_color_override("font_color", INK_GOLD)
	_build_visual()
	_btn_copy = add_button("", _on_copy)
	_btn_picture = add_button("", _on_picture)
	_btn_close = add_button("", close_card)
	## Ground action buttons on postcard chrome (plank dress already applied).
	for b in [_btn_copy, _btn_picture, _btn_close]:
		if b:
			b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 180.0), 56.0)


func _build_visual() -> void:
	_visual = VBoxContainer.new()
	_visual.name = "VisualPostcard"
	_visual.add_theme_constant_override("separation", 10)
	_visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visual.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.get_parent().add_child(_visual)
	_body.get_parent().move_child(_visual, _body.get_index())

	## --- Large Total Haul Score seal / banner at the top ---
	_score_badge = PanelContainer.new()
	_score_badge.name = "HaulScoreBadge"
	_score_badge.custom_minimum_size = SCORE_BADGE
	_score_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("2a1c14f0")
	badge_sb.border_color = Color("e8c36a")
	badge_sb.set_border_width_all(4)
	badge_sb.set_corner_radius_all(14)
	badge_sb.content_margin_left = 28
	badge_sb.content_margin_right = 28
	badge_sb.content_margin_top = 14
	badge_sb.content_margin_bottom = 14
	_score_badge.add_theme_stylebox_override("panel", badge_sb)
	_visual.add_child(_score_badge)

	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 16)
	_score_badge.add_child(badge_row)

	_score_seal = TextureRect.new()
	_score_seal.name = "WaxSeal"
	_score_seal.custom_minimum_size = Vector2(56, 56)
	_score_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_score_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_score_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_score_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(WAX_SEAL):
		_score_seal.texture = load(WAX_SEAL) as Texture2D
	badge_row.add_child(_score_seal)

	var score_col := VBoxContainer.new()
	score_col.add_theme_constant_override("separation", 2)
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_row.add_child(score_col)

	_score_cap = Label.new()
	_score_cap.name = "ScoreCaption"
	_score_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_cap.add_theme_font_override("font", GameFonts.body_semi())
	_score_cap.add_theme_font_size_override("font_size", 18)
	_score_cap.add_theme_color_override("font_color", CREAM)
	## Caption stripped from the live score line (Jam owns the words).
	_score_cap.text = COPY.text("postcard.score", "Haul score: {n}").split(":")[0].strip_edges()
	score_col.add_child(_score_cap)

	_score_val = Label.new()
	_score_val.name = "DelveScore"
	_score_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GameFonts.dress_card_title(_score_val, 52)
	_score_val.add_theme_color_override("font_color", Color("e8c36a"))
	_score_val.add_theme_color_override("font_outline_color", Color("100e0c"))
	_score_val.add_theme_constant_override("outline_size", 6)
	score_col.add_child(_score_val)

	## --- Cleared dungeon backdrop ---
	_landscape = TextureRect.new()
	_landscape.name = "BiomeLandscape"
	_landscape.custom_minimum_size = Vector2(1040, 200)
	_landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_landscape.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_landscape)

	## Scene strip: Sprout celebrating + Boss trophies
	_scene_row = HBoxContainer.new()
	_scene_row.name = "SceneRow"
	_scene_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_scene_row.add_theme_constant_override("separation", 18)
	_visual.add_child(_scene_row)

	_sprout = TextureRect.new()
	_sprout.name = "SproutVictory"
	_sprout.custom_minimum_size = SPROUT_DRAW
	_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	## KEEP_ASPECT_CENTERED keeps x/y scale equal — no horizontal squash.
	_sprout.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SPROUT_VICTORY):
		_sprout.texture = load(SPROUT_VICTORY) as Texture2D
	_scene_row.add_child(_sprout)

	_boss_row = HBoxContainer.new()
	_boss_row.name = "BossesRow"
	_boss_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_row.add_theme_constant_override("separation", 10)
	_scene_row.add_child(_boss_row)

	_route = Label.new()
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route.add_theme_font_override("font", GameFonts.body())
	_route.add_theme_font_size_override("font_size", 18)
	_route.add_theme_color_override("font_color", INK)
	_visual.add_child(_route)

	## Score parts (Option B ledger lines), compact under the seal.
	_parts_box = VBoxContainer.new()
	_parts_box.name = "ScoreParts"
	_parts_box.add_theme_constant_override("separation", 2)
	_parts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visual.add_child(_parts_box)

	## Home uses the "Items home" wording from the haul breakdown; loss keeps Left Behind.
	_section_items = _section_label(COPY.text("postcard.left_behind", "Left Behind"))
	_visual.add_child(_section_items)
	_item_row = HBoxContainer.new()
	_item_row.name = "ItemsRow"
	_item_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_item_row.add_theme_constant_override("separation", 10)
	_visual.add_child(_item_row)

	_section_bosses = _section_label(COPY.text("postcard.bosses_title", "Bosses beaten"))
	_section_bosses.visible = false ## bosses live in the scene strip; label kept for friends layout
	_visual.add_child(_section_bosses)

	_section_hi = _section_label(COPY.text("postcard.highlights", "Highlights"))
	_visual.add_child(_section_hi)
	_hi_row = HBoxContainer.new()
	_hi_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hi_row.add_theme_constant_override("separation", 10)
	_visual.add_child(_hi_row)

	_signoff = Label.new()
	_signoff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signoff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_signoff.add_theme_font_override("font", GameFonts.body_semi())
	_signoff.add_theme_font_size_override("font_size", 20)
	_signoff.add_theme_color_override("font_color", INK_SOFT)
	_visual.add_child(_signoff)


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", GameFonts.body_semi())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("8a6a3a"))
	return l


func open_postcard(rec: Dictionary) -> void:
	setup()
	if rec.is_empty():
		return
	_rec = rec
	_ensure_catalog()
	_title.text = RECORD.title(rec)
	GameFonts.dress_card_title(_title, 36)
	_title.add_theme_color_override("font_color", INK_GOLD)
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
	## Big seal number + existing score line as tooltip (math unchanged).
	var n: int = WILL.total(rec) if WILL.has(rec) else HAUL.total(rec)
	_score_val.text = str(n)
	_score_val.tooltip_text = RECORD.score_breakdown(rec)
	_score_badge.tooltip_text = RECORD.score_line(rec)
	_score_cap.text = _score_caption(rec)
	var rows: Array[String] = RECORD.lines(rec)
	_route.text = rows[0] if not rows.is_empty() else ""
	if rows.size() > 1 and rows[1].find("Beaten") >= 0:
		_route.text += "\n" + rows[1]
	_signoff.text = COPY.text("postcard.signoff", "Missing you already. Come back soon.")
	_fill_parts(rec)
	_fill_items(rec)
	_fill_bosses(rec)
	_fill_highlights(rec)


func _score_caption(rec: Dictionary) -> String:
	## Prefer existing Haul / Delve / Will wording; never invent "Tier".
	var line: String = RECORD.score_line(rec)
	var cut: int = line.find(":")
	if cut > 0:
		return line.substr(0, cut).strip_edges()
	return COPY.text("postcard.score", "Haul score: {n}").split(":")[0].strip_edges()


func _fill_parts(rec: Dictionary) -> void:
	for c in _parts_box.get_children():
		_parts_box.remove_child(c)
		c.queue_free()
	if WILL.has(rec):
		## Will breakdown already lives in score_line/tooltip; keep the badge clean.
		return
	var parts: Array = HAUL.parts(rec)
	for p in parts:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		var left := Label.new()
		left.add_theme_font_override("font", GameFonts.body())
		left.add_theme_font_size_override("font_size", 15)
		left.add_theme_color_override("font_color", INK_SOFT)
		var right := Label.new()
		right.add_theme_font_override("font", GameFonts.body_semi())
		right.add_theme_font_size_override("font_size", 15)
		right.add_theme_color_override("font_color", INK_GOLD)
		var key: String = str(p.get("key", ""))
		var nn: int = int(p.get("n", 0))
		var pts: int = int(p.get("pts", 0))
		match key:
			"items":
				left.text = COPY.fill("postcard.score.items", {"n": nn, "pts": pts}, "Items home ({n}): {pts}").split(":")[0]
			"new":
				left.text = COPY.fill("postcard.score.new", {"n": nn, "pts": pts}, "New finds ({n}): +{pts}").split(":")[0]
			"bosses":
				left.text = COPY.fill("postcard.score.bosses", {"n": nn, "pts": pts}, "Bosses beaten ({n}): {pts}").split(":")[0]
			"moment":
				left.text = COPY.fill("postcard.score.moment", {"pts": pts}, "Best moment: {pts}").split(":")[0].strip_edges()
			_:
				left.text = key
		right.text = "+%d" % pts
		row.add_child(left)
		row.add_child(right)
		_parts_box.add_child(row)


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
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("8a6a3a"))
		_item_row.add_child(empty)
		return
	var left_fresh: Array = fresh.duplicate()
	for i in mini(items.size(), 8):
		var nm: String = str(items[i])
		var meta: Dictionary = _lookup_item(nm)
		var tier: int = int(meta.get("tier", 1))
		var id: String = str(meta.get("id", ""))
		var is_new: bool = false
		var fi: int = left_fresh.find(nm)
		if fi >= 0:
			left_fresh.remove_at(fi)
			is_new = true
		_item_row.add_child(_item_cell(nm, id, tier, home, is_new))


func _item_cell(nm: String, id: String, tier: int, home: bool, is_new: bool) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = ITEM_CELL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410") if home else Color(0.45, 0.42, 0.4, 0.85)
	sb.border_color = RANK.metal(tier)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	cell.add_theme_stylebox_override("panel", sb)
	cell.tooltip_text = nm if not is_new else COPY.fill("outing.item.new", {"name": nm}, "{name} (new)")
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _item_tex(id, nm)
	cell.add_child(icon)
	if not home:
		var slash := ColorRect.new()
		slash.color = Color(0.7, 0.15, 0.12, 0.95)
		slash.rotation = deg_to_rad(-35)
		slash.position = Vector2(8, 32)
		slash.size = Vector2(56, 4)
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(slash)
	elif is_new:
		## Gold pip marks a new find (tooltip carries "name (new)" from outing.item.new).
		var pip := ColorRect.new()
		pip.color = Color("ffd84a")
		pip.size = Vector2(10, 10)
		pip.position = Vector2(4, 4)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pip)
	return cell


func _fill_bosses(rec: Dictionary) -> void:
	_clear_row(_boss_row)
	var bosses: Array = rec.get("bosses", []) if typeof(rec.get("bosses", null)) == TYPE_ARRAY else []
	if bosses.is_empty():
		return
	for i in mini(bosses.size(), 6):
		var nm: String = str(bosses[i])
		var meta: Dictionary = _lookup_monster(nm)
		var mount := PanelContainer.new()
		mount.custom_minimum_size = BOSS_CELL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1c14")
		sb.border_color = RANK.BOSS
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		mount.add_theme_stylebox_override("panel", sb)
		mount.tooltip_text = nm
		var tex: Texture2D = _monster_tex(str(meta.get("id", "")), nm)
		if tex != null:
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(56, 56)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.texture = tex
			mount.add_child(icon)
		else:
			var lab := Label.new()
			lab.text = nm.left(1).to_upper()
			lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			GameFonts.dress_card_title(lab, 22)
			lab.add_theme_color_override("font_color", Color("e8c36a"))
			lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mount.add_child(lab)
		_boss_row.add_child(mount)


func _fill_highlights(rec: Dictionary) -> void:
	_clear_row(_hi_row)
	var caps: Array = []
	var mt: String = RECORD.moment_text(str(rec.get("moment", "")))
	if mt != "":
		caps.append(mt)
	var best: String = BESTS.postcard_line(rec.get("bests", []))
	if best != "":
		caps.append(best)
	if caps.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("8a6a3a"))
		_hi_row.add_child(empty)
		return
	for text in caps:
		var pill := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.91, 0.76, 0.42, 0.22)
		sb.border_color = Color("e8c36a")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(999)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		pill.add_theme_stylebox_override("panel", sb)
		pill.tooltip_text = str(text)
		var lab := Label.new()
		lab.text = str(text)
		lab.add_theme_font_override("font", GameFonts.body_semi())
		lab.add_theme_font_size_override("font_size", 16)
		lab.add_theme_color_override("font_color", Color("fff6df"))
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(lab)
		_hi_row.add_child(pill)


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
	## Fallback: slug from the display name.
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


func sprout_draw_size() -> Vector2:
	return SPROUT_DRAW


func sprout_stretch_keeps_aspect() -> bool:
	return _sprout != null and _sprout.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func postcard_card_size() -> Vector2:
	return CARD_SIZE


func fits_viewport(view: Vector2 = Vector2(1680, 1040)) -> bool:
	return CARD_SIZE.x <= view.x - 48.0 and CARD_SIZE.y <= view.y - 48.0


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
