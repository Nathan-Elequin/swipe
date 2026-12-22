extends SceneTree
## Cause 7 — key badges stay on the topmost modal; none float in empty black space.
## Nathan welcome (playtest_intro): only Skip / Next get 1 / 2. Behind-modal hub
## buttons and SubViewport title preview buttons get nothing.
## Tutorial combat beat (B10.2-style): click-blocker / spotlight strips must NOT
## count as a modal — fight-board style hand cards still get numbered badges.
## With no modal, normal clickable controls still receive badges.
## Real Main scene (res://scenes/main.tscn): after staging a fight, blocking_root()
## stays null and KeyPlay hands 1–5 to the hotbar cards. Opening Nathan's welcome
## scopes to that modal only (Skip / Next).
## Run: godot --headless --path . --script res://scripts/dev/cause7_key_badge_modal_selftest.gd
## Expect: CAUSE7_KEY_BADGE_MODAL_OK

const OK_MARK := "CAUSE7_KEY_BADGE_MODAL_OK"
const FAIL_MARK := "CAUSE7_KEY_BADGE_MODAL_FAIL"
const SCAN := preload("res://scripts/keys/key_scan.gd")
const INTRO := preload("res://scripts/playtest_intro.gd")
const GUIDE := preload("res://scripts/tutorial_guide.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const VIEW := Vector2(1680.0, 1040.0)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = await _check_intro_modal(rows, failed) or failed
	failed = await _check_tutorial_combat_beat(rows, failed) or failed
	failed = await _check_open_play(rows, failed) or failed
	## Real Main: playfield STOP Controls must never become modals.
	failed = await _check_real_main_scene(rows, failed) or failed
	failed = _check_source(rows, failed) or failed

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


func _mk_btn(parent: Node, text: String, pos: Vector2, sz: Vector2 = Vector2(120, 44)) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.custom_minimum_size = sz
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(b)
	return b


func _check_intro_modal(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	## Behind-modal hub chrome — must NOT receive keys while the welcome box is up.
	var hub := Control.new()
	hub.name = "FakeHub"
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hub.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(hub)
	var behind_a := _mk_btn(hub, "Brand New", Vector2(1400, 200))
	var behind_b := _mk_btn(hub, "Continue", Vector2(1400, 280))
	var behind_c := _mk_btn(hub, "Feedback", Vector2(1400, 900))

	var intro = INTRO.new()
	host.add_child(intro)
	intro.setup(null, null, null, null)
	await process_frame
	intro.open_intro()
	## Beat 0: Skip + Next only (Back is hidden).
	await process_frame
	await process_frame
	intro.call("_place_talk")
	await process_frame

	var skip: Button = intro.get("_skip") as Button
	var next: Button = intro.get("_go") as Button
	var back: Button = intro.get("_back") as Button
	failed = _check(rows, failed, "intro.visible", intro.visible) or failed
	failed = _check(rows, failed, "intro.in_key_modal_group",
		intro.is_in_group(SCAN.MODAL_GROUP)) or failed
	failed = _check(rows, failed, "intro.skip_next",
		skip != null and next != null and skip.visible and next.visible) or failed
	failed = _check(rows, failed, "intro.back_hidden",
		back != null and not back.visible) or failed

	## Title preview SubViewport still exists with live title buttons — must not leak.
	var sv: SubViewport = intro.find_child("IntroPreviewViewport", true, false) as SubViewport
	failed = _check(rows, failed, "intro.has_subviewport", sv != null) or failed
	var title_btns := 0
	if sv != null:
		title_btns = _count_buttons(sv)
	failed = _check(rows, failed, "intro.subviewport_has_buttons",
		title_btns >= 1, "count=%d" % title_btns) or failed

	var scan = SCAN.new()
	var screen := Rect2(Vector2.ZERO, VIEW)
	var hits: Array = scan.run(host, screen, null)
	await process_frame

	var block: Control = scan.blocking_root()
	failed = _check(rows, failed, "modal.blocking_root_is_intro",
		block == intro, str(block)) or failed

	var nodes: Array = []
	for t in hits:
		var c: Control = t.node
		nodes.append(c)

	failed = _check(rows, failed, "modal.only_two_targets",
		hits.size() == 2, "got=%d names=%s" % [hits.size(), str(nodes.map(func(n): return n.name if n is Node else "?"))]) or failed
	failed = _check(rows, failed, "modal.has_skip", nodes.has(skip)) or failed
	failed = _check(rows, failed, "modal.has_next", nodes.has(next)) or failed
	failed = _check(rows, failed, "modal.no_behind_a", not nodes.has(behind_a)) or failed
	failed = _check(rows, failed, "modal.no_behind_b", not nodes.has(behind_b)) or failed
	failed = _check(rows, failed, "modal.no_behind_c", not nodes.has(behind_c)) or failed

	## No badge seat outside the talk box (the floating 1/2/5 bug).
	var talk: Control = intro.get("_talk") as Control
	failed = _check(rows, failed, "modal.talk_exists", talk != null) or failed
	if talk != null:
		var talk_r: Rect2 = talk.get_global_rect().grow(24.0)
		for t2 in hits:
			var at: Vector2 = t2.at
			failed = _check(rows, failed, "modal.badge_inside_talk_%s" % str(t2.node.name),
				talk_r.has_point(at), "at=%s talk=%s" % [at, talk_r]) or failed

	## Numbering: reading order → Skip=1, Next=2 after KeyPlay hands keys out.
	var pool: Array = []
	for d in "123456789":
		pool.append(d)
	var assigned := {}
	for t3 in hits:
		if pool.is_empty():
			break
		assigned[t3.node.get_instance_id()] = pool.pop_front()
	var skip_key := str(assigned.get(skip.get_instance_id(), ""))
	var next_key := str(assigned.get(next.get_instance_id(), ""))
	failed = _check(rows, failed, "modal.keys_are_1_and_2",
		(skip_key == "1" and next_key == "2") or (skip_key == "2" and next_key == "1"),
		"skip=%s next=%s" % [skip_key, next_key]) or failed
	## Prefer reading order: Skip left of Next → 1 then 2.
	if skip.get_global_rect().position.x <= next.get_global_rect().position.x:
		failed = _check(rows, failed, "modal.skip_is_1_next_is_2",
			skip_key == "1" and next_key == "2",
			"skip=%s next=%s" % [skip_key, next_key]) or failed

	intro.queue_free()
	hub.queue_free()
	await process_frame
	return failed


func _check_tutorial_combat_beat(rows: Array, failed: bool) -> bool:
	## B10.2 Sai regression: TutorialGuide's four STOP click-shields cover most of
	## the screen during an armed wait, but they are not marked key_modal. KeyPlay
	## must keep fight-board numbering (hand 1–5) instead of clearing _board.
	var host: Window = get_root()
	var board := Control.new()
	board.name = "FakeFightBoard"
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(board)
	var hole := Rect2(480, 760, 360, 240)
	var sai := _mk_btn(board, "Sai", Vector2(520, 820), Vector2(100, 140))
	sai.name = "ItemSai"
	sai.set_meta("key_give", true)
	var shield := _mk_btn(board, "Shield", Vector2(640, 820), Vector2(100, 140))
	shield.name = "ItemShield"
	shield.set_meta("key_give", true)
	var flail := _mk_btn(board, "Flail", Vector2(760, 820), Vector2(100, 140))
	flail.name = "ItemFlail"
	flail.set_meta("key_give", true)

	var tut = GUIDE.new()
	tut.name = "TutorialGuide"
	host.add_child(tut)
	tut.setup(null, null)
	## Armed item wait: _layout → _place_dims carves a hole from _spots so the
	## hand stays clickable under STOP click-shields (B10.2 Sai).
	tut.wait = "item"
	tut.set("_spots", [hole])
	tut.visible = true
	await process_frame
	await process_frame

	var dims: Array = tut.get("_dim") as Array
	failed = _check(rows, failed, "tut.has_four_dims",
		dims != null and dims.size() == 4, "size=%s" % str(dims.size() if dims != null else -1)) or failed
	var stop_dims := 0
	if dims != null:
		for i in range(dims.size()):
			var d: Control = dims[i] as Control
			failed = _check(rows, failed, "tut.dim_%d_not_in_key_modal" % i,
				not d.is_in_group(SCAN.MODAL_GROUP)) or failed
			if d.visible and d.mouse_filter == Control.MOUSE_FILTER_STOP \
					and SCAN.rect_of(d).get_area() > VIEW.x * VIEW.y * 0.05:
				stop_dims += 1
	failed = _check(rows, failed, "tut.has_large_stop_shields",
		stop_dims >= 1, "stop_dims=%d" % stop_dims) or failed

	var scan = SCAN.new()
	var hits: Array = scan.run(host, Rect2(Vector2.ZERO, VIEW), null)
	var block: Control = scan.blocking_root()
	failed = _check(rows, failed, "tut.no_blocking_root",
		block == null, str(block)) or failed

	var nodes: Array = hits.map(func(t): return t.node)
	failed = _check(rows, failed, "tut.has_sai_badge_target", nodes.has(sai)) or failed
	failed = _check(rows, failed, "tut.has_shield_badge_target", nodes.has(shield)) or failed
	failed = _check(rows, failed, "tut.has_flail_badge_target", nodes.has(flail)) or failed
	failed = _check(rows, failed, "tut.at_least_three_handish",
		hits.size() >= 3, "got=%d" % hits.size()) or failed

	## Full-screen continue shield still must not register as a modal (KeyPlay
	## would clear _board). Reachability of covered cards is a separate concern.
	tut.wait = "continue"
	tut.set("_spots", [])
	await process_frame
	await process_frame
	var scan2 = SCAN.new()
	scan2.run(host, Rect2(Vector2.ZERO, VIEW), null)
	failed = _check(rows, failed, "tut.full_shield_no_blocking_root",
		scan2.blocking_root() == null, str(scan2.blocking_root())) or failed

	tut.queue_free()
	board.queue_free()
	await process_frame
	return failed


func _check_open_play(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var room := Control.new()
	room.name = "OpenPlay"
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	## Pass-through root so buttons are the targets (not a modal dimmer).
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(room)
	var a := _mk_btn(room, "Spin", Vector2(200, 400))
	var b := _mk_btn(room, "Take", Vector2(400, 400))
	var c := _mk_btn(room, "Map", Vector2(600, 400))
	await process_frame
	await process_frame

	var scan = SCAN.new()
	var hits: Array = scan.run(host, Rect2(Vector2.ZERO, VIEW), null)
	failed = _check(rows, failed, "open.no_blocking_root",
		scan.blocking_root() == null, str(scan.blocking_root())) or failed
	var nodes: Array = hits.map(func(t): return t.node)
	failed = _check(rows, failed, "open.has_spin", nodes.has(a)) or failed
	failed = _check(rows, failed, "open.has_take", nodes.has(b)) or failed
	failed = _check(rows, failed, "open.has_map", nodes.has(c)) or failed
	failed = _check(rows, failed, "open.at_least_three",
		hits.size() >= 3, "got=%d" % hits.size()) or failed

	room.queue_free()
	await process_frame
	return failed


## Boot the real Main scene. Large STOP playfield Controls (Main, play-area) must
## never become blocking_root. Staged combat hands get KeyPlay badges 1–5.
## Opening Nathan's welcome scopes keys to Skip / Next only.
func _check_real_main_scene(rows: Array, failed: bool) -> bool:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	failed = _check(rows, failed, "real_main.boots", main != null) or failed
	if main == null:
		return failed
	for i in 30:
		await process_frame
	paused = false

	## Close hub / welcome if the playtest boot opened them over the fight.
	if main.playtest_intro != null and main.playtest_intro.visible:
		main.playtest_intro.close_intro()
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
	if main.settings_ui != null and main.settings_ui.visible:
		main.settings_ui.close_menu()
	await process_frame

	failed = _check(rows, failed, "real_main.is_current_scene",
		current_scene == main) or failed
	failed = _check(rows, failed, "real_main.is_stop_filter",
		main is Control and (main as Control).mouse_filter == Control.MOUSE_FILTER_STOP) or failed
	failed = _check(rows, failed, "real_main.not_in_key_modal",
		not main.is_in_group(SCAN.MODAL_GROUP)) or failed

	var items: Array = ["sai", "shield", "net", "marble", "longbow"]
	var staged: String = str(main.qa_staging_fight(["goblin", "ogre"], "goblin", items, false))
	failed = _check(rows, failed, "real_main.fight_staged",
		staged.begins_with("ok"), staged) or failed
	main.in_tutorial = false
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._refresh()
	for i in 8:
		await process_frame

	## Play-area under Main is a large STOP Control — must never win as modal.
	var play_area: Control = null
	if "play_field" in main and main.play_field is Control:
		play_area = main.play_field as Control
	failed = _check(rows, failed, "real_main.has_play_field",
		play_area != null) or failed
	if play_area != null:
		failed = _check(rows, failed, "real_main.play_field_not_key_modal",
			not play_area.is_in_group(SCAN.MODAL_GROUP)) or failed

	var scan = SCAN.new()
	var screen := Rect2(Vector2.ZERO, VIEW)
	scan.run(root, screen, null)
	var block: Control = scan.blocking_root()
	failed = _check(rows, failed, "real_main.blocking_root_null",
		block == null, "got=%s" % str(block)) or failed
	failed = _check(rows, failed, "real_main.block_not_main",
		block != main) or failed
	if play_area != null:
		failed = _check(rows, failed, "real_main.block_not_play_field",
			block != play_area) or failed

	## KeyPlay fight-board badges 1–5 on the five hand cards.
	failed = _check(rows, failed, "real_main.has_key_play",
		main.key_play != null) or failed
	if main.key_play != null:
		main.key_play.refresh_targets()
		await process_frame
		var board_on: bool = bool(main.key_play.get("_board"))
		failed = _check(rows, failed, "real_main.key_play_board_on",
			board_on) or failed
		var targets: Array = main.key_play.get("_targets") as Array
		var item_keys := {}
		for t in targets:
			if str(t.get("tag", "")) == "item" and bool(t.get("fight", false)):
				item_keys[str(t.get("key", ""))] = t.get("node")
		var want := ["1", "2", "3", "4", "5"]
		var got_keys: Array = item_keys.keys()
		got_keys.sort()
		failed = _check(rows, failed, "real_main.hand_keys_1_to_5",
			got_keys == want,
			"got=%s count=%d" % [str(got_keys), item_keys.size()]) or failed
		failed = _check(rows, failed, "real_main.hand_five_cards",
			item_keys.size() == 5, "count=%d" % item_keys.size()) or failed

	## Nathan welcome open under Main → modal is intro, only Skip / Next.
	if main.playtest_intro == null:
		main.playtest_intro = INTRO.new()
		main.add_child(main.playtest_intro)
		main.playtest_intro.setup(null, null, null, null)
	var intro = main.playtest_intro
	intro.open_intro()
	await process_frame
	await process_frame
	intro.call("_place_talk")
	await process_frame
	var skip: Button = intro.get("_skip") as Button
	var next: Button = intro.get("_go") as Button
	var scan_modal = SCAN.new()
	var modal_hits: Array = scan_modal.run(root, screen, null)
	var modal_block: Control = scan_modal.blocking_root()
	failed = _check(rows, failed, "real_main.modal_is_intro",
		modal_block == intro, "got=%s" % str(modal_block)) or failed
	failed = _check(rows, failed, "real_main.modal_not_main",
		modal_block != main) or failed
	if play_area != null:
		failed = _check(rows, failed, "real_main.modal_not_play_field",
			modal_block != play_area) or failed
	var modal_nodes: Array = modal_hits.map(func(t): return t.node)
	failed = _check(rows, failed, "real_main.modal_has_skip",
		modal_nodes.has(skip)) or failed
	failed = _check(rows, failed, "real_main.modal_has_next",
		modal_nodes.has(next)) or failed
	failed = _check(rows, failed, "real_main.modal_only_two",
		modal_hits.size() == 2, "got=%d" % modal_hits.size()) or failed

	## KeyPlay must drop fight-board mode while the welcome modal is up.
	if main.key_play != null:
		main.key_play.refresh_targets()
		await process_frame
		failed = _check(rows, failed, "real_main.modal_clears_board",
			not bool(main.key_play.get("_board"))) or failed

	intro.close_intro()
	await process_frame
	return failed


func _check_source(rows: Array, failed: bool) -> bool:
	var scan_src := FileAccess.get_file_as_string("res://scripts/keys/key_scan.gd")
	var play_src := FileAccess.get_file_as_string("res://scripts/keys/key_play.gd")
	var intro_src := FileAccess.get_file_as_string("res://scripts/playtest_intro.gd")
	failed = _check(rows, failed, "src.skips_nested_viewport",
		scan_src.find("n is Viewport") >= 0) or failed
	failed = _check(rows, failed, "src.has_blocking_root",
		scan_src.find("func blocking_root") >= 0) or failed
	failed = _check(rows, failed, "src.opt_in_key_modal_group",
		scan_src.find("MODAL_GROUP") >= 0
		and scan_src.find("key_modal") >= 0
		and scan_src.find("func _is_key_modal") >= 0) or failed
	failed = _check(rows, failed, "src.no_size_stop_heuristic",
		scan_src.find("func _modal_owner") < 0
		and scan_src.find("func _owns_modal_controls") < 0
		and scan_src.find("func _is_base_scene_root") < 0
		and scan_src.find("func _is_non_modal_shield") < 0) or failed
	failed = _check(rows, failed, "src.play_clears_board_on_modal",
		play_src.find("blocking_root()") >= 0) or failed
	failed = _check(rows, failed, "src.intro_joins_key_modal",
		intro_src.find("add_to_group(\"key_modal\")") >= 0
		or intro_src.find("add_to_group('key_modal')") >= 0) or failed
	return failed


func _count_buttons(n: Node) -> int:
	var count := 0
	if n is BaseButton and (n as CanvasItem).visible:
		count += 1
	for k in n.get_children():
		count += _count_buttons(k)
	return count
