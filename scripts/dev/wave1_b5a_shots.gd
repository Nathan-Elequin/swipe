extends SceneTree
## Pictures of the cabin, map, rest room, unlock screen and settings (Wave 1, Batch 5a).
## Needs a window (not --headless); point the save folder somewhere else first.
## godot --path . --script res://scripts/dev/wave1_b5a_shots.gd -- <folder> <section>
## Sections: cabin, map, rest, unlock, settings, trophy, splash.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
var lib
var main
var cab
var dir := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	cab = main.home_cabin
	cab._save_path_override = "user://b5a_%s.json" % args[1]
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await call("_sec_" + args[1])
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _clear_title() -> void:
	main._playtest_middle()
	await _wait(20)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	paused = false


func _sec_cabin() -> void:
	await _clear_title()
	cab.close_cabin()
	cab.intro_seen = true
	cab.tutorial_done = true
	cab.nib_first_done = false
	cab.nib_in_hall = false
	cab.gear_worn = {"head": "helm", "eyes": "goggles", "belt": "rope"}
	cab.items_by_id = main.items_by_id
	cab.tex_by_item = main.tex_by_item
	cab.set_arrive_splash_exterior(true)
	await _wait(40)
	await shot("cabin_01_doorstep")
	cab.set_arrive_splash_exterior(false)
	cab.show_menu("main")
	await _wait(150)
	for i in 6:
		await shot("cabin_02_first_%d" % i)
		if not cab._dialog.is_open():
			break
		cab._dialog.advance_or_pick()
		await _wait(6)
		cab._dialog.advance_or_pick()
		await _wait(90)
	await shot("cabin_03_idle")


func _sec_banner() -> void:
	await _clear_title()
	cab.nib_first_done = true
	cab.show_menu("main")
	await _wait(40)
	for id in ["study", "main", "hall"]:
		if not cab.rooms_unlocked.has(id):
			cab.rooms_unlocked.append(id)
		cab._refresh_rooms()
		cab.pan_to(id)
		await _wait(60)
		await shot("cabin_04_banner_%s" % id)
		await _wait(150)


func _sec_map() -> void:
	await _clear_title()
	cab.held_map_wanted.emit()
	await _wait(60)
	var map = main.campaign_map
	if map != null and not map.visible:
		main._open_campaign_map() if main.has_method("_open_campaign_map") else null
		await _wait(40)
	print("map ", map)
	await shot("map_01")
	if map == null:
		return
	map = _find_map(map)
	var i := 0
	for b in map.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree():
			continue
		Input.warp_mouse(b.get_global_rect().get_center())
		b.mouse_entered.emit()
		await _wait(25)
		await shot("map_02_hover_%d" % i)
		b.mouse_exited.emit()
		i += 1
	for c in map.find_children("*", "Control", true, false):
		if c.has_meta("pool"):
			print("pin ", c.name, " ", c.get_meta("pool"))


func _find_map(n: Node) -> Node:
	for c in n.get_children():
		if c is CanvasItem and c.get_script() != null and str(c.get_script().resource_path).ends_with("held_map.gd"):
			return c
		var got := _find_map(c)
		if got != null:
			return got
	return null


func _to_rest(first: bool) -> void:
	await _clear_title()
	cab.visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	if not first:
		cab.lesson_flags["soup_pot"] = true
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net", "throwing_knife", "crossbow", "healing_potion", "helmet"])
	main.in_delve = true
	main.hp = 2
	main.moves_left = 1
	Engine.time_scale = 1.0
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()


