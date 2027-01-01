class_name TrophyBoard
extends Control
## Carousel trophy board hosted in the hall. Package B shared node API.


signal face_changed(index: int)
signal lever_pulled(face_index: int)
signal slot_clicked(card_id: String)
signal wants_pan_left()
signal hover_tip(text: String, anchor: Control)
signal hover_clear()
signal inspect_wanted(card_id: String)
signal slide_done()
signal crest_clicked(face_index: int)

const KEY_POINTER := preload("res://scripts/keys/key_pointer.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const FACE_SCR := preload("res://scripts/cabin/trophy_board_face.gd")
const SLOT_SCR := preload("res://scripts/cabin/trophy_board_slot.gd")
const BucketRules = preload("res://scripts/bucket_rules.gd")
const COPY := preload("res://scripts/player_copy.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const UNLOCK_STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")

var reduce_motion := false
var invert_scroll := false

var _rules: Dictionary = {}
var _items_by_id: Dictionary = {}
var _monsters_by_id: Dictionary = {}
var _monster_record: Dictionary = {}
var _met_monsters: Dictionary = {}
var _campaign_state: Dictionary = {}
var _cabin_seen: Dictionary = {}
var _hold: Array = []
## Ids that have finished satchel→slot land (place_claimed). Lights render from this
## only — never from raw banked/pending credit before the item arrives.
var _landed: Dictionary = {}
var _tex_by_id: Dictionary = {}
var _board_viewed: Dictionary = {}  # claimed ids already viewed

var _faces_data: Array = []
var _face_nodes: Array = []  # TrophyBoardFace
var _current: int = 0
var _sliding: bool = false
var _queued_dir: int = 0
var _viewport: Control
var _frame: Control
var _plaque: Control
var _plaque_lab: Label
var _trim: Control
var _dots: Array = []
var _pips: Array = []
var _arrow_l: Control
var _arrow_r: Control
var _rail_l: Control
var _rail_r: Control
var _cog_l: Control
var _cog_r: Control
var _wheel_debounce: float = 0.0
var _view_timer: float = 0.0
var _sfx = null
## Click parchment tag (name + one-line ability). No combat-card fly tip.
var _item_tag: Control = null
var _item_tag_title: Label = null
var _item_tag_body: RichTextLabel = null
var _item_tag_chips: RichTextLabel = null
var _item_tag_open: bool = false
var _item_tag_card_id: String = ""
## Fixed readable width at 1680×1040 (never a tall 1-col strip).
const ITEM_TAG_WIDTH := 300.0
const ITEM_TAG_PAD := 48.0 ## 24 left + 24 right ninepatch margins


func setup(rules, items_by_id, campaign_state, cabin_seen, hold: Array) -> void:
	_rules = rules if typeof(rules) == TYPE_DICTIONARY else {}
	_items_by_id = items_by_id if typeof(items_by_id) == TYPE_DICTIONARY else {}
	_campaign_state = campaign_state if typeof(campaign_state) == TYPE_DICTIONARY else {}
	_cabin_seen = cabin_seen if typeof(cabin_seen) == TYPE_DICTIONARY else {}
	_hold = hold.duplicate() if hold is Array else []
	_rebuild_landed_from_state()
	name = "TrophyBoard"
	position = MODEL.BOARD_OUTER.position
	size = MODEL.BOARD_OUTER.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _viewport == null:
		_build_shell()
	_seat_cogs()
	refresh()


## Boss mounts + Collector's Crest need the cabin monster record (save-safe defaults).
func set_monster_data(monsters_by_id: Dictionary, monster_record: Dictionary, met_monsters: Dictionary = {}) -> void:
	_monsters_by_id = monsters_by_id if typeof(monsters_by_id) == TYPE_DICTIONARY else {}
	_monster_record = monster_record if typeof(monster_record) == TYPE_DICTIONARY else {}
	_met_monsters = met_monsters if typeof(met_monsters) == TYPE_DICTIONARY else {}
	if not _face_nodes.is_empty():
		for n in _face_nodes:
			if n != null and n.has_method("set_monster_data"):
				n.set_monster_data(_monsters_by_id, _monster_record, _met_monsters)
			if n != null and n.has_method("set_rules"):
				n.set_rules(_rules)
			if n != null and n.has_method("_rebuild_boss_mounts"):
				n.call("_rebuild_boss_mounts")
			if n != null and n.has_method("apply_states"):
				n.apply_states(_rules, _campaign_state, _cabin_seen, _hold, _landed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_seat_cogs()


func set_item_textures(tex_by_id: Dictionary) -> void:
	_tex_by_id = tex_by_id


func set_sfx(sfx) -> void:
	_sfx = sfx


func set_board_viewed(viewed: Dictionary) -> void:
	_board_viewed = viewed.duplicate() if typeof(viewed) == TYPE_DICTIONARY else {}


func board_viewed() -> Dictionary:
	return _board_viewed.duplicate()


## Homecoming drains bank_pending one id at a time; keep hold in sync for lights/pips.
func set_hold(hold: Array) -> void:
	_hold = hold.duplicate() if hold is Array else []
	## Pending / hold ids are not landed — strip them so a stale banked credit cannot
	## pre-light a pip before satchel land (Nathan: light never before item arrives).
	for raw in _hold:
		_landed.erase(str(raw))
	_update_chrome()


## Keep face lights / lever_state on the live in-memory campaign dict (not a disk snapshot).
func set_campaign_state(campaign_state) -> void:
	_campaign_state = campaign_state if typeof(campaign_state) == TYPE_DICTIONARY else {}


## Banked minus hold = already presented (or migrated credit with nothing pending).
func _rebuild_landed_from_state() -> void:
	_landed.clear()
	var banked: Variant = _campaign_state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		return
	var held := {}
	for raw in _hold:
		held[str(raw)] = true
	for id in (banked as Dictionary).keys():
		var sid := str(id)
		if sid == "" or held.has(sid):
			continue
		_landed[sid] = true


## Observability / selftests: how many arch lights are on for a face right now.
func lights_lit_count(face_index: int = -1) -> int:
	var fi: int = _current if face_index < 0 else face_index
	if fi < 0 or fi >= _faces_data.size():
		return 0
	return MODEL.lights_lit(_rules, _campaign_state, _faces_data[fi], _hold, _landed)


func landed_ids() -> Dictionary:
	return _landed.duplicate()


func refresh() -> void:
	_faces_data = MODEL.faces(_rules, _items_by_id)
	_rebuild_faces()
	_update_chrome()
	slide_to(_current, true)


func current_face() -> int:
	return _current


func slide_to(index: int, instant := false) -> void:
	hide_item_tag()
	if _faces_data.is_empty():
		slide_done.emit()
		return
	var dest := clampi(index, 0, _faces_data.size() - 1)
	if dest == _current and not instant and not _sliding:
		_update_chrome()
		slide_done.emit()
		return
	var from := _current
	_current = dest
	if instant:
		_snap_faces()
		_update_chrome()
		face_changed.emit(_current)
		_arm_view_timer()
		slide_done.emit()
		return
	## Package E / SCREEN §11: reduce motion → 0.15 s cross-fade, no travel, no cog.
	if reduce_motion:
		_sliding = true
		_view_timer = -1.0
		var fade_dur := 0.15 / maxf(Engine.time_scale, 0.001)
		var outgoing: Control = null
		var incoming: Control = null
		if from >= 0 and from < _face_nodes.size():
			outgoing = _face_nodes[from]
		if dest >= 0 and dest < _face_nodes.size():
			incoming = _face_nodes[dest]
		_snap_faces()
		if outgoing != null:
			outgoing.modulate.a = 1.0
		if incoming != null:
			incoming.modulate.a = 0.0
		var ftw := create_tween()
		ftw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		ftw.set_parallel(true)
		if outgoing != null:
			ftw.tween_property(outgoing, "modulate:a", 0.0, fade_dur)
		if incoming != null:
			ftw.tween_property(incoming, "modulate:a", 1.0, fade_dur)
		await ftw.finished
		for n in _face_nodes:
			(n as Control).modulate.a = 1.0
		_update_chrome()
		face_changed.emit(_current)
		_sliding = false
		_arm_view_timer()
		slide_done.emit()
		if _queued_dir != 0:
			var q0 := _queued_dir
			_queued_dir = 0
			handle_nav(q0)
		return
	_sliding = true
	_view_timer = -1.0
	var span := MODEL.FACE_VIEWPORT.size.x
	var dir := signi(dest - from)
	if dir == 0:
		dir = 1
	## Extra faces: duration 0.36 + 0.04 per extra, cap 0.5
	var steps := maxi(1, absi(dest - from))
	var dur := minf(0.5, 0.36 + 0.04 * float(steps - 1)) / maxf(Engine.time_scale, 0.001)
	for i in _face_nodes.size():
		var node: Control = _face_nodes[i]
		var target_x := float(i - dest) * span
		var start_x := float(i - from) * span
		node.position.x = start_x
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(node, "position:x", target_x, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_spin_cogs(dir)
	## Cabin keeps SceneTree.paused; ignore_pause so the slide always finishes.
	await get_tree().create_timer(dur * 0.5, true, false, true).timeout
	_update_chrome()
	face_changed.emit(_current)
	await get_tree().create_timer(dur * 0.5, true, false, true).timeout
	_sliding = false
	_snap_faces()
	_arm_view_timer()
	slide_done.emit()
	if _queued_dir != 0:
		var q := _queued_dir
		_queued_dir = 0
		handle_nav(q)


func slot_global_center(card_id: String) -> Vector2:
	var slot = slot_node(card_id)
	if slot != null:
		return slot.get_global_rect().get_center()
	return get_global_rect().get_center()


## Live slot Control for a card id (any face). Null if missing.
func slot_node(card_id: String):
	for face_n in _face_nodes:
		var slot = (face_n as TrophyBoardFace).slot_node(card_id)
		if slot != null:
			return slot
	return null


func face_node_at(index: int) -> TrophyBoardFace:
	if index < 0 or index >= _face_nodes.size():
		return null
	return _face_nodes[index] as TrophyBoardFace


func chrome_rects_screen() -> Dictionary:
	var dots: Array = []
	for d in _dots:
		if d is Control and is_instance_valid(d):
			dots.append((d as Control).get_global_rect())
	return {
		"arrow_l": _arrow_l.get_global_rect() if _arrow_l != null else Rect2(),
		"arrow_r": _arrow_r.get_global_rect() if _arrow_r != null else Rect2(),
		"dots": dots,
	}


func place_claimed(card_id: String, fx := true) -> void:
	var sid := str(card_id)
	if sid != "":
		## Land first — arch lights read `_landed`, never raw banked-before-poof.
		_landed[sid] = true
		_hold.erase(sid)
	for face_n in _face_nodes:
		var slot = (face_n as TrophyBoardFace).slot_node(card_id)
		if slot == null:
			continue
		var card: Dictionary = _items_by_id.get(str(card_id), {})
		var rank: int = BucketRules.tier_of(card)
		slot.set_claim_metal(SLOT_SCR.metal_for_rank(rank))
		if fx:
			slot.play_claim_pop()
		else:
			slot.apply_state(&"claimed")
		_update_chrome()
		return
	_update_chrome()


func flash_light(face_index: int, light_index: int) -> void:
	if face_index < 0 or face_index >= _face_nodes.size():
		return
	(_face_nodes[face_index] as TrophyBoardFace).flash_light(light_index)


func set_lever_ready_fx(on: bool) -> void:
	if _current < 0 or _current >= _face_nodes.size():
		return
	(_face_nodes[_current] as TrophyBoardFace).set_lever_ready_fx(on)


func set_lever_faint_glow(on: bool) -> void:
	for face_n in _face_nodes:
		(face_n as TrophyBoardFace).set_meta("faint_glow", on)
		(face_n as TrophyBoardFace).set_lever_faint_glow(on)


func lever_node() -> Control:
	if _current < 0 or _current >= _face_nodes.size():
		return null
	return (_face_nodes[_current] as TrophyBoardFace).lever_control()


## Gentle pulse on one claimed slot until the player hovers it (first return).
func set_pulse_id(card_id: String) -> void:
	for face_n in _face_nodes:
		var face: TrophyBoardFace = face_n
		## Clear pulse on every slot; enable only the matching id.
		if face.has_method("clear_all_pulses"):
			face.clear_all_pulses()
		var slot = face.slot_node(str(card_id)) if card_id != "" else null
		if slot != null and slot.has_method("set_gentle_pulse"):
			slot.set_gentle_pulse(true)


func play_gild(face_index: int, instant := false) -> void:
	if face_index < 0 or face_index >= _face_nodes.size():
		return
	(_face_nodes[face_index] as TrophyBoardFace).play_gild(instant)
	if _trim:
		_trim.visible = true
		_trim.modulate.a = 1.0 if instant else 0.0
		if not instant:
			var tw := create_tween()
			tw.tween_property(_trim, "modulate:a", 1.0, 0.3 / maxf(Engine.time_scale, 0.001))


func handle_nav(dir: int) -> bool:
	if dir == 0:
		return false
	if _sliding:
		_queued_dir = dir
		return true
	if dir < 0:
		if _current <= 0:
			wants_pan_left.emit()
			return true
		slide_to(_current - 1)
		_cue("board.slide")
		return true
	if _current >= _faces_data.size() - 1:
		_bump()
		return true
	slide_to(_current + 1)
	_cue("board.slide")
	return true


func _build_shell() -> void:
	_item_tag = null
	_item_tag_title = null
	_item_tag_body = null
	_item_tag_chips = null
	_item_tag_open = false
	for c in get_children():
		c.queue_free()
	_face_nodes.clear()
	_dots.clear()
	_pips.clear()
	## Frame
	_frame = _tex_or_box("Frame", Rect2(Vector2.ZERO, size), "trophy_board/board_frame", Color("4a2f1f"))
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	## Face viewport (clip), local to board: absolute face - board origin
	var vp_local := Rect2(
		MODEL.FACE_VIEWPORT.position - MODEL.BOARD_OUTER.position,
		MODEL.FACE_VIEWPORT.size
	)
	_viewport = Control.new()
	_viewport.name = "FaceViewport"
	_viewport.position = vp_local.position
	## Tall enough that the floor lever (HALL_FLOOR_Y) stays inside this clip host,
	## while neighbour faces never paint outside the board frame (whole-room slide bug).
	var vp_h: float = maxf(vp_local.size.y, MODEL.HALL_FLOOR_Y - MODEL.FACE_VIEWPORT.position.y)
	_viewport.size = Vector2(vp_local.size.x, vp_h)
	_viewport.clip_contents = true
	_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_viewport)
	## Painted placard (Nearest, 1:1). New signs are 120 tall; widths even so centre is whole pixels.
	## Screen top at y 0, centred on x 840 → board-local.
	_plaque = TextureRect.new()
	_plaque.name = "Plaque"
	_plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plaque.stretch_mode = TextureRect.STRETCH_KEEP
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plaque)
	## Live name label retired — painted art carries the title. Keep for a11y hook only.
	_plaque_lab = Label.new()
	_plaque_lab.name = "PlaqueLabel"
	_plaque_lab.visible = false
	_plaque_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plaque_lab)
	_apply_placard_tex("b1", "Verdant Hollow")
	## Arrows / rails
	_rail_l = _make_rail(true)
	_rail_r = _make_rail(false)
	add_child(_rail_l)
	add_child(_rail_r)
	var arrow_y: float = 396.0 - MODEL.BOARD_RAISE_PX
	_arrow_l = _tex_or_box(
		"ArrowL",
		Rect2(Vector2(176, arrow_y) - MODEL.BOARD_OUTER.position, Vector2(48, 80)),
		"trophy_board/arrow_l_idle",
		Color("c4a574")
	)
	_arrow_r = _tex_or_box(
		"ArrowR",
		Rect2(Vector2(1456, arrow_y) - MODEL.BOARD_OUTER.position, Vector2(48, 80)),
		"trophy_board/arrow_r_idle",
		Color("c4a574")
	)
	_arrow_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrow_l)
	add_child(_arrow_r)
	## Cogs — seated on the dark round sockets painted in board_frame.png.
	## Socket centres measured from frame art: (35, 234) and (1294, 234).
	## pivot_offset = size/2 so _spin_cogs rotates in place (not around top-left).
	_cog_l = _tex_or_box("CogL", Rect2(Vector2(11, 210), Vector2(48, 48)), "trophy_board/rail_cog", Color("c4a574"))
	_cog_r = _tex_or_box("CogR", Rect2(Vector2(1270, 210), Vector2(48, 48)), "trophy_board/rail_cog", Color("c4a574"))
	_cog_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cog_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cog_l)
	add_child(_cog_r)
	_seat_cogs()
	## Dots on bottom band: absolute x 712+k*56, y 764 − raise
	var dot_y: float = 764.0 - MODEL.BOARD_RAISE_PX
	for k in 5:
		var dr := Rect2(
			Vector2(712 + k * 56, dot_y) - MODEL.BOARD_OUTER.position,
			Vector2(32, 32)
		)
		var hit := Control.new()
		hit.name = "Dot%d" % k
		hit.set_meta("key_give", true)
		hit.set_meta("key_is", str(k + 1))
		hit.position = dr.position - Vector2(8, 8)
		hit.size = Vector2(48, 48)
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		var art := _tex_or_box("Art", Rect2(8, 8, 32, 32), "trophy_board/dot_idle", Color("c4a574"))
		hit.add_child(art)
		## Package E / SCREEN §2 + ASSETS B10n: blinking new-pip on biome dots.
		var pip := _make_new_pip(Rect2(8 + 20, 8 - 6, 16, 16))
		hit.add_child(pip)
		var idx := k
		hit.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				slide_to(idx)
				_cue("board.slide")
		)
		hit.mouse_entered.connect(func() -> void:
			_on_dot_hover(idx, hit)
		)
		hit.mouse_exited.connect(func() -> void: hover_clear.emit())
		add_child(hit)
		_dots.append(hit)
		_pips.append(pip)
	_trim = _tex_or_box("GoldTrim", Rect2(Vector2.ZERO, size), "trophy_board/board_trim_gold", Color(1, 0.85, 0.3, 0.0))
	_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trim.visible = false
	add_child(_trim)
	_build_item_tag()
	_viewport.gui_input.connect(_on_viewport_gui)


