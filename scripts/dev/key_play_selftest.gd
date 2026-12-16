extends SceneTree
## Keyboard play (scripts/keys/): real key events in, real game changes out.
## Run: godot --headless --path . --script res://scripts/dev/key_play_selftest.gd
## Expect KEY_PLAY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SEVEN := ["helmet", "medallion", "arrow_head", "double_axe", "shield", "sai", "crossbow"]

var lib
var main: Node
var keys


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("KEY_PLAY_FAIL")
		quit(1)
		return
	main = lib.main
	keys = main.key_play
	if keys == null:
		print("FAIL the keyboard layer was never made")
		print("KEY_PLAY_FAIL")
		quit(1)
		return
	await _numbers_use_the_top_row()
	await _shift_uses_the_bottom_row()
	await _stray_key_shows_labels_and_does_nothing()
	await _space_takes_the_hit_but_not_at_once()
	await _loot_is_one_and_two()
	await _arrows_move_and_z_undoes()
	await _tab_reads_and_enter_uses()
	await _numbers_answer_a_question()
	await _numbers_pick_a_target()
	await _menu_by_labels()
	await _typing_is_left_alone()
	await _arrows_scroll_a_long_page()
	lib.summary("KEY_PLAY", 12)
	quit(1 if not lib.fails.is_empty() else 0)


func _has(card_id: String) -> bool:
	return lib.uid_of(card_id) >= 0


## The item on a numbered seat (0-4 top row, 5-9 bottom row), or "" when it is empty.
func _seat_card(i: int) -> String:
	var s: Array = keys.fight.seats()
	if i >= s.size() or s[i] == null:
		return ""
	for it in main.hotbar:
		if int(it.get("uid", -1)) == main._control_uid(s[i]):
			return str(it.get("card_id", ""))
	return ""


func _stage(items: Array) -> void:
	keys.put_away()
	await lib.stage(["golem", "wizard", "ogre"], "golem", items)
	lib.set_face(30, 1)
	for i in 10:
		await process_frame


