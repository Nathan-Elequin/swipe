extends Control
## Co-Designer Credits Hall — Godhome-inspired "Designed with Friends".
## Look: Option B candlelit crypt alcoves (dark slate, warm torches, oak+brass).
## Layout: Option C grand risers amphitheater — Items left / Monsters right,
## two staggered stone-plinth rows per wing (8+8 = 16, data-driven).
## Populated plinths show full-color card art + "by {designer}" placards.
## Hover: golden spotlight + floating rules card clamped inside 1680×1040.
## Empty plinths: recessed stone + dim "Future Co-Designer" (no hover popup).
## Presentation only — does not change unlock / key-ring / ROOM_ORDER / combat.

signal closed
signal hotspot_activated(node_name: String)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const DESIGNED_WITH := preload("res://scripts/designed_with.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const COPY := preload("res://scripts/player_copy.gd")

const HALL_W := 1680.0
const HALL_H := 1040.0
const PLINTHS_PER_WING := 8
const BACK_COLS := 4
const FRONT_COLS := 4

const SLATE := Color("1a1e24")
const SLATE_DEEP := Color("12151a")
const SLATE_LIT := Color("2a3038")
const STONE := Color("4a5560")
const STONE_DIM := Color("3a424c")
const STONE_RECESS := Color("2a323c")
const WOOD_DARK := Color("2a1a10")
const WOOD_MID := Color("3a2414")
const WOOD_LIT := Color("5a3a24")
const BRASS := Color("c9a227")
const BRASS_DIM := Color("8a7020")
const PAPER := Color("f0e6d8")
const PAPER_DIM := Color("8a8070")
const INK := Color("3a2414")
const GLOW_GOLD := Color(0.95, 0.78, 0.35, 0.55)
const TORCH_WARM := Color(1.0, 0.72, 0.35, 0.55)

const SPROUT_IDLE := "res://assets/dungeon/anim/player/sprout_side_idle_f0.png"
const FUNGAL_FALLBACK := "res://assets/dungeon/extra/fungal_colony.png"
const FUTURE_PLAQUE := "Future Co-Designer"

var cabin
var catalog: Dictionary = {}
var art = null
var spots: Dictionary = {}
var _shelf_host: Control
var _inspect: PanelContainer
var _inspect_col: VBoxContainer
var _empty_lab: Label
var _title_lab: Label
var _back_btn: Button
var _spotlight: ColorRect
var _entries: Array = []
var _hover_id: String = ""
var _wing_items: Control
var _wing_monsters: Control
var _torch_glows: Array = []
var _flicker_tw: Tween


func setup(p_cabin, p_catalog: Dictionary = {}, p_art = null) -> void:
	cabin = p_cabin
	catalog = p_catalog
	art = p_art
	name = "CodesignerRoom"
	custom_minimum_size = Vector2(HALL_W, HALL_H)
	size = Vector2(HALL_W, HALL_H)
	set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 40
	clip_contents = true
	_build_backdrop()
	_build_alcoves_and_torches()
	_build_back_button()
	_build_header()
	_build_wing_banners()
	_build_wheel_crest()
	_build_sprout()
	_shelf_host = Control.new()
	_shelf_host.name = "ShelfHost"
	_shelf_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shelf_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf_host)
	_build_spotlight()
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
	_start_torch_flicker()


func close() -> void:
	if not visible:
		return
	_hide_inspect()
	_stop_torch_flicker()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func is_open() -> bool:
	return visible


## Entries on the hall (for selftests): populated + empty Future slots.
func shelf_entries() -> Array:
	return _entries.duplicate(true)


## Wing hosts for geometry selftests.
func wing_bounds(kind: String) -> Rect2:
	var wing: Control = _wing_items if kind == "item" else _wing_monsters
	if wing == null:
		return Rect2()
	return Rect2(wing.position, wing.size)


## Plinth global rects for a wing/row (row: "back" | "front").
func plinth_rects(kind: String, row: String) -> Array:
	var out: Array = []
	for e in _entries:
		if str(e.get("kind", "")) != kind:
			continue
		if str(e.get("row", "")) != row:
			continue
		var slot: Control = e.get("slot_node", null) as Control
		if slot == null:
			var n: Node = _shelf_host.get_node_or_null(str(e.get("slot", "")))
			if n is Control:
				slot = n
		if slot != null:
			out.append(Rect2(slot.position, slot.size))
	return out


