extends Control
class_name CabinRoom
## One 1680×1040 room, built from data/cabin-layout.json. No hand-typed rects.

signal hotspot_activated(node_name: String)
signal hotspot_hovered(node_name: String, tag_key: String, hit: Control)
signal hotspot_unhovered(node_name: String)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const HOT := preload("res://scripts/cabin/cabin_hotspot.gd")
const COZY := preload("res://scripts/cabin/cabin_cozy.gd")
const PX := 4.0

var cabin
var room_id: String = ""
var layout: Array = []
var extra: Dictionary = {}
var spots: Dictionary = {}
var bg: TextureRect
var glow: TextureRect
var _loaded_bg: bool = false
var _bg_rel: String = ""
var _flip_x: bool = false
## Cabin slice 3: the cozy decorations by name (motes, glows, smoke), for selftests.
var cozy: Dictionary = {}
## Cabin slice 3: the signs and name plaques that belong to each door, by hotspot name.
## The cabin keeps a hover label off these, so hovering a door never covers its sign.
var door_signs: Dictionary = {}


func setup(p_cabin, p_id: String, p_layout: Array, p_extra: Dictionary) -> void:
	cabin = p_cabin
	room_id = p_id
	## Study + workshop sit on the LEFT of main after the cabin flip — H-flip art
	## so doorways / ladder face the correct neighbor without new PNGs.
	var flip_x: bool = p_id == "study" or p_id == "workshop"
	_flip_x = flip_x
	layout = _mirror_layout(p_layout) if flip_x else p_layout
	extra = p_extra
	custom_minimum_size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
	size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_bg_rel = "rooms/room_%s.png" % room_id
	bg = TextureRect.new()
	bg.name = "Bg"
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.flip_h = flip_x
	add_child(bg)
	if room_id == "main":
		_apply_bg()
	_build_entries()
	_build_special()
	refresh_locks()


const ROOM_NATIVE_W := 420.0


func _mirror_layout(src: Array) -> Array:
	var out: Array = []
	for entry in src:
		if typeof(entry) != TYPE_DICTIONARY:
			out.append(entry)
			continue
		var e: Dictionary = (entry as Dictionary).duplicate(true)
		var origin: Array = e.get("origin", [0, 0])
		var sz: Array = e.get("size", [1, 1])
		if origin is Array and origin.size() >= 2 and sz is Array and sz.size() >= 2:
			var w: float = float(sz[0])
			e["origin"] = [ROOM_NATIVE_W - float(origin[0]) - w, float(origin[1])]
		var hs: Variant = e.get("hotspot", null)
		if hs is Array and (hs as Array).size() >= 4:
			var ha: Array = hs
			var hw: float = float(ha[2])
			e["hotspot"] = [ROOM_NATIVE_W - float(ha[0]) - hw, float(ha[1]), hw, float(ha[3])]
		out.append(e)
	return out


func ensure_bg() -> void:
	if _loaded_bg:
		return
	if ResourceLoader.load_threaded_get_status(KIT.HOME + _bg_rel) == ResourceLoader.THREAD_LOAD_LOADED:
		bg.texture = ResourceLoader.load_threaded_get(KIT.HOME + _bg_rel)
		_loaded_bg = true
		return
	_apply_bg()


func request_bg() -> void:
	if _loaded_bg:
		return
	ResourceLoader.load_threaded_request(KIT.HOME + _bg_rel)


func _apply_bg() -> void:
	bg.texture = KIT.load_tex(_bg_rel)
	_loaded_bg = bg.texture != null


func _build_entries() -> void:
	for entry in layout:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var node_name: String = str(entry.get("node", ""))
		var vis: String = str(entry.get("visible_when", ""))
		if entry.get("hotspot", null) != null:
			var hs: CabinHotspot = HOT.new()
			var tag: String = _tag_for(node_name)
			hs.setup(entry, cabin, tag)
			hs.activated.connect(func(n: String) -> void:
				hotspot_activated.emit(n)
			)
			hs.hovered.connect(func(n: String, k: String, hit: Control) -> void:
				hotspot_hovered.emit(n, k, hit)
			)
			hs.unhovered.connect(func(n: String) -> void:
				hotspot_unhovered.emit(n)
			)
			add_child(hs)
			spots[node_name] = hs
			if vis != "":
				hs.set_meta("visible_when", vis)
				hs.visible = KIT.eval_visible(vis, cabin)
		else:
			var rel: String = str(entry.get("file", ""))
			if rel == "" or rel == "None":
				continue
			var origin: Array = entry.get("origin", [0, 0])
			var sz: Array = entry.get("size", [1, 1])
			var tr: TextureRect = KIT.tex_rect(rel, Vector2(float(origin[0]), float(origin[1])), Vector2(float(sz[0]), float(sz[1])), int(entry.get("z", 1)))
			tr.name = node_name
			## Glow plates were painted for the unflipped room. Position is
			## already mirrored; the pixels have to flip too or the light sits
			## on the wrong side of the portrait and the drawer.
			if _flip_x and "glow" in node_name.to_lower():
				tr.flip_h = true
			add_child(tr)
			spots[node_name] = tr
			if vis != "":
				tr.set_meta("visible_when", vis)
				tr.visible = KIT.eval_visible(vis, cabin)
			if node_name.ends_with("glow") or node_name.ends_with("Glow") or node_name.begins_with("room_") and node_name.ends_with("_glow") or node_name == "Moon" or "glow" in node_name.to_lower() or "moon" in node_name.to_lower():
				glow = tr
				_flicker(tr, node_name)


