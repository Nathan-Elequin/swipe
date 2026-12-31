extends Node
## "Copy my hand" in fights: a corner tag (stacked over Feedback) and Ctrl+C (Cmd+C on a
## Mac) put the monsters on the wheel and the items in hand on the clipboard as text, for
## asking a friend "what would you do here?". The words come from scripts/hand_text.gd.
## Shows only while a fight is on screen, never in the tutorial.
## F5 / playtest chrome also shows "Copy debug log" stacked above that tag
## (same right edge) so it never covers the item hotbar.

signal copied(text: String)
signal debug_copied(text: String)

const HAND_TEXT := preload("res://scripts/hand_text.gd")
const DEBUG_DUMP := preload("res://scripts/debug_dump.gd")
const POSTCARD := preload("res://scripts/ui/postcard_card.gd")
const COPY := preload("res://scripts/player_copy.gd")
const COPIED_MS := 1500

var main
var button: Button
var debug_button: Button
var _want: bool = false
var _debug_want: bool = false
var _slot: int = -1
var _copied_until: int = 0
var _debug_copied_until: int = 0


## `p_button` is made by main.gd (its pill look) with copy_now as its press.
## `p_debug` is F5/playtest-only; pass null in release.
func setup(p_main, p_button: Button, p_debug: Button = null) -> void:
	main = p_main
	button = p_button
	debug_button = p_debug
	name = "CopyHand"
	process_mode = Node.PROCESS_MODE_ALWAYS
	button.name = "CopyHandTag"
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.z_index = 120
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.visible = false
	button.text = COPY.text("hand.copy.button", "Copy my hand")
	if debug_button != null:
		debug_button.name = "CopyDebugLogTag"
		debug_button.process_mode = Node.PROCESS_MODE_ALWAYS
		debug_button.z_index = 120
		debug_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		debug_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		debug_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
		debug_button.visible = false
		debug_button.text = "Copy debug log"
		if not debug_button.pressed.is_connected(copy_debug_now):
			debug_button.pressed.connect(copy_debug_now)


## True while a fight is on screen and nothing covers it.
func wanted() -> bool:
	if main == null or main.in_tutorial or main.key_play == null:
		return false
	return main.key_play.fight.on_board()


## The fight on screen, gathered for HAND_TEXT.compose.
func gather() -> Dictionary:
	var mons: Array = []
	for i in main.wheel.size():
		var m = main.wheel[i]
		if typeof(m) != TYPE_DICTIONARY or str(m.get("card_id", "")) == "" or int(m.get("hp", 0)) <= 0:
			continue
		mons.append({
			"name": COPY.apply_names(str(m.get("name", m.get("card_id", "")))),
			"hp": int(m.get("hp", 0)),
			"atk": int(m.get("atk", 0)),
			"facing": i == int(main.facing_index),
		})
	var by_uid: Dictionary = {}
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY:
			by_uid[int(it.get("uid", -1))] = it
	var items: Array = []
	if main.hotbar_box != null:
		for c in main.hotbar_box.get_children():
			if not (c is Control) or c.is_queued_for_deletion() or c.has_meta("tossing"):
				continue
			var uid: int = int(c.get("uid")) if c.get("uid") != null else -1
			if uid < 0 or not by_uid.has(uid):
				continue
			var it: Dictionary = by_uid[uid]
			items.append({
				"name": COPY.apply_names(str(it.get("name", it.get("card_id", "")))),
				"kind": str(c.get("kind")) if c.get("kind") != null else "",
				"n": str(c.get("_shown")) if c.get("_shown") != null else "",
				"spent": bool(it.get("spent", false)),
				"hidden": bool(it.get("shrouded", false)),
			})
	return {"hp": int(main.hp), "moves": int(main.moves_left), "monsters": mons, "items": items}


func copy_now() -> void:
	if not wanted():
		return
	var text: String = HAND_TEXT.compose(gather())
	POSTCARD.put_on_clipboard(text)
	button.text = COPY.text("hand.copy.done", "Copied!")
	_copied_until = Time.get_ticks_msec() + COPIED_MS
	copied.emit(text)