func _build_backdrop() -> void:
	var wall := ColorRect.new()
	wall.name = "Wall"
	wall.color = SLATE
	wall.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall)
	## Subtle brick banding (procedural wash — no hand-coded pixel sprites).
	for i in 12:
		var band := ColorRect.new()
		band.color = Color(SLATE_LIT.r, SLATE_LIT.g, SLATE_LIT.b, 0.08 if i % 2 == 0 else 0.04)
		band.position = Vector2(0, 60.0 + float(i) * 70.0)
		band.size = Vector2(HALL_W, 4)
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(band)
	## Oak trim under header.
	var trim := ColorRect.new()
	trim.name = "OakTrim"
	trim.color = WOOD_MID
	trim.position = Vector2(0, 118)
	trim.size = Vector2(HALL_W, 14)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trim)
	var trim_lip := ColorRect.new()
	trim_lip.color = BRASS
	trim_lip.position = Vector2(0, 130)
	trim_lip.size = Vector2(HALL_W, 3)
	trim_lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trim_lip)
	## Floor.
	var floor := ColorRect.new()
	floor.name = "Floor"
	floor.color = SLATE_DEEP
	floor.position = Vector2(0, 780)
	floor.size = Vector2(HALL_W, 260)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)
	for i in 8:
		var seam := ColorRect.new()
		seam.color = Color(0, 0, 0, 0.25)
		seam.position = Vector2(float(i) * 210.0, 780)
		seam.size = Vector2(2, 260)
		seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(seam)


func _build_alcoves_and_torches() -> void:
	## Six tall arched alcoves along the back wall (Option B atmosphere).
	var alcove_w := 200.0
	var gap := 48.0
	var total := 6.0 * alcove_w + 5.0 * gap
	var start_x := (HALL_W - total) * 0.5
	for i in 6:
		var x: float = start_x + float(i) * (alcove_w + gap)
		var niche := Panel.new()
		niche.name = "Alcove_%d" % i
		niche.position = Vector2(x, 150)
		niche.size = Vector2(alcove_w, 320)
		niche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("0e1014")
		sb.border_color = STONE_DIM
		sb.set_border_width_all(4)
		sb.corner_radius_top_left = 100
		sb.corner_radius_top_right = 100
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 10
		niche.add_theme_stylebox_override("panel", sb)
		add_child(niche)
		## Soft cool wash inside the arch.
		var wash := ColorRect.new()
		wash.color = Color(0.55, 0.62, 0.75, 0.08)
		wash.position = Vector2(24, 40)
		wash.size = Vector2(alcove_w - 48, 200)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		niche.add_child(wash)
		## Torch / sconce between alcoves (and flanks).
		if i < 5:
			_add_torch(x + alcove_w + gap * 0.5, 200.0 + float(i % 2) * 12.0, i)
	_add_torch(start_x - 36.0, 220.0, 10)
	_add_torch(start_x + total + 36.0, 220.0, 11)


func _add_torch(x: float, y: float, idx: int) -> void:
	var host := Control.new()
	host.name = "Torch_%d" % idx
	host.position = Vector2(x - 18, y)
	host.size = Vector2(36, 72)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(host)
	var bracket := ColorRect.new()
	bracket.color = Color("2a2010")
	bracket.position = Vector2(10, 28)
	bracket.size = Vector2(16, 28)
	bracket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bracket)
	var brass_rim := ColorRect.new()
	brass_rim.color = BRASS_DIM
	brass_rim.position = Vector2(8, 24)
	brass_rim.size = Vector2(20, 6)
	brass_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(brass_rim)
	## Flame frames from cabin torch overlays when present.
	var flame := TextureRect.new()
	flame.name = "Flame"
	flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flame.position = Vector2(2, 0)
	flame.size = Vector2(32, 40)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = _load_tex_safe("res://assets/dungeon/home/overlays/torch_flame_f0.png")
	if tex != null:
		flame.texture = tex
	else:
		## Procedural glow stand-in when import is cold.
		flame.modulate = Color(1, 0.85, 0.4, 1)
	host.add_child(flame)
	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.color = TORCH_WARM
	glow.position = Vector2(-20, -8)
	glow.size = Vector2(76, 76)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = -1
	host.add_child(glow)
	_torch_glows.append(glow)


