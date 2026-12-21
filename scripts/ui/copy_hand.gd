extends Node
## "Copy my hand" in fights: a corner tag (stacked over Feedback) and Ctrl+C (Cmd+C on a
## Mac) put the monsters on the wheel and the items in hand on the clipboard as text, for
## asking a friend "what would you do here?". The words come from scripts/hand_text.gd.
## Shows only while a fight is on screen, never in the tutorial.

signal copied(text: String)

const HAND_TEXT := preload("res://scripts/hand_text.gd")
const POSTCARD := preload("res://scripts/ui/postcard_card.gd")
const COPY := preload("res://scripts/player_copy.gd")
const COPIED_MS := 1500

var main
var button: Button
var _want: bool = false
var _slot: int = -1
var _copied_until: int = 0


## `p_button` is made by main.gd (its pill look) with copy_now as its press.
func setup(p_main, p_button: Button) -> void:
	main = p_main
	button = p_button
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


func _process(_delta: float) -> void:
	if button == null:
		return
	var want: bool = wanted()
	## Only on a change, so anything else that hides the tag (the photo key) is left alone.
	if want != _want:
		_want = want
		button.visible = want
	if _copied_until > 0 and Time.get_ticks_msec() >= _copied_until:
		_copied_until = 0
		button.text = COPY.text("hand.copy.button", "Copy my hand")
	## Stack over Feedback when it is showing, like the cabin's corner tags.
	var fab = main.get("playtest_fab")
	var slot: int = 1 if fab != null and (fab as Control).visible else 0
	if slot != _slot:
		_slot = slot
		button.offset_left = -200
		button.offset_right = -16
		button.offset_top = -64 - 56 * slot
		button.offset_bottom = -16 - 56 * slot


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
