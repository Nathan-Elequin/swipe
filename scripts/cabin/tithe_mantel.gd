extends Control
## SPI-14 PR2: dedicated mantel spot for Grandpa's Lantern in the cabin entryway.
## Always present (empty shelf before unlock). When owned, shows the Wave 2 mantel
## lantern with a gentle flicker (~320 ms).

signal mantel_activated

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const WARMTH := preload("res://scripts/cabin/lantern_warmth.gd")
const PX := KIT.PX
## Peg icons are 18×18 native. Mantel lantern must be more than twice that.
const PEG_ICON_NATIVE := 18.0
const LANTERN_NATIVE := 48.0
const SHELF_PAD_NATIVE := 4.0
const MANTEL_TEX := "res://assets/ui/cabin/tithe_lantern_mantel.png"
const MANTEL_FLICKER_TEX := "res://assets/ui/cabin/tithe_lantern_mantel_flicker.png"
const FLICKER_S := 0.32

var cabin = null
var _shelf: Control = null
var _lantern: TextureRect = null
var _label: Label = null
var _tex_a: Texture2D = null
var _tex_b: Texture2D = null
var _flicker_on: bool = false
var _flicker_busy: bool = false
## Slice 8: warmth stage 1..5 from the best unlit carry (areas cleared with it in hand).
var _warmth_stage: int = 1
var _halo: Control = null


func setup(host_cabin) -> void:
	cabin = host_cabin
	name = "TitheMantel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	## Fireplace mantel — left of centre, clear of the right-wall pegboard (292,96).
	## Geode sits near (68,105); this pad is to the right on the same shelf line.
	position = Vector2(104.0, 72.0) * PX
	var side: float = LANTERN_NATIVE + SHELF_PAD_NATIVE * 2.0
	size = Vector2(side, side + 10.0) * PX
	_build()
	refresh()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	## Empty mantel pad — always in the room so the unlock spot is already known.
	_shelf = Control.new()
	_shelf.name = "MantelShelf"
	_shelf.position = Vector2.ZERO
	_shelf.size = size
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf)
	var ledge := ColorRect.new()
	ledge.name = "ShelfLedge"
	ledge.color = Color("5a3a24")
	ledge.position = Vector2(0.0, (LANTERN_NATIVE + 2.0) * PX)
	ledge.size = Vector2(size.x, 6.0 * PX)
	ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## The bar and its dark pad were stand-in art and sat across the fireplace. The stone
	## mantel in the room picture is the shelf now; these stay for the layout only.
	ledge.visible = false
	_shelf.add_child(ledge)
	var pad := ColorRect.new()
	pad.name = "ShelfPad"
	pad.color = Color("3a2414")
	pad.modulate = Color(1, 1, 1, 0.55)
	pad.position = Vector2(SHELF_PAD_NATIVE * PX, SHELF_PAD_NATIVE * PX)
	pad.size = Vector2(LANTERN_NATIVE, LANTERN_NATIVE) * PX
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.visible = false
	_shelf.add_child(pad)
	_label = Label.new()
	_label.name = "PlaceholderMark"
	_label.text = ""
	_label.visible = false
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(_label)
	_lantern = TextureRect.new()
	_lantern.name = "MantelLantern"
	_lantern.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lantern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lantern.position = Vector2(SHELF_PAD_NATIVE, SHELF_PAD_NATIVE) * PX
	_lantern.size = Vector2(LANTERN_NATIVE, LANTERN_NATIVE) * PX
	_lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_lantern.visible = false
	_lantern.gui_input.connect(_on_lantern_input)
	_lantern.mouse_entered.connect(_on_lantern_hover)
	_lantern.mouse_exited.connect(_on_lantern_unhover)
	_shelf.add_child(_lantern)
	_halo = Control.new()
	_halo.name = "LanternWarmthHalo"
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.position = _lantern.position
	_halo.size = _lantern.size
	_halo.visible = false
	_halo.draw.connect(_draw_halo)
	_shelf.add_child(_halo)
	_shelf.move_child(_halo, _lantern.get_index())