func _rebuild_faces() -> void:
	for c in _viewport.get_children():
		c.queue_free()
	_face_nodes.clear()
	var span := MODEL.FACE_VIEWPORT.size.x
	for i in _faces_data.size():
		var data: Dictionary = _faces_data[i]
		var face_n: TrophyBoardFace = FACE_SCR.new()
		face_n.reduce_motion = reduce_motion
		face_n.setup(data)
		face_n.set_items_by_id(_items_by_id)
		face_n.set_rules(_rules)
		face_n.set_monster_data(_monsters_by_id, _monster_record, _met_monsters)
		face_n.position = Vector2(float(i - _current) * span, 0)
		var lay: Dictionary = MODEL.layout(data)
		face_n.rebuild_slots(lay, _tex_by_id)
		face_n.apply_states(_rules, _campaign_state, _cabin_seen, _hold, _landed)
		face_n.slot_hovered.connect(_on_slot_hover)
		face_n.slot_unhovered.connect(_on_slot_unhover)
		face_n.slot_clicked.connect(_on_slot_click)
		face_n.lever_clicked.connect(_on_lever)
		face_n.padlock_hovered.connect(_on_padlock_hover)
		face_n.lights_hovered.connect(_on_lights_hover)
		face_n.lever_hovered.connect(_on_lever_hover)
		face_n.locked_clicked.connect(_on_locked_face_click)
		face_n.crest_clicked.connect(func(fi: int) -> void: crest_clicked.emit(fi))
		face_n.crest_hovered.connect(func(tip: String, anchor: Control) -> void:
			hover_tip.emit(tip, anchor)
		)
		face_n.crest_unhovered.connect(func() -> void: hover_clear.emit())
		face_n.boss_hovered.connect(func(_bid: String, tip: String, anchor: Control) -> void:
			hover_tip.emit(tip, anchor)
		)
		face_n.boss_unhovered.connect(func() -> void: hover_clear.emit())
		_viewport.add_child(face_n)
		_face_nodes.append(face_n)


