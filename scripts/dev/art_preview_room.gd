extends Control
## Dev-only Art Preview room (F12 from title). Pages I06/I07/I09/I12–I15 at 1680×1040.
## Labels show file names only. No new mechanics. Wheel is static — never spun or moved.

signal closed

const DESIGN := Vector2(1680.0, 1040.0)
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const WHEEL_SCRIPT := preload("res://scripts/boss_wheel.gd")

const PAGES: Array = [
	{
		"id": "I06",
		"flag": "i06_rarity",
		"files": [
			"res://assets/ui/mj_preview/rarity/burst_copper.png",
			"res://assets/ui/mj_preview/rarity/burst_silver.png",
			"res://assets/ui/mj_preview/rarity/burst_gold.png",
		],
	},
	{
		"id": "I07",
		"flag": "i07_sack",
		"files": ["res://assets/ui/mj_preview/sack/bg_sack_interior.png"],
	},
	{
		"id": "I09",
		"flag": "i09_postcard",
		"files": ["res://assets/ui/mj_preview/postcard/postcard_rest.png"],
	},
	{
		"id": "I12",
		"flag": "i12_tunnel",
		"files": ["res://assets/ui/mj_preview/tunnel/bg_tunnel_stairs.png"],
	},
	{
		"id": "I13",
		"flag": "i13_itch_capsule",
		"files": ["res://assets/ui/mj_preview/itch/capsule.png"],
	},
	{
		"id": "I14",
		"flag": "i14_itch_banner",
		"files": ["res://assets/ui/mj_preview/itch/banner.png"],
	},
	{
		"id": "I15",
		"flag": "i15_bestiary",
		"files": ["res://assets/ui/mj_preview/bestiary/bestiary_page.png"],
	},
]

## Sack slot bag-local native positions ×4 (SCREEN-sack-peek).
const SACK_SLOTS_NATIVE := [
	[78, 70], [122, 70], [166, 70], [210, 70], [254, 70],
	[78, 118], [122, 118], [166, 118], [210, 118], [254, 118],
]
const SACK_ITEM_IDS := [
	"da_boot", "net", "smoke_bomb", "healing_potion", "throwing_knife",
	"shield", "sledgehammer", "longbow", "lantern", "grimoire",
]

var _page: int = 0
var _host: Control
var _label: Label
var _art = null
var _wheel: Control = null
var _pulse_t: float = 0.0
var _burst_nodes: Array = []


func _ready() -> void:
	name = "ArtPreviewRoom"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size = DESIGN
	size = DESIGN
	_art = DUNGEON_ART.new()
	if _art.has_method("setup"):
		_art.setup()
	_host = Control.new()
	_host.name = "PageHost"
	_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_host)
	_label = Label.new()
	_label.name = "DevLabel"
	_label.position = Vector2(12, 12)
	_label.size = Vector2(1600, 80)
	_label.add_theme_font_override("font", ThemeDB.fallback_font)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color("e8d6b0"))
	_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	_label.add_theme_constant_override("outline_size", 4)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.z_index = 50
	add_child(_label)
	## Edge click zones for paging.
	_add_edge(true)
	_add_edge(false)
	_show_page(0)
	set_process(true)
	set_process_unhandled_input(true)


func _add_edge(left: bool) -> void:
	var edge := ColorRect.new()
	edge.color = Color(0, 0, 0, 0)
	edge.mouse_filter = Control.MOUSE_FILTER_STOP
	edge.position = Vector2(0, 0) if left else Vector2(DESIGN.x - 80.0, 0)
	edge.size = Vector2(80, DESIGN.y)
	edge.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if left:
				_step(-1)
			else:
				_step(1)
	)
	add_child(edge)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_F12:
				_close()
				get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				_step(-1)
				get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				_step(1)
				get_viewport().set_input_as_handled()


func _step(dir: int) -> void:
	var n: int = PAGES.size()
	if n <= 0:
		return
	_page = (_page + dir) % n
	if _page < 0:
		_page += n
	_show_page(_page)


func _close() -> void:
	closed.emit()
	queue_free()


func _clear_host() -> void:
	for c in _host.get_children():
		c.free()
	_burst_nodes.clear()
	_wheel = null


