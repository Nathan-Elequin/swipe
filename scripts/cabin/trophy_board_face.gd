class_name TrophyBoardFace
extends Control
## One biome face: backdrop, crest, lights, lever placeholder, pyramid slots.


signal slot_hovered(card_id: String, state: StringName)
signal slot_unhovered(card_id: String)
signal slot_clicked(card_id: String, state: StringName)
signal lever_clicked(face_index: int)
signal padlock_hovered()
signal lights_hovered()
signal lever_hovered(state: StringName)
signal locked_clicked()
signal crest_clicked(face_index: int)
signal crest_hovered(tip: String, anchor: Control)
signal crest_unhovered()
signal boss_hovered(boss_id: String, tip: String, anchor: Control)
signal boss_unhovered()

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const BucketRules = preload("res://scripts/bucket_rules.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const SLOT_SCR := preload("res://scripts/cabin/trophy_board_slot.gd")
const COPY := preload("res://scripts/player_copy.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const BOSS_MOUNT_PATH := "res://assets/dungeon/home/boss_trophy_mount_%s.png"
const BOSS_PLATE_PATH := "res://assets/dungeon/home/boss_trophy_mount_plate.png"
const WHEEL_IDLE_PATH := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"
const SKULL_ICON := "res://assets/ui/icons/pips/pip_skull_s24_2x.png"

## Final brass floor lever (2026-11-13 art drop). Native 48×56 → shipped ×4.
const LEVER_ART := Vector2(192, 224)
const LEVER_HIT := Vector2(192, 224)
const LEVER_PIVOT := Vector2(62, 196) ## (15.5, 49) native ×4
const LEVER_GLOW_SIZE := Vector2(288, 320)
const LEVER_GLOW_OFFSET := Vector2(-32, -56) ## relative to lever art origin
## Lever feet share HALL_FLOOR_Y with Nib. Local = floor − face viewport top.
const LEVER_FEET_LOCAL_Y := MODEL.HALL_FLOOR_Y - MODEL.FACE_VIEWPORT.position.y
const LEVER_PULL_FPS := 12.0
const CURTAIN_RECT := Rect2(24, 24, 1184, 568)
const CURTAIN_ALPHA := 0.82
const CURTAIN_Z := 10
const LOCKED_CLICK_RATE := 0.45

var face: Dictionary = {}
var face_index: int = 0
var reduce_motion: bool = false
var locked_click_count: int = 0
var locked_cues: Array = []
var last_locked_click_at: float = -999.0

var _bg: Control
var _crest: Control
var _plaque: Control
var _plaque_lab: Label
var _padlock: Control
var _lights: Array = []
var _lever: Control
var _lever_glow: Control
var _slots: Dictionary = {}  # id -> TrophyBoardSlot
var _pyramid: Control
var _curtain: Control
var _curtain_art: TextureRect
var _items_by_id: Dictionary = {}
var _monsters_by_id: Dictionary = {}
var _monster_record: Dictionary = {}
var _met_monsters: Dictionary = {}
var _rules: Dictionary = {}
var _curtain_busy: bool = false
var _curtain_sway_running: bool = false
var _curtain_sway_step: int = 0
## Wave 2: big "10 / 33" under the rank sign (home digits + etched total).
var _count: Control
var _count_home: Label
var _count_total: Label
var _count_slash: Label
var _count_plate: PanelContainer
## Compat for will_cabinets_selftest — mirrors "home / total".
var _count_text: String = ""
## Option C Collector's Crest + Option A rarity rails / boss mounts.
var _crest_btn: Control = null
var _crest_count: Label = null
var _rarity_rails: Control = null
var _boss_strip: Control = null
var _boss_nodes: Dictionary = {}  # id -> Control


func get_count_text() -> String:
	return _count_text


## Cabin slice 2: where the collection counter sits, under the hanging rank sign.
const COUNT_Y := 66.0
const COUNT_H := 60.0


## The dark plate hugs the number and stays centred under the sign.
func _fit_count_plate() -> void:
	if _count_plate == null or not is_instance_valid(_count_plate):
		return
	var want: Vector2 = _count_plate.get_combined_minimum_size()
	var w: float = maxf(220.0, want.x)
	_count_plate.size = Vector2(w, COUNT_H)
	_count_plate.position = Vector2(roundf((size.x - w) * 0.5), 0)


## The backing plate behind the collection counter, in this face's own space (empty
## rect on a face that has no counter).
func count_plate_rect() -> Rect2:
	if _count == null or _count_plate == null:
		return Rect2()
	return Rect2(_count.position + _count_plate.position, _count_plate.size)


func set_items_by_id(items: Dictionary) -> void:
	_items_by_id = items if typeof(items) == TYPE_DICTIONARY else {}


func set_monster_data(monsters_by_id: Dictionary, monster_record: Dictionary, met_monsters: Dictionary) -> void:
	_monsters_by_id = monsters_by_id if typeof(monsters_by_id) == TYPE_DICTIONARY else {}
	_monster_record = monster_record if typeof(monster_record) == TYPE_DICTIONARY else {}
	_met_monsters = met_monsters if typeof(met_monsters) == TYPE_DICTIONARY else {}


func set_rules(rules: Dictionary) -> void:
	_rules = rules if typeof(rules) == TYPE_DICTIONARY else {}


func curtain_node() -> Control:
	return _curtain


func curtain_rect_local() -> Rect2:
	return CURTAIN_RECT


func curtain_above_slots_below_padlock() -> bool:
	if _curtain == null or not is_instance_valid(_curtain) or not _curtain.visible:
		return false
	if _padlock == null or not is_instance_valid(_padlock):
		return false
	if _curtain.z_index <= _pyramid.z_index:
		return false
	return _curtain.z_index < _padlock.z_index and _padlock.z_index >= 20


func trigger_locked_click() -> void:
	if _padlock == null or not _padlock.visible:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if _curtain_busy or now - last_locked_click_at < LOCKED_CLICK_RATE:
		return
	last_locked_click_at = now
	locked_click_count += 1
	if not (locked_cues as Array).has("cabin.locked"):
		locked_cues.append("cabin.locked")
	locked_clicked.emit()
	_curtain_busy = true
	_play_curtain_jiggle()
	_play_padlock_shake()


func setup(p_face: Dictionary) -> void:
	face = p_face
	face_index = int(p_face.get("index", 0))
	name = "Face_%s" % str(p_face.get("pool_id", face_index))
	## Match the board FaceViewport (oak face + floor lever strip) so the lever
	## stays hittable while neighbour boards stay clipped horizontally.
	var face_h: float = maxf(MODEL.FACE_VIEWPORT.size.y, MODEL.HALL_FLOOR_Y - MODEL.FACE_VIEWPORT.position.y)
	size = Vector2(MODEL.FACE_VIEWPORT.size.x, face_h)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Board FaceViewport clips neighbours; this face must not re-clip the lever.
	clip_contents = false
	_build_chrome()


func _build_chrome() -> void:
	for c in get_children():
		c.queue_free()
	_slots.clear()
	_lights.clear()
	var slug := str(face.get("slug", "verdant"))
	## Oak face plate only — lever lives on the floor strip below (not stretched art).
	var oak_sz: Vector2 = MODEL.FACE_VIEWPORT.size
	_bg = _tex_or_box(
		"Bg",
		Rect2(Vector2.ZERO, oak_sz),
		"trophy_board/face_bg_%s" % slug,
		Color(str(_biome_fill(slug)))
	)
	add_child(_bg)
	_pyramid = Control.new()
	_pyramid.name = "Pyramid"
	_pyramid.position = Vector2.ZERO
	_pyramid.size = oak_sz
	_pyramid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Clip neighbour-slot bleed inside the oak face; slabs may extend into the row gap
	## but not into the next board.
	_pyramid.clip_contents = false
	add_child(_pyramid)
	_build_curtain()
	## Option C Collector's Crest — clickable progress crest (biome art + home/total).
	_build_collectors_crest(slug)
	## Lights absolute y 164 → local 36; x 672+k*72 → local 448+k*72
	## (+24 face-local vs old y 140 so painted placards clear the row.)
	for k in 5:
		var lr := Rect2(448 + k * 72, 36, 48, 64)
		var light := _tex_or_box("Light%d" % k, lr, "trophy_board/light_off", Color("2b1a12"))
		light.mouse_filter = Control.MOUSE_FILTER_STOP
		light.gui_input.connect(_on_light_gui.bind(k))
		light.mouse_entered.connect(func() -> void: lights_hovered.emit())
		add_child(light)
		_lights.append(light)
	## Brass floor lever (final art): 48×56 native → 192×224 shipped.
	## Pivot (15.5, 49) native / (62, 196) shipped. Stands on the hall floor to the
	## right of the board, bottom-aligned with Nib's feet (HALL_FLOOR_Y, in front of the dais).
	## Away from wall sconces / the light strip. clip_contents is false so it may sit
	## past the face right edge and below the oak face onto the floor.
	var lever_art := LEVER_ART
	var lever_hit := LEVER_HIT
	var lever_pos := Vector2(size.x - lever_hit.x + 16.0, LEVER_FEET_LOCAL_Y - lever_hit.y)
	_lever = _tex_or_box("Lever", Rect2(lever_pos, lever_hit), "trophy_board/lever_locked", Color("8a6a2e"))
	_lever.mouse_filter = Control.MOUSE_FILTER_STOP
	_lever.position = lever_pos
	_lever.size = lever_hit
	_lever.z_index = 6
	_lever.gui_input.connect(_on_lever_gui)
	_lever.set_meta("key_give", true)
	_lever.mouse_entered.connect(func() -> void:
		lever_hovered.emit(_lever.get_meta("lever_state", &"locked"))
	)
	add_child(_lever)
	## Glow at lever origin − (32, 56) shipped; halo centres on the ready grip.
	_lever_glow = _tex_or_box(
		"LeverGlow",
		Rect2(lever_pos + LEVER_GLOW_OFFSET, LEVER_GLOW_SIZE),
		"trophy_board/lever_glow",
		Color(1, 0.85, 0.3, 0.0)
	)
	_lever_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lever_glow.visible = false
	_lever_glow.z_index = 5
	add_child(_lever_glow)
	_lever.set_meta("art_size", lever_art)
	_lever.set_meta("pivot_shipped", LEVER_PIVOT)
	_padlock = _tex_or_box("Padlock", Rect2((size.x - 160) * 0.5, 144 + (464 - 192) * 0.5, 160, 192), "trophy_board/padlock", Color("3a3a3e"))
	_padlock.mouse_filter = Control.MOUSE_FILTER_STOP
	_padlock.visible = false
	## Above slots / plinths; below cabin dialogue / popups (those live outside this face).
	_padlock.z_index = 20
	_padlock.gui_input.connect(_on_padlock_gui)
	_padlock.mouse_entered.connect(func() -> void: padlock_hovered.emit())
	add_child(_padlock)
	_count = null
	_count_plate = null
	_count_home = null
	_count_total = null
	_count_slash = null
	if bool(face.get("by_rank", false)):
		## A collection has nothing to open: no lights or lever. Crest stays as progress.
		for light in _lights:
			light.visible = false
		## Wave 2: big "10 / 33" — home digits swappable, total etched in stone.
		## Pixel can drop digit sprites onto CountHome / CountTotal later.
		## Cabin slice 2: the three parts sit side by side on a dark backing plate, so
		## "0 / 35" reads as one clean number against the slate.
		_count = Control.new()
		_count.name = "Count"
		_count.position = Vector2(0, COUNT_Y)
		_count.size = Vector2(size.x, COUNT_H)
		_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count.set_meta("digit_hook", true)
		add_child(_count)
		_count_plate = PanelContainer.new()
		_count_plate.name = "CountPlate"
		_count_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate_sb := StyleBoxFlat.new()
		plate_sb.bg_color = Color(0.09, 0.06, 0.04, 0.88)
		plate_sb.border_color = Color("b08a4a")
		plate_sb.set_border_width_all(3)
		plate_sb.set_corner_radius_all(6)
		plate_sb.content_margin_left = 28
		plate_sb.content_margin_right = 28
		plate_sb.content_margin_top = 0
		plate_sb.content_margin_bottom = 2
		_count_plate.add_theme_stylebox_override("panel", plate_sb)
		_count.add_child(_count_plate)
		var count_row := HBoxContainer.new()
		count_row.name = "CountRow"
		count_row.alignment = BoxContainer.ALIGNMENT_CENTER
		count_row.add_theme_constant_override("separation", 14)
		count_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_plate.add_child(count_row)
		_count_home = Label.new()
		_count_home.name = "CountHome"
		_count_home.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_count_home.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		GAME_FONTS.dress_title(_count_home, 46)
		_count_home.add_theme_color_override("font_color", Color("fff3d6"))
		_count_home.add_theme_color_override("font_outline_color", Color("1a100a"))
		_count_home.add_theme_constant_override("outline_size", 8)
		_count_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_row.add_child(_count_home)
		_count_slash = Label.new()
		_count_slash.name = "CountSlash"
		_count_slash.text = "/"
		_count_slash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_count_slash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		GAME_FONTS.dress_body(_count_slash, 38, true)
		_count_slash.add_theme_color_override("font_color", Color("c9a86a"))
		_count_slash.add_theme_color_override("font_outline_color", Color("1a100a"))
		_count_slash.add_theme_constant_override("outline_size", 6)
		_count_slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_row.add_child(_count_slash)
		_count_total = Label.new()
		_count_total.name = "CountTotal"
		_count_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_count_total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		GAME_FONTS.dress_title(_count_total, 46)
		_count_total.add_theme_color_override("font_color", Color("e6d2a4"))
		_count_total.add_theme_color_override("font_outline_color", Color("1a100a"))
		_count_total.add_theme_constant_override("outline_size", 8)
		_count_total.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_total.set_meta("etched_stone", true)
		count_row.add_child(_count_total)
		_fit_count_plate()


func _build_curtain() -> void:
	_curtain = Control.new()
	_curtain.name = "VelvetCurtain"
	_curtain.position = CURTAIN_RECT.position
	_curtain.size = CURTAIN_RECT.size
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	_curtain.visible = false
	_curtain.z_index = CURTAIN_Z
	_curtain.modulate = Color(1, 1, 1, CURTAIN_ALPHA)
	_curtain.gui_input.connect(_on_curtain_gui)
	_curtain_art = TextureRect.new()
	_curtain_art.name = "Art"
	_curtain_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_curtain_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_curtain_art.stretch_mode = TextureRect.STRETCH_SCALE
	_curtain_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_curtain_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var drape: Texture2D = KIT.ui_tex("trophy_board/curtain_drape")
	if drape != null:
		_curtain_art.texture = drape
	_curtain.add_child(_curtain_art)
	add_child(_curtain)


func _sync_curtain(locked: bool) -> void:
	if _curtain == null:
		return
	_curtain.visible = locked
	if locked:
		_raise_padlock()
		if is_inside_tree():
			call_deferred("_start_curtain_sway")
		else:
			tree_entered.connect(_start_curtain_sway, CONNECT_ONE_SHOT)
	else:
		_stop_curtain_sway()
		_curtain_busy = false
		if _curtain_art != null:
			var drape: Texture2D = KIT.ui_tex("trophy_board/curtain_drape")
			if drape != null:
				_curtain_art.texture = drape


func _scene_tree() -> SceneTree:
	var ml = Engine.get_main_loop()
	if ml is SceneTree:
		return ml as SceneTree
	return null


func _start_curtain_sway() -> void:
	if _curtain == null or not _curtain.visible or reduce_motion:
		if _curtain_art != null:
			var drape: Texture2D = KIT.ui_tex("trophy_board/curtain_drape")
			if drape != null:
				_curtain_art.texture = drape
		return
	_stop_curtain_sway()
	_curtain_sway_running = true
	_curtain_sway_step = 0
	_curtain_sway_tick()


func _stop_curtain_sway() -> void:
	_curtain_sway_running = false


func _curtain_sway_tick() -> void:
	if not _curtain_sway_running or _curtain == null or not _curtain.visible:
		return
	var seq := [0, 1, 2, 1]
	var fi: int = seq[_curtain_sway_step % seq.size()]
	var tex: Texture2D = KIT.ui_tex("trophy_board/curtain_sway_f%d" % fi)
	if tex != null and _curtain_art != null:
		_curtain_art.texture = tex
	elif _curtain_art != null:
		var drape: Texture2D = KIT.ui_tex("trophy_board/curtain_drape")
		if drape != null:
			_curtain_art.texture = drape
	_curtain_sway_step += 1
	var tree := _scene_tree()
	if tree == null:
		return
	var t := tree.create_timer(0.5 / maxf(Engine.time_scale, 0.001), true, false, true)
	t.timeout.connect(_curtain_sway_tick)


func _play_curtain_jiggle() -> void:
	if _curtain == null or not _curtain.visible:
		_curtain_busy = false
		return
	_stop_curtain_sway()
	_curtain_jiggle_frames(0)


func _curtain_jiggle_frames(fi: int) -> void:
	if fi >= 4 or _curtain_art == null:
		_curtain_busy = false
		if _curtain != null and _curtain.visible:
			_start_curtain_sway()
		return
	var tex: Texture2D = KIT.ui_tex("trophy_board/curtain_jiggle_f%d" % fi)
	if tex != null:
		_curtain_art.texture = tex
	var tree := _scene_tree()
	if tree == null:
		_curtain_busy = false
		return
	var t := tree.create_timer((1.0 / 10.0) / maxf(Engine.time_scale, 0.001), true, false, true)
	t.timeout.connect(func() -> void: _curtain_jiggle_frames(fi + 1))


func _play_padlock_shake() -> void:
	if _padlock == null or reduce_motion:
		return
	var base: Vector2 = _padlock.position
	var tw := create_tween()
	tw.tween_property(_padlock, "position:x", base.x + 6.0, 0.04 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "position:x", base.x - 5.0, 0.05 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "position:x", base.x + 3.0, 0.04 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "position:x", base.x, 0.05 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "rotation_degrees", 4.0, 0.04 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "rotation_degrees", -3.0, 0.05 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(_padlock, "rotation_degrees", 0.0, 0.05 / maxf(Engine.time_scale, 0.001))


func _on_curtain_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		trigger_locked_click()
		accept_event()


func _on_padlock_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		trigger_locked_click()
		accept_event()


func rebuild_slots(lay: Dictionary, tex_by_id: Dictionary) -> void:
	for c in _pyramid.get_children():
		c.queue_free()
	_slots.clear()
	var compact: bool = str(lay.get("mode", "normal")) == "compact"
	var rects: Dictionary = lay.get("rects", {})
	for id in rects.keys():
		var abs_r: Rect2 = rects[id]
		## Convert absolute screen rect → face-local
		var local := Rect2(abs_r.position - MODEL.FACE_VIEWPORT.position, abs_r.size)
		var slot: TrophyBoardSlot = SLOT_SCR.new()
		slot.setup(str(id), local, compact)
		var tex: Texture2D = tex_by_id.get(str(id), null)
		slot.set_item_texture(tex)
		slot.reduce_motion = reduce_motion
		slot.hovered.connect(func(cid: String, st: StringName) -> void: slot_hovered.emit(cid, st))
		slot.unhovered.connect(func(cid: String) -> void: slot_unhovered.emit(cid))
		slot.clicked.connect(func(cid: String, st: StringName) -> void: slot_clicked.emit(cid, st))
		_pyramid.add_child(slot)
		_slots[str(id)] = slot
	_rebuild_rarity_rails(lay)
	_rebuild_boss_mounts()
	## Padlock must draw above silhouettes on a locked face (Ashen Crypt, etc.).
	_raise_padlock()


func _raise_padlock() -> void:
	if _padlock == null or not is_instance_valid(_padlock):
		return
	_padlock.z_index = 20
	move_child(_padlock, get_child_count() - 1)


## Selftest: true when padlock is the last face child (top-most draw order among siblings).
func padlock_is_topmost() -> bool:
	if _padlock == null or not is_instance_valid(_padlock):
		return false
	return _padlock.get_index() == get_child_count() - 1


func apply_states(
	rules: Dictionary,
	state: Dictionary,
	cabin_seen: Dictionary,
	held: Array,
	landed = null
) -> void:
	var locked: bool = MODEL.is_face_locked(rules, state, face)
	_padlock.visible = locked
	if locked:
		_raise_padlock()
	_sync_curtain(locked)
	_plaque_modulate(0.7 if locked else 1.0)
	var home := 0
	for id in _slots.keys():
		var st: StringName = MODEL.slot_state(cabin_seen, state, str(id), held)
		var slot: TrophyBoardSlot = _slots[id] as TrophyBoardSlot
		var card: Dictionary = _items_by_id.get(str(id), {})
		if _count != null:
			st = MODEL.will_slot_state(rules, state, card, held)
			home += int(st == &"claimed")
		var rank: int = BucketRules.tier_of(card)
		slot.set_claim_metal(TrophyBoardSlot.metal_for_rank(rank))
		slot.apply_state(st, locked)
	_sync_crest_progress(state)
	_sync_boss_mounts(locked)
	if _count != null:
		## Nathan Wave 2: "10 / 33" — drop "brought home". Digit sprite hooks on CountHome/CountTotal.
		if _count_home != null:
			_count_home.text = str(home)
		if _count_total != null:
			_count_total.text = str(_slots.size())
		_count_text = "%s / %s" % [str(home), str(_slots.size())]
		_fit_count_plate()
		## Keep `.text` readable for older selftests that peeked at Label._count.
		_count.set_meta("text", _count_text)
		_set_lever(&"locked", true)
		return
	## Lights only from landed presentations (or banked−held when landed omitted).
	var lit: int = 0 if locked else MODEL.lights_lit(rules, state, face, held, landed)
	for i in _lights.size():
		_set_light(i, i < lit)
	var ls: StringName = &"locked" if locked else MODEL.lever_state(rules, state, face)
	_set_lever(ls, locked)
	## Re-apply faint glow after state refresh (locked + at least one light).
	if bool(get_meta("faint_glow", false)) and not locked and ls == &"locked" and lit > 0:
		set_lever_faint_glow(true)


func set_plaque_host(plaque: Control, lab: Label) -> void:
	## Plaque lives on the shared frame (above face). Face only tracks modulate.
	_plaque = plaque
	_plaque_lab = lab


func slot_node(card_id: String) -> TrophyBoardSlot:
	return _slots.get(str(card_id), null)


func clear_all_pulses() -> void:
	for id in _slots.keys():
		var slot = _slots[id]
		if slot != null and slot.has_method("set_gentle_pulse"):
			slot.set_gentle_pulse(false)


func flash_light(light_index: int) -> void:
	if light_index < 0 or light_index >= _lights.size():
		return
	if reduce_motion:
		_set_light(light_index, true)
		return
	## Fire-and-forget flash frames (4 @ 16 fps). Caller does not await.
	_play_light_flash(light_index)


func _play_light_flash(light_index: int) -> void:
	for fi in 4:
		if light_index < 0 or light_index >= _lights.size():
			return
		var tex: Texture2D = KIT.ui_tex("trophy_board/light_flash_f%d" % fi)
		var node: Control = _lights[light_index]
		if node is TextureRect and tex != null:
			(node as TextureRect).texture = tex
		await get_tree().create_timer((1.0 / 16.0) / maxf(Engine.time_scale, 0.001)).timeout
	_set_light(light_index, true)


func set_lever_ready_fx(on: bool) -> void:
	if _lever_glow == null:
		return
	_kill_lever_glow_tw()
	_lever_glow.visible = on
	if on and not reduce_motion:
		_lever_glow.modulate = Color(1, 1, 1, 0.85)
		var tw := create_tween().set_loops(24)
		tw.tween_property(_lever_glow, "modulate:a", 0.35, 0.6 / maxf(Engine.time_scale, 0.001))
		tw.tween_property(_lever_glow, "modulate:a", 0.85, 0.6 / maxf(Engine.time_scale, 0.001))
		_lever_glow.set_meta("pulse_tw", tw)
	elif on and reduce_motion:
		## Static highlight — no pulse.
		_lever_glow.modulate = Color(1, 1, 1, 0.7)


func _kill_lever_glow_tw() -> void:
	if _lever_glow == null:
		return
	if _lever_glow.has_meta("pulse_tw"):
		var old = _lever_glow.get_meta("pulse_tw")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		_lever_glow.remove_meta("pulse_tw")


## Faint glow after the first light turns on, until the board hits READY (5).
func set_lever_faint_glow(on: bool) -> void:
	if _lever_glow == null:
		return
	var st: StringName = &"locked"
	if _lever != null and _lever.has_meta("lever_state"):
		st = _lever.get_meta("lever_state")
	if st == &"ready" or st == &"spent":
		return
	_kill_lever_glow_tw()
	_lever_glow.visible = on
	_lever_glow.modulate = Color(1, 1, 1, 0.28 if on else 0.0)
	if on and not reduce_motion:
		## Very soft breathe — not the bright ready chase.
		var tw := create_tween().set_loops(24)
		tw.tween_property(_lever_glow, "modulate:a", 0.12, 1.0 / maxf(Engine.time_scale, 0.001))
		tw.tween_property(_lever_glow, "modulate:a", 0.32, 1.0 / maxf(Engine.time_scale, 0.001))
		_lever_glow.set_meta("pulse_tw", tw)


func lever_control() -> Control:
	return _lever


func play_gild(_instant := false) -> void:
	## #64 — real gild: punch + gold shine sweep + arch light cascade + hand_glint.
	modulate = Color(1.2, 1.1, 0.8, 1.0)
	var ts := maxf(Engine.time_scale, 0.001)
	if _instant or reduce_motion:
		var tw0 := create_tween()
		tw0.tween_property(self, "modulate", Color.WHITE, 0.4 / ts)
		return
	pivot_offset = size * 0.5
	## (1) face punch 1.0→1.03→1.0, 0.16 BACK + modulate settle
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE * 1.03, 0.08 / ts).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate", Color.WHITE, 0.4 / ts)
	tw.chain().tween_property(self, "scale", Vector2.ONE, 0.08 / ts).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	## (2) gold shine ColorRect sweep left→right
	var shine := ColorRect.new()
	shine.name = "GildShine"
	shine.color = Color(1.0, 0.92, 0.55, 0.5)
	shine.size = Vector2(40, maxf(8.0, size.y))
	shine.position = Vector2(-40, 0)
	shine.rotation = 0.3
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.z_index = 20
	add_child(shine)
	var tw_s := create_tween()
	tw_s.tween_property(shine, "position:x", size.x + 20.0, 0.45 / ts).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw_s.tween_callback(func() -> void:
		if is_instance_valid(shine):
			shine.queue_free()
	)
	## (3) arch lights cascade every 0.06
	for i in mini(4, _lights.size()):
		var li := i
		get_tree().create_timer((0.06 * float(i)) / ts).timeout.connect(func() -> void:
			flash_light(li)
		, CONNECT_ONE_SHOT)
	## (4) unused hand_glint_f0..f4 at plaque centre
	var frames: Array = []
	for fi in range(5):
		var path := "res://assets/dungeon/home/fx/hand_glint_f%d.png" % fi
		if ResourceLoader.exists(path):
			frames.append(load(path))
	if not frames.is_empty():
		var FX := preload("res://scripts/fx_oneshot.gd")
		var spot: Vector2 = size * 0.5
		if _plaque != null and is_instance_valid(_plaque):
			spot = _plaque.position + _plaque.size * 0.5
		FX.play(self, frames, get_global_transform() * spot, 4.0, 14.0, false, 22)


func _set_light(i: int, on: bool) -> void:
	var node: Control = _lights[i]
	var tex: Texture2D = KIT.ui_tex("trophy_board/light_on" if on else "trophy_board/light_off")
	if node is TextureRect and tex != null:
		(node as TextureRect).texture = tex
	elif node is Panel:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ffd84a") if on else Color("2b1a12")
		sb.set_border_width_all(1)
		sb.border_color = Color("100e0c")
		(node as Panel).add_theme_stylebox_override("panel", sb)


func play_pull_anim() -> void:
	## lever_pull_f0..f4 @ 12 fps, then hold pulled. Reduce-motion skips to pulled.
	## #74 — on f3: face thunk + lever_glow flash; hold last pull frame one extra tick.
	if _lever == null:
		return
	_kill_lever_glow_tw()
	if _lever_glow != null:
		_lever_glow.visible = false
	if reduce_motion:
		_apply_lever_tex("trophy_board/lever_pulled")
		_lever.set_meta("lever_state", &"spent")
		return
	var ts := maxf(Engine.time_scale, 0.001)
	var face_base_y: float = position.y
	for fi in 5:
		_apply_lever_tex("trophy_board/lever_pull_f%d" % fi)
		if fi == 3:
			var tw := create_tween()
			tw.tween_property(self, "position:y", face_base_y + 3.0, 0.05 / ts) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(self, "position:y", face_base_y, 0.1 / ts) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if _lever_glow != null:
				_lever_glow.visible = true
				_lever_glow.modulate.a = 1.0
				var twg := create_tween()
				twg.tween_property(_lever_glow, "modulate:a", 0.0, 0.2 / ts)
				twg.tween_callback(func() -> void:
					if is_instance_valid(_lever_glow):
						_lever_glow.visible = false
				)
		await get_tree().create_timer((1.0 / LEVER_PULL_FPS) / ts).timeout
	## Hold last pull frame one extra tick (anticipation → release).
	await get_tree().create_timer((1.0 / LEVER_PULL_FPS) / ts).timeout
	_apply_lever_tex("trophy_board/lever_pulled")
	_lever.set_meta("lever_state", &"spent")
	position.y = face_base_y


func _apply_lever_tex(stem: String) -> void:
	var tex: Texture2D = KIT.ui_tex(stem)
	var art_sz: Vector2 = _lever.get_meta("art_size", LEVER_ART) if _lever != null else LEVER_ART
	var pad := (_lever.size - art_sz) * 0.5 if _lever != null else Vector2.ZERO
	if _lever.get_node_or_null("Art") == null:
		var art := TextureRect.new()
		art.name = "Art"
		art.position = pad
		art.size = art_sz
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lever.add_child(art)
	var art_n = _lever.get_node_or_null("Art")
	if art_n is TextureRect:
		(art_n as TextureRect).position = pad
		(art_n as TextureRect).size = art_sz
		if tex != null:
			(art_n as TextureRect).texture = tex
		(art_n as TextureRect).visible = true
	elif _lever is TextureRect and tex != null:
		(_lever as TextureRect).texture = tex


func _set_lever(st: StringName, hidden: bool) -> void:
	_lever.visible = not hidden
	_lever_glow.visible = false
	_lever.set_meta("lever_state", st)
	## Keep glow plate parked at lever origin − (32, 56) even if hit rect moves.
	if _lever_glow != null:
		_lever_glow.position = _lever.position + LEVER_GLOW_OFFSET
		_lever_glow.size = LEVER_GLOW_SIZE
	var stem := "trophy_board/lever_locked"
	if st == &"ready":
		stem = "trophy_board/lever_ready"
		set_lever_ready_fx(true)
	elif st == &"spent":
		stem = "trophy_board/lever_pulled"
	_apply_lever_tex(stem)
	## Faint glow after first light (locked only) — bright READY glow handled above.
	if st == &"locked" and not hidden and bool(get_meta("faint_glow", false)):
		set_lever_faint_glow(true)


func _plaque_modulate(a: float) -> void:
	if _plaque:
		_plaque.modulate = Color(1, 1, 1, a)
	if _plaque_lab:
		_plaque_lab.modulate = Color(1, 1, 1, a)


func _build_collectors_crest(slug: String) -> void:
	var r: Rect2 = MODEL.CREST_RECT_LOCAL
	_crest_btn = Control.new()
	_crest_btn.name = "CollectorsCrest"
	_crest_btn.position = r.position
	_crest_btn.size = r.size
	_crest_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_crest_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_crest_btn.z_index = 4
	_crest_btn.set_meta("collectors_crest", true)
	_crest_btn.set_meta("key_give", true)
	var rim := Panel.new()
	rim.name = "Rim"
	rim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a100a88")
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	rim.add_theme_stylebox_override("panel", sb)
	_crest_btn.add_child(rim)
	_crest = _tex_or_box(
		"CrestArt",
		Rect2(8, 4, r.size.x - 16, r.size.y - 28),
		"trophy_board/crest_%s" % slug,
		Color("c4a574")
	)
	_crest_btn.add_child(_crest)
	_crest_count = Label.new()
	_crest_count.name = "CrestCount"
	_crest_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crest_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crest_count.position = Vector2(4, r.size.y - 26)
	_crest_count.size = Vector2(r.size.x - 8, 22)
	_crest_count.text = "0 / 0"
	GAME_FONTS.dress_body(_crest_count, 14, true)
	_crest_count.add_theme_color_override("font_color", Color("fff3d6"))
	_crest_count.add_theme_color_override("font_outline_color", Color("1a100a"))
	_crest_count.add_theme_constant_override("outline_size", 4)
	_crest_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest_btn.add_child(_crest_count)
	_crest_btn.gui_input.connect(_on_crest_gui)
	_crest_btn.mouse_entered.connect(func() -> void:
		## Wave 2: same slash form as the crest count label — no "brought home" COPY.
		var tip := "%d / %d" % [
			int(_crest_btn.get_meta("home", 0)),
			int(_crest_btn.get_meta("total", 0)),
		]
		crest_hovered.emit(tip, _crest_btn)
	)
	_crest_btn.mouse_exited.connect(func() -> void: crest_unhovered.emit())
	add_child(_crest_btn)


func _on_crest_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		crest_clicked.emit(face_index)
		accept_event()


func _sync_crest_progress(state: Dictionary) -> void:
	if _crest_btn == null or not is_instance_valid(_crest_btn):
		return
	var prog: Dictionary = MODEL.crest_progress(state, face)
	var home: int = int(prog.get("home", 0))
	var total: int = int(prog.get("total", 0))
	_crest_btn.set_meta("home", home)
	_crest_btn.set_meta("total", total)
	if _crest_count != null:
		_crest_count.text = "%d / %d" % [home, total]
	## Brass rim warms as the shelf fills.
	var rim: Panel = _crest_btn.get_node_or_null("Rim") as Panel
	if rim != null:
		var sb := StyleBoxFlat.new()
		var fill_t: float = 0.0 if total <= 0 else clampf(float(home) / float(total), 0.0, 1.0)
		sb.bg_color = Color("1a100a88")
		sb.border_color = Color("c4a574").lerp(Color("e8c36a"), fill_t)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		rim.add_theme_stylebox_override("panel", sb)


func _rebuild_rarity_rails(lay: Dictionary) -> void:
	if _rarity_rails != null and is_instance_valid(_rarity_rails):
		remove_child(_rarity_rails)
		_rarity_rails.free()
	_rarity_rails = null
	var rails: Array = MODEL.rarity_rails(face, lay)
	if rails.is_empty():
		return
	_rarity_rails = Control.new()
	_rarity_rails.name = "RarityRails"
	_rarity_rails.position = Vector2.ZERO
	_rarity_rails.size = size
	_rarity_rails.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity_rails.z_index = 2
	add_child(_rarity_rails)
	## Keep rails under crest / lights / padlock.
	move_child(_rarity_rails, mini(2, get_child_count() - 1))
	for raw in rails:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var metal: Color = row.get("metal", Color("c08050"))
		var y: float = float(row.get("y", 0))
		var h: float = float(row.get("h", 32))
		## Thin metal underline under a centred rarity caption above the row (not a left
		## sidebar — wide Commons rows leave almost no left margin at 1680).
		## Cabin slice 2: a collection face is one rank and its hanging sign already names
		## it, so the small caption (it sat on top of the counter) is left out there.
		if bool(face.get("by_rank", false)):
			continue
		var lab := Label.new()
		lab.name = "Label_%d" % int(row.get("rank", 1))
		lab.text = str(row.get("label", ""))
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.position = Vector2(0, maxf(0.0, y - 20.0))
		lab.size = Vector2(size.x, 18)
		GAME_FONTS.dress_body(lab, 13, true)
		lab.add_theme_color_override("font_color", metal.lightened(0.12))
		lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		lab.add_theme_constant_override("outline_size", 4)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_rails.add_child(lab)
		var bar := ColorRect.new()
		bar.name = "Rail_%d" % int(row.get("rank", 1))
		bar.color = Color(metal.r, metal.g, metal.b, 0.75)
		bar.position = Vector2(size.x * 0.35, maxf(0.0, y - 2.0))
		bar.size = Vector2(size.x * 0.30, 3)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_rails.add_child(bar)
		## Quiet side pip so the copper/silver/gold group still reads at a glance.
		var pip := ColorRect.new()
		pip.name = "Pip_%d" % int(row.get("rank", 1))
		pip.color = Color(metal.r, metal.g, metal.b, 0.9)
		pip.position = Vector2(8, y + maxf(0.0, (h - 10.0) * 0.5))
		pip.size = Vector2(8, 10)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_rails.add_child(pip)


func _rebuild_boss_mounts() -> void:
	if _boss_strip != null and is_instance_valid(_boss_strip):
		remove_child(_boss_strip)
		_boss_strip.free()
	_boss_strip = null
	_boss_nodes.clear()
	var ids: Array[String] = MODEL.boss_ids_for_face(_rules, _monsters_by_id, face)
	if ids.is_empty():
		return
	var lay: Dictionary = MODEL.boss_mount_layout(ids)
	var rects: Dictionary = lay.get("rects", {})
	_boss_strip = Control.new()
	_boss_strip.name = "BossMountStrip"
	_boss_strip.position = MODEL.BOSS_STRIP_LOCAL.position
	_boss_strip.size = MODEL.BOSS_STRIP_LOCAL.size
	_boss_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## High within the face so crest / depth never bury defeat skull mounts.
	_boss_strip.z_index = 12
	_boss_strip.set_meta("boss_mount_strip", true)
	## Wood shelf under the oak face for mounted bosses.
	var shelf := Panel.new()
	shelf.name = "Shelf"
	shelf.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("2a1a10cc")
	ssb.border_color = Color("c9a45c")
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(6)
	shelf.add_theme_stylebox_override("panel", ssb)
	_boss_strip.add_child(shelf)
	add_child(_boss_strip)
	for id in rects.keys():
		var abs_local: Rect2 = rects[id]
		var local := Rect2(abs_local.position - MODEL.BOSS_STRIP_LOCAL.position, abs_local.size)
		var mount := _make_boss_mount(str(id), local)
		_boss_strip.add_child(mount)
		_boss_nodes[str(id)] = mount


func _make_boss_mount(boss_id: String, local: Rect2) -> Control:
	var wrap := Control.new()
	wrap.name = "Boss_%s" % boss_id
	wrap.position = local.position
	wrap.size = local.size
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.set_meta("boss_id", boss_id)
	var face_tr := TextureRect.new()
	face_tr.name = "Face"
	face_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_tr.position = Vector2(4, 2)
	face_tr.size = Vector2(local.size.x - 8, local.size.y - 22)
	wrap.add_child(face_tr)
	var skull_row := HBoxContainer.new()
	skull_row.name = "SkullRow"
	skull_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skull_row.position = Vector2(0, local.size.y - 20)
	skull_row.size = Vector2(local.size.x, 18)
	skull_row.add_theme_constant_override("separation", 4)
	skull_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(skull_row)
	var skull := TextureRect.new()
	skull.name = "Skull"
	skull.custom_minimum_size = Vector2(18, 18)
	skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SKULL_ICON):
		skull.texture = load(SKULL_ICON) as Texture2D
	skull_row.add_child(skull)
	var cnt := Label.new()
	cnt.name = "DefeatCount"
	cnt.text = "0"
	GAME_FONTS.dress_body(cnt, 12, true)
	cnt.add_theme_color_override("font_color", Color("fff3d6"))
	cnt.add_theme_color_override("font_outline_color", Color("100e0c"))
	cnt.add_theme_constant_override("outline_size", 3)
	cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skull_row.add_child(cnt)
	wrap.mouse_entered.connect(func() -> void:
		var tip := str(wrap.get_meta("tip", ""))
		if tip != "":
			boss_hovered.emit(boss_id, tip, wrap)
	)
	wrap.mouse_exited.connect(func() -> void: boss_unhovered.emit())
	return wrap


func _sync_boss_mounts(locked: bool) -> void:
	for id in _boss_nodes.keys():
		var wrap: Control = _boss_nodes[id] as Control
		if wrap == null or not is_instance_valid(wrap):
			continue
		var encountered: bool = (not locked) and MODEL.boss_encountered(
			_monster_record, _met_monsters, str(id)
		)
		var defeats: int = MODEL.boss_defeat_count(_monster_record, str(id))
		var face_tr: TextureRect = wrap.get_node_or_null("Face") as TextureRect
		var skull_row: Control = wrap.get_node_or_null("SkullRow") as Control
		var cnt: Label = wrap.get_node_or_null("SkullRow/DefeatCount") as Label
		if face_tr != null:
			if encountered:
				face_tr.texture = _boss_tex(str(id))
				face_tr.modulate = Color.WHITE
				var card: Dictionary = _monsters_by_id.get(str(id), {})
				wrap.set_meta("tip", str(card.get("name", id)))
			else:
				## Generic plate silhouette — never spoil unencountered boss art.
				face_tr.texture = _boss_plate_tex()
				face_tr.modulate = MODEL.SILHOUETTE
				wrap.set_meta("tip", COPY.text("board.tip.unseen", "Yet to be seen."))
		if cnt != null:
			cnt.text = str(maxi(0, defeats))
		if skull_row != null:
			## Mounts always show the skull row once the strip is up; count stays 0 until beaten.
			skull_row.visible = not locked
			skull_row.modulate = Color.WHITE if (encountered or defeats > 0) else Color(1, 1, 1, 0.55)
		wrap.modulate = Color(0.55, 0.55, 0.55, 1.0) if locked else Color.WHITE


func _boss_tex(boss_id: String) -> Texture2D:
	var path := BOSS_MOUNT_PATH % boss_id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var wheel := WHEEL_IDLE_PATH % boss_id
	if ResourceLoader.exists(wheel):
		return load(wheel) as Texture2D
	return _boss_plate_tex()


func _boss_plate_tex() -> Texture2D:
	if ResourceLoader.exists(BOSS_PLATE_PATH):
		return load(BOSS_PLATE_PATH) as Texture2D
	return null


func _tex_or_box(p_name: String, rect: Rect2, rel: String, fill: Color) -> Control:
	var tex: Texture2D = KIT.ui_tex(rel)
	if tex != null:
		var tr := TextureRect.new()
		tr.name = p_name
		tr.position = rect.position
		tr.size = rect.size
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var box := Panel.new()
	box.name = p_name
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Color("100e0c")
	sb.set_border_width_all(1)
	box.add_theme_stylebox_override("panel", sb)
	return box


func _biome_fill(slug: String) -> String:
	match slug:
		"verdant":
			return "2f5a2a"
		"crystal":
			return "2a4a60"
		"ashen":
			return "2e2b26"
		"cinder":
			return "3a1a10"
		"shadow":
			return "140e1e"
		_:
			return "2b1a12"


func _on_lever_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		lever_clicked.emit(face_index)


func _on_light_gui(_event: InputEvent, _k: int) -> void:
	pass