func _start_torch_flicker() -> void:
	_stop_torch_flicker()
	if _torch_glows.is_empty():
		return
	_flicker_tw = create_tween().set_loops()
	_flicker_tw.tween_method(_set_torch_pulse, 0.35, 0.7, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flicker_tw.tween_method(_set_torch_pulse, 0.7, 0.4, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flicker_tw.tween_method(_set_torch_pulse, 0.4, 0.65, 0.35)


func _stop_torch_flicker() -> void:
	if _flicker_tw != null:
		_flicker_tw.kill()
		_flicker_tw = null


func _set_torch_pulse(a: float) -> void:
	for g in _torch_glows:
		if g is ColorRect and is_instance_valid(g):
			(g as ColorRect).color = Color(TORCH_WARM.r, TORCH_WARM.g, TORCH_WARM.b, a)


func _build_back_button() -> void:
	_back_btn = Button.new()
	_back_btn.name = "BackDoor"
	_back_btn.text = "< %s" % COPY.text("cabin.hot.back", "Back")
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.position = Vector2(24, 20)
	_back_btn.size = Vector2(140, 44)
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := _oak_brass_style(false)
	var sb_h := _oak_brass_style(true)
	for st in ["normal", "hover", "pressed", "focus"]:
		_back_btn.add_theme_stylebox_override(st, sb_h if st == "hover" or st == "pressed" else sb)
	GAME_FONTS.dress_body(_back_btn, 18, true)
	_back_btn.add_theme_color_override("font_color", PAPER)
	_back_btn.add_theme_color_override("font_hover_color", Color("fff3d6"))
	_back_btn.add_theme_color_override("font_pressed_color", BRASS)
	_back_btn.pressed.connect(func() -> void:
		hotspot_activated.emit("BackDoor")
		close()
	)
	add_child(_back_btn)
	spots["BackDoor"] = _back_btn


func _oak_brass_style(lit: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD_LIT if lit else WOOD_DARK
	sb.border_color = BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _build_header() -> void:
	var crest := PanelContainer.new()
	crest.name = "HeaderCrest"
	crest.position = Vector2(420, 16)
	crest.size = Vector2(840, 72)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD_DARK
	sb.border_color = BRASS
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	crest.add_theme_stylebox_override("panel", sb)
	add_child(crest)
	_title_lab = Label.new()
	_title_lab.name = "RoomTitle"
	_title_lab.text = COPY.text("cabin.designed_with.title", "Designed with Friends")
	_title_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lab.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_title_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_title(_title_lab, 32)
	_title_lab.add_theme_color_override("font_color", BRASS)
	_title_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_title_lab.add_theme_constant_override("outline_size", 4)
	crest.add_child(_title_lab)
	## Spinheritance wordmark (game title only).
	var brand := Label.new()
	brand.name = "Brand"
	brand.text = "Spinheritance"
	brand.position = Vector2(420, 90)
	brand.size = Vector2(840, 24)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(brand, 16, true)
	brand.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.85))
	add_child(brand)


func _build_wing_banners() -> void:
	_wing_items = _make_wing_banner("WingItems", "ITEMS", Vector2(80, 140), Vector2(620, 620))
	_wing_monsters = _make_wing_banner("WingMonsters", "MONSTERS", Vector2(980, 140), Vector2(620, 620))
	add_child(_wing_items)
	add_child(_wing_monsters)


func _make_wing_banner(node_name: String, label: String, origin: Vector2, area: Vector2) -> Control:
	var wing := Control.new()
	wing.name = node_name
	wing.position = origin
	wing.size = area
	wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var banner := PanelContainer.new()
	banner.name = "Banner"
	banner.position = Vector2((area.x - 220.0) * 0.5, 0)
	banner.size = Vector2(220, 44)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD_DARK
	sb.border_color = BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	banner.add_theme_stylebox_override("panel", sb)
	wing.add_child(banner)
	var lab := Label.new()
	lab.name = "WingLabel"
	lab.text = label
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(lab, 20, true)
	lab.add_theme_color_override("font_color", BRASS)
	banner.add_child(lab)
	return wing


func _build_wheel_crest() -> void:
	## Engraved aisle crest — procedural StyleBox rings (no PNG draw).
	var crest := Control.new()
	crest.name = "WheelCrest"
	crest.position = Vector2(790, 870)
	crest.size = Vector2(100, 100)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer := Panel.new()
	outer.position = Vector2(2, 2)
	outer.size = Vector2(96, 96)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0, 0, 0, 0)
	osb.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.28)
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(48)
	outer.add_theme_stylebox_override("panel", osb)
	crest.add_child(outer)
	var hub := Panel.new()
	hub.position = Vector2(34, 34)
	hub.size = Vector2(32, 32)
	hub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.12)
	hsb.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.28)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(16)
	hub.add_theme_stylebox_override("panel", hsb)
	crest.add_child(hub)
	for i in 8:
		var a: float = float(i) * TAU / 8.0
		var spoke := ColorRect.new()
		spoke.color = Color(BRASS.r, BRASS.g, BRASS.b, 0.22)
		spoke.size = Vector2(28, 2)
		spoke.pivot_offset = Vector2(0, 1)
		spoke.position = Vector2(50, 49) + Vector2(cos(a), sin(a)) * 16.0
		spoke.rotation = a
		spoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crest.add_child(spoke)
	add_child(crest)


