extends RefCounted
## Finds everything on screen the player could click right now, on any screen of the game.
## A thing counts when it is a live button, a text box, or a control that shows the
## pointing-hand cursor and listens for clicks, and a click on it would really reach it
## (nothing is covering it). New screens therefore work by keyboard with no extra code.
##
## When a full-screen blocking overlay is open (Nathan welcome, commitment picker, pause,
## settings, choice pop-up, and the like), only controls under that topmost overlay get
## keys — nothing behind the dimmer, and nothing inside a nested SubViewport whose
## buttons are not actually on the main canvas.
##
## Optional metas a control may carry:
##   key_skip   true   never give it a key
##   key_minor  true   reachable with Tab, but gets no letter (many small things)
##   key_give   true   give it a key even without the pointing-hand cursor
##   key_is     "ESC"  the screen already has a key for this; show that one
##   key_space  true   Space clicks it (a whole-screen "click to go on")
##   key_direct true   its key works at once, without showing the labels first
##   key_confirm true  a loot choice: the first press picks it out, the same key again
##                     (or Enter) takes it
##   key_not_modal true  large STOP overlay that is NOT a dialog (tutorial click
##                       shields / spotlight strips / rail veils). Fight-board
##                       keys and open-play badges stay live underneath.

## Larger than this share of the screen is a backdrop, not a button.
const BACKDROP := 0.45
const SPOTS := [Vector2(0.5, 0.5), Vector2(0.5, 0.25), Vector2(0.5, 0.8), Vector2(0.2, 0.5), Vector2(0.8, 0.5), Vector2(0.12, 0.12), Vector2(0.88, 0.88)]

var hits: Array = []
var found: Array = []
var _n: int = 0
var _screen: Rect2


func run(root: Node, screen: Rect2, skip: Node = null) -> Array:
	hits.clear()
	found.clear()
	_n = 0
	_screen = screen
	_walk(root, 0, screen, 1.0, false, skip)
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.layer < b.layer if a.layer != b.layer else a.n < b.n)
	## Topmost opaque modal / dimmer owns the keyboard: ignore everything behind it.
	var block: Control = blocking_root()
	if block != null:
		var scoped: Array = []
		for c in found:
			if is_instance_valid(c) and (c == block or block.is_ancestor_of(c)):
				scoped.append(c)
		found = scoped
	var out: Array = []
	for c in found:
		## A clickable box that holds real buttons is not itself the choice.
		if not (c is BaseButton) and found.any(func(o: Control) -> bool: return o is BaseButton and c.is_ancestor_of(o)):
			continue
		var at: Vector2 = reach(c)
		if at.is_finite():
			out.append({"node": c, "at": at, "minor": bool(c.get_meta("key_minor", false))})
	out.sort_custom(_reading_order)
	return out


func _walk(n: Node, layer: int, clip: Rect2, alpha: float, inside: bool, skip: Node) -> void:
	if n == skip:
		return
	## Nested viewports (SubViewport title previews, extra Windows) are not the main
	## canvas — walking them painted key badges on empty black space beside modals.
	if n is Viewport and n != n.get_tree().root:
		return
	if n is CanvasLayer:
		if not (n as CanvasLayer).visible:
			return
		layer = (n as CanvasLayer).layer
	elif n is CanvasItem:
		var ci := n as CanvasItem
		if not ci.visible:
			return
		alpha *= ci.modulate.a
		if ci is Control:
			var c := ci as Control
			_n += 1
			if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				hits.append({"c": c, "layer": layer, "n": _n, "clip": clip, "inv": c.get_global_transform_with_canvas().affine_inverse()})
				if (not inside or c is BaseButton) and alpha * c.self_modulate.a > 0.08 and _clickable(c):
					found.append(c)
					inside = true
			elif c.get_meta("key_skip", false):
				inside = true
			if c.clip_contents:
				clip = clip.intersection(rect_of(c))
	for k in n.get_children():
		_walk(k, layer, clip, alpha, inside, skip)


func _clickable(c: Control) -> bool:
	if bool(c.get_meta("key_skip", false)) or not c.can_process():
		return false
	var r := rect_of(c)
	if r.size.x < 6.0 or r.size.y < 6.0 or r.get_area() > _screen.get_area() * BACKDROP:
		return false
	## Off-screen or clipped-to-nothing: never a key target.
	if not _screen.intersects(r):
		return false
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is LineEdit:
		return (c as LineEdit).editable
	if c is TextEdit:
		return (c as TextEdit).editable
	if bool(c.get_meta("key_give", false)):
		return true
	if c.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND:
		return false
	return not c.gui_input.get_connections().is_empty() or c.has_method("_gui_input")