func debug_wanted() -> bool:
	if main == null or not PlaytestFlag.chrome():
		return false
	if debug_button == null:
		return false
	var ph: String = str(main.phase)
	if ph == "fighting" or ph == "slaying" or ph == "ready" or ph == "spinning":
		return true
	if main.key_play != null and main.key_play.fight.on_board():
		return true
	return false


func copy_debug_now() -> void:
	if main == null or not PlaytestFlag.chrome():
		return
	var text: String = ""
	if main.has_method("debug_dump_text"):
		text = str(main.debug_dump_text())
	else:
		text = DEBUG_DUMP.compose({})
	POSTCARD.put_on_clipboard(text)
	if debug_button != null:
		debug_button.text = "Copied!"
		_debug_copied_until = Time.get_ticks_msec() + COPIED_MS
	debug_copied.emit(text)


func _process(_delta: float) -> void:
	if button == null:
		return
	var want: bool = wanted()
	## Only on a change, so anything else that hides the tag (the photo key) is left alone.
	if want != _want:
		_want = want
		button.visible = want
	var d_want: bool = debug_wanted()
	if debug_button != null and d_want != _debug_want:
		_debug_want = d_want
		debug_button.visible = d_want
	if _copied_until > 0 and Time.get_ticks_msec() >= _copied_until:
		_copied_until = 0
		button.text = COPY.text("hand.copy.button", "Copy my hand")
	if _debug_copied_until > 0 and Time.get_ticks_msec() >= _debug_copied_until:
		_debug_copied_until = 0
		if debug_button != null:
			debug_button.text = "Copy debug log"
	## Stack over Feedback when it is showing, like the cabin's corner tags.
	## Copy my hand sits above Feedback; Copy debug log sits in that same right
	## column, one or more rows above, until it clears the hotbar.
	var fab = main.get("playtest_fab")
	var slot: int = 1 if fab != null and (fab as Control).visible else 0
	## Re-layout when Feedback slot changes, or every frame while the debug tag
	## is up so a wide hotbar cannot keep covering it.
	var need_layout: bool = slot != _slot or (_debug_want and debug_button != null)
	if need_layout:
		_slot = slot
		button.offset_left = -200
		button.offset_right = -16
		button.offset_top = -64 - 56 * slot
		button.offset_bottom = -16 - 56 * slot
		if debug_button != null:
			debug_button.clip_text = true
			## Same column / width as Copy my hand — long label must not grow left into the hotbar.
			debug_button.offset_left = -200
			debug_button.offset_right = -16
			var debug_slot: int = slot + 1
			debug_button.offset_top = -64 - 56 * debug_slot
			debug_button.offset_bottom = -16 - 56 * debug_slot
			_lift_debug_clear_of_hotbar(debug_slot)


## Keep lifting Copy debug log up the right stack until its rect clears the hotbar
## (or we run out of vertical room above the Feedback / Copy my hand stack).
func _lift_debug_clear_of_hotbar(start_slot: int) -> void:
	if debug_button == null or main == null:
		return
	var hb: Control = null
	if main.get("hotbar_box") is Control and (main.hotbar_box as Control).is_visible_in_tree():
		hb = main.hotbar_box as Control
	elif main.get("hotbar_panel") is Control and (main.hotbar_panel as Control).is_visible_in_tree():
		hb = main.hotbar_panel as Control
	if hb == null:
		return
	var slot_n: int = start_slot
	for _i in 6:
		debug_button.offset_left = -200
		debug_button.offset_right = -16
		debug_button.offset_top = -64 - 56 * slot_n
		debug_button.offset_bottom = -16 - 56 * slot_n
		## Do not reset_size() — that collapses the offset-driven width.
		var dr: Rect2 = debug_button.get_global_rect()
		var hr: Rect2 = hb.get_global_rect().grow(-2.0)
		if dr.size.x < 4.0 or hr.size.x < 4.0 or not dr.intersects(hr):
			return
		slot_n += 1


func _input(event: InputEvent) -> void:
	if not _want or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.alt_pressed or not (k.ctrl_pressed or k.meta_pressed):
		return
	var code: int = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	if code != KEY_C:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit:
		return
	copy_now()
	get_viewport().set_input_as_handled()
