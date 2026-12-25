extends Control
## Co-Designer Credits — dedicated cabin room (Visual Picker redesign).
## Warm wood shelves / alcoves / pedestals. Each live catalog card with
## designed_with sits on a pedestal; the in-world plaque shows the designer
## name (e.g. Logan). Hover shows the full card (Crimson title, rarity badge,
## Option B keyword chips, ability, attribution). Back door returns to the cabin.
## Presentation only — does not change unlock / key-ring / ROOM_ORDER.

signal closed
signal hotspot_activated(node_name: String)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const HOT := preload("res://scripts/cabin/cabin_hotspot.gd")
const DESIGNED_WITH := preload("res://scripts/designed_with.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const COPY := preload("res://scripts/player_copy.gd")
const PX := 4.0

const WOOD_DARK := Color("2a1a10")
const WOOD_MID := Color("3a2414")
const WOOD_LIT := Color("5a3a24")
const WOOD_EDGE := Color("1a1008")
const PAPER := Color("f0e6d8")
const INK := Color("3a2414")
const PLAQUE_BRASS := Color("c9a227")
const ALCOVE := Color("1e140c")

var cabin
var catalog: Dictionary = {}
var art = null
var spots: Dictionary = {}
var _shelf_host: Control
var _inspect: PanelContainer
var _inspect_col: VBoxContainer
var _empty_lab: Label
var _title_lab: Label
var _entries: Array = []
var _hover_id: String = ""


func setup(p_cabin, p_catalog: Dictionary = {}, p_art = null) -> void:
	cabin = p_cabin
	catalog = p_catalog
	art = p_art
	name = "CodesignerRoom"
	custom_minimum_size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
	size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
	set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 40
	_build_backdrop()
	_build_back_door()
	_build_header()
	_shelf_host = Control.new()
	_shelf_host.name = "ShelfHost"
	_shelf_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shelf_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf_host)
	_build_inspect()
	_empty_lab = Label.new()
	_empty_lab.name = "EmptyShelves"
	_empty_lab.text = COPY.text(
		"cabin.designed_with.empty",
		"Nothing on these shelves yet.\nClear the Shadow Abyss. Then we design one together."
	)
	_empty_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_lab.position = Vector2(420, 420)
	_empty_lab.size = Vector2(840, 160)
	_empty_lab.visible = false
	_empty_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(_empty_lab, 22, false)
	_empty_lab.add_theme_color_override("font_color", PAPER)
	add_child(_empty_lab)


func open_room(p_catalog: Dictionary = {}, p_art = null) -> void:
	if p_catalog != null and not p_catalog.is_empty():
		catalog = p_catalog
	if p_art != null:
		art = p_art
	elif cabin != null and cabin.get("art") != null:
		art = cabin.art
	_rebuild_shelves()
	_hide_inspect()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func close() -> void:
	if not visible:
		return
	_hide_inspect()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func is_open() -> bool:
	return visible


## Entries currently on the shelves (for selftests): [{id, kind, name, with, plaque}].
func shelf_entries() -> Array:
	return _entries.duplicate(true)


func _build_backdrop() -> void:
	## Floor / wall wash — cabin warmth without a new PNG.
	var wall := ColorRect.new()
	wall.name = "Wall"
	wall.color = WOOD_DARK
	wall.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall)
	## Soft upper wash.
	var wash := ColorRect.new()
	wash.name = "Wash"
	wash.color = Color(WOOD_LIT.r, WOOD_LIT.g, WOOD_LIT.b, 0.35)
	wash.position = Vector2(0, 0)
	wash.size = Vector2(KIT.ROOM_W, 220)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	## Floor board band.
	var floor := ColorRect.new()
	floor.name = "Floor"
	floor.color = Color("24160e")
	floor.position = Vector2(0, 820)
	floor.size = Vector2(KIT.ROOM_W, 220)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)
	## Built-in shelf rails (three rows of alcoves).
	for i in 3:
		var y: float = 180.0 + float(i) * 220.0
		_shelf_rail(y)
		_shelf_alcoves(y, i)