func _show_page(idx: int) -> void:
	_clear_host()
	if idx < 0 or idx >= PAGES.size():
		return
	var page: Dictionary = PAGES[idx]
	var id: String = str(page.get("id", "?"))
	var files: Array = page.get("files", [])
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s" % id)
	for f in files:
		lines.append(str(f))
	_label.text = "\n".join(lines)
	match id:
		"I06":
			_page_rarity(files)
		"I07":
			_page_sack(files)
		"I09":
			_page_postcard(files)
		"I12":
			_page_tunnel(files)
		"I13":
			_page_capsule(files)
		"I14":
			_page_banner(files)
		"I15":
			_page_bestiary(files)
		_:
			pass


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _add_tex(path: String, pos: Vector2, sz: Vector2, stretch: int = TextureRect.STRETCH_SCALE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _tex(path)
	tr.texture_filter = TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = stretch
	tr.position = pos
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(tr)
	return tr


func _add_wheel_static(center: Vector2 = Vector2(840, 520)) -> void:
	## Real boss_wheel, static — never spun. Position locked for this page.
	_wheel = WHEEL_SCRIPT.new()
	_wheel.name = "WheelScale"
	_wheel.custom_minimum_size = Vector2(640, 640)
	_wheel.size = Vector2(640, 640)
	_wheel.position = center - Vector2(320, 320)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.z_index = 0
	_host.add_child(_wheel)
	## Empty seats are fine; we only need the stone ring for scale.
	if _wheel.has_method("set_slices"):
		_wheel.set_slices([], -1, "none")


func _add_bg_wheel() -> void:
	_add_tex("res://assets/ui/biome_full/bg_wheel_b1.png", Vector2.ZERO, DESIGN)


func _page_rarity(files: Array) -> void:
	_add_bg_wheel()
	_add_wheel_static()
	var xs := [420.0, 840.0, 1260.0]
	var item_ids := ["da_boot", "shield", "dragon"]
	## dragon is a monster for the gold burst; copper/silver use items.
	for i in range(mini(3, files.size())):
		var burst := _add_tex(str(files[i]), Vector2(xs[i] - 128.0, 520.0 - 128.0), Vector2(256, 256))
		_burst_nodes.append(burst)
		var spr := TextureRect.new()
		spr.texture_filter = TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.position = Vector2(xs[i] - 48.0, 520.0 - 48.0)
		spr.size = Vector2(96, 96)
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cid: String = str(item_ids[i])
		if _art != null:
			if cid == "dragon" and _art.has_method("monster_still"):
				spr.texture = _art.monster_still("goblin")
				## Prefer a real Boss-rank still if present.
				var boss_tex: Texture2D = _art.monster_still("dragon")
				if boss_tex != null:
					spr.texture = boss_tex
			elif _art.has_method("item_tex"):
				spr.texture = _art.item_tex(cid)
			elif "extra_items" in _art and (_art.extra_items as Dictionary).has(cid):
				spr.texture = _art.extra_items[cid]
			elif ResourceLoader.exists("res://assets/dungeon/items/%s.png" % cid):
				spr.texture = load("res://assets/dungeon/items/%s.png" % cid) as Texture2D
		_host.add_child(spr)


func _page_sack(files: Array) -> void:
	## Plate at (120,100) like the old sack peek bg.
	if files.is_empty():
		return
	_add_tex(str(files[0]), Vector2(120, 100), Vector2(1440, 840))
	for i in range(SACK_SLOTS_NATIVE.size()):
		var cell: Array = SACK_SLOTS_NATIVE[i]
		var pos := Vector2(120.0 + float(cell[0]) * 4.0, 100.0 + float(cell[1]) * 4.0)
		var ic := TextureRect.new()
		ic.texture_filter = TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.position = pos
		ic.size = Vector2(128, 128)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var iid: String = str(SACK_ITEM_IDS[i % SACK_ITEM_IDS.size()])
		var path := "res://assets/dungeon/items/%s.png" % iid
		if iid == "da_boot":
			path = "res://assets/dungeon/items/boot.png"
		if ResourceLoader.exists(path):
			ic.texture = load(path) as Texture2D
		_host.add_child(ic)


func _page_postcard(files: Array) -> void:
	_add_tex("res://assets/dungeon/home/overlays/rope_exit_cavern_bg.png", Vector2.ZERO, DESIGN)
	if files.is_empty():
		return
	## 1:1 and ×2 for scale.
	_add_tex(str(files[0]), Vector2(200, 200), Vector2(264, 168), TextureRect.STRETCH_KEEP)
	_add_tex(str(files[0]), Vector2(520, 180), Vector2(528, 336), TextureRect.STRETCH_KEEP)


func _page_tunnel(files: Array) -> void:
	if not files.is_empty():
		_add_tex(str(files[0]), Vector2.ZERO, DESIGN)
	## Sprout idle at the foot of the stairs for scale.
	var sprout := TextureRect.new()
	sprout.texture_filter = TEXTURE_FILTER_NEAREST
	sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprout.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprout.position = Vector2(770, 780)
	sprout.size = Vector2(140, 140)
	sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _art != null and _art.has_method("sprout_anim"):
		var frames: Array = _art.sprout_anim("idle")
		if frames.is_empty():
			frames = _art.sprout_anim("stand")
		if not frames.is_empty():
			sprout.texture = frames[0]
	_host.add_child(sprout)


func _page_capsule(files: Array) -> void:
	var bg := ColorRect.new()
	bg.color = Color("1a1410")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(bg)
	if files.is_empty():
		return
	_add_tex(str(files[0]), Vector2(80, 270), Vector2(630, 500), TextureRect.STRETCH_KEEP)
	_add_tex(str(files[0]), Vector2(780, 20), Vector2(1260, 1000), TextureRect.STRETCH_KEEP)


func _page_banner(files: Array) -> void:
	var bg := ColorRect.new()
	bg.color = Color("1a1410")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(bg)
	if files.is_empty():
		return
	## Fitted to width 1680, keep aspect → 1680×525.
	_add_tex(str(files[0]), Vector2(0, (DESIGN.y - 525.0) * 0.5), Vector2(1680, 525), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)


func _page_bestiary(files: Array) -> void:
	_add_bg_wheel()
	if files.is_empty():
		return
	var page_sz := Vector2(380, 469)
	var page_pos := (DESIGN - page_sz) * 0.5
	_add_tex(str(files[0]), page_pos, page_sz, TextureRect.STRETCH_KEEP)
	## Hollow oval ~ x 140–255, y 125–205 in page px.
	var mon := TextureRect.new()
	mon.texture_filter = TEXTURE_FILTER_NEAREST
	mon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mon.position = page_pos + Vector2(140, 125)
	mon.size = Vector2(115, 80)
	mon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _art != null and _art.has_method("monster_still"):
		mon.texture = _art.monster_still("goblin")
	_host.add_child(mon)


func _process(delta: float) -> void:
	if _burst_nodes.is_empty():
		return
	_pulse_t += delta
	var a: float = 0.85 + 0.15 * sin(_pulse_t * TAU / 1.5)
	for n in _burst_nodes:
		if n is CanvasItem:
			(n as CanvasItem).modulate.a = a
