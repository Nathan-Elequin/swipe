extends SceneTree
## Pictures for Wave 3 Batch 1 (combat HUD, tooltips, Pick-2). Needs a window (not
## --headless); point the save folder somewhere else first.
## godot --path . --resolution 1680x1040 --script res://scripts/dev/wave3_batch1_shots.gd -- <folder>
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const POINTER := preload("res://scripts/keys/key_pointer.gd")
var lib
var main
var dir := ""


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _run() -> void:
	main._playtest_middle()
	await _wait(20)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._playtest_boot = false
	paused = false
	await lib.stage(
		["berserker", "dire_wolf", "sandbag", "fairy", "bodyguard", "harpy"], "berserker",
		["marble", "marble", "medallion", "flying_saucer", "poison_flask", "cursed_scroll", "cursed_scroll", "victory_flask"])
	Engine.time_scale = 1.0
	main.in_delve = true
	main.hp = 3
	main.moves_left = 4
	if not main._log_open:
		main._toggle_log()
	main._refresh()
	await _wait(30)
	## Use one Cursed Scroll, then a Marble: the Scroll left in hand takes 1 HP each time,
	## so the log names it as "Used Cursed Scroll".
	await lib.act(func() -> void: await main._use_item(lib.uid_of("cursed_scroll")))
	await lib.act(func() -> void: await main._use_item(lib.uid_of("marble")))
	Engine.time_scale = 1.0
	main._sync_next_spin()
	main._refresh()
	await _wait(30)
	## Open every log entry so the lines inside can be read in the picture.
	var lg = main.log_label
	for p in lg.find_children("*", "PanelContainer", true, false):
		if lg.has_method("is_expandable") and p.has_meta("kids") and lg.is_expandable(p):
			lg._set_capsule_expanded(p, true)
	await _wait(10)
	lg._scroll_end()
	await _wait(30)
	await _mouse(Vector2(1500, 600))
	await _wait(20)
	print("next_spin_strip ", main.next_spin_strip, " node ", main.play_field.get_node_or_null("NextSpinStrip"))
	await shot("01_combat_hud_no_next_spin_clean_log")

	## Mouse hover on an item in the hand: its pop-up and keyword cards.
	var card: Control = _hand_card("poison_flask")
	if card != null:
		await _mouse(card.get_global_rect().get_center())
		await _wait(80)
		_report("hand mouse", card)
		await shot("03_item_tooltip_mouse_hover")
		await _mouse(Vector2(1500, 600))
		await _wait(3)
		print("after leave: plate visible ", main.fly_tip.visible, " stack ", main.fly_tip._kw_stack.is_showing())
		await _wait(20)

	## Pick-2.
	var a: Dictionary = main._make_item("signpost")
	var b: Dictionary = main._make_item("da_boot")
	main._dismiss_inspect_for_pick2()
	main.delve_draft_ui.present("Loot", "", main._delve_draft_card(a), main._delve_draft_card(b), a, b)
	main.delve_draft_ui.set_reroll(true, "Reroll (1 left)", 1)
	main._layout_play_field()
	await _wait(40)
	main._layout_play_field()
	await _wait(10)
	var cards: Array = _pick_cards()
	print("wheel ", main.wheel_view.get_global_rect(), " panel ", main.delve_draft_ui.get_global_rect(), " scale ", main.delve_draft_ui.scale)
	for c in cards:
		print("pick card ", c.get_global_rect())
	await shot("02_pick2_enlarged")

	if cards.size() >= 2:
		await _mouse((cards[0] as Control).get_global_rect().get_center())
		await _wait(80)
		_report_draft("pick mouse", cards[0])
		await shot("04_pick2_tooltip_mouse_hover")
		await _mouse(Vector2(700, 900))
		await _wait(3)
		print("after leave: draft stack ", main._draft_kw_stack != null and main._draft_kw_stack.is_showing())
		await _wait(20)
		## Keyboard: 1 reads the first pick and stays on it.
		await key(KEY_1)
		await _wait(90)
		_report_draft("pick key 1", cards[0])
		await shot("05_pick2_tooltip_keyboard_1")
		await key(KEY_2)
		await _wait(90)
		_report_draft("pick key 2", cards[1])
		await shot("06_pick2_tooltip_keyboard_2")


func _hand_card(id: String) -> Control:
	for c in main._hotbar_all_cards():
		if c is Control and str(c.get("card_id")) == id:
			return c
	return null


func _pick_cards() -> Array:
	var out: Array = []
	for c in main.delve_draft_ui.draft_cards():
		if c is Control and "uid" in c:
			out.append(c)
	return out


func _report(what: String, card: Control) -> void:
	var plate: Rect2 = main._fly_tip_rect() if main.fly_tip.visible else Rect2()
	var stack: Rect2 = main.fly_tip._kw_stack.stack_rect()
	var own: Rect2 = card.get_global_rect()
	print(what, " card ", own, " plate ", plate, " covers ", plate.intersects(own), " stack ", stack, " covers ", stack.intersects(own))


func _report_draft(what: String, card: Control) -> void:
	var stack: Rect2 = main._draft_kw_stack.stack_rect() if main._draft_kw_stack != null else Rect2()
	var own: Rect2 = card.get_global_rect()
	print(what, " card ", own, " stack ", stack, " covers ", stack.intersects(own), " pointer ", POINTER.active())


func _mouse(at: Vector2) -> void:
	Input.warp_mouse(at)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await _wait(3)


func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(2)
	await _wait(6)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + id + ".png")
	print("shot ", id)