## Topmost real modal / blocking screen, or null when play is open.
## A large MOUSE_FILTER_STOP panel alone is not enough: tutorial click-shields
## and spotlight strips cover most of the board without being a dialog. The
## candidate (or an ancestor veil's modal parent) must own interactive controls
## — otherwise fight-board keys stay live (B10.2 Sai badges, B06 Spin, …).
## Never returns tree.current_scene (Main): the loaded scene root is the base
## play surface, not an overlay — even though Main is a full-screen STOP Control
## that contains the fight buttons.
func blocking_root() -> Control:
	for i in range(hits.size() - 1, -1, -1):
		var c: Control = hits[i].c
		if not is_instance_valid(c):
			continue
		if c.mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		if _is_base_scene_root(c):
			continue
		var r := rect_of(c)
		if r.get_area() <= _screen.get_area() * BACKDROP:
			continue
		var owner: Control = _modal_owner(c)
		if owner != null and not _is_base_scene_root(owner):
			return owner
	return null


## Climb from a large STOP hit to the modal that should own the keyboard.
## Skips tutorial click-shields. Prefer the outermost STOP ancestor that still
## covers the backdrop and holds buttons (so a Veil child does not steal scope
## from its parent that has Skip / Next / Close).
## Stops before tree.current_scene so a child Veil never promotes Main into a
## false modal during normal combat / tutorial fights.
func _modal_owner(c: Control) -> Control:
	var best: Control = null
	var n: Node = c
	while n is Control:
		var ctl := n as Control
		## Base scene root (Main) is never a modal — stop climbing here.
		if _is_base_scene_root(ctl):
			break
		if ctl.mouse_filter == Control.MOUSE_FILTER_STOP:
			if _is_non_modal_shield(ctl):
				## Tutorial / rail shields never own the keyboard — and they
				## must not promote a TutorialGuide ancestor either.
				return null
			var r := rect_of(ctl)
			if r.get_area() > _screen.get_area() * BACKDROP and _owns_modal_controls(ctl):
				best = ctl
		n = n.get_parent()
	return best


## True for the loaded scene root (Main) — the base play surface, not an overlay.
func _is_base_scene_root(c: Control) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	var tree: SceneTree = c.get_tree()
	if tree == null:
		return false
	return c == tree.current_scene


## Tutorial click-blockers, spotlight strips, rail veils: big STOP, no dialog.
func _is_non_modal_shield(c: Control) -> bool:
	if bool(c.get_meta("key_not_modal", false)):
		return true
	## Defensive: unmarked ColorRect strips under TutorialGuide (legacy trees).
	if c is ColorRect and not _owns_modal_controls(c):
		var n: Node = c.get_parent()
		while n != null:
			var scr: Script = n.get_script() as Script
			if scr != null and str(scr.resource_path).ends_with("tutorial_guide.gd"):
				return true
			n = n.get_parent()
	return false


## True when this control is (or contains) something a modal would number.
func _owns_modal_controls(c: Control) -> bool:
	if bool(c.get_meta("key_space", false)) or bool(c.get_meta("key_give", false)):
		return true
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is LineEdit:
		return (c as LineEdit).editable
	if c is TextEdit:
		return (c as TextEdit).editable
	return _has_keyable_descendant(c)


func _has_keyable_descendant(n: Node) -> bool:
	for k in n.get_children():
		if k is Control:
			var child := k as Control
			if not child.visible:
				continue
			if child is BaseButton and not (child as BaseButton).disabled:
				return true
			if child is LineEdit and (child as LineEdit).editable:
				return true
			if child is TextEdit and (child as TextEdit).editable:
				return true
			if bool(child.get_meta("key_give", false)) or bool(child.get_meta("key_space", false)):
				return true
			if child.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
				var area: float = rect_of(child).get_area()
				if area > 0.0 and area <= _screen.get_area() * BACKDROP:
					if not child.gui_input.get_connections().is_empty() or child.has_method("_gui_input"):
						return true
		if _has_keyable_descendant(k):
			return true
	return false


## A point on `c` where a click would land on it, or INF when something covers it.
func reach(c: Control) -> Vector2:
	var xf := c.get_global_transform_with_canvas()
	for s in SPOTS:
		var p: Vector2 = xf * (c.size * s)
		if _screen.has_point(p) and _lands_on(top_at(p), c):
			return p
	return Vector2.INF


func _lands_on(top: Control, c: Control) -> bool:
	var n: Node = top
	while n is Control:
		if n == c:
			return true
		if (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			return false
		n = n.get_parent()
	return false


## The control a click at `p` would reach first.
func top_at(p: Vector2) -> Control:
	for i in range(hits.size() - 1, -1, -1):
		var h: Dictionary = hits[i]
		if not (h.clip as Rect2).has_point(p):
			continue
		var c: Control = h.c
		if not is_instance_valid(c):
			continue
		var l: Vector2 = h.inv * p
		if not Rect2(Vector2.ZERO, c.size).has_point(l):
			continue
		if c.has_method("_has_point") and not c._has_point(l):
			continue
		return c
	return null


static func rect_of(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)


## Top to bottom in rough rows, then left to right.
static func _reading_order(a: Dictionary, b: Dictionary) -> bool:
	var ra := int(a.at.y / 56.0)
	var rb := int(b.at.y / 56.0)
	return a.at.x < b.at.x if ra == rb else ra < rb