func _sec_rest() -> void:
	await _to_rest(true)
	var said := 0
	for i in 2400:
		await process_frame
		if i == 25:
			await shot("rest_00_entry")
		if main.will_card != null and main.will_card.is_open():
			if i % 60 == 0:
				main.will_card.close_card()
			continue
		if main.rope_exit.lesson_open() and i % 100 == 60:
			await shot("rest_01_line_%d" % said)
			said += 1
			main.rope_exit._dialog.advance_or_pick()
			await _wait(4)
			if main.rope_exit.lesson_open():
				main.rope_exit._dialog.advance_or_pick()
		if said > 12:
			break
	await shot("rest_02_quiet")
	var rx = main.rope_exit
	for pair in [["pot", rx.soup._pot_hit], ["ladder", rx._hatch_hit], ["gate", rx._gate_hit], ["map", rx._map_hit]]:
		Input.warp_mouse((pair[1] as Control).get_global_rect().get_center())
		(pair[1] as Control).mouse_entered.emit()
		await _wait(20)
		await shot("rest_03_hover_%s" % pair[0])
		Input.warp_mouse(Vector2(700, 1030))
		(pair[1] as Control).mouse_exited.emit()
		await _wait(5)
	## Once more with a shut way down.
	rx.apply_exit_mode(true, false, false, {"biome": "Verdant Hollow", "n": 0, "quota": 5, "hidden": true, "next": "Crystal Cavern", "next_area": "Crystal Cavern", "next_id": "b2", "portal_alive": false, "lights_lit": 1, "chain": main._biome_chain(false)})
	rx._set_delve_hot(true, rx._gate_hit)
	await _wait(10)
	await shot("rest_04_locked_gate")
	rx._on_deeper()
	await _wait(60)
	await shot("rest_05_locked_click")
	rx._dialog.dismiss()
	rx.apply_exit_mode(true, true, false, {"biome": "Verdant Hollow", "n": 0, "quota": 5, "hidden": true, "next": "Crystal Cavern", "next_id": "b2", "portal_alive": true, "lights_lit": 5, "chain": main._biome_chain(true)})
	rx._do_deeper()
	for i in 6:
		await _wait(11)
		await shot("rest_06_walk_%d" % i)


## The way down open: the pot's own lesson, the portal tag, and a whole soup.
func _sec_soup() -> void:
	await _to_rest(true)
	main._outing.will.points = int(main._will_plan()[2].at)
	main._will_reveal()
	main._refresh()
	var rx = main.rope_exit
	var said := 0
	var calm := 0
	for i in 2400:
		await process_frame
		if main.will_card != null and main.will_card.is_open():
			if i % 40 == 0:
				main.will_card.close_card()
			continue
		if rx.lesson_open():
			calm = 0
			if i % 60 == 40:
				while rx._dialog._typing:
					rx._dialog.advance_or_pick()
				await _wait(3)
				await shot("soup_01_line_%02d" % said)
				said += 1
				rx._dialog.advance_or_pick()
		calm += 1
		if calm > 150 and main.soup_waiting():
			break
	await shot("soup_02_ready")
	for pair in [["pot", rx.soup._pot_hit], ["gate", rx._gate_hit]]:
		Input.warp_mouse((pair[1] as Control).get_global_rect().get_center())
		(pair[1] as Control).mouse_entered.emit()
		await _wait(20)
		await shot("soup_03_hover_%s" % pair[0])
		Input.warp_mouse(Vector2(700, 1030))
		(pair[1] as Control).mouse_exited.emit()
		await _wait(5)
	main.soup_cook()
	var n := 0
	for i in 1500:
		await process_frame
		if i % 45 == 20 and n < 14:
			await shot("soup_04_cook_%02d" % n)
			n += 1
		if i % 90 == 80:
			if rx.soup._draft.visible:
				rx.soup._picked = int(rx.soup._draft.draft_cards()[0].uid)
			elif rx.soup._trees.visible:
				rx.soup._picked = {}
		if main._soup_done:
			break
	await _wait(30)
	await shot("soup_05_done")
	rx._do_deeper()
	for i in 6:
		await _wait(9)
		await shot("soup_06_walk_%d" % i)


func _sec_unlock() -> void:
	await _clear_title()
	cab.visible = false
	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	print("first three: ", plan[0].items, plan[1].items, plan[2].items)
	main._will_show_notch(plan[0])
	for i in 12:
		await _wait(13)
		await shot("unlock_01_%02d" % i)
	for s in main.will_card._slots:
		s.read(true)
	await _wait(3)
	await shot("unlock_01_read")
	main.will_card.close_card()
	await _wait(40)
	var gold: Dictionary = {}
	var big: Dictionary = plan[0]
	for n in plan:
		if str(n["opens"]) != "" and gold.is_empty():
			gold = n
		if n["items"].size() + n["monsters"].size() > big["items"].size() + big["monsters"].size():
			big = n
	main._will_show_notch(gold)
	await _wait(260)
	await shot("unlock_02_gold")
	main.will_card.close_card()
	await _wait(40)
	main._will_show_notch(big)
	await _wait(30)
	main.will_card._finish_reveal()
	await _wait(30)
	await shot("unlock_03_most")