func _shelf_rail(y: float) -> void:
	var rail := ColorRect.new()
	rail.color = WOOD_MID
	rail.position = Vector2(120, y + 150)
	rail.size = Vector2(1440, 18)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	var lip := ColorRect.new()
	lip.color = WOOD_LIT
	lip.position = Vector2(120, y + 148)
	lip.size = Vector2(1440, 4)
	lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lip)


func _shelf_alcoves(y: float, row: int) -> void:
	## Five display niches per rail.
	for i in 5:
		var x: float = 160.0 + float(i) * 280.0
		var niche := Panel.new()
		niche.name = "Alcove_r%d_%d" % [row, i]
		niche.position = Vector2(x, y)
		niche.size = Vector2(240, 148)
		niche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = ALCOVE
		sb.border_color = WOOD_EDGE
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(6)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		niche.add_theme_stylebox_override("panel", sb)
		add_child(niche)
		## Pedestal stub under the niche.
		var ped := ColorRect.new()
		ped.color = WOOD_LIT
		ped.position = Vector2(x + 70, y + 148)
		ped.size = Vector2(100, 14)
		ped.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ped)


func _build_back_door() -> void:
	var entry := {
		"node": "BackDoor",
		"file": "doors/side_door_closed.png",
		"origin": [8, 132],
		"size": [32, 63],
		"hotspot": [4, 120, 44, 80],
		"hover": "doors/side_door_hover.png",
		"z": 8,
	}
	var hs: CabinHotspot = HOT.new()
	hs.setup(entry, cabin, "cabin.hot.back")
	hs.activated.connect(func(_n: String) -> void:
		hotspot_activated.emit("BackDoor")
		close()
	)
	hs.hovered.connect(func(_n: String, key: String, hit: Control) -> void:
		if _cabin_can("show_hover_tag"):
			cabin.show_hover_tag(key, hit, {}, COPY.text("cabin.hot.back", "Back"))
	)
	hs.unhovered.connect(func(_n: String) -> void:
		if _cabin_can("hide_hover_tag"):
			cabin.hide_hover_tag()
	)
	add_child(hs)
	spots["BackDoor"] = hs
	## Small return label under the door (Nunito).
	var back_lab := Label.new()
	back_lab.text = COPY.text("cabin.hot.back", "Back")
	back_lab.position = Vector2(16, 400)
	back_lab.size = Vector2(120, 28)
	back_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(back_lab, 16, true)
	back_lab.add_theme_color_override("font_color", PAPER)
	add_child(back_lab)


func _build_header() -> void:
	_title_lab = Label.new()
	_title_lab.name = "RoomTitle"
	_title_lab.text = COPY.text("cabin.designed_with.title", "Designed with Friends")
	_title_lab.position = Vector2(280, 36)
	_title_lab.size = Vector2(1120, 48)
	_title_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_title(_title_lab, 34)
	_title_lab.add_theme_color_override("font_color", PAPER)
	_title_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_title_lab.add_theme_constant_override("outline_size", 5)
	add_child(_title_lab)
	## Spinheritance wordmark (Nunito). Rank words stay Common/Uncommon/Rare or Minion/Elite/Boss.
	var brand := Label.new()
	brand.name = "Brand"
	brand.text = "Spinheritance"
	brand.position = Vector2(280, 84)
	brand.size = Vector2(1120, 28)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(brand, 18, true)
	brand.add_theme_color_override("font_color", PLAQUE_BRASS)
	add_child(brand)


