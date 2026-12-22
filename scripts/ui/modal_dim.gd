extends Node
## Dim background HUD / signs whenever any visible `key_modal` pop-up is open.
##
## Source of truth for "a real modal is up": group `key_modal` (PR #862).
## Background chrome opts into group `modal_dim_bg` (goal box, Will strip, rest-room
## signs, BuildStamp, Endless plaque, Feedback chip, and the like).
##
## Why modulate instead of only a CanvasLayer scrim: the playtest goal box lives on
## CanvasLayer 220, above every default-canvas modal (settings z 120, welcome z 135,
## commitment z 140, parchment cards z 300). A scrim on a lower CanvasLayer cannot
## darken layers above it — those roots must have their `modulate` dropped. While
## dimmed, mouse on those roots is also ignored so clicks fall through to the modal.
##
## The active modal is never in `modal_dim_bg` and is never modulated by this node.

const MODAL_GROUP := "key_modal"
const DIM_GROUP := "modal_dim_bg"
## Clear drop into the background without vanishing (Nathan: ~0.25–0.32).
const DIM_ALPHA := 0.28
## Known Main children / layers that must dim even if a site forgot the group.
const KNOWN_NAMES := [
	"playtest_goal_icon",
	"WillStrip",
	"EndlessHud",
	"BuildStamp",
	"RopeExit",
	"playtest_fab",
	"playtest_voice",
]

var host: Node = null
var _dimming: bool = false
var _saved_modulate: Dictionary = {} ## instance_id -> Color
var _saved_mouse: Dictionary = {} ## instance_id -> int (Control.MouseFilter)
var _saved_layer_visible: Dictionary = {} ## CanvasLayer instance_id -> kept; unused, reserved


func setup(p_host: Node) -> void:
	host = p_host
	name = "ModalDim"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func is_dimming() -> bool:
	return _dimming


## True when any visible Control in group `key_modal` is on screen.
static func any_modal_open(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for n in tree.get_nodes_in_group(MODAL_GROUP):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


func _process(_delta: float) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var want: bool = any_modal_open(host.get_tree())
	if want == _dimming:
		if want:
			## Modal still open: pick up HUD that appeared after we first dimmed
			## (Will strip created mid-modal, goal icon shown, etc.).
			_apply_to_new_targets()
		return
	if want:
		_begin_dim()
	else:
		_end_dim()


func _begin_dim() -> void:
	_dimming = true
	_saved_modulate.clear()
	_saved_mouse.clear()
	_saved_layer_visible.clear()
	for ci in _collect_targets():
		_dim_one(ci)


func _apply_to_new_targets() -> void:
	for ci in _collect_targets():
		var id: int = ci.get_instance_id()
		if _saved_modulate.has(id):
			continue
		_dim_one(ci)


func _end_dim() -> void:
	_dimming = false
	for id in _saved_modulate.keys():
		var obj: Object = instance_from_id(int(id))
		if obj == null or not is_instance_valid(obj):
			continue
		if obj is CanvasItem:
			(obj as CanvasItem).modulate = _saved_modulate[id]
		if obj is Control and _saved_mouse.has(id):
			(obj as Control).mouse_filter = int(_saved_mouse[id])
	_saved_modulate.clear()
	_saved_mouse.clear()
	_saved_layer_visible.clear()


func _dim_one(ci: CanvasItem) -> void:
	if ci == null or not is_instance_valid(ci):
		return
	if _is_under_open_modal(ci):
		return
	var id: int = ci.get_instance_id()
	if _saved_modulate.has(id):
		return
	_saved_modulate[id] = ci.modulate
	var m: Color = ci.modulate
	ci.modulate = Color(m.r, m.g, m.b, DIM_ALPHA)
	if ci is Control:
		var ctl := ci as Control
		_saved_mouse[id] = ctl.mouse_filter
		ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _collect_targets() -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	var tree: SceneTree = host.get_tree()
	for n in tree.get_nodes_in_group(DIM_GROUP):
		_add_target(n, out, seen)
	## Named fallbacks under Main (and one level of CanvasLayer children).
	for nm in KNOWN_NAMES:
		var n: Node = host.get_node_or_null(nm)
		if n == null:
			n = host.find_child(nm, true, false)
		_add_target(n, out, seen)
	## BuildStamp is a CanvasLayer — dim its label child.
	var stamp: Node = host.get_node_or_null("BuildStamp")
	if stamp is CanvasLayer:
		for c in stamp.get_children():
			_add_target(c, out, seen)
	## EndlessHud is a CanvasLayer — dim its Root control.
	var eh: Node = host.get_node_or_null("EndlessHud")
	if eh is CanvasLayer:
		var root_ctl: Node = eh.get_node_or_null("Root")
		_add_target(root_ctl, out, seen)
	## Playtest goal lives under PlaytestGoalLayer.
	var gl: Node = host.get_node_or_null("PlaytestGoalLayer")
	if gl is CanvasLayer:
		for c in gl.get_children():
			_add_target(c, out, seen)
	return out


func _add_target(n: Node, out: Array, seen: Dictionary) -> void:
	if n == null or not is_instance_valid(n):
		return
	if n is CanvasLayer:
		## CanvasLayer itself has no modulate; take Control children.
		for c in n.get_children():
			_add_target(c, out, seen)
		return
	if not (n is CanvasItem):
		return
	var ci := n as CanvasItem
	var id: int = ci.get_instance_id()
	if seen.has(id):
		return
	## Never dim a modal (or anything inside one).
	if _is_under_open_modal(ci):
		return
	seen[id] = true
	out.append(ci)


func _is_under_open_modal(n: Node) -> bool:
	var cur: Node = n
	while cur != null:
		if cur is CanvasItem and (cur as CanvasItem).is_in_group(MODAL_GROUP):
			return (cur as CanvasItem).is_visible_in_tree()
		cur = cur.get_parent()
	return false
