extends SceneTree
## Wave visual UI bugs: intro title beat overlap, Rest Area Goal vs BiomeChain,
## Locked bubble dismiss on modal, Video Reset clickability.
## Run: godot --headless --path . --script res://scripts/dev/wave_visual_ui_bugs_selftest.gd
## Expect: WAVE_VISUAL_UI_BUGS_OK

const OK_MARK := "WAVE_VISUAL_UI_BUGS_OK"
const FAIL_MARK := "WAVE_VISUAL_UI_BUGS_FAIL"
const INTRO := preload("res://scripts/playtest_intro.gd")
const BIOME_CHAIN := preload("res://scripts/ui/biome_chain.gd")
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")
const DIALOG := preload("res://scripts/cabin/cabin_dialog.gd")
const WILL := preload("res://scripts/cabin/will_overlay.gd")
const VIEW := Vector2(1680.0, 1040.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await _intro_title_no_overlap()
	await _rest_goal_vs_biome_chain()
	await _locked_bubble_dismisses_on_modal()
	await _video_reset_clickable()
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _intro_title_no_overlap() -> void:
	var intro = INTRO.new()
	root.add_child(intro)
	intro.setup(null, null, null, null)
	await process_frame
	intro.open_intro()
	while intro.step < 3 and intro.visible:
		intro.call("_advance")
		await process_frame
	## Force a layout tick after the title beat is showing.
	for _i in 3:
		intro.call("_place_talk")
		await process_frame
	_check("title beat is active", intro._tag() == "title", str(intro._tag()))
	_check("preview panel visible", intro._panel != null and intro._panel.visible)
	_check("talk box visible", intro._talk != null and intro._talk.visible)
	_check("caption present", intro._caption != null and str(intro._caption.text).strip_edges() != "")
	var panel_r := Rect2(intro._panel.global_position, intro._panel.size)
	var talk_r := Rect2(intro._talk.global_position, intro._talk.size)
	_check(
		"preview+caption rect has zero intersection with talk box",
		not panel_r.intersects(talk_r),
		"panel=%s talk=%s" % [panel_r, talk_r]
	)
	## Caption must sit inside the panel stack (VBox), so clearing the panel clears the caption.
	if intro._caption != null:
		var cap_r := Rect2(intro._caption.global_position, intro._caption.size)
		_check(
			"caption has zero intersection with talk box",
			not cap_r.intersects(talk_r),
			"caption=%s talk=%s" % [cap_r, talk_r]
		)
	intro.queue_free()
	await process_frame


func _rest_goal_vs_biome_chain() -> void:
	## Goal ring top-left vs BiomeChain box — structural clear + live rects.
	var goal_box := Rect2(
		GOAL.CORNER_MARGIN,
		GOAL.CLEAR_TOP,
		GOAL.RING_SIZE.x,
		GOAL.RING_SIZE.y
	)
	_check(
		"BiomeChain BOX clears the Goal ring constants",
		not BIOME_CHAIN.BOX.intersects(goal_box.grow(4.0)),
		"goal=%s chain=%s" % [goal_box, BIOME_CHAIN.BOX]
	)
	_check("BiomeChain backing is fully opaque", BIOME_CHAIN.BACK.a >= 0.999)

	var cabin: Node = load("res://scripts/home_cabin.gd").new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	cabin.reduce_motion = true
	var rope = ROPE.new()
	root.add_child(rope)
	rope.setup(cabin, {})
	rope.open_exit(1, [])
	rope.apply_exit_mode(true, true, false, {
		"biome": "Verdant Hollow",
		"next_id": "b2",
		"portal_alive": true,
		"chain": [
			{"name": "Verdant Hollow", "state": "here"},
			{"name": "Crystal Cavern", "state": "open"},
			{"name": "Ashen Crypt", "state": "shut"},
			{"name": "Cinder Forge", "state": "shut"},
			{"name": "Shadow Abyss", "state": "shut"},
		],
	})
	await process_frame
	var chain = rope.get("_chain")
	_check("BiomeChain exists", chain != null)
	_check("BiomeChain visible in campaign rest", chain != null and chain.visible)
	var sub = rope.get("_sub")
	_check(
		"loot-tip subtitle hidden while BiomeChain is drawn",
		sub == null or not sub.visible
	)
	## Live Goal icon on a high canvas layer, same corner.
	var layer := CanvasLayer.new()
	layer.layer = 220
	root.add_child(layer)
	var icon = GOAL.new()
	layer.add_child(icon)
	icon.setup()
	icon.apply_state(1, false, false, false)
	icon.visible = true
	await process_frame
	var goal_r: Rect2 = icon.get_global_rect()
	## Ring-only size at rest.
	goal_r.size = GOAL.RING_SIZE
	var chain_r := Rect2(chain.global_position, chain.size)
	_check(
		"live Goal ring has zero intersection with BiomeChain",
		not goal_r.intersects(chain_r),
		"goal=%s chain=%s" % [goal_r, chain_r]
	)
	icon.queue_free()
	layer.queue_free()
	rope.queue_free()
	cabin.queue_free()
	await process_frame


func _locked_bubble_dismisses_on_modal() -> void:
	var cabin: Node = load("res://scripts/home_cabin.gd").new()
	cabin.set("_persist_writes", false)
	cabin.set_process(false)
	cabin.set_physics_process(false)
	root.add_child(cabin)
	cabin.call("_apply_defaults")
	## Build a dialog the same way the cabin does.
	var dialog = DIALOG.new()
	root.add_child(dialog)
	dialog.setup(cabin)
	cabin.set("_dialog", dialog)
	await process_frame
	dialog.say_bubble("cabin.locked")
	await process_frame
	_check("locked bubble shows after say_bubble", dialog.bubble_showing())
	## Opening Will (key_modal) must clear it.
	var will = WILL.new()
	root.add_child(will)
	will.setup(cabin, {})
	will.open_will()
	await process_frame
	await process_frame
	_check(
		"locked bubble hides when Grandpa's Will opens",
		not dialog.bubble_showing()
	)
	will.close()
	## close() awaits the overlay tween — wait until the key_modal is actually gone.
	var end_ms: int = Time.get_ticks_msec() + 4000
	while will.visible and Time.get_ticks_msec() < end_ms:
		await process_frame
	await process_frame
	_check("Will overlay finished closing", not will.visible)
	dialog.say_bubble("cabin.locked")
	await process_frame
	_check("bubble can show again after Will closes", dialog.bubble_showing())
	dialog.dismiss()
	await process_frame
	_check("dismiss() clears the bubble", not dialog.bubble_showing())
	dialog.say_bubble("cabin.locked")
	await process_frame
	cabin.call("_dismiss_locked_bubble")
	await process_frame
	_check("cabin dismiss helper clears the bubble", not dialog.bubble_showing())
	will.queue_free()
	dialog.queue_free()
	cabin.queue_free()
	await process_frame


func _video_reset_clickable() -> void:
	var p = PANEL.new()
	root.add_child(p)
	p.setup(null)
	p.show_page("video")
	await process_frame
	await process_frame
	var reset: Button = p._btn_video_reset
	_check("Reset button exists", reset != null)
	if reset == null:
		p.queue_free()
		await process_frame
		return
	_check("Reset is visible on Video page", reset.visible and reset.is_visible_in_tree())
	_check(
		"Reset mouse_filter is STOP",
		reset.mouse_filter == Control.MOUSE_FILTER_STOP,
		str(reset.mouse_filter)
	)
	_check("Reset has a real hit rect", reset.size.x >= 32.0 and reset.size.y >= 24.0, str(reset.size))
	var center_local: Vector2 = reset.position + reset.size * 0.5
	var blockers: Array = []
	for c in p._video_page.get_children():
		if c == reset or not (c is Control):
			continue
		var ctl := c as Control
		if not ctl.visible:
			continue
		if ctl.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if Rect2(ctl.position, ctl.size).has_point(center_local):
			blockers.append(ctl.name)
	_check(
		"no Video-page control steals clicks at Reset center",
		blockers.is_empty(),
		str(blockers)
	)
	_check(
		"Video page mouse_filter is not IGNORE",
		p._video_page.mouse_filter != Control.MOUSE_FILTER_IGNORE
	)
	## Press path: Fullscreen label must return to off when Reset fires.
	p._btn_fullscreen.text = "Fullscreen: on"
	p.reduce_motion = true
	reset.pressed.emit()
	await process_frame
	_check(
		"pressing Reset clears Fullscreen UI to off",
		str(p._btn_fullscreen.text).to_lower().find("off") >= 0,
		str(p._btn_fullscreen.text)
	)
	_check("pressing Reset clears reduce motion", not p.reduce_motion)
	p.queue_free()
	await process_frame