func _build_sprout() -> void:
	var fig := TextureRect.new()
	fig.name = "Sprout"
	fig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fig.position = Vector2(790, 720)
	fig.size = Vector2(100, 140)
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.z_index = 5
	fig.texture = _load_tex_safe(SPROUT_IDLE)
	add_child(fig)


func _build_spotlight() -> void:
	_spotlight = ColorRect.new()
	_spotlight.name = "HoverSpotlight"
	_spotlight.color = Color(GLOW_GOLD.r, GLOW_GOLD.g, GLOW_GOLD.b, 0.0)
	_spotlight.size = Vector2(180, 180)
	_spotlight.visible = false
	_spotlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight.z_index = 2
	add_child(_spotlight)


func _build_inspect() -> void:
	_inspect = PanelContainer.new()
	_inspect.name = "HoverInspect"
	_inspect.visible = false
	_inspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect.z_index = 30
	_inspect.custom_minimum_size = Vector2(420, 420)
	_inspect.size = Vector2(420, 560)
	_inspect.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1c14")
	sb.border_color = BRASS
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.05, 0.02, 0.01, 0.65)
	sb.shadow_size = 12
	_inspect.add_theme_stylebox_override("panel", sb)
	add_child(_inspect)
	var scroll := ScrollContainer.new()
	scroll.name = "InspectScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(388, 380)
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect.add_child(scroll)
	_inspect_col = VBoxContainer.new()
	_inspect_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_col.add_theme_constant_override("separation", 8)
	scroll.add_child(_inspect_col)


func _rebuild_shelves() -> void:
	for c in _shelf_host.get_children():
		c.queue_free()
	_entries.clear()
	var list: Array = DESIGNED_WITH.cards(catalog)
	var items: Array = []
	var monsters: Array = []
	for raw in list:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if str(row.get("kind", "")) == "monster":
			monsters.append(row)
		else:
			items.append(row)
	_fill_wing("item", items)
	_fill_wing("monster", monsters)
	## Empty label only when the whole hall has zero populated plinths.
	var populated := 0
	for e in _entries:
		if not bool(e.get("empty", true)):
			populated += 1
	_empty_lab.visible = populated == 0