func _build_inspect() -> void:
	_inspect = PanelContainer.new()
	_inspect.name = "HoverInspect"
	_inspect.visible = false
	_inspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect.z_index = 20
	_inspect.position = Vector2(1180, 160)
	_inspect.custom_minimum_size = Vector2(440, 640)
	_inspect.size = Vector2(440, 640)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1c14")
	sb.border_color = PLAQUE_BRASS
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.6)
	sb.shadow_size = 10
	_inspect.add_theme_stylebox_override("panel", sb)
	add_child(_inspect)
	_inspect_col = VBoxContainer.new()
	_inspect_col.add_theme_constant_override("separation", 8)
	_inspect.add_child(_inspect_col)


func _rebuild_shelves() -> void:
	for c in _shelf_host.get_children():
		c.queue_free()
	_entries.clear()
	var list: Array = DESIGNED_WITH.cards(catalog)
	## Live co-designed cards first; then fill remaining niches with inviting
	## credit / curio plaques so the room never reads as one lonely mushroom
	## on empty dark shelves (audit screen 12).
	var i := 0
	for raw in list:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var id: String = str(row.get("id", ""))
		var kind: String = str(row.get("kind", "item"))
		var shown: String = str(row.get("name", id))
		var with_n: String = str(row.get("with", ""))
		var full: Dictionary = _catalog_row(id, kind)
		var slot := _make_display(i, id, kind, shown, with_n, full)
		_shelf_host.add_child(slot)
		_entries.append({
			"id": id,
			"kind": kind,
			"name": shown,
			"with": with_n,
			"plaque": with_n,
			"slot": slot.name,
			"curio": false,
		})
		i += 1
	var curios: Array = _gallery_curios()
	var ci := 0
	while i < 15 and ci < curios.size():
		var cur: Dictionary = curios[ci]
		ci += 1
		## Skip a curio whose plaque name already appears as a live designer.
		var plaque_n: String = str(cur.get("plaque", ""))
		var taken := false
		for e in _entries:
			if str(e.get("plaque", "")).to_lower() == plaque_n.to_lower():
				taken = true
				break
		if taken:
			continue
		var slot2 := _make_curio_display(i, cur)
		_shelf_host.add_child(slot2)
		_entries.append({
			"id": str(cur.get("id", "curio_%d" % i)),
			"kind": "curio",
			"name": str(cur.get("title", plaque_n)),
			"with": plaque_n,
			"plaque": plaque_n,
			"slot": slot2.name,
			"curio": true,
		})
		i += 1
	_empty_lab.visible = _entries.is_empty()


func _catalog_row(id: String, kind: String) -> Dictionary:
	var key := "monsters" if kind == "monster" else "items"
	var rows: Variant = catalog.get(key, [])
	if typeof(rows) != TYPE_ARRAY:
		return {}
	for r in rows:
		if typeof(r) == TYPE_DICTIONARY and str((r as Dictionary).get("id", "")) == id:
			return r
	return {}


func _slot_pos(index: int) -> Vector2:
	## 3 rows × 5 niches matching the painted alcoves.
	var col: int = index % 5
	var row: int = mini(index / 5, 2)
	var x: float = 160.0 + float(col) * 280.0
	var y: float = 180.0 + float(row) * 220.0
	return Vector2(x, y)