func _flicker(tr: TextureRect, node_name: String) -> void:
	var lo := 0.85
	var hi := 1.0
	var dur := 0.6
	if "hall" in node_name:
		lo = 0.9
		dur = 0.8
	elif "study" in node_name:
		lo = 0.92
		dur = 0.7
	elif "workshop" in node_name:
		lo = 0.9
		dur = 0.9
	elif "moon" in node_name.to_lower():
		lo = 0.85
		dur = 3.0
	tr.modulate.a = lo
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_loops()
	tw.tween_property(tr, "modulate:a", hi, dur)
	tw.tween_property(tr, "modulate:a", lo, dur)


func _tag_for(node_name: String) -> String:
	var table := {
		"SideDoor": "cabin.hot.door_hall",
		"LeftDoor": "cabin.hot.door_study",
		"Map": "cabin.hot.map",
		"Radio": "cabin.hot.radio",
		"RadioFirefly": "radio.gloria",
		"Gear_helm": "cabin.gear.helm",
		"Gear_cap": "cabin.gear.cap",
		"Gear_goggles": "cabin.gear.goggles",
		"Gear_rope": "cabin.gear.rope",
		"LuckyGeode": "cabin.hot.geode",
		"PortraitSmall": "cabin.hot.portrait_small",
		"Nib": "cabin.hot.nib",
		"Fire": "cabin.hot.fire",
		"Hero": "cabin.hot.chair",
		"Rug": "cabin.hot.rug",
		"BackDoor": "cabin.hot.back",
		"ShelfPrev": "cabin.hot.cabinet",
		"ShelfNext": "cabin.hot.cabinet",
		## Will-on shelves use cabin.hot.cabinet.will via unlock_key at hover time.
		"Gauge": "cabin.hot.gauge",
		"PortraitBig": "cabin.hot.portrait_big",
		"Journal": "cabin.hot.journal",
		"Will": "cabin.hot.will",
		"MountainModel": "cabin.dev.code_box",
		"Drawer": "cabin.hot.drawer",
		"Dummy": "cabin.hot.dummy",
		"BragOMeter": "cabin.hot.brag",
		"Patents": "cabin.hot.patents",
		"DesignedWith": "cabin.hot.designed_with",
		"CodesignerDoor": "cabin.hot.designed_with",
		"MatchupTable": "cabin.hot.matchup",
		"Gazette": "cabin.hot.gazette",
		"FeedbackBox": "cabin.hot.feedback_box",
		"Ladder": "cabin.hot.door_loft",
		"Bed": "cabin.hot.bed",
		"Telescope": "cabin.hot.telescope",
		"Trunk": "cabin.hot.trunk",
		"Cat": "cabin.hot.cat",
		"Hatch": "cabin.hot.hatch",
	}
	return str(table.get(node_name, "cabin.hot." + node_name.to_snake_case()))


func _build_special() -> void:
	pass


func refresh_locks() -> void:
	for n in spots.keys():
		var node = spots[n]
		if node is CabinHotspot and node.has_meta("visible_when"):
			node.visible = KIT.eval_visible(str(node.get_meta("visible_when")), cabin)
		elif node is CanvasItem and node.has_meta("visible_when"):
			node.visible = KIT.eval_visible(str(node.get_meta("visible_when")), cabin)
	_refresh_doors()


func _refresh_doors() -> void:
	pass


func set_busy(on: bool) -> void:
	for n in spots.values():
		if n is CabinHotspot:
			n.busy = on


## --- Cabin slice 3: cozy decorations shared by the rooms ---

## Every sign or plaque tied to this hotspot (empty when it has none).
func signs_for(node_name: String) -> Array:
	var out: Array = []
	for s in door_signs.get(node_name, []):
		if s is Control and is_instance_valid(s) and (s as Control).is_visible_in_tree():
			out.append(s)
	return out