func _send(code: int, down: bool, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.shift_pressed = shift
	Input.parse_input_event(e)
	for i in 2:
		await process_frame


func _key(code: int, shift := false) -> void:
	if shift:
		await _send(KEY_SHIFT, true)
	await _send(code, true, shift)
	await _send(code, false, shift)
	if shift:
		await _send(KEY_SHIFT, false)
	for i in 4:
		await process_frame
	await lib.settle()


func _numbers_use_the_top_row() -> void:
	await _stage(SEVEN)
	var want := _seat_card(2)
	var n: int = main.hotbar.size()
	await _key(KEY_3)
	if want == "" or _has(want):
		lib.fail("top row", "3 did not use the third item (%s)" % want)
	if main.hotbar.size() != n - 1:
		lib.fail("top row", "3 used %d items, not 1" % (n - main.hotbar.size()))


func _shift_uses_the_bottom_row() -> void:
	## Every seat full, with a helmet first on the bottom row.
	await _stage(["medallion", "arrow_head", "double_axe", "shield", "sai", "helmet", "crossbow"])
	var want := _seat_card(5)
	if want == "":
		lib.fail("shift", "nothing sits on the bottom row to test with")
		return
	var top := _seat_card(0)
	await _send(KEY_SHIFT, true)
	for i in 30:
		await process_frame
	if keys._row <= 0.0:
		lib.fail("shift", "holding Shift did not bring the bottom row forward")
	await _send(KEY_SHIFT, false)
	await _key(KEY_1, true)
	if _has(want):
		lib.fail("shift", "Shift+1 did not use the first bottom item (%s)" % want)
	if top != "" and not _has(top):
		lib.fail("shift", "Shift+1 used the top row")


func _stray_key_shows_labels_and_does_nothing() -> void:
	await _stage(SEVEN)
	var before: String = lib.snapshot()
	await _key(KEY_K)
	if not keys.showing():
		lib.fail("labels", "a key that does nothing showed no labels")
	if lib.snapshot() != before:
		lib.fail("labels", "a key that does nothing changed the fight")
	var have: Array = keys._targets.map(func(t: Dictionary) -> String: return str(t.key))
	for k in ["1", "5", "S1", "SPACE"]:
		if not have.has(k):
			lib.fail("labels", "no label for %s" % k)
	var seen := {}
	for k in have:
		if k != "" and seen.has(k):
			lib.fail("labels", "two things share the key %s" % k)
		seen[k] = true


func _space_takes_the_hit_but_not_at_once() -> void:
	await _stage(SEVEN)
	## As if the wheel had only just stopped.
	keys._space_node = main.btn_spin
	await _send(KEY_SPACE, true)
	await _send(KEY_SPACE, false)
	if str(main.phase) != "fighting" or main._walker_busy:
		lib.fail("space", "Space took the hit the moment the wheel stopped")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < keys.SPACE_SETTLE_MS + 100:
		await process_frame
	var hp: int = int(main.hp) + int(main.blk)
	await _key(KEY_SPACE)
	if int(main.hp) + int(main.blk) >= hp and str(main.phase) == "fighting":
		lib.fail("space", "Space did not take the hit")


func _loot_is_one_and_two() -> void:
	await _stage(SEVEN)
	var a: Dictionary = main.hotbar[0]
	var b: Dictionary = main.hotbar[1]
	main.delve_draft_ui.present("Loot", "", main._delve_draft_card(a), main._delve_draft_card(b), a, b)
	await process_frame
	var picks: Array = keys.fight.targets().filter(func(t: Dictionary) -> bool: return str(t.tag) == "pick")
	if picks.size() != 2 or str(picks[0].key) != "1" or str(picks[1].key) != "2":
		lib.fail("loot", "two items of loot have %d numbers" % picks.size())
	main.delve_draft_ui.visible = false
	await process_frame


func _arrows_move_and_z_undoes() -> void:
	await _stage(SEVEN)
	## The staged fight is outside an outing, where there are no Moves.
	main.in_delve = true
	main.moves_left = 3
	main._undo_arm()
	main._refresh()
	await process_frame
	var face: int = int(main.facing_index)
	var moves: int = int(main.moves_left)
	await _key(KEY_RIGHT)
	if int(main.facing_index) == face or int(main.moves_left) >= moves:
		lib.fail("move", "the right arrow did not Move")
	await _key(KEY_Z)
	if int(main.facing_index) != face or int(main.moves_left) != moves:
		lib.fail("undo", "Z did not undo the Move")
	main.in_delve = false


func _tab_reads_and_enter_uses() -> void:
	await _stage(SEVEN)
	var before: String = lib.snapshot()
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	if keys._cursor.is_empty():
		lib.fail("tab", "Tab did not point at anything")
		return
	if lib.snapshot() != before:
		lib.fail("tab", "reading with Tab changed the fight")
	var want := _seat_card(1)
	await _key(KEY_ENTER)
	if _has(want):
		lib.fail("tab", "Enter did not use the item Tab was on (%s)" % want)


## Waits out the short pause a new question gets.
func _pause() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 450:
		await process_frame


func _numbers_answer_a_question() -> void:
	await _stage(["net"])
	lib.set_face(30, 5)
	_send(KEY_1, true)
	var t0 := Time.get_ticks_msec()
	while keys.fight.question() != "mode" and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	await _send(KEY_1, false)
	if keys.fight.question() != "mode":
		lib.fail("question", "the net asked nothing")
		return
	await _send(KEY_2, true)
	await _send(KEY_2, false)
	if keys.fight.question() != "mode":
		lib.fail("question", "a number pressed too soon was taken as the answer")
	await _pause()
	await _key(KEY_2)
	if _has("net") or keys.fight.question() == "mode":
		lib.fail("question", "2 did not answer the net")


func _numbers_pick_a_target() -> void:
	await _stage(["crossbow"])
	_send(KEY_1, true)
	var t0 := Time.get_ticks_msec()
	while keys.fight.question() != "pending_mark" and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	await _send(KEY_1, false)
	if keys.fight.question() != "pending_mark":
		lib.fail("target", "the crossbow asked for no target")
		return
	await _pause()
	await _key(KEY_1)
	if keys.fight.question() == "pending_mark" or _has("crossbow"):
		lib.fail("target", "1 did not pick a monster")


func _menu_by_labels() -> void:
	await _stage(SEVEN)
	await _key(KEY_ESCAPE)
	await _pause()
	if main.settings_ui == null or not main.settings_ui.visible:
		lib.fail("menu", "Esc did not open the menu")
		return
	var before: String = lib.snapshot()
	await _key(KEY_K)
	await _pause()
	if keys._board or not keys.showing():
		lib.fail("menu", "the menu shows no labels of its own")
	var lettered: int = keys._targets.filter(func(t: Dictionary) -> bool: return t.key != "").size()
	if lettered < 3:
		lib.fail("menu", "only %d things in the menu have a key" % lettered)
	if lib.snapshot() != before:
		lib.fail("menu", "a key in the menu reached the fight behind it")
	await _key(KEY_ESCAPE)
	await _pause()
	if main.settings_ui.visible:
		lib.fail("menu", "Esc did not close the menu")


func _typing_is_left_alone() -> void:
	await _stage(SEVEN)
	var box := LineEdit.new()
	root.add_child(box)
	box.grab_focus()
	await process_frame
	var n: int = main.hotbar.size()
	await _key(KEY_1)
	if main.hotbar.size() != n:
		lib.fail("typing", "a number typed in a text box used an item")
	box.queue_free()
	await process_frame


func _arrows_scroll_a_long_page() -> void:
	await _stage(SEVEN)
	main._open_rules_card()
	main.rules_card.show_page("keywords")
	for i in 5:
		await process_frame
	var bar: VScrollBar = main.rules_card._scroll.get_v_scroll_bar()
	await _send(KEY_DOWN, true)
	await _send(KEY_DOWN, false)
	if bar.value <= 0.0:
		lib.fail("scroll", "Down did not scroll the keyword list")
	main.rules_card.close_card()