func _sec_flip() -> void:
	await _to_rest(false)
	main.rope_exit.hide_exit()
	main.phase = "ready"
	main._outing.will.points = 6
	main._will_seen = 1
	main._refresh()
	main._will_note("beaten", 0)
	main._will_tick_soon()
	for i in 6:
		await _wait(14)
		await shot("flip_0_%d" % i)
	await _wait(60)
	main._outing.will.points = 9
	main._will_tick_soon()
	for i in 24:
		await _wait(13)
		await shot("flip_1_%02d" % i)


func _sec_settings() -> void:
	await _wait(20)
	if main.playtest_intro is CanvasItem:
		main.playtest_intro.visible = false
	var hub = main.playtest_hub
	hub.visible = true
	var ts = hub._title_screen
	ts.open_settings()
	await _wait(40)
	await shot("settings_01_main")
	var p = ts.settings_panel_node()
	for page in ["video", "keys", "sound"]:
		p.show_page(page)
		await _wait(30)
		await shot("settings_02_%s" % page)
		if page == "video":
			var strip := Image.create(1376, 7 * 108, false, Image.FORMAT_RGB8)
			var n := 0
			for b in p._video_page.get_children():
				if not b.has_meta("preview"):
					continue
				b.mouse_entered.emit()
				await _wait(14)
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				strip.blit_rect(img, Rect2i(p.preview_node().get_global_rect()), Vector2i((n % 2) * 688, int(n / 2) * 108))
				n += 1
			strip.save_jpg(dir + "/settings_previews.jpg", 0.92)
	p.show_page("main")
	await _wait(5)
	if p._btn_play_data != null:
		var was: String = p._btn_play_data.text
		await _click(p._btn_play_data.get_global_rect().get_center())
		print("play data real click: ", was, " -> ", p._btn_play_data.text)
	await _wait(20)
	await shot("settings_03_play_data")


func _sec_pause() -> void:
	await _clear_title()
	cab.nib_first_done = true
	cab.show_menu("main")
	await _wait(20)
	main.settings_ui.open_menu(true)
	await _wait(40)
	await shot("settings_04_pause")
	var q = main.settings_ui.settings_panel_node()
	if q._btn_play_data != null:
		await _click(q._btn_play_data.get_global_rect().get_center())
		await _wait(10)
		await shot("settings_04_pause_play_data")
	for page in ["video", "keys"]:
		q.show_page(page)
		await _wait(30)
		await shot("settings_05_pause_%s" % page)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await _wait(3)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir + "/" + id + ".jpg", 0.92)
	print("shot ", id)


func _sec_trophy() -> void:
	await _clear_title()
	cab.intro_seen = true
	cab.tutorial_done = true
	cab.nib_first_done = true
	cab.items_by_id = main.items_by_id
	cab.tex_by_item = main.tex_by_item
	cab.show_menu("hall")
	await _wait(60)
	cab._homecoming_kind = "win"
	cab.bank_pending = ["shield", "crossbow"]
	for id in cab.bank_pending:
		cab._bank_hold[id] = true
		main._campaign.state["banked"][id] = true
	cab._play_bank_sequence()
	var n := 0
	for i in 1500:
		await process_frame
		if cab._dialog != null and cab._dialog.visible and i % 10 == 0:
			cab._dialog.advance_or_pick()
		var flying := false
		for c in cab.find_children("*", "Sprite2D", true, false):
			if (c as Sprite2D).texture != null and (c as Sprite2D).texture.resource_path.contains("swoosh_"):
				flying = true
		if flying and i % 4 == 0 and n < 16:
			await shot("trophy_%02d" % n)
			n += 1


func _sec_splash() -> void:
	await _clear_title()
	for pair in [["Verdant Hollow", "b1"], ["Crystal Cavern", "b2"]]:
		var sp = load("res://scripts/ui/biome_splash.gd").new()
		root.add_child(sp)
		sp.play_in(pair[1], {"biome_name": pair[0], "dungeon_index": 3, "delves": 2})
		await _wait(80)
		await shot("splash_%s" % pair[1])
		sp.queue_free()
		await _wait(5)