func _snap_faces() -> void:
	var span := MODEL.FACE_VIEWPORT.size.x
	for i in _face_nodes.size():
		(_face_nodes[i] as Control).position = Vector2(float(i - _current) * span, 0)


func _update_chrome() -> void:
	if _faces_data.is_empty():
		return
	var face: Dictionary = _faces_data[_current]
	var pool_id := str(face.get("pool_id", "b1"))
	var face_name := str(face.get("name", ""))
	_apply_placard_tex(pool_id, face_name)
	if _current < _face_nodes.size():
		(_face_nodes[_current] as TrophyBoardFace).set_plaque_host(_plaque, _plaque_lab)
	var complete: bool = MODEL.is_complete(_campaign_state, face)
	_trim.visible = complete
	for i in _dots.size():
		(_dots[i] as Control).visible = i < _faces_data.size()
		(_dots[i] as Control).position.x = 712.0 + (5 - _faces_data.size()) * 28.0 + i * 56.0 - MODEL.BOARD_OUTER.position.x - 8.0
		var locked_face := false
		if i < _faces_data.size():
			locked_face = MODEL.is_face_locked(_rules, _campaign_state, _faces_data[i])
		var stem := "trophy_board/dot_locked" if locked_face else "trophy_board/dot_idle"
		if i == _current:
			stem = "trophy_board/dot_current"
		var art = (_dots[i] as Control).get_node_or_null("Art")
		var tex: Texture2D = KIT.ui_tex(stem)
		if art is TextureRect and tex != null:
			(art as TextureRect).texture = tex
		## New pip: landed (presented) on face not yet in board_viewed — never pending.
		var show_pip := false
		if i < _faces_data.size() and not locked_face:
			for id in MODEL.face_ids_flat(_faces_data[i]):
				var sid := str(id)
				if _landed.has(sid) and not _board_viewed.has(sid):
					show_pip = true
					break
		if i < _pips.size():
			var pip_n: Control = _pips[i] as Control
			pip_n.visible = show_pip
			_set_pip_playing(pip_n, show_pip and not reduce_motion)
	## Refresh current face states (lights / lever). Lights use landed-only.
	if _current < _face_nodes.size():
		(_face_nodes[_current] as TrophyBoardFace).apply_states(
			_rules, _campaign_state, _cabin_seen, _hold, _landed
		)


