extends SceneTree
## Cause 7 — key badges stay on the topmost modal; none float in empty black space.
## Nathan welcome (playtest_intro): only Skip / Next get 1 / 2. Behind-modal hub
## buttons and SubViewport title preview buttons get nothing.
## Tutorial combat beat (B10.2-style): click-blocker / spotlight strips must NOT
## count as a modal — fight-board style hand cards still get numbered badges.
## With no modal, normal clickable controls still receive badges.
## Main-as-current_scene (MOUSE_FILTER_STOP + child buttons): blocking_root() must
## stay null so fight-board 1–5 badges stay live (Cherry B10.2 Sai regression).
## Run: godot --headless --path . --script res://scripts/dev/cause7_key_badge_modal_selftest.gd
## Expect: CAUSE7_KEY_BADGE_MODAL_OK

const OK_MARK := "CAUSE7_KEY_BADGE_MODAL_OK"
const FAIL_MARK := "CAUSE7_KEY_BADGE_MODAL_FAIL"
const SCAN := preload("res://scripts/keys/key_scan.gd")
const INTRO := preload("res://scripts/playtest_intro.gd")
const GUIDE := preload("res://scripts/tutorial_guide.gd")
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
	## PR #860 miss: FakeFightBoard used IGNORE. Real Main is STOP + buttons.
	failed = await _check_main_scene_root_not_modal(rows, failed) or failed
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
	var keys_by_text := {}
	for t in hits:
		var c: Control = t.node
		nodes.append(c)
		keys_by_text[str(c.text) if c is BaseButton else c.name] = true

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
	## the screen during an armed wait, but they are not a modal dialog. KeyPlay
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
			failed = _check(rows, failed, "tut.dim_%d_not_modal_meta" % i,
				bool(d.get_meta("key_not_modal", false))) or failed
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


