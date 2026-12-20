extends CanvasLayer
## Photo key (` backtick, the key left of 1): hides every button on screen, the keyboard labels and the build number,
## and stamps the game's name in the bottom-right corner, for clean pictures. The key again (or
## Esc) puts everything back exactly as it was. Nothing in the game changes while it is on;
## it only hides things. scripts/keys/key_play.gd hands the key here.

const LOGO_PATH := "res://assets/dungeon/title/logo.png"
const COPY := preload("res://scripts/player_copy.gd")
const KEY := KEY_QUOTELEFT
## Layers hidden as a whole (keyboard labels, build number).
const HIDE_LAYERS := ["KeyPlay", "BuildStamp"]

var on: bool = false
var _hidden: Array = [] ## weakrefs of what this hid, put back on the way out
var _stamp: Control


func _init() -> void:
	name = "PhotoMode"
	layer = 240
	process_mode = Node.PROCESS_MODE_ALWAYS


## What to hide under `root`: every visible button, and the named layers.
static func targets(root: Node) -> Array:
	var out: Array = []
	if root == null:
		return out
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasLayer:
			if not (n as CanvasLayer).visible:
				continue
			if str(n.name) in HIDE_LAYERS:
				out.append(n)
				continue
		if n is BaseButton:
			if (n as CanvasItem).is_visible_in_tree():
				out.append(n)
			continue
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		for c in n.get_children():
			stack.append(c)
	return out


func toggle() -> void:
	if on:
		leave()
	else:
		enter()


func enter() -> void:
	if on:
		return
	on = true
	_hidden.clear()
	for n in targets(get_tree().root):
		if n == self:
			continue
		n.visible = false
		_hidden.append(weakref(n))
	_show_stamp(true)


func leave() -> void:
	if not on:
		return
	on = false
	for w in _hidden:
		var n = w.get_ref()
		if n != null and is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	_show_stamp(false)


func _show_stamp(on_screen: bool) -> void:
	if _stamp == null:
		_stamp = _build_stamp()
		add_child(_stamp)
	_stamp.visible = on_screen


func _build_stamp() -> Control:
	var box := Control.new()
	box.name = "PhotoStamp"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -300.0
	box.offset_top = -86.0
	box.offset_right = -18.0
	box.offset_bottom = -18.0
	box.modulate = Color(1, 1, 1, 0.9)
	if ResourceLoader.exists(LOGO_PATH):
		var logo := TextureRect.new()
		logo.texture = load(LOGO_PATH)
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(logo)
	else:
		var l := Label.new()
		l.text = COPY.text("photo.stamp", "Spinheritance")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.add_theme_font_size_override("font_size", 32)
		l.add_theme_color_override("font_color", Color("e8c36a"))
		l.add_theme_color_override("font_outline_color", Color("100e0c"))
		l.add_theme_constant_override("outline_size", 6)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(l)
	return box


## Esc leaves photo mode too, so nobody is stuck without buttons.
func _input(event: InputEvent) -> void:
	if on and event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("ui_cancel"):
		leave()
		get_viewport().set_input_as_handled()