## Decorative credit / curio plaques that fill empty niches. Presentation only —
## not catalog unlocks. Plaque text uses existing credits names (never invents copy).
## `art` keys point at existing PNGs under assets/ (no designer portrait set ships yet).
func _gallery_curios() -> Array:
	return [
		{"id": "curio_nathan", "plaque": "Nathan", "title": "Spinheritance", "note": COPY.text("credits.signed", "Nathan"), "tint": Color("c9a227"), "art": "res://assets/ui/title/title_portrait_bartleby.png"},
		{"id": "curio_art", "plaque": "Art", "title": "Pixel shelves", "note": "0x72 · Kenney · Shade", "tint": Color("8a5a28"), "art": "res://assets/dungeon/home/props/portrait_big.png"},
		{"id": "curio_sound", "plaque": "Sound", "title": "Cabin hush", "note": "Kenney · yd · Kerzoven", "tint": Color("5a6a88"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_play", "plaque": "Playtesters", "title": "Friends", "note": COPY.text("credits.playtested.title", "Playtested by"), "tint": Color("6a4a28"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_jam", "plaque": "Words", "title": "Script desk", "note": "Jam", "tint": Color("4a6a48"), "art": "res://assets/dungeon/home/props/portrait_big.png"},
		{"id": "curio_pixel", "plaque": "Pixel", "title": "Sprites", "note": "PixelLab shelves", "tint": Color("7a3a58"), "art": "res://assets/dungeon/home/props/portrait_big.png"},
		{"id": "curio_spin", "plaque": "Spin", "title": "The wheel", "note": "Rules & flow", "tint": Color("3a5a6a"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_will", "plaque": "Will", "title": "Grandpa's Will", "note": "Notches & cabinets", "tint": Color("6a5030"), "art": "res://assets/dungeon/home/overlays/will_close.png"},
		{"id": "curio_cabin", "plaque": "Cabin", "title": "Home", "note": "Hearth & hall", "tint": Color("5a3a24"), "art": "res://assets/dungeon/home/props/portrait_big.png"},
		{"id": "curio_thanks", "plaque": "Thanks", "title": "You", "note": COPY.text("credits.note", "Thanks for playing.").split("\n")[0], "tint": Color("c9a227"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_patent", "plaque": "Patent", "title": "Pending", "note": "Self-Buttering Biscuit", "tint": Color("8a693e"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_geode", "plaque": "Geode", "title": "Mantel stone", "note": "Lucky find", "tint": Color("4a6888"), "art": "res://assets/dungeon/home/props/portrait_small.png"},
		{"id": "curio_deed", "plaque": "Deed", "title": "The hill", "note": "Stamp when full", "tint": Color("6e4a12"), "art": "res://assets/dungeon/home/props/portrait_big.png"},
		{"id": "curio_nib", "plaque": "Nib", "title": "Guide", "note": "Always talking", "tint": Color("5a3a22"), "art": "res://assets/dungeon/home/nib/nib_bust_f0.png"},
	]


func _make_curio_display(index: int, cur: Dictionary) -> Control:
	var origin := _slot_pos(index)
	var root := Control.new()
	var id: String = str(cur.get("id", "curio_%d" % index))
	root.name = "Display_%s" % id
	root.position = origin
	root.size = Vector2(240, 180)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.set_meta("card_id", id)
	root.set_meta("card_kind", "curio")
	root.set_meta("designed_with", str(cur.get("plaque", "")))
	root.set_meta("card_name", str(cur.get("title", "")))
	root.set_meta("curio", true)

	## Framed credits portrait / plaque — never a single letter tile (Dec 25 audit screen 12).
	var frame := PanelContainer.new()
	frame.name = "CurioFrame"
	frame.position = Vector2(48, 8)
	frame.size = Vector2(144, 104)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	var tint: Color = cur.get("tint", PLAQUE_BRASS)
	fsb.bg_color = Color("1a120c")
	fsb.border_color = tint
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(8)
	fsb.shadow_color = Color(0, 0, 0, 0.4)
	fsb.shadow_size = 6
	fsb.content_margin_left = 6
	fsb.content_margin_right = 6
	fsb.content_margin_top = 6
	fsb.content_margin_bottom = 6
	frame.add_theme_stylebox_override("panel", fsb)
	root.add_child(frame)

	var art_path: String = str(cur.get("art", ""))
	var tex: Texture2D = null
	if art_path != "" and ResourceLoader.exists(art_path):
		tex = load(art_path) as Texture2D
	if tex != null:
		var fig := TextureRect.new()
		fig.name = "Figure"
		fig.texture = tex
		fig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fig.custom_minimum_size = Vector2(120, 80)
		fig.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fig.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(fig)
	else:
		## Clean framed title plaque when no portrait PNG exists for this credit.
		var title_lab := Label.new()
		title_lab.name = "FigureTitle"
		title_lab.text = str(cur.get("title", cur.get("plaque", "")))
		title_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GAME_FONTS.dress_card_title(title_lab, 20)
		title_lab.add_theme_color_override("font_color", PAPER)
		title_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		title_lab.add_theme_constant_override("outline_size", 3)
		frame.add_child(title_lab)

	var plaque := PanelContainer.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(28, 118)
	plaque.size = Vector2(184, 44)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("3a2a18")
	psb.border_color = PLAQUE_BRASS
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(6)
	psb.content_margin_left = 6
	psb.content_margin_right = 6
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	plaque.add_theme_stylebox_override("panel", psb)
	root.add_child(plaque)
	var plab := Label.new()
	plab.name = "PlaqueName"
	plab.text = str(cur.get("plaque", ""))
	plab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plab.autowrap_mode = TextServer.AUTOWRAP_OFF
	plab.clip_text = true
	plab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(plab, 18, true)
	plab.add_theme_color_override("font_color", PAPER)
	plaque.add_child(plab)

	root.mouse_entered.connect(func() -> void:
		_show_curio_inspect(cur)
	)
	root.mouse_exited.connect(func() -> void:
		if _hover_id == id:
			_hide_inspect()
	)
	return root


func _show_curio_inspect(cur: Dictionary) -> void:
	var id: String = str(cur.get("id", ""))
	_hover_id = id
	for c in _inspect_col.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = str(cur.get("title", cur.get("plaque", "")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_card_title(title, 28)
	title.add_theme_color_override("font_color", Color("f4ede3"))
	title.add_theme_color_override("font_outline_color", Color("100e0c"))
	title.add_theme_constant_override("outline_size", 5)
	_inspect_col.add_child(title)
	var note := Label.new()
	note.text = str(cur.get("note", ""))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(note, 18, false)
	note.add_theme_color_override("font_color", PAPER)
	_inspect_col.add_child(note)
	var attrib := Label.new()
	attrib.text = str(cur.get("plaque", ""))
	attrib.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attrib.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	attrib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(attrib, 16, true)
	attrib.add_theme_color_override("font_color", PLAQUE_BRASS)
	_inspect_col.add_child(attrib)
	_inspect.position = Vector2(1180, 140)
	_inspect.visible = true


func _make_display(index: int, id: String, kind: String, shown: String, with_n: String, full: Dictionary) -> Control:
	var origin := _slot_pos(index)
	var root := Control.new()
	root.name = "Display_%s" % id
	root.position = origin
	root.size = Vector2(240, 180)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.set_meta("card_id", id)
	root.set_meta("card_kind", kind)
	root.set_meta("designed_with", with_n)
	root.set_meta("card_name", shown)

	var fig := TextureRect.new()
	fig.name = "Figure"
	fig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fig.position = Vector2(48, 16)
	fig.size = Vector2(144, 96)
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.texture = _card_tex(id, kind)
	root.add_child(fig)

	## Diegetic plaque — designer name is the main in-world text.
	var plaque := PanelContainer.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(28, 118)
	plaque.size = Vector2(184, 44)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("3a2a18")
	psb.border_color = PLAQUE_BRASS
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(6)
	psb.content_margin_left = 6
	psb.content_margin_right = 6
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	plaque.add_theme_stylebox_override("panel", psb)
	root.add_child(plaque)
	var plab := Label.new()
	plab.name = "PlaqueName"
	plab.text = with_n if with_n != "" else shown
	plab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plab.autowrap_mode = TextServer.AUTOWRAP_OFF
	plab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(plab, 18, true)
	plab.add_theme_color_override("font_color", PAPER)
	plaque.add_child(plab)

	root.mouse_entered.connect(func() -> void:
		_on_display_hover(id, kind, shown, with_n, full, root)
	)
	root.mouse_exited.connect(func() -> void:
		if _hover_id == id:
			_hide_inspect()
	)
	return root


func _card_tex(id: String, kind: String) -> Texture2D:
	if art == null:
		return null
	if kind == "monster" and art.has_method("monster_still"):
		return art.monster_still(id)
	if art.has_method("item_tex"):
		return art.item_tex(id)
	return null


func _cabin_can(method: String) -> bool:
	return cabin != null and typeof(cabin) == TYPE_OBJECT and (cabin as Object).has_method(method)


func _on_display_hover(id: String, kind: String, shown: String, with_n: String, full: Dictionary, hit: Control) -> void:
	_hover_id = id
	_show_inspect(id, kind, shown, with_n, full)
	if _cabin_can("show_hover_tag"):
		var tip := COPY.fill(
			"cabin.designed_with.row",
			{"card": shown, "name": with_n},
			"{card}, designed with {name}"
		)
		cabin.show_hover_tag("", hit, {}, tip)


func _show_inspect(id: String, kind: String, shown: String, with_n: String, full: Dictionary) -> void:
	for c in _inspect_col.get_children():
		c.queue_free()
	var tier: int = clampi(int(full.get("tier", 1)), 1, 3)
	_inspect_col.add_child(STYLE.rarity_badge(kind, tier))

	var title := Label.new()
	title.text = shown
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_card_title(title, 28)
	title.add_theme_color_override("font_color", Color("f4ede3"))
	title.add_theme_color_override("font_outline_color", Color("100e0c"))
	title.add_theme_constant_override("outline_size", 5)
	_inspect_col.add_child(title)

	if kind == "monster":
		var call_n: String = str(full.get("call_name", "")).strip_edges()
		if call_n != "":
			var call_lab := Label.new()
			call_lab.text = call_n
			call_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			call_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			GAME_FONTS.dress_body(call_lab, 16, true)
			call_lab.add_theme_color_override("font_color", Color("e8c36a"))
			_inspect_col.add_child(call_lab)

	var pic := TextureRect.new()
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(160, 140)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = _card_tex(id, kind)
	_inspect_col.add_child(pic)

	var ability: String = str(full.get("ability", "")).strip_edges()
	var chips := STYLE.make_ability_rtl(15, Color("f0e6d8"))
	chips.custom_minimum_size = Vector2(400, 28)
	_inspect_col.add_child(chips)
	var body := STYLE.make_ability_rtl(15, Color("e6d7c4"))
	body.custom_minimum_size = Vector2(400, 120)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_col.add_child(body)
	STYLE.fill_ability_block(body, ability, kind == "item", chips)

	var attrib := Label.new()
	attrib.text = COPY.fill(
		"cabin.designed_with.row",
		{"card": shown, "name": with_n},
		"{card}, designed with {name}"
	)
	attrib.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attrib.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	attrib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(attrib, 15, false)
	attrib.add_theme_color_override("font_color", PLAQUE_BRASS)
	_inspect_col.add_child(attrib)

	## Keep inspect on-screen near the hovered niche.
	var prefer_x: float = 1180.0
	if index_of_id(id) % 5 >= 3:
		prefer_x = 40.0
	_inspect.position = Vector2(prefer_x, 140)
	_inspect.visible = true


func index_of_id(id: String) -> int:
	for i in _entries.size():
		if str(_entries[i].get("id", "")) == id:
			return i
	return 0


func _hide_inspect() -> void:
	_hover_id = ""
	_inspect.visible = false
	if _cabin_can("hide_hover_tag"):
		cabin.hide_hover_tag()


## Force-show hover details for a card id (selftests / harness).
func show_hover_for(id: String) -> bool:
	for e in _entries:
		if str(e.get("id", "")) != id:
			continue
		var kind: String = str(e.get("kind", "item"))
		var shown: String = str(e.get("name", id))
		var with_n: String = str(e.get("with", ""))
		_show_inspect(id, kind, shown, with_n, _catalog_row(id, kind))
		return true
	return false


func inspect_visible() -> bool:
	return _inspect != null and _inspect.visible