func _make_rail(left: bool) -> Control:
	var rail_y: float = 128.0 - MODEL.BOARD_RAISE_PX
	var abs_r := Rect2(176, rail_y, 48, 616) if left else Rect2(1456, rail_y, 48, 616)
	var hit := Control.new()
	hit.name = "RailL" if left else "RailR"
	hit.set_meta("key_give", true)
	hit.set_meta("key_is", "LEFT" if left else "RIGHT")
	hit.position = abs_r.position - MODEL.BOARD_OUTER.position
	hit.size = abs_r.size
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	var dir := -1 if left else 1
	hit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			handle_nav(dir)
	)
	hit.mouse_entered.connect(func() -> void:
		_set_arrow_hover(left, true)
	)
	hit.mouse_exited.connect(func() -> void:
		_set_arrow_hover(left, false)
	)
	return hit


func _set_arrow_hover(left: bool, on: bool) -> void:
	var node: Control = _arrow_l if left else _arrow_r
	var side := "l" if left else "r"
	var stem := "trophy_board/arrow_%s_%s" % [side, "hover" if on else "idle"]
	var tex: Texture2D = KIT.ui_tex(stem)
	if node is TextureRect and tex != null:
		(node as TextureRect).texture = tex


## Seat both cogs on the frame-art socket centres and pin rotation at mid-sprite.
func _seat_cogs() -> void:
	## Frame art socket centres (board-local px). Keep in sync with board_frame.png.
	const COG_L_CENTER := Vector2(35, 234)
	const COG_R_CENTER := Vector2(1294, 234)
	const COG_SIZE := Vector2(48, 48)
	for pair in [[_cog_l, COG_L_CENTER], [_cog_r, COG_R_CENTER]]:
		var cog: Control = pair[0]
		var centre: Vector2 = pair[1]
		if cog == null or not is_instance_valid(cog):
			continue
		cog.size = COG_SIZE
		cog.pivot_offset = cog.size * 0.5
		cog.position = centre - cog.pivot_offset