func _fill_wing(kind: String, cards: Array) -> void:
	for i in PLINTHS_PER_WING:
		var row_name := "back" if i < BACK_COLS else "front"
		var col: int = i if i < BACK_COLS else i - BACK_COLS
		var origin := _plinth_pos(kind, row_name, col)
		if i < cards.size():
			var row: Dictionary = cards[i]
			var id: String = str(row.get("id", ""))
			var shown: String = str(row.get("name", id))
			## Prefer catalog display name over call_name for the pedestal figure title.
			var full: Dictionary = _catalog_row(id, kind)
			if not full.is_empty():
				var nm: String = str(full.get("name", "")).strip_edges()
				if nm != "":
					shown = nm
			var with_n: String = str(row.get("with", ""))
			var slot := _make_display(id, kind, shown, with_n, full, origin, false)
			_shelf_host.add_child(slot)
			_entries.append({
				"id": id,
				"kind": kind,
				"name": shown,
				"with": with_n,
				"plaque": "by %s" % with_n,
				"slot": slot.name,
				"slot_node": slot,
				"row": row_name,
				"col": col,
				"empty": false,
				"curio": false,
			})
		else:
			var empty_id := "empty_%s_%d" % [kind, i]
			var slot2 := _make_display(empty_id, kind, "", "", {}, origin, true)
			_shelf_host.add_child(slot2)
			_entries.append({
				"id": empty_id,
				"kind": kind,
				"name": "",
				"with": "",
				"plaque": FUTURE_PLAQUE,
				"slot": slot2.name,
				"slot_node": slot2,
				"row": row_name,
				"col": col,
				"empty": true,
				"curio": false,
			})


func _plinth_pos(kind: String, row: String, col: int) -> Vector2:
	## Two staggered rows per wing. Items left of aisle, monsters right.
	var wing_x0: float = 90.0 if kind == "item" else 990.0
	var col_w := 150.0
	var stagger: float = 0.0 if row == "back" else 36.0
	var x: float = wing_x0 + float(col) * col_w + stagger
	var y: float = 300.0 if row == "back" else 520.0
	return Vector2(x, y)


func _catalog_row(id: String, kind: String) -> Dictionary:
	var key := "monsters" if kind == "monster" else "items"
	var rows: Variant = catalog.get(key, [])
	if typeof(rows) != TYPE_ARRAY:
		return {}
	for r in rows:
		if typeof(r) == TYPE_DICTIONARY and str((r as Dictionary).get("id", "")) == id:
			return r
	return {}


func _make_display(
	id: String,
	kind: String,
	shown: String,
	with_n: String,
	full: Dictionary,
	origin: Vector2,
	empty: bool
) -> Control:
	var root := Control.new()
	root.name = "Display_%s" % id
	root.position = origin
	root.size = Vector2(140, 220)
	root.mouse_filter = Control.MOUSE_FILTER_STOP if not empty else Control.MOUSE_FILTER_IGNORE
	if not empty:
		root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.set_meta("card_id", id)
	root.set_meta("card_kind", kind)
	root.set_meta("designed_with", with_n)
	root.set_meta("card_name", shown)
	root.set_meta("empty", empty)

	## Stone plinth (carved tiers via StyleBox / ColorRect — no pixel-grid sprites).
	var base := Panel.new()
	base.name = "Plinth"
	base.position = Vector2(10, 110)
	base.size = Vector2(120, 56)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = STONE_RECESS if empty else STONE
	psb.border_color = STONE_DIM if empty else Color("6a7580")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(4)
	base.add_theme_stylebox_override("panel", psb)
	root.add_child(base)
	var column := ColorRect.new()
	column.color = STONE_DIM if empty else Color("5a6570")
	column.position = Vector2(38, 78)
	column.size = Vector2(64, 36)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	var top := ColorRect.new()
	top.color = STONE_RECESS if empty else Color("6a7580")
	top.position = Vector2(28, 68)
	top.size = Vector2(84, 14)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	if not empty:
		var fig := TextureRect.new()
		fig.name = "Figure"
		fig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fig.position = Vector2(20, 4)
		fig.size = Vector2(100, 100)
		fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fig.z_index = 1
		fig.texture = _card_tex(id, kind)
		root.add_child(fig)

	var plaque := PanelContainer.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(4, 172)
	plaque.size = Vector2(132, 40)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plsb := StyleBoxFlat.new()
	plsb.bg_color = Color("1e140c") if empty else Color("3a2a18")
	plsb.border_color = BRASS_DIM if empty else BRASS
	plsb.set_border_width_all(2)
	plsb.set_corner_radius_all(5)
	plsb.content_margin_left = 4
	plsb.content_margin_right = 4
	plsb.content_margin_top = 4
	plsb.content_margin_bottom = 4
	plaque.add_theme_stylebox_override("panel", plsb)
	root.add_child(plaque)
	var plab := Label.new()
	plab.name = "PlaqueName"
	plab.text = FUTURE_PLAQUE if empty else ("by %s" % with_n)
	plab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plab.autowrap_mode = TextServer.AUTOWRAP_OFF
	plab.clip_text = true
	plab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(plab, 13 if empty else 16, true)
	plab.add_theme_color_override("font_color", PAPER_DIM if empty else PAPER)
	plaque.add_child(plab)

	if not empty:
		root.mouse_entered.connect(func() -> void:
			_on_display_hover(id, kind, shown, with_n, full, root)
		)
		root.mouse_exited.connect(func() -> void:
			if _hover_id == id:
				_hide_inspect()
		)
	return root


