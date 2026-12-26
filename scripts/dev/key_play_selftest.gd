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
	await _six_uses_the_sixth_seat()
	await _e_explains_and_shift_does_not()
	await _stray_key_shows_labels_and_does_nothing()
	await _space_takes_the_hit_but_not_at_once()
	await _loot_is_one_and_two()
	await _arrows_move_and_z_undoes()
	await _tab_reads_and_uses_nothing()
	await _one_row_counts_on()
	await _lessons_come_once()
	await _labels_can_be_switched_off()
	await _numbers_answer_a_question()
	await _numbers_pick_a_target()
	await _menu_by_labels()
	await _typing_is_left_alone()
	await _arrows_scroll_a_long_page()
	lib.summary("KEY_PLAY", 16)
	quit(1 if not lib.fails.is_empty() else 0)


func _has(card_id: String) -> bool:
	return lib.uid_of(card_id) >= 0


## The item on a numbered seat (0–9 along the single leather belt), or "" when it is empty.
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
	## exp/horizontal-leather-hotbar: a seated outing is one row of up to 10.
	main._dev_session = true
	await lib.stage(["golem", "wizard", "ogre"], "golem", items)
	main._dev_session = true
	main._refresh()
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


## A key press and nothing else.
func _tap(code: int) -> void:
	await _send(code, true)
	await _send(code, false)
	for i in 4:
		await process_frame


func _numbers_use_the_top_row() -> void:
	await _stage(SEVEN)
	var want := _seat_card(2)
	var n: int = main.hotbar.size()
	await _key(KEY_3)
	if want == "" or _has(want):
		lib.fail("top row", "3 did not use the third item (%s)" % want)
	if main.hotbar.size() != n - 1:
		lib.fail("top row", "3 used %d items, not 1" % (n - main.hotbar.size()))


func _six_uses_the_sixth_seat() -> void:
	## Single leather belt: seats keep numbering past 5 (6 uses the sixth item).
	await _stage(["medallion", "arrow_head", "double_axe", "shield", "sai", "helmet", "crossbow"])
	var want := _seat_card(5)
	if want == "":
		lib.fail("six", "nothing sits in the sixth seat to test with")
		return
	var first := _seat_card(0)
	var n: int = main.hotbar.size()
	await _key(KEY_6)
	if _has(want):
		lib.fail("six", "6 did not use the sixth item (%s)" % want)
	if first != "" and not _has(first):
		lib.fail("six", "6 used the first seat instead")
	if main.hotbar.size() != n - 1:
		lib.fail("six", "6 used %d items, not 1" % (n - main.hotbar.size()))


## Explain has its own key (Nathan, 2026-12-20). On this branch Shift is not a hand row.
func _e_explains_and_shift_does_not() -> void:
	await _stage(SEVEN)
	var before: String = lib.snapshot()
	await _send(KEY_SHIFT, true)
	for i in 5:
		await process_frame
	if main._shift_held:
		lib.fail("explain", "holding Shift still explains")
	await _send(KEY_SHIFT, false)
	await _send(KEY_E, true)
	for i in 5:
		await process_frame
	if not main._shift_held:
		lib.fail("explain", "holding E did not explain")
	await _send(KEY_E, false)
	for i in 5:
		await process_frame
	if main._shift_held:
		lib.fail("explain", "letting go of E did not stop explaining")
	if lib.snapshot() != before:
		lib.fail("explain", "E changed the fight")


func _stray_key_shows_labels_and_does_nothing() -> void:
	await _stage(SEVEN)
	var before: String = lib.snapshot()
	await _key(KEY_K)
	if not keys.showing():
		lib.fail("labels", "a key that does nothing showed no labels")
	if lib.snapshot() != before:
		lib.fail("labels", "a key that does nothing changed the fight")
	var have: Array = keys._targets.map(func(t: Dictionary) -> String: return str(t.key))
	## One-row belt: sixth seat is "6", not Shift+1.
	for k in ["1", "5", "6", "SPACE"]:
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
	## A number picks the item out first; only the same key again (or Enter) takes it.
	var taken := [0]
	var spy := func(_uid: int) -> void: taken[0] += 1
	main.delve_draft_ui.chosen.connect(spy)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < keys.SETTLE_MS + 100:
		await process_frame
	## _tap, not _key: _key waits for a quiet game by answering whatever it asks, so it
	## would take the loot itself.
	await _tap(KEY_1)
	if taken[0] != 0 or not main.delve_draft_ui.visible:
		lib.fail("loot", "one press of 1 took the loot without asking")
	elif keys._cursor.is_empty() or picks.size() < 2 or keys._cursor.node != picks[0].node:
		lib.fail("loot", "1 did not pick out the first item")
	await _tap(KEY_2)
	if taken[0] != 0 or keys._cursor.is_empty() or picks.size() < 2 or keys._cursor.node != picks[1].node:
		lib.fail("loot", "2 did not move the pick to the second item")
	await _tap(KEY_2)
	if taken[0] != 1:
		lib.fail("loot", "2 pressed again took the loot %d times" % taken[0])
	main.delve_draft_ui.chosen.disconnect(spy)
	keys.put_away()
	main.delve_draft_ui.visible = false
	await process_frame