func cog_centers_global() -> Array:
	## Selftest helper: true rotation pivots in global space (not AABB centres).
	var out: Array = []
	for cog in [_cog_l, _cog_r]:
		if cog == null or not is_instance_valid(cog):
			out.append(Vector2.ZERO)
			continue
		out.append(cog.get_global_transform() * cog.pivot_offset)
	return out


func _spin_cogs(dir: int) -> void:
	if reduce_motion:
		return
	_seat_cogs()
	for cog in [_cog_l, _cog_r]:
		if cog == null:
			continue
		## Re-assert pivot in case a resize wiped it.
		cog.pivot_offset = cog.size * 0.5
		var tw := create_tween()
		var start: float = cog.rotation_degrees
		tw.tween_property(cog, "rotation_degrees", start + 90.0 * float(dir), 0.36 / maxf(Engine.time_scale, 0.001))


func _bump() -> void:
	_cue("board.bump")
	if reduce_motion:
		return
	var tw := create_tween()
	var ox := position.x
	tw.tween_property(self, "position:x", ox + 6.0, 0.04 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(self, "position:x", ox - 6.0, 0.06 / maxf(Engine.time_scale, 0.001))
	tw.tween_property(self, "position:x", ox, 0.05 / maxf(Engine.time_scale, 0.001))


## ASSETS B10n — red-gold gem, 2 fps blink. Reduce motion holds f0.
func _make_new_pip(rect: Rect2) -> Control:
	var wrap := Control.new()
	wrap.name = "Pip"
	wrap.position = rect.position
	wrap.size = rect.size
	wrap.visible = false
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anim := AnimatedSprite2D.new()
	anim.name = "Anim"
	anim.centered = false
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim.position = Vector2.ZERO
	anim.scale = Vector2(4, 4) if rect.size.x >= 16 else Vector2.ONE
	var sf := SpriteFrames.new()
	sf.add_animation("blink")
	sf.set_animation_speed("blink", 2.0)
	sf.set_animation_loop("blink", true)
	for fi in 2:
		var tex: Texture2D = KIT.ui_tex("trophy_board/dot_new_pip_f%d" % fi)
		if tex != null:
			sf.add_frame("blink", tex)
	if sf.get_frame_count("blink") == 0:
		## Placeholder box when art is missing.
		var box := _tex_or_box("Art", Rect2(Vector2.ZERO, rect.size), "trophy_board/dot_new_pip_f0", Color("a8322a"))
		wrap.add_child(box)
		return wrap
	anim.sprite_frames = sf
	wrap.add_child(anim)
	## Native 4×4 → display 16×16; AnimatedSprite2D draws at texture size × scale.
	## If ui_tex already returns ×4 baked pixels, keep scale 1.
	var f0: Texture2D = sf.get_frame_texture("blink", 0)
	if f0 != null and f0.get_width() >= 12:
		anim.scale = Vector2.ONE
	return wrap


func _set_pip_playing(pip: Control, playing: bool) -> void:
	if pip == null:
		return
	var anim = pip.get_node_or_null("Anim")
	if anim is AnimatedSprite2D and (anim as AnimatedSprite2D).sprite_frames:
		var a := anim as AnimatedSprite2D
		if playing:
			a.play("blink")
		else:
			a.stop()
			a.frame = 0


func _arm_view_timer() -> void:
	_view_timer = 0.6


func _process(delta: float) -> void:
	if _wheel_debounce > 0.0:
		_wheel_debounce = maxf(0.0, _wheel_debounce - delta)
	if _view_timer > 0.0 and not _sliding:
		_view_timer -= delta * Engine.time_scale
		if _view_timer <= 0.0:
			_mark_face_viewed()


func _mark_face_viewed() -> void:
	if _current < 0 or _current >= _faces_data.size():
		return
	for id in MODEL.face_ids_flat(_faces_data[_current]):
		var st: StringName = MODEL.slot_state(_cabin_seen, _campaign_state, str(id), _hold)
		if st == &"claimed":
			_board_viewed[str(id)] = true
	_update_chrome()


func _on_viewport_gui(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var btn := (event as InputEventMouseButton).button_index
		if btn == MOUSE_BUTTON_WHEEL_UP or btn == MOUSE_BUTTON_WHEEL_DOWN:
			if _wheel_debounce > 0.0:
				return
			_wheel_debounce = 0.25
			var dir := -1 if btn == MOUSE_BUTTON_WHEEL_UP else 1
			if invert_scroll:
				dir = -dir
			handle_nav(dir)


func _on_slot_hover(card_id: String, st: StringName) -> void:
	## No nameplates on slots. Hover stays quiet while a click-tag is open.
	if _item_tag_open:
		return
	var face: Dictionary = _faces_data[_current] if _current < _faces_data.size() else {}
	var slot = (_face_nodes[_current] as TrophyBoardFace).slot_node(card_id) if _current < _face_nodes.size() else null
	if slot == null:
		return
	if MODEL.is_face_locked(_rules, _campaign_state, face) or st == &"unseen" or st == &"hidden":
		hover_tip.emit(COPY.text("board.tip.unseen", "Yet to be seen."), slot)
		return
	## Unclaimed / claimed: name only on hover (full parchment is click).
	var card: Dictionary = _items_by_id.get(card_id, {})
	var tip := str(card.get("name", card_id))
	if tip != "":
		hover_tip.emit(tip, slot)


func _on_slot_click(card_id: String, st: StringName) -> void:
	var face: Dictionary = _faces_data[_current] if _current < _faces_data.size() else {}
	if MODEL.is_face_locked(_rules, _campaign_state, face) or st == &"unseen" or st == &"hidden":
		hide_item_tag()
		if _current < _face_nodes.size():
			(_face_nodes[_current] as TrophyBoardFace).trigger_locked_click()
		return
	slot_clicked.emit(card_id)
	hide_item_tag()
	## Wave 2: open Grandpa's Journal on this card instead of the old parchment tip.
	inspect_wanted.emit(card_id)
	var slot = (_face_nodes[_current] as TrophyBoardFace).slot_node(card_id) if _current < _face_nodes.size() else null
	if st == &"claimed" and slot != null and slot.has_method("play_click_shine"):
		slot.play_click_shine()


func _build_item_tag() -> void:
	_item_tag = Control.new()
	_item_tag.name = "ItemParchmentTag"
	_item_tag.visible = false
	_item_tag.z_index = 40
	## Keep receiving mouse + input while the cabin SceneTree is paused.
	_item_tag.process_mode = Node.PROCESS_MODE_ALWAYS
	_item_tag.mouse_filter = Control.MOUSE_FILTER_STOP
	_item_tag.custom_minimum_size = Vector2(ITEM_TAG_WIDTH, 64)
	## Top-left anchors so size/position stick (no full-rect stretch into a tall strip).
	_item_tag.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_item_tag)
	var parch: Texture2D = KIT.ui_tex("trophy/parchment_tag")
	if parch != null:
		var nine := NinePatchRect.new()
		nine.name = "Frame"
		nine.texture = parch
		nine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## Display margins 24 (6 native ×4). Centre/edges are flat and safe to stretch.
		nine.patch_margin_left = 24
		nine.patch_margin_top = 24
		nine.patch_margin_right = 24
		nine.patch_margin_bottom = 24
		nine.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		nine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_item_tag.add_child(nine)
	else:
		var panel := Panel.new()
		panel.name = "Frame"
		panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("e8d5a8")
		sb.border_color = Color("6b4a2b")
		sb.set_border_width_all(2)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		panel.add_theme_stylebox_override("panel", sb)
		_item_tag.add_child(panel)
	## NinePatch margins are 24 — keep text inside the flat centre with matching pad.
	var col := VBoxContainer.new()
	col.name = "Cols"
	col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	col.offset_left = 24
	col.offset_top = 24
	col.offset_right = -24
	col.offset_bottom = -24
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_tag.add_child(col)
	_item_tag_title = Label.new()
	_item_tag_title.name = "Title"
	## Item name only — Crimson Pro Bold. Dark brown #4a2f1f.
	GAME_FONTS.dress_card_title(_item_tag_title, 22)
	_item_tag_title.add_theme_color_override("font_color", Color("4a2f1f"))
	_item_tag_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_tag_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_item_tag_title)
	_item_tag_chips = UNLOCK_STYLE.make_ability_rtl(14, Color("4a2f1f"))
	_item_tag_chips.name = "KeywordChips"
	_item_tag_chips.fit_content = true
	_item_tag_chips.scroll_active = false
	col.add_child(_item_tag_chips)
	_item_tag_body = UNLOCK_STYLE.make_ability_rtl(16, Color("4a2f1f"))
	_item_tag_body.name = "Body"
	col.add_child(_item_tag_body)
	_item_tag.mouse_exited.connect(_on_item_tag_mouse_exited)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_input(true)
	set_process_input(true)


