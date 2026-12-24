extends Control
## SPI-14 PR2: dedicated mantel spot for Grandpa's Lantern in the cabin entryway.
## Always present (empty shelf before unlock). When owned, shows a large placeholder
## lantern (>2× pegboard icon size) — Pixel owns the final asset.

signal mantel_activated

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const PX := KIT.PX
## Peg icons are 18×18 native. Mantel lantern must be more than twice that.
const PEG_ICON_NATIVE := 18.0
const LANTERN_NATIVE := 48.0
const SHELF_PAD_NATIVE := 4.0
const PLACEHOLDER_TEX := "res://assets/ui/cabin/tithe_lantern_mantel_placeholder.png"
const PLACEHOLDER_MARK := "PLACEHOLDER"

var cabin = null
var _shelf: Control = null
var _lantern: TextureRect = null
var _label: Label = null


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
	_label.text = PLACEHOLDER_MARK
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color("FFD84A"))
	_label.position = Vector2(SHELF_PAD_NATIVE * PX, (LANTERN_NATIVE + 3.0) * PX)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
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


func refresh() -> void:
	var owned: bool = SHELL.tithe_lantern_owned(_state())
	var tex: Texture2D = null
	if ResourceLoader.exists(PLACEHOLDER_TEX):
		tex = load(PLACEHOLDER_TEX) as Texture2D
	if tex == null and cabin != null and "tex_by_item" in cabin:
		tex = cabin.tex_by_item.get("tithe_lantern", null)
	if tex == null and ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		tex = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	if _lantern:
		_lantern.texture = tex
		_lantern.visible = owned
		_lantern.mouse_filter = Control.MOUSE_FILTER_STOP if owned else Control.MOUSE_FILTER_IGNORE
		## Lit = comes with you next delve. Dim = stays home on the mantel.
		var lit: bool = owned and SHELL.tithe_loadout_lit(_state())
		_lantern.modulate = Color.WHITE if lit else Color(0.42, 0.40, 0.38, 0.92)
	if _label:
		_label.visible = false
	visible = true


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
	var fallback := "Grandpa's Lantern is lit. Click to leave it home." if lit else "Grandpa's Lantern is dim. Click to take it with you."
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
