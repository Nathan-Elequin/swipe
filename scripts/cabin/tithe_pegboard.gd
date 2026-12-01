extends Control
## Slice 9: six-slot mudroom-style pegboard for optional starting loadout.
## Package A removed Outpost hanging starters; this rack holds owned extras
## (Tithe Lantern). Lit = bring on next delve; dim = leave home.
## Click toggles lit/dim. Empty pegs stay visible so the rack reads as six hooks.

signal loadout_changed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const PX := KIT.PX
const SLOT_N := 6
const PEG_W := 18.0
const PEG_H := 18.0
const PEG_GAP := 4.0

var cabin = null
var _slots: Array = [] ## Control roots
var _peg_tex: Texture2D = null


func setup(host_cabin) -> void:
	cabin = host_cabin
	name = "TithePegboard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	## Native coords near the right wall / hall door — "by the door".
	position = Vector2(292.0, 96.0) * PX
	size = Vector2(SLOT_N * (PEG_W + PEG_GAP) - PEG_GAP + 4.0, PEG_H + 4.0) * PX
	_peg_tex = KIT.load_tex("props/gear_peg_empty.png")
	_rebuild_slots()
	refresh()


func _rebuild_slots() -> void:
	for c in get_children():
		c.queue_free()
	_slots.clear()
	for i in SLOT_N:
		var root := Control.new()
		root.name = "PegSlot_%d" % i
		root.position = Vector2(i * (PEG_W + PEG_GAP), 0.0) * PX
		root.size = Vector2(PEG_W, PEG_H) * PX
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var peg := TextureRect.new()
		peg.name = "Peg"
		peg.texture = _peg_tex
		peg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		peg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		peg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		peg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		peg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		root.add_child(peg)
		var icon := TextureRect.new()
		icon.name = "Item"
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(2, 2) * PX
		icon.size = Vector2(PEG_W - 4.0, PEG_H - 4.0) * PX
		icon.visible = false
		root.add_child(icon)
		root.gui_input.connect(_on_slot_input.bind(i))
		root.mouse_entered.connect(_on_slot_hover.bind(i))
		root.mouse_exited.connect(_on_slot_unhover)
		add_child(root)
		_slots.append(root)


func refresh() -> void:
	var state: Dictionary = _state()
	var owned: bool = SHELL.tithe_lantern_owned(state)
	var lit: bool = SHELL.tithe_loadout_lit(state)
	var lantern_tex: Texture2D = null
	if cabin != null and "tex_by_item" in cabin:
		lantern_tex = cabin.tex_by_item.get("tithe_lantern", null)
	if lantern_tex == null and ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		lantern_tex = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	for i in _slots.size():
		var root: Control = _slots[i]
		var icon: TextureRect = root.get_node_or_null("Item")
		## Slot 0 holds the Tithe Lantern once owned; other pegs stay empty for now.
		var is_lantern_slot: bool = i == 0 and owned
		if icon:
			if is_lantern_slot:
				icon.texture = lantern_tex
				icon.visible = true
				icon.modulate = Color.WHITE if lit else Color(0.35, 0.35, 0.4, 0.7)
			else:
				icon.texture = null
				icon.visible = false
		root.mouse_filter = Control.MOUSE_FILTER_STOP if is_lantern_slot else Control.MOUSE_FILTER_IGNORE
		root.set_meta("item_id", "tithe_lantern" if is_lantern_slot else "")
		root.set_meta("lit", lit if is_lantern_slot else false)


func _on_slot_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if index != 0:
		return
	var state: Dictionary = _state()
	if not SHELL.tithe_lantern_owned(state):
		return
	var next_lit: bool = not SHELL.tithe_loadout_lit(state)
	SHELL.set_tithe_loadout_lit(state, next_lit)
	_write_campaign()
	refresh()
	loadout_changed.emit()
	accept_event()


func _on_slot_hover(index: int) -> void:
	if cabin == null or not cabin.has_method("show_hover_tag"):
		return
	if index != 0:
		return
	var state: Dictionary = _state()
	if not SHELL.tithe_lantern_owned(state):
		return
	var lit: bool = SHELL.tithe_loadout_lit(state)
	var key := "cabin.tithe.peg.lit" if lit else "cabin.tithe.peg.dim"
	var root: Control = _slots[index] if index < _slots.size() else null
	cabin.show_hover_tag(key, root, {})


func _on_slot_unhover() -> void:
	if cabin != null and cabin.has_method("hide_hover_tag"):
		cabin.hide_hover_tag()


func _state() -> Dictionary:
	if cabin == null:
		return {}
	if cabin.has_method("_campaign_shell_live_state"):
		return cabin._campaign_shell_live_state()
	var shell = cabin.get("_campaign_shell") if "_campaign_shell" in cabin else null
	if shell != null and typeof(shell.state) == TYPE_DICTIONARY:
		return shell.state
	return {}


func _write_campaign() -> void:
	if cabin == null:
		return
	var shell = cabin.get("_campaign_shell") if "_campaign_shell" in cabin else null
	if shell != null and shell.has_method("write"):
		shell.write()