func show_item_tag(card_id: String, screen_anchor: Vector2) -> void:
	if _item_tag == null or not is_instance_valid(_item_tag):
		_build_item_tag()
	if _item_tag == null or not is_instance_valid(_item_tag):
		return
	var card: Dictionary = _items_by_id.get(card_id, {})
	var title := str(card.get("name", card_id))
	## Existing one-line ability only — never invent copy.
	var body := str(card.get("ability", "")).strip_edges()
	if body == "":
		body = str(card.get("explainer", "")).strip_edges()
	_item_tag_card_id = card_id
	_item_tag_title.text = title
	## Option B tinted rounded keyword chips (icon + bold coloured word).
	## Parchment tag → on_paper so Attack/Keep use brown paper inks on beige.
	if _item_tag_chips != null and _item_tag_body != null:
		UNLOCK_STYLE.fill_ability_block(_item_tag_body, body, true, _item_tag_chips, true)
	elif _item_tag_body != null:
		_item_tag_body.bbcode_enabled = true
		_item_tag_body.text = UNLOCK_STYLE.painted_ability(body, true, true)
	_item_tag_body.visible = body != ""
	if _item_tag_chips != null:
		_item_tag_chips.visible = body != "" and _item_tag_chips.text.strip_edges() != ""
	## Fixed width + measure wrapped height via TextServer (Label min-size at w=0
	## used to produce a giant tall narrow strip that covered the room).
	var w: float = clampf(ITEM_TAG_WIDTH, 280.0, 340.0)
	var inner_w: float = w - ITEM_TAG_PAD
	_item_tag_title.custom_minimum_size = Vector2(inner_w, 0)
	_item_tag_title.size = Vector2(inner_w, 0)
	if _item_tag_chips != null:
		_item_tag_chips.custom_minimum_size = Vector2(inner_w, 0)
		_item_tag_chips.size = Vector2(inner_w, 0)
	_item_tag_body.custom_minimum_size = Vector2(inner_w, 0)
	_item_tag_body.size = Vector2(inner_w, 0)
	var title_h: float = _measure_label_height(_item_tag_title, title, inner_w, 22)
	var chips_h: float = 0.0
	if _item_tag_chips != null and _item_tag_chips.visible:
		chips_h = maxf(18.0, _item_tag_chips.get_content_height())
	var body_h: float = 0.0
	if body != "":
		body_h = maxf(18.0, _item_tag_body.get_content_height())
	var h: float = 24.0 + title_h
	if chips_h > 0.0:
		h += 6.0 + chips_h
	if body != "":
		h += 6.0 + body_h
	h += 24.0
	h = maxf(h, 64.0)
	_item_tag.custom_minimum_size = Vector2(w, h)
	_item_tag.size = Vector2(w, h)
	## Sit beside the item (mock), not overlapping it. Prefer right; flip left if needed.
	var gp := screen_anchor + Vector2(56, -h * 0.35)
	var view := Rect2(0, 0, 1680, 1040)
	var vp := get_viewport()
	if vp != null:
		view = vp.get_visible_rect()
		if view.size.x < 8.0 or view.size.y < 8.0:
			view = Rect2(0, 0, 1680, 1040)
	if gp.x + w > view.position.x + view.size.x - 8.0:
		gp.x = screen_anchor.x - w - 56.0
	gp.x = clampf(gp.x, view.position.x + 8.0, view.position.x + view.size.x - w - 8.0)
	## Height always fits; clamp y without inverting when h < view (never full-screen).
	var max_y: float = view.position.y + view.size.y - h - 8.0
	if max_y < view.position.y + 8.0:
		max_y = view.position.y + 8.0
	gp.y = clampf(gp.y, view.position.y + 8.0, max_y)
	_item_tag.global_position = gp
	_item_tag.visible = true
	_item_tag_open = true
	hover_clear.emit()