func _card_tex(id: String, kind: String) -> Texture2D:
	if art != null:
		if kind == "monster" and art.has_method("monster_still"):
			var t: Texture2D = art.monster_still(id)
			if t != null:
				return t
		if art.has_method("item_tex"):
			var t2: Texture2D = art.item_tex(id)
			if t2 != null:
				return t2
	## Headless / cold-import fallbacks from known asset paths.
	var paths: Array[String] = [
		"res://assets/dungeon/extra/%s.png" % id,
		"res://assets/dungeon/items/%s.png" % id,
		"res://assets/dungeon/monsters/%s.png" % id,
	]
	if id == "fungal_colony":
		paths.push_front(FUNGAL_FALLBACK)
	for p in paths:
		var tex := _load_tex_safe(p)
		if tex != null:
			return tex
	return null


## Prefer imported Texture2D; fall back to ImageTexture when .ctex is cold (cloud/headless).
func _load_tex_safe(path: String) -> Texture2D:
	if path == "":
		return null
	## Skip ResourceLoader when the companion .ctex is missing — avoids ERROR spam.
	var import_meta := path + ".import"
	var ctex_ok := true
	if FileAccess.file_exists(import_meta):
		var meta := FileAccess.get_file_as_string(import_meta)
		var marker := "path=\""
		var at := meta.find(marker)
		if at >= 0:
			var start := at + marker.length()
			var end := meta.find("\"", start)
			if end > start:
				var ctex_path := meta.substr(start, end - start)
				if ctex_path.begins_with("res://") and not FileAccess.file_exists(ProjectSettings.globalize_path(ctex_path)):
					ctex_ok = false
	if ctex_ok and ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	## Raw PNG decode when the import cache is missing or stale.
	var abs_path := ProjectSettings.globalize_path(path)
	if abs_path != "" and FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			return ImageTexture.create_from_image(img)
	return null


func _cabin_can(method: String) -> bool:
	return cabin != null and typeof(cabin) == TYPE_OBJECT and (cabin as Object).has_method(method)


func _on_display_hover(id: String, kind: String, shown: String, with_n: String, full: Dictionary, hit: Control) -> void:
	_hover_id = id
	_show_spotlight(hit)
	_show_inspect(id, kind, shown, with_n, full, hit)
	if _cabin_can("show_hover_tag"):
		var tip := COPY.fill(
			"cabin.designed_with.row",
			{"card": shown, "name": with_n},
			"{card}, designed with {name}"
		)
		cabin.show_hover_tag("", hit, {}, tip)


func _show_spotlight(hit: Control) -> void:
	_spotlight.visible = true
	_spotlight.color = Color(GLOW_GOLD.r, GLOW_GOLD.g, GLOW_GOLD.b, 0.42)
	_spotlight.position = hit.position + Vector2(-20, 20)
	_spotlight.size = Vector2(180, 180)
	var tw := create_tween()
	tw.tween_property(_spotlight, "color:a", 0.55, 0.18)