func refresh() -> void:
	var owned: bool = SHELL.tithe_lantern_owned(_state())
	_tex_a = null
	_tex_b = null
	if ResourceLoader.exists(MANTEL_TEX):
		_tex_a = load(MANTEL_TEX) as Texture2D
	if ResourceLoader.exists(MANTEL_FLICKER_TEX):
		_tex_b = load(MANTEL_FLICKER_TEX) as Texture2D
	var tex: Texture2D = _tex_a
	if tex == null and cabin != null and "tex_by_item" in cabin:
		tex = cabin.tex_by_item.get("tithe_lantern", null)
	if tex == null and ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		tex = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	_warmth_stage = warmth_stage_for(cabin)
	if _tex_a != null:
		_tex_a = WARMTH.warm_texture(_tex_a, _warmth_stage)
	if _tex_b != null:
		_tex_b = WARMTH.warm_texture(_tex_b, _warmth_stage)
	if _tex_a != null:
		tex = _tex_a
	elif tex != null:
		tex = WARMTH.warm_texture(tex, _warmth_stage)
	if _lantern:
		_lantern.texture = tex
		_lantern.visible = owned
		_lantern.mouse_filter = Control.MOUSE_FILTER_STOP if owned else Control.MOUSE_FILTER_IGNORE
		## Lit = comes with you next delve. Dim = stays home on the mantel.
		var lit: bool = owned and SHELL.tithe_loadout_lit(_state())
		_lantern.modulate = Color.WHITE if lit else Color(0.42, 0.40, 0.38, 0.92)
		if _halo != null:
			## Halo only while it is packed for the next trip; a dim lantern stays dim.
			_halo.visible = owned and lit and _warmth_stage >= 2
			_halo.queue_redraw()
	if _label:
		_label.visible = false
	visible = true
	if owned and _tex_a != null and _tex_b != null:
		_start_flicker()
	else:
		_flicker_busy = false


func _start_flicker() -> void:
	if _flicker_busy:
		return
	_flicker_busy = true
	_tick_flicker()


func _tick_flicker() -> void:
	if not _flicker_busy or _lantern == null or not is_instance_valid(_lantern) or not _lantern.visible:
		_flicker_busy = false
		return
	_flicker_on = not _flicker_on
	_lantern.texture = _tex_b if _flicker_on and _tex_b != null else _tex_a
	## Headless selftests call refresh() before the mantel is in the SceneTree.
	if not is_inside_tree():
		_flicker_busy = false
		return
	var tree := get_tree()
	if tree == null:
		_flicker_busy = false
		return
	var t := tree.create_timer(FLICKER_S, true, true, true)
	t.timeout.connect(_tick_flicker, CONNECT_ONE_SHOT)


func lantern_hit() -> Control:
	## Prefer the large lantern rect for the Nib arrow; fall back to the shelf.
	if _lantern != null and is_instance_valid(_lantern) and _lantern.visible:
		return _lantern
	return self


func lantern_native_size() -> float:
	return LANTERN_NATIVE


func peg_icon_native_size() -> float:
	return PEG_ICON_NATIVE


func is_larger_than_peg_icons() -> bool:
	return LANTERN_NATIVE > PEG_ICON_NATIVE * 2.0


func lantern_visible_now() -> bool:
	return _lantern != null and is_instance_valid(_lantern) and _lantern.visible


func _on_lantern_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if not SHELL.tithe_lantern_owned(_state()):
		return
	var state: Dictionary = _state()
	SHELL.set_tithe_loadout_lit(state, not SHELL.tithe_loadout_lit(state))
	refresh()
	mantel_activated.emit()
	accept_event()


func _on_lantern_hover() -> void:
	if cabin == null or not cabin.has_method("show_hover_tag"):
		return
	if not SHELL.tithe_lantern_owned(_state()):
		return
	var lit: bool = SHELL.tithe_loadout_lit(_state())
	var key := "cabin.tithe.mantel.on" if lit else "cabin.tithe.mantel.off"
	var fallback := (
		"Lit for the next trip. Break it in a fight for 3 Defeats — or carry it unlit from Verdant Hollow to the Shadow Abyss to open Grandpa's Bellyvault."
		if lit else
		"Dim on the mantel. Click to take it: break for 3 Defeats in a fight, or carry it unlit from Verdant Hollow to the Shadow Abyss to open Grandpa's Bellyvault."
	)
	cabin.show_hover_tag(key, lantern_hit(), {}, fallback)


func _on_lantern_unhover() -> void:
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


## Slice 8: 1/5 before any unlit carry, up to 5/5 once it has been carried unlit
## through all five bellies in one outing (cabin `lantern_best`, the Brag-o-Meter count).
static func warmth_stage_for(host) -> int:
	if host == null or not ("lantern_best" in host):
		return 1
	return WARMTH.clamp_stage(int(host.lantern_best))


func warmth_stage() -> int:
	return _warmth_stage


func _draw_halo() -> void:
	if _halo == null or not _halo.visible:
		return
	var col: Color = WARMTH.halo_color(_warmth_stage)
	var c := Vector2(_halo.size.x * 0.5, _halo.size.y * 0.52)
	var strength: float = float(_warmth_stage - 1) / 4.0
	for i in 3:
		var rr: float = _halo.size.x * (0.30 + 0.08 * float(i))
		_halo.draw_circle(c, rr, Color(col.r, col.g, col.b, (0.16 - 0.04 * float(i)) * (0.5 + strength)))