func _measure_label_height(lab: Label, text: String, wrap_w: float, font_size: int) -> float:
	if text == "":
		return 0.0
	var font: Font = lab.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		## Safe fallback: ~1.2em per ~28 chars.
		var lines: int = maxi(1, int(ceil(float(text.length()) / 28.0)))
		return float(lines) * float(font_size) * 1.25
	var sz: Vector2 = font.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, wrap_w, font_size
	)
	return maxf(sz.y, float(font_size))


func hide_item_tag() -> void:
	_item_tag_open = false
	_item_tag_card_id = ""
	if _item_tag:
		_item_tag.visible = false


func _on_item_tag_mouse_exited() -> void:
	## Auto-hide when the mouse leaves the tag (and is not still over its slot).
	if not _item_tag_open:
		return
	## Defer one frame so moving from tag → slot or slot → tag does not flicker.
	call_deferred("_maybe_hide_item_tag_after_leave")


func _maybe_hide_item_tag_after_leave() -> void:
	if not _item_tag_open or _item_tag == null:
		return
	var mouse := KEY_POINTER.global(self)
	if _item_tag.get_global_rect().has_point(mouse):
		return
	## Still over the source slot — keep the tag up until the pointer leaves both.
	if _item_tag_card_id != "" and _current < _face_nodes.size():
		var slot = (_face_nodes[_current] as TrophyBoardFace).slot_node(_item_tag_card_id)
		if slot != null and slot.get_global_rect().grow(8.0).has_point(mouse):
			return
	hide_item_tag()


func _on_slot_unhover(card_id: String) -> void:
	hover_clear.emit()
	## Hide parchment when the pointer leaves the clicked slot (unless entering the tag).
	if _item_tag_open and (_item_tag_card_id == "" or _item_tag_card_id == card_id):
		call_deferred("_maybe_hide_item_tag_after_leave")


func _unhandled_input(event: InputEvent) -> void:
	_handle_item_tag_dismiss(event)


func _input(event: InputEvent) -> void:
	## Also listen on _input so click-away works while the tree is paused
	## (unhandled can be eaten by ALWAYS controls under the wipe/cabin).
	_handle_item_tag_dismiss(event)


func _handle_item_tag_dismiss(event: InputEvent) -> void:
	if not _item_tag_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			hide_item_tag()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		## global_position — event.position is viewport-local and misses the tag rect
		## when the cabin/board is transformed, so click-away never fired.
		var pt: Vector2 = mb.global_position
		if pt == Vector2.ZERO:
			pt = KEY_POINTER.global(self)
		if _item_tag != null and not _item_tag.get_global_rect().has_point(pt):
			hide_item_tag()


func _on_lever(face_index: int) -> void:
	if face_index < 0 or face_index >= _faces_data.size():
		return
	var face: Dictionary = _faces_data[face_index]
	if MODEL.is_face_locked(_rules, _campaign_state, face):
		return
	var ls: StringName = MODEL.lever_state(_rules, _campaign_state, face)
	if ls == &"ready":
		## Pull frames f0..f4 @ 12 fps before the portal sequence commits.
		if face_index < _face_nodes.size():
			var face_n: TrophyBoardFace = _face_nodes[face_index]
			if face_n != null and face_n.has_method("play_pull_anim"):
				await face_n.play_pull_anim()
		lever_pulled.emit(face_index)
	elif ls == &"locked":
		_cue("cabin.locked")
		_bump()


func _on_locked_face_click() -> void:
	_cue("cabin.locked")
	if _current < _faces_data.size():
		var face: Dictionary = _faces_data[_current]
		var prev := MODEL.prev_biome_name(_rules, face)
		var will_on: bool = MODEL.by_rank(_rules)
		var tip := COPY.unlock_fill(
			"board.locked.tip",
			will_on,
			{"prev": prev},
			"Five different finds from %s open this one." % prev
		)
		var pad = (_face_nodes[_current] as TrophyBoardFace)._padlock if _current < _face_nodes.size() else self
		hover_tip.emit(tip, pad)