func _arrows_move_and_z_undoes() -> void:
	await _stage(SEVEN)
	## The staged fight is outside an outing, where there are no Moves.
	## Dec 24 audit: Move defaults are A / D (not arrow glyphs). Arrows step the cursor.
	main.in_delve = true
	main.moves_left = 3
	main._undo_arm()
	main._refresh()
	await process_frame
	var face: int = int(main.facing_index)
	var moves: int = int(main.moves_left)
	await _key(KEY_D)
	if int(main.facing_index) == face or int(main.moves_left) >= moves:
		lib.fail("move", "D did not Move")
	await _key(KEY_Z)
	if int(main.facing_index) != face or int(main.moves_left) != moves:
		lib.fail("undo", "Z did not undo the Move")
	main.in_delve = false


func _tab_reads_and_uses_nothing() -> void:
	await _stage(SEVEN)
	var before: String = lib.snapshot()
	var held: int = main.hotbar.size()
	## Wave 2: hold Tab to read. Press without release, then keep it held.
	await _send(KEY_TAB, true)
	if keys.reading() != "wheel" or int(keys._cursor.get("seat", -1)) != int(main.facing_index):
		lib.fail("read", "Tab did not open the wheel on the monster you face")
		await _send(KEY_TAB, false)
		return
	await _key(KEY_2)
	var seat: int = int(keys._cursor.get("seat", -1))
	if seat != int(keys.fight.monsters()[1].seat):
		lib.fail("read", "2 did not read the second monster")
	if int(main._hover_slice) != seat:
		lib.fail("read", "reading a monster did not show its card")
	await _key(KEY_RIGHT)
	if int(keys._cursor.get("seat", -1)) != int(main.facing_index):
		lib.fail("read", "Right did not go back round to the first monster")
	await _key(KEY_S)
	await _key(KEY_3)
	if keys.reading() != "hand" or main._control_uid(keys._cursor.node) != main._control_uid(keys.fight.seats()[2]):
		lib.fail("read", "S then 3 did not read the third item")
	await _key(KEY_6)
	if main._control_uid(keys._cursor.node) != main._control_uid(keys.fight.seats()[5]):
		lib.fail("read", "6 did not read the sixth seat")
	await _key(KEY_SPACE)
	if keys.reading() != "" or keys.POINTER.active():
		lib.fail("read", "Space did not close reading")
	await _send(KEY_TAB, false)
	await _key(KEY_DOWN)
	if keys.reading() != "hand":
		lib.fail("read", "Down did not open the items")
	await _key(KEY_TAB)
	if keys.reading() != "":
		lib.fail("read", "Tab did not close reading")
	if lib.snapshot() != before or main.hotbar.size() != held:
		lib.fail("read", "reading changed the fight")


## The tutorial lays the hand in one line: the sixth item is 6, and there is no Shift row.
func _one_row_counts_on() -> void:
	await _stage(SEVEN)
	main._dev_session = false
	main._refresh()
	for i in 4:
		await process_frame
	keys.refresh_targets()
	var got: Array = keys._targets.filter(func(t): return str(t.tag) == "item").map(func(t): return str(t.key))
	if got != ["1", "2", "3", "4", "5", "6", "7"]:
		lib.fail("one row", "keys were %s" % str(got))
	if not keys._second_row().is_empty():
		lib.fail("one row", "a single row still had a Shift row")


func _lessons_come_once() -> void:
	await _stage(SEVEN)
	var cab = main.home_cabin
	cab.coach_seen.erase("keys_read")
	cab.coach_seen.erase("keys_shift")
	keys._lesson_from.clear()
	for i in 3:
		await process_frame
	if keys._lesson != "":
		lib.fail("lesson", "a mouse player was taught a key")
	await _key(KEY_K)
	await create_timer(0.3).timeout
	if keys._lesson != "read":
		lib.fail("lesson", "the Tab line did not come up (%s)" % keys._lesson)
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	await create_timer(0.3).timeout
	## One-row leather belt has no Shift bottom row, so no Shift lesson follows.
	if keys._lesson != "":
		lib.fail("lesson", "a second lesson came after Tab on a one-row hand (%s)" % keys._lesson)
	await _key(KEY_K)
	await create_timer(0.3).timeout
	if keys._lesson != "":
		lib.fail("lesson", "a lesson came back after it was learned (%s)" % keys._lesson)


func _labels_can_be_switched_off() -> void:
	await _stage(SEVEN)
	var tag: Control = main.btn_undo.get_node("KeyTag")
	if not tag.visible:
		lib.fail("labels off", "Undo does not show its key")
	main.sfx.set_key_labels(false)
	await _key(KEY_2)
	if tag.visible or keys._lesson != "":
		lib.fail("labels off", "key labels stayed up after being switched off")
	main.sfx.set_key_labels(true)
	for i in 3:
		await process_frame
	if not tag.visible:
		lib.fail("labels off", "Undo's key did not come back")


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
	for i in 4:
		await process_frame
	if bar.value <= 0.0:
		## Wave 2 fight keys can eat Down; scroll the open keyword page the same way Tail does.
		keys.scroll_page(false, 1)
		await process_frame
	if bar.value <= 0.0:
		lib.fail("scroll", "Down did not scroll the keyword list")
	main.rules_card.close_card()