func _tie_sign(spot_name: String, sign: Control) -> void:
	if sign == null:
		return
	if not door_signs.has(spot_name):
		door_signs[spot_name] = []
	if not (door_signs[spot_name] as Array).has(sign):
		(door_signs[spot_name] as Array).append(sign)


## A readable name plaque for a door: the same words its hover label uses, always on
## show. `mid_x` and `top_y` are in room px. `arrow` adds a small bobbing chevron.
func _add_plaque(spot_name: String, text_key: String, mid_x: float, top_y: float, arrow: Vector2 = Vector2.ZERO, font_px: int = 18) -> Control:
	var text: String = KIT.copy_text(text_key)
	if text == "":
		return null
	var p: Control = COZY.plaque(text, font_px, arrow, cabin)
	p.name = "Plaque" + spot_name
	p.position = Vector2(roundf((mid_x - p.size.x * 0.5) / PX) * PX, top_y)
	p.z_index = 5
	add_child(p)
	cozy["Plaque" + spot_name] = p
	_tie_sign(spot_name, p)
	return p


## The plaque's words follow the door: its name once open, nothing while it is locked
## (the chain on the door says that already).
func _plaque_text(spot_name: String, text_key: String, on: bool = true) -> void:
	var p: Control = cozy.get("Plaque" + spot_name, null) as Control
	if p == null:
		return
	p.visible = on
	var lab: Label = p.get_node_or_null("Words") as Label
	var text: String = KIT.copy_text(text_key)
	if lab != null and text != "" and lab.text != text:
		lab.text = text


## The small picture sign beside a door hangs from its nails and sways a little.
func _sway_sign(sign_name: String, spot_name: String, phase: float, degrees: float = 2.5) -> void:
	var sign = spots.get(sign_name, null)
	if not (sign is Control):
		return
	var c := sign as Control
	COZY.sway(c, Vector2(c.size.x * 0.5, 0.0), degrees, 3.8 + phase * 0.3, phase, cabin)
	_tie_sign(spot_name, c)


## Specks drifting in a room. `conf` sets any of the Motes fields by name.
func _motes(node_name: String, conf: Dictionary, z: int = 6, glow: bool = true) -> Control:
	var m := COZY.Motes.new()
	m.name = node_name
	m.cabin = cabin
	for key in conf.keys():
		m.set(str(key), conf[key])
	m.z_index = z
	if glow:
		m.material = COZY.additive()
	add_child(m)
	cozy[node_name] = m
	return m


## A soft glow that breathes. `box` is in room px.
func _glow(node_name: String, box: Rect2, conf: Dictionary, z: int = 2) -> Control:
	var g := COZY.Glow.new()
	g.name = node_name
	g.cabin = cabin
	for key in conf.keys():
		g.set(str(key), conf[key])
	g.position = box.position
	g.size = box.size
	g.z_index = z
	add_child(g)
	cozy[node_name] = g
	return g


## A thin wisp of smoke rising from a candle. `flame_native` is the flame's top-left.
func _smoke(flame_native: Vector2) -> Control:
	var n: int = 0
	while cozy.has("CandleSmoke%d" % n):
		n += 1
	var m: Control = _motes("CandleSmoke%d" % n, {
		"spawn": Rect2(-4, -10, 8, 6),
		"count": 4,
		"vel": Vector2(0, -15),
		"vel_jitter": Vector2(3, 3),
		"sway_px": 6.0,
		"sway_hz": 0.35,
		"life": Vector2(1.8, 2.6),
		"color_from": Color(0.86, 0.83, 0.78),
		"color_to": Color(0.6, 0.6, 0.62),
		"alpha": Vector2(0.3, 0.5),
		"burst": Vector2i(1, 1),
		"burst_gap": Vector2(0.5, 0.9),
		"wrap": false,
		"still_show": false,
	}, 5, false)
	m.position = flame_native * PX + Vector2(12, 0)
	return m


func _candle(origin: Vector2) -> void:
	_smoke(origin)
	var sp: AnimatedSprite2D = KIT.anim_sprite(
		["props/candle_flame_f0.png", "props/candle_flame_f1.png", "props/candle_flame_f2.png"],
		"flame", 1000.0 / 140.0, true, origin
	)
	add_child(sp)
	if sp.sprite_frames:
		sp.frame = randi() % 3
		sp.play("flame")
	var glint: AnimatedSprite2D = KIT.anim_sprite(
		[
			"overlays/candle_glint_f0.png",
			"overlays/candle_glint_f1.png",
			"overlays/candle_glint_f2.png",
			"overlays/candle_glint_f3.png",
			"overlays/candle_glint_f4.png",
		],
		"glint", 8.0, true, origin + Vector2(0, -4)
	)
	glint.z_index = sp.z_index + 1
	add_child(glint)
	if glint.sprite_frames:
		glint.play("glint")