func _on_padlock_hover() -> void:
	if _current >= _faces_data.size():
		return
	var face: Dictionary = _faces_data[_current]
	var prev := MODEL.prev_biome_name(_rules, face)
	var will_on: bool = MODEL.by_rank(_rules)
	var tip := COPY.unlock_fill(
		"board.locked.tip",
		will_on,
		{"prev": prev},
		"Five different finds from %s open this one." % prev
	)
	var pad = (_face_nodes[_current] as TrophyBoardFace)._padlock if _current < _face_nodes.size() else self
	hover_tip.emit(tip, pad)


func _on_lights_hover() -> void:
	if _current >= _faces_data.size():
		return
	var face: Dictionary = _faces_data[_current]
	var will_on: bool = MODEL.by_rank(_rules)
	var tip := COPY.unlock_fill(
		"board.lights.tip",
		will_on,
		{"biome": str(face.get("name", ""))},
		"One light for each different find from %s. Five lights open the way deeper." % str(face.get("name", ""))
	)
	hover_tip.emit(tip, self)


func _on_lever_hover(st: StringName) -> void:
	if _current >= _faces_data.size():
		return
	var face: Dictionary = _faces_data[_current]
	var tip := ""
	match st:
		&"ready":
			tip = COPY.text("board.lever.ready", "Pull it.")
		&"spent":
			tip = COPY.fill(
				"board.lever.spent",
				{"next": MODEL.next_biome_id(_rules, face)},
				"The way to %s is open." % MODEL.next_biome_id(_rules, face)
			)
		_:
			tip = COPY.text("board.lever.locked", "Light all five first.")
	hover_tip.emit(tip, self)


func _on_dot_hover(idx: int, hit: Control) -> void:
	if idx >= _faces_data.size():
		return
	var face: Dictionary = _faces_data[idx]
	if bool(face.get("by_rank", false)):
		hover_tip.emit(COPY.text("board.%s" % str(face["pool_id"]), str(face["name"])), hit)
		return
	var tip := COPY.fill(
		"board.dot.tip",
		{"biome": str(face.get("name", ""))},
		str(face.get("name", ""))
	)
	hover_tip.emit(tip, hit)


func _journal_for(card_id: String) -> String:
	var lore_items: Variant = COPY.lore_pack.get("items", {}) if COPY.lore_pack else {}
	if typeof(lore_items) != TYPE_DICTIONARY:
		return ""
	var entry: Variant = (lore_items as Dictionary).get(card_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return ""
	return str((entry as Dictionary).get("journal", ""))


func _apply_placard_tex(pool_id: String, face_name: String) -> void:
	if _plaque == null:
		return
	var pid := pool_id if pool_id != "" else "b1"
	var ranked: bool = pid.begins_with("rank")
	## Wave 2 rarity signs: rank1→commons (wood), rank2→uncommons (silver), rank3→rares (gold).
	## Never show the banned rank label — letter Commons / Uncommons / Rares on the blank plates.
	var ptex: Texture2D = null
	if ranked:
		var rarity: String = _rank_placard_stem(pid)
		ptex = KIT.ui_tex("trophy_board/placard_%s" % rarity)
		if ptex == null:
			ptex = KIT.ui_tex("trophy_board/placard_rank")
	else:
		ptex = KIT.ui_tex("trophy_board/placard_%s" % pid)
	if _plaque_lab != null:
		_plaque_lab.text = COPY.text("board.%s" % pid, face_name) if ranked else face_name
		_plaque_lab.visible = ranked
		if ranked:
			## Blank sign: the name is lettered on, not painted.
			_plaque_lab.position = Vector2(840.0 - 176.0, 40.0) - MODEL.BOARD_OUTER.position
			_plaque_lab.size = Vector2(352, 48)
			_plaque_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_plaque_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_plaque_lab.add_theme_font_size_override("font_size", 34)
			var ink := Color("d4c4a8")
			var outline := Color("2a1c10")
			var outline_sz := 6
			match pid:
				"rank1":
					ink = Color("c4a882")
					outline = Color("2a1c10")
				"rank2":
					ink = Color("e8eef4")
					outline = Color("4a5560")
					outline_sz = 7
				"rank3":
					ink = Color("ffd84a")
					outline = Color("1a100a")
					outline_sz = 8
			_plaque_lab.add_theme_color_override("font_color", ink)
			_plaque_lab.add_theme_color_override("font_outline_color", outline)
			_plaque_lab.add_theme_constant_override("outline_size", outline_sz)
			_plaque_lab.set_meta("tier_sign", pid)
	if _plaque is TextureRect:
		var tr := _plaque as TextureRect
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP
		if ptex != null:
			tr.texture = ptex
			var tw := float(ptex.get_width())
			var th := float(ptex.get_height())
			tr.size = Vector2(tw, th)
			## Screen centre x 840, top y 0 → board-local. Floor so subpixel blur never creeps in.
			var cx := floorf(840.0 - tw * 0.5)
			tr.position = Vector2(cx, 0.0) - MODEL.BOARD_OUTER.position
		## Tint fallback only when rarity plates are missing.
		if ranked and KIT.ui_tex("trophy_board/placard_%s" % _rank_placard_stem(pid)) == null:
			match pid:
				"rank1":
					tr.modulate = Color("c9a882")
				"rank2":
					tr.modulate = Color("c8d0d8")
				"rank3":
					tr.modulate = Color("ffe08a")
				_:
					tr.modulate = Color.WHITE
		else:
			tr.modulate = Color.WHITE
		tr.tooltip_text = face_name
		tr.set_meta("tier_sign_hook", pid if ranked else "")


func _rank_placard_stem(pid: String) -> String:
	match pid:
		"rank1":
			return "commons"
		"rank2":
			return "uncommons"
		"rank3":
			return "rares"
		_:
			return "rank"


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


func _cue(id: String) -> void:
	if _sfx == null:
		return
	KIT.cue(_sfx, StringName(id))
