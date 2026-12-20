extends RefCounted
## One way to change screens, and one way for a pop-up to open and close.
##
## Every fade to black uses the same colour, curve and length (SECONDS), whether it is
## leaving a dungeon, walking through the hall door, going into the cabin or through a
## portal. Every pop-up opens with the same small grow-and-fade and closes with the same
## small shrink-and-fade. With reduce motion on, pop-ups only fade (no size change).
## Tweens keep running while the game is paused, so menus over a paused game animate.

const JUICE_UI := preload("res://scripts/fx/juice_ui.gd")

## The one fade length, both to black and back.
const SECONDS := 0.35
## The one fade colour (warm near-black).
const COLOR := Color("0B0706")

const POP_OPEN_S := 0.16
const POP_CLOSE_S := 0.12
const POP_FROM_SCALE := 0.94


## Fade a full-screen wipe to black (to_black true) or back to clear. The caller hides
## the wipe after a fade back. Returns the tween to await, or null if nothing to do.
static func tween_wipe(host: Node, wipe: CanvasItem, to_black: bool) -> Tween:
	if host == null or wipe == null or not is_instance_valid(wipe):
		return null
	wipe.visible = true
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(wipe, "modulate:a", 1.0 if to_black else 0.0, SECONDS)
	return tw


## Open a pop-up. `root` is what shows and hides (often a full-screen holder with a dim
## behind the card); it fades in. `card` is the panel itself; it grows from slightly
## small, from its centre. Pass the same node twice for a pop-up with no dim.
static func pop_open(host: Node, root: CanvasItem, card: Control = null) -> Tween:
	if host == null or root == null or not is_instance_valid(root):
		return null
	_kill_pop(root, card)
	root.visible = true
	root.modulate.a = 0.0
	var still: bool = JUICE_UI.reduce_motion_enabled(host)
	var grow: bool = card != null and is_instance_valid(card) and not still
	if grow:
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2.ONE * POP_FROM_SCALE
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, POP_OPEN_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if grow:
		tw.tween_property(card, "scale", Vector2.ONE, POP_OPEN_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	root.set_meta("pop_tw", tw)
	return tw


## Close a pop-up: the card shrinks a little and everything fades out, then `root` hides
## and both are reset so the next open starts clean. `then` runs once it is hidden.
static func pop_close(host: Node, root: CanvasItem, card: Control = null, then: Callable = Callable()) -> Tween:
	if host == null or root == null or not is_instance_valid(root) or not root.is_inside_tree():
		if root != null and is_instance_valid(root):
			_kill_pop(root, card)
			root.visible = false
		if then.is_valid():
			then.call()
		return null
	_kill_pop(root, card)
	var still: bool = JUICE_UI.reduce_motion_enabled(host)
	var shrink: bool = card != null and is_instance_valid(card) and not still
	if shrink:
		card.pivot_offset = card.size * 0.5
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 0.0, POP_CLOSE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if shrink:
		tw.tween_property(card, "scale", Vector2.ONE * POP_FROM_SCALE, POP_CLOSE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.remove_meta("pop_tw")
			root.visible = false
			root.modulate.a = 1.0
		if card != null and is_instance_valid(card):
			card.scale = Vector2.ONE
		if then.is_valid():
			then.call()
	)
	root.set_meta("pop_tw", tw)
	return tw


static func _kill_pop(root: CanvasItem, card: Control) -> void:
	if root.has_meta("pop_tw"):
		var old: Variant = root.get_meta("pop_tw")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		root.remove_meta("pop_tw")
	root.modulate.a = 1.0
	if card != null and is_instance_valid(card):
		card.scale = Vector2.ONE