func _show_inspect(id: String, kind: String, shown: String, with_n: String, full: Dictionary, hit: Control = null) -> void:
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
	chips.custom_minimum_size = Vector2(380, 28)
	_inspect_col.add_child(chips)
	var body := STYLE.make_ability_rtl(15, Color("e6d7c4"))
	body.custom_minimum_size = Vector2(380, 100)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_col.add_child(body)
	STYLE.fill_ability_block(body, ability, kind == "item", chips)

	## Stats from catalog — never invent; never show "Tier" / "ATK".
	var atk_n: int = _stat_base(full, "atk")
	var hp_n: int = _stat_base(full, "hp")
	if atk_n > 0 or hp_n > 0:
		var stats := Label.new()
		stats.text = "Attack %d    HP %d" % [atk_n, hp_n]
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		GAME_FONTS.dress_body(stats, 18, true)
		stats.add_theme_color_override("font_color", Color("e07a7a"))
		_inspect_col.add_child(stats)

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
	attrib.add_theme_color_override("font_color", BRASS)
	_inspect_col.add_child(attrib)

	_place_inspect_clamped(hit)
	_inspect.visible = true


func _place_inspect_clamped(hit: Control = null) -> void:
	var card_w := 420.0
	var card_h := 560.0
	## Hard-cap size so content cannot push the panel past the viewport.
	_inspect.custom_minimum_size = Vector2(card_w, 320.0)
	_inspect.size = Vector2(card_w, card_h)
	## Prefer opposite side of the hovered plinth; fall back to center aisle.
	var prefer := Vector2(40, 140)
	if hit != null:
		if hit.position.x < HALL_W * 0.5:
			prefer = Vector2(minf(HALL_W - card_w - 24.0, hit.position.x + hit.size.x + 24.0), maxf(24.0, hit.position.y - 40.0))
		else:
			prefer = Vector2(maxf(24.0, hit.position.x - card_w - 24.0), maxf(24.0, hit.position.y - 40.0))
	prefer.x = clampf(prefer.x, 16.0, HALL_W - card_w - 16.0)
	prefer.y = clampf(prefer.y, 16.0, HALL_H - card_h - 16.0)
	_inspect.position = prefer
	_inspect.size = Vector2(card_w, mini(card_h, HALL_H - prefer.y - 16.0))
	## Keep the scroll viewport matched to the panel interior.
	var scroll := _inspect.get_node_or_null("InspectScroll") as ScrollContainer
	if scroll != null:
		scroll.custom_minimum_size = Vector2(card_w - 32.0, maxf(200.0, _inspect.size.y - 40.0))
		scroll.size = scroll.custom_minimum_size


func _stat_base(full: Dictionary, key: String) -> int:
	var flat: String = "%s_base" % key
	if full.has(flat):
		return int(full.get(flat, 0))
	var raw: Variant = full.get(key, null)
	if typeof(raw) == TYPE_DICTIONARY:
		return int((raw as Dictionary).get("base", 0))
	if typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT:
		return int(raw)
	return 0


func index_of_id(id: String) -> int:
	for i in _entries.size():
		if str(_entries[i].get("id", "")) == id:
			return i
	return 0


func _hide_inspect() -> void:
	_hover_id = ""
	_inspect.visible = false
	_spotlight.visible = false
	if _cabin_can("hide_hover_tag"):
		cabin.hide_hover_tag()


## Force-show hover details for a card id (selftests / harness).
func show_hover_for(id: String) -> bool:
	for e in _entries:
		if str(e.get("id", "")) != id:
			continue
		if bool(e.get("empty", false)):
			return false
		var kind: String = str(e.get("kind", "item"))
		var shown: String = str(e.get("name", id))
		var with_n: String = str(e.get("with", ""))
		var hit: Control = e.get("slot_node", null) as Control
		if hit == null:
			hit = _shelf_host.get_node_or_null(str(e.get("slot", ""))) as Control
		_hover_id = id
		if hit != null:
			_show_spotlight(hit)
		_show_inspect(id, kind, shown, with_n, _catalog_row(id, kind), hit)
		return true
	return false


func inspect_visible() -> bool:
	return _inspect != null and _inspect.visible


func inspect_rect() -> Rect2:
	if _inspect == null:
		return Rect2()
	return Rect2(_inspect.position, _inspect.size)


func back_button() -> Button:
	return _back_btn