## Cherry regression after PR #860: Main (tree.current_scene) is a full-screen
## Control with MOUSE_FILTER_STOP that contains the fight buttons. Climbing from
## any child STOP used to promote Main into blocking_root(), which cleared
## KeyPlay fight-board mode and stripped 1–5 from the hand (B10.2 Sai stall).
func _check_main_scene_root_not_modal(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var prev_scene: Node = current_scene

	var main := Control.new()
	main.name = "Main"
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.size = VIEW
	## Real scenes/main.tscn: Control defaults to STOP (never IGNORE).
	main.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(main)
	current_scene = main

	## Fight chrome under Main — same shape as a live combat / tutorial fight.
	var hand := Control.new()
	hand.name = "Hotbar"
	hand.position = Vector2(480, 780)
	hand.size = Vector2(720, 220)
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(hand)
	var cards: Array = []
	var names := ["Sai", "Shield", "Flail", "Boot", "Net"]
	for i in range(names.size()):
		var card := _mk_btn(hand, names[i], Vector2(20 + i * 120, 40), Vector2(100, 140))
		card.name = "Item%s" % names[i]
		card.set_meta("key_give", true)
		cards.append(card)
	var spin := _mk_btn(main, "Spin", Vector2(760, 920), Vector2(140, 48))
	spin.name = "BtnSpin"

	## Tutorial click-shields still present (PR #860) — must not promote Main.
	var tut = GUIDE.new()
	tut.name = "TutorialGuide"
	main.add_child(tut)
	tut.setup(null, null)
	tut.wait = "item"
	tut.set("_spots", [Rect2(480, 760, 720, 240)])
	tut.visible = true
	await process_frame
	await process_frame

	failed = _check(rows, failed, "main_root.is_current_scene",
		current_scene == main) or failed
	failed = _check(rows, failed, "main_root.is_stop_filter",
		main.mouse_filter == Control.MOUSE_FILTER_STOP) or failed

	var scan = SCAN.new()
	var hits: Array = scan.run(host, Rect2(Vector2.ZERO, VIEW), null)
	var block: Control = scan.blocking_root()
	failed = _check(rows, failed, "main_root.blocking_root_null",
		block == null, "got=%s" % str(block)) or failed
	failed = _check(rows, failed, "main_root.not_self",
		block != main, str(block)) or failed

	var nodes: Array = hits.map(func(t): return t.node)
	for card in cards:
		failed = _check(rows, failed, "main_root.has_%s" % card.name,
			nodes.has(card)) or failed
	failed = _check(rows, failed, "main_root.at_least_five_hand",
		hits.size() >= 5, "got=%d" % hits.size()) or failed

	## Numbering 1–5 on the five hand cards (fight-board style pool).
	var pool: Array = []
	for d in "12345":
		pool.append(d)
	var assigned := {}
	var card_hits: Array = []
	for t in hits:
		if cards.has(t.node):
			card_hits.append(t)
	card_hits.sort_custom(func(a, b): return a.at.x < b.at.x)
	for t2 in card_hits:
		if pool.is_empty():
			break
		assigned[t2.node.get_instance_id()] = pool.pop_front()
	var keys_ok := true
	var key_detail := []
	for i in range(cards.size()):
		var k: String = str(assigned.get(cards[i].get_instance_id(), ""))
		key_detail.append("%s=%s" % [cards[i].name, k])
		if k != str(i + 1):
			keys_ok = false
	failed = _check(rows, failed, "main_root.hand_keys_1_to_5",
		keys_ok and assigned.size() == 5, ",".join(key_detail)) or failed

	## Real welcome modal under Main still scopes to Skip / Next only.
	var intro = INTRO.new()
	main.add_child(intro)
	intro.setup(null, null, null, null)
	await process_frame
	intro.open_intro()
	await process_frame
	await process_frame
	intro.call("_place_talk")
	await process_frame
	var skip: Button = intro.get("_skip") as Button
	var next: Button = intro.get("_go") as Button
	var scan_modal = SCAN.new()
	var modal_hits: Array = scan_modal.run(host, Rect2(Vector2.ZERO, VIEW), null)
	var modal_block: Control = scan_modal.blocking_root()
	failed = _check(rows, failed, "main_root.modal_is_intro_not_main",
		modal_block == intro, "got=%s" % str(modal_block)) or failed
	failed = _check(rows, failed, "main_root.modal_not_main",
		modal_block != main) or failed
	var modal_nodes: Array = modal_hits.map(func(t): return t.node)
	failed = _check(rows, failed, "main_root.modal_has_skip",
		modal_nodes.has(skip)) or failed
	failed = _check(rows, failed, "main_root.modal_has_next",
		modal_nodes.has(next)) or failed
	failed = _check(rows, failed, "main_root.modal_no_sai",
		not modal_nodes.has(cards[0])) or failed
	failed = _check(rows, failed, "main_root.modal_no_spin",
		not modal_nodes.has(spin)) or failed
	failed = _check(rows, failed, "main_root.modal_only_two",
		modal_hits.size() == 2, "got=%d" % modal_hits.size()) or failed

	intro.queue_free()
	tut.queue_free()
	main.queue_free()
	current_scene = prev_scene
	await process_frame
	return failed


func _check_source(rows: Array, failed: bool) -> bool:
	var scan_src := FileAccess.get_file_as_string("res://scripts/keys/key_scan.gd")
	var play_src := FileAccess.get_file_as_string("res://scripts/keys/key_play.gd")
	var tut_src := FileAccess.get_file_as_string("res://scripts/tutorial_guide.gd")
	failed = _check(rows, failed, "src.skips_nested_viewport",
		scan_src.find("n is Viewport") >= 0) or failed
	failed = _check(rows, failed, "src.has_blocking_root",
		scan_src.find("func blocking_root") >= 0) or failed
	failed = _check(rows, failed, "src.modal_owner_climb",
		scan_src.find("func _modal_owner") >= 0) or failed
	failed = _check(rows, failed, "src.non_modal_shield",
		scan_src.find("key_not_modal") >= 0 and scan_src.find("func _is_non_modal_shield") >= 0) or failed
	failed = _check(rows, failed, "src.owns_modal_controls",
		scan_src.find("func _owns_modal_controls") >= 0) or failed
	failed = _check(rows, failed, "src.never_scene_root_modal",
		scan_src.find("func _is_base_scene_root") >= 0
		and scan_src.find("tree.current_scene") >= 0) or failed
	failed = _check(rows, failed, "src.play_clears_board_on_modal",
		play_src.find("blocking_root()") >= 0) or failed
	failed = _check(rows, failed, "src.tut_dims_marked_not_modal",
		tut_src.find("key_not_modal") >= 0) or failed
	return failed


func _count_buttons(n: Node) -> int:
	var count := 0
	if n is BaseButton and (n as CanvasItem).visible:
		count += 1
	for k in n.get_children():
		count += _count_buttons(k)
	return count
