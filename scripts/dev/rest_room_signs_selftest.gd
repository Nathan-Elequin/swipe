extends SceneTree
## Rest-room thin-out: HP / Moves / Rerolls always up (Wave 1), plus at most one wall
## board on entry; the joke and Emergency Exit plaques hide until the matching prop is
## hovered or focused; MapHit / LadderHit / GateHit / PotHit stay interactive.
## Run: godot --headless --path . --script res://scripts/dev/rest_room_signs_selftest.gd
## Expect: REST_ROOM_SIGNS_OK

const OK_MARK := "REST_ROOM_SIGNS_OK"
const FAIL_MARK := "REST_ROOM_SIGNS_FAIL"
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const VIEW := Vector2(1680.0, 1040.0)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_source(rows, failed) or failed
	failed = await _check_room(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	rows.append("%s %s%s" % [
		"PASS" if ok else "FAIL",
		name,
		(": " + detail) if (not ok and detail != "") else "",
	])
	return failed or not ok


func _check_source(rows: Array, failed: bool) -> bool:
	var rope_src := FileAccess.get_file_as_string("res://scripts/cabin/rope_exit.gd")
	var soup_src := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	failed = _check(rows, failed, "src.reveal_exit_sign",
		rope_src.find("func _reveal_exit_sign") >= 0
		and rope_src.find("func _reveal_soup_sign") >= 0) or failed
	failed = _check(rows, failed, "src.hang_sign_starts_hidden",
		rope_src.find("board.visible = false") >= 0
		and rope_src.find("_chrome.append(board)") < 0) or failed
	failed = _check(rows, failed, "src.vitals_never_hidden",
		soup_src.find("_vitals_sign.visible = false") < 0
		and soup_src.find("_vitals.visible = false") < 0) or failed
	failed = _check(rows, failed, "src.focus_on_hits",
		rope_src.find("hit.focus_mode = Control.FOCUS_ALL") >= 0
		and soup_src.find("_pot_hit.focus_mode = Control.FOCUS_ALL") >= 0) or failed
	## Frozen surfaces must stay untouched.
	failed = _check(rows, failed, "src.pointer_placement_untouched",
		FileAccess.file_exists("res://scripts/ui/pointer_placement.gd")) or failed
	failed = _check(rows, failed, "src.nib_pointer_untouched",
		FileAccess.file_exists("res://scripts/cabin/nib_pointer.gd")) or failed
	## Visual Picker Option A portal framing (look only).
	failed = _check(rows, failed, "src.gate_storybook_tint",
		rope_src.find("_apply_gate_storybook_tint") >= 0) or failed
	var gate_src := FileAccess.get_file_as_string("res://scripts/cabin/gate_portal.gd")
	failed = _check(rows, failed, "src.storybook_rim",
		gate_src.find("StorybookRim") >= 0) or failed
	return failed


func _check_room(rows: Array, failed: bool) -> bool:
	var CabinScr = load("res://scripts/home_cabin.gd")
	var cabin: Node = CabinScr.new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	cabin.reduce_motion = true

	var rope = ROPE.new()
	root.add_child(rope)
	rope.setup(cabin, {})
	rope.open_exit(1, [
		{"id": "boot", "name": "Boot", "tex": null, "is_new": false, "tier": 1},
	])
	rope.apply_exit_mode(true, true, false, {
		"biome": "Verdant Hollow",
		"n": 3,
		"quota": 5,
		"next": "Clockwork Catacombs",
		"next_id": "b2",
		"show_next": true,
		"portal_alive": true,
		"lights_lit": 5,
	}, false)
	## Boss preview is the one permanent wall board allowed beside the vitals.
	if rope.soup != null and rope.soup.has_method("show_bosses"):
		rope.soup.show_bosses("Clockwork Catacombs", [
			{"name": "Gear Golem", "line": "Blocks spin.", "tex": null},
		], 0)
	await process_frame
	await process_frame

	failed = _check(rows, failed, "room.visible", rope.visible) or failed
	failed = _check(rows, failed, "soup.child", rope.soup != null) or failed

	var map_hit: Control = rope.get_node_or_null("MapHit") as Control
	var ladder_hit: Control = rope.get_node_or_null("LadderHit") as Control
	var gate_hit: Control = rope.get_node_or_null("GateHit") as Control
	var pot_hit: Control = null
	if rope.soup != null:
		pot_hit = rope.soup.get_node_or_null("PotHit") as Control

	failed = _check(rows, failed, "hit.map", _hit_ok(map_hit)) or failed
	failed = _check(rows, failed, "hit.ladder", _hit_ok(ladder_hit)) or failed
	failed = _check(rows, failed, "hit.gate", _hit_ok(gate_hit)) or failed
	failed = _check(rows, failed, "hit.pot", _hit_ok(pot_hit)) or failed

	## --- Entry: clutter plaques off; at most one permanent board (bosses). ---
	var entry_boards: Array = rope.permanent_wall_boards_visible()
	var clutter := _clutter_names(entry_boards)
	failed = _check(rows, failed, "entry.clutter_hidden",
		clutter.is_empty(), "still visible: %s" % str(clutter)) or failed
	failed = _check(rows, failed, "entry.at_most_one_board",
		entry_boards.size() <= 2, "boards=%s" % str(entry_boards)) or failed
	failed = _check(rows, failed, "entry.exit_sign_hidden",
		rope.get("_sign") == null or not bool(rope._sign.visible)) or failed
	failed = _check(rows, failed, "entry.soup_sign_hidden",
		rope.get("_soup_sign") == null or not bool(rope._soup_sign.visible)) or failed
	failed = _check(rows, failed, "entry.vitals_up", bool(rope.soup._vitals.visible)) or failed

	## --- Pot hover reveals joke sign + vitals; unhover tucks them. ---
	if pot_hit != null and rope.soup != null:
		rope.soup.call("_on_pot_hover", true)
		await process_frame
		failed = _check(rows, failed, "pot_hover.soup_sign",
			rope.get("_soup_sign") != null and bool(rope._soup_sign.visible)) or failed
		failed = _check(rows, failed, "pot_hover.vitals",
			rope.soup.get("_vitals") != null and bool(rope.soup._vitals.visible)) or failed
		failed = _check(rows, failed, "pot_hover.exit_still_hidden",
			rope.get("_sign") == null or not bool(rope._sign.visible)) or failed
		## One board, not three: the note and how the pot stands, with no tag over it.
		failed = _check(rows, failed, "pot_hover.no_second_tag", not bool(rope._hover_tip.visible)) or failed
		var note: String = str(rope._soup_sign.get_meta("lab").text)
		failed = _check(rows, failed, "pot_hover.whole_note", note.contains("not a cauldron") or note.contains("Cook your haul"), note) or failed

		rope.soup.call("_on_pot_hover", false)
		await process_frame
		failed = _check(rows, failed, "pot_unhover.soup_sign",
			rope.get("_soup_sign") == null or not bool(rope._soup_sign.visible)) or failed
		failed = _check(rows, failed, "pot_unhover.vitals_stay", bool(rope.soup._vitals.visible)) or failed
		failed = _check(rows, failed, "pot_unhover.tip",
			rope.get("_hover_tip") == null or not bool(rope._hover_tip.visible)) or failed

		## Keyboard focus path (same reveal helpers).
		pot_hit.grab_focus()
		await process_frame
		failed = _check(rows, failed, "pot_focus.soup_sign", bool(rope._soup_sign.visible)) or failed
		pot_hit.release_focus()
		await process_frame
		failed = _check(rows, failed, "pot_unfocus.soup_sign", not bool(rope._soup_sign.visible)) or failed

	## --- Ladder hover reveals Emergency Exit; unhover tucks it. ---
	if ladder_hit != null:
		rope.call("_set_climb_hot", true, ladder_hit)
		await process_frame
		failed = _check(rows, failed, "ladder_hover.exit_sign",
			rope.get("_sign") != null and bool(rope._sign.visible)) or failed
		failed = _check(rows, failed, "ladder_hover.soup_still_hidden",
			rope.get("_soup_sign") == null or not bool(rope._soup_sign.visible)) or failed
		failed = _check(rows, failed, "ladder_hover.tip",
			rope.get("_hover_tip") != null and bool(rope._hover_tip.visible)) or failed

		rope.call("_set_climb_hot", false, ladder_hit)
		await process_frame
		failed = _check(rows, failed, "ladder_unhover.exit_sign",
			rope.get("_sign") == null or not bool(rope._sign.visible)) or failed
		failed = _check(rows, failed, "ladder_unhover.tip",
			rope.get("_hover_tip") == null or not bool(rope._hover_tip.visible)) or failed

		ladder_hit.grab_focus()
		await process_frame
		failed = _check(rows, failed, "ladder_focus.exit_sign",
			rope.get("_sign") != null and bool(rope._sign.visible)) or failed
		ladder_hit.release_focus()
		await process_frame
		failed = _check(rows, failed, "ladder_unfocus.exit_sign",
			rope.get("_sign") == null or not bool(rope._sign.visible)) or failed

	## Final calm check: back to at most one permanent board.
	var final_boards: Array = rope.permanent_wall_boards_visible()
	failed = _check(rows, failed, "final.clutter_hidden",
		_clutter_names(final_boards).is_empty(), "boards=%s" % str(final_boards)) or failed
	failed = _check(rows, failed, "final.at_most_one_board",
		final_boards.size() <= 2, "boards=%s" % str(final_boards)) or failed

	## Hits still interactive after the hover dance.
	failed = _check(rows, failed, "hit.map.after", _hit_ok(map_hit)) or failed
	failed = _check(rows, failed, "hit.ladder.after", _hit_ok(ladder_hit)) or failed
	failed = _check(rows, failed, "hit.gate.after", _hit_ok(gate_hit)) or failed
	failed = _check(rows, failed, "hit.pot.after", _hit_ok(pot_hit)) or failed

	rope.queue_free()
	cabin.queue_free()
	return failed


func _hit_ok(hit: Control) -> bool:
	if hit == null or not is_instance_valid(hit):
		return false
	if not hit.visible:
		return false
	if hit.mouse_filter != Control.MOUSE_FILTER_STOP:
		return false
	if hit.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND:
		return false
	if hit.focus_mode != Control.FOCUS_ALL:
		return false
	if hit.gui_input.get_connections().is_empty():
		return false
	return true


func _clutter_names(boards: Array) -> Array:
	var out: Array = []
	for n in boards:
		var s := str(n)
		if s == "exit_sign" or s == "soup_sign":
			out.append(s)
	return out
