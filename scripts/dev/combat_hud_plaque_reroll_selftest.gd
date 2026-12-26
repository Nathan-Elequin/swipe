extends SceneTree
## Focused combat HUD + wheel chrome locks at 1680×1040:
## 1) Hide log [L] / ? clear of Playtest Goal ring
## 2) Endless floor + best labels inside wooden plaque inner bounds
## 3) Combat HUD blue reroll counter stays hidden (draft owns rerolls)
## 4) Living wheel seats keep nameplate / HP / Attack when Pick-2 opens
## Run: godot --headless --path . --script res://scripts/dev/combat_hud_plaque_reroll_selftest.gd
## Expect COMBAT_HUD_PLAQUE_REROLL_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const VIEW := Vector2(1680, 1040)
const VIEW_FRAME := preload("res://scripts/ui/view_frame.gd")
const ENDLESS_HUD := preload("res://scripts/ui/endless_hud.gd")
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const WHEEL := preload("res://scripts/boss_wheel.gd")

var failed := false


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_src_contracts()
	await _endless_plaque_layout()
	await _goal_vs_log_layout()
	await _living_seat_chrome()
	await _live_combat_hud()
	if failed:
		print("COMBAT_HUD_PLAQUE_REROLL_FAIL")
		quit(1)
		return
	print("COMBAT_HUD_PLAQUE_REROLL_OK")
	## Skip SceneTree teardown of Main (same late abort pattern as outer chrome).
	OS.kill(OS.get_process_id())


func _src_contracts() -> void:
	var vf := FileAccess.get_file_as_string("res://scripts/ui/view_frame.gd")
	_check("LOG_BTN_Y is 104", vf.find("LOG_BTN_Y := 104.0") >= 0)
	_check("RULES_BTN_Y is 104", vf.find("RULES_BTN_Y := 104.0") >= 0)
	_check("goal clear lane comment", vf.find("16 + 78 + 10") >= 0)

	var hud := FileAccess.get_file_as_string("res://scripts/ui/endless_hud.gd")
	_check("plaque inner helpers", hud.find("plaque_inner_rect") >= 0 and hud.find("plaque_rect") >= 0)
	_check("centered floor labels", hud.find("HORIZONTAL_ALIGNMENT_CENTER") >= 0)
	_check("layout inside plaque", hud.find("_layout_inside_plaque") >= 0)
	_check("not Dungeon Delve Score rename", hud.find("Dungeon Delve Score") < 0)

	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("E10 hide combat HUD reroll", main.find("Wave 2 E10") >= 0)
	_check("reroll badge forced off", main.find("reroll_badge.visible = false") >= 0)
	_check("pick-2 clears living chrome", main.find("ensure_living_chrome") >= 0)
	_check("draft still owns set_reroll", main.find("set_reroll") >= 0)

	var wheel := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("ensure_living_chrome helper", wheel.find("func ensure_living_chrome") >= 0)
	_check("living seat chrome early-return guard", wheel.find("Living replacement on a collapsing seat") >= 0 \
		or wheel.find("Stale collapse on a living seat") >= 0)


func _endless_plaque_layout() -> void:
	var hud: CanvasLayer = ENDLESS_HUD.new()
	root.add_child(hud)
	await process_frame
	hud.show_floor(1, 1, false)
	await process_frame
	await process_frame
	_check("endless visible", hud.visible)
	var plaque: Control = hud.get_node_or_null("Root/EndlessPlaque") as Control
	var n_lab: Label = hud.get_node_or_null("Root/DungeonN") as Label
	var best_lab: Label = hud.get_node_or_null("Root/Best") as Label
	_check("plaque node", plaque != null)
	_check("floor label", n_lab != null and n_lab.text.find("1") >= 0)
	_check("best label", best_lab != null and best_lab.text.to_lower().find("best") >= 0)
	if plaque == null or n_lab == null or best_lab == null:
		hud.queue_free()
		await process_frame
		return
	var pr: Rect2 = plaque.get_global_rect()
	var nr: Rect2 = n_lab.get_global_rect()
	var br: Rect2 = best_lab.get_global_rect()
	var design := Rect2(Vector2.ZERO, VIEW)
	_check("plaque in viewport", design.encloses(pr.grow(-0.5)))
	_check("floor in viewport", design.encloses(nr.grow(-0.5)))
	_check("best in viewport", design.encloses(br.grow(-0.5)))
	## Labels sit strictly inside the wooden plaque (not off to the right of it).
	_check("floor inside plaque", pr.grow(1.0).encloses(nr))
	_check("best inside plaque", pr.grow(1.0).encloses(br))
	if hud.has_method("plaque_inner_rect"):
		var inner_local: Rect2 = hud.plaque_inner_rect()
		var root_n: Control = hud.get_node_or_null("Root") as Control
		var origin: Vector2 = root_n.global_position if root_n != null else Vector2.ZERO
		var inner := Rect2(origin + inner_local.position, inner_local.size)
		## Label control boxes + outline can sit a few px past the opaque bbox;
		## centers and a small grow still prove the text is inside the wood.
		_check("floor center inside plaque inner", inner.has_point(nr.get_center()))
		_check("best center inside plaque inner", inner.has_point(br.get_center()))
		_check("floor inside plaque inner", inner.grow(6.0).encloses(nr))
		_check("best inside plaque inner", inner.grow(6.0).encloses(br))
	## Clear of BuildStamp band (top-right y≈4–22).
	_check("plaque below build stamp band", pr.position.y >= 24.0, "y=%s" % pr.position.y)
	var skull: Node = hud.get_node_or_null("Root/SkullCoin")
	if skull is Node2D:
		var sp: Vector2 = (skull as Node2D).global_position
		_check("skull aligns with plaque", pr.grow(40.0).has_point(sp), "skull=%s plaque=%s" % [sp, pr])
	hud.queue_free()
	await process_frame


func _goal_vs_log_layout() -> void:
	## Standalone: Goal ring Rect2 vs Log / ? at VIEW_FRAME constants.
	var stage := Control.new()
	stage.size = VIEW
	stage.custom_minimum_size = VIEW
	root.add_child(stage)
	var goal: Control = GOAL.new()
	stage.add_child(goal)
	goal.setup()
	goal.apply_state(C.TIER_DEEPER, false, false, false)
	await process_frame
	var log_btn := Button.new()
	log_btn.text = "Hide log [L]"
	log_btn.position = Vector2(VIEW_FRAME.LOG_BTN_GAP, VIEW_FRAME.LOG_BTN_Y)
	log_btn.size = Vector2(120, VIEW_FRAME.TOUCH_MIN)
	stage.add_child(log_btn)
	var rules := Button.new()
	rules.text = "?"
	rules.position = Vector2(log_btn.position.x + log_btn.size.x + 6.0, VIEW_FRAME.RULES_BTN_Y)
	rules.size = Vector2(VIEW_FRAME.TOUCH_MIN, VIEW_FRAME.TOUCH_MIN)
	stage.add_child(rules)
	var log_panel := Panel.new()
	log_panel.position = Vector2(VIEW_FRAME.LOG_BTN_GAP, VIEW_FRAME.LOG_Y)
	log_panel.size = Vector2(VIEW_FRAME.LOG_W, 400)
	stage.add_child(log_panel)
	await process_frame
	var gr: Rect2 = goal.get_global_rect()
	var lr: Rect2 = log_btn.get_global_rect()
	var rr: Rect2 = rules.get_global_rect()
	var pr: Rect2 = log_panel.get_global_rect()
	var design := Rect2(Vector2.ZERO, VIEW)
	_check("goal ring on", goal.visible and gr.size.x >= 70.0)
	_check("hide log below goal clear lane", lr.position.y >= 104.0 - 0.5, "y=%s" % lr.position.y)
	_check("hide log clear of goal", not lr.intersects(gr), "log=%s goal=%s" % [lr, gr])
	_check("? clear of goal", not rr.intersects(gr), "rules=%s goal=%s" % [rr, gr])
	_check("hide log clear of log panel", not lr.intersects(pr), "log=%s panel=%s" % [lr, pr])
	_check("? clear of log panel", not rr.intersects(pr))
	_check("hide log in viewport", design.encloses(lr.grow(-0.5)))
	_check("? in viewport", design.encloses(rr.grow(-0.5)))
	stage.queue_free()
	await process_frame


func _living_seat_chrome() -> void:
	var host := Control.new()
	host.size = Vector2(600, 600)
	root.add_child(host)
	var wheel = WHEEL.new()
	wheel.size = Vector2(520, 520)
	host.add_child(wheel)
	await process_frame
	var seats: Array = []
	for i in 6:
		seats.append({
			"kind": "monster",
			"card_id": "bounty_hunter" if i == 0 else "goblin",
			"name": "Bounty Hunter" if i == 0 else "Goblin",
			"hp": 4,
			"hp_max": 4,
			"atk": 2,
			"slot": str(i),
		})
	wheel.set_slices(seats, 0, "none")
	## Simulate stale collapse left on a living 12-o'clock seat when Pick-2 opens.
	wheel.slay_index = 0
	wheel.collapse = 0.85
	_check("stale collapse planted", wheel.slay_index == 0 and wheel.collapse > 0.4)
	wheel.ensure_living_chrome()
	_check("ensure clears slay_index", wheel.slay_index < 0)
	_check("ensure clears collapse", wheel.collapse <= 0.001)
	## set_slices with living replacement also clears.
	wheel.slay_index = 0
	wheel.collapse = 1.0
	wheel.set_slices(seats, 0, "none")
	_check("set_slices living clears slay", wheel.slay_index < 0)
	_check("set_slices living clears collapse", wheel.collapse <= 0.001)
	host.queue_free()
	await process_frame


func _live_combat_hud() -> void:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main.boots", main != null)
	if main == null:
		return
	for i in 20:
		await process_frame
	paused = false
	var staged: String = str(main.qa_staging_fight(
		["bounty_hunter", "goblin", "ogre", "skeleton", "slime", "rat"],
		"bounty_hunter",
		["shield"],
		false
	))
	_check("fight.staged", staged.begins_with("ok"), staged)
	main.in_tutorial = false
	main.in_delve = true
	if main._campaign != null:
		main._campaign_on = true
	## Force endless plaque + goal ring on for the combat HUD checks.
	if main.endless_hud != null and main.endless_hud.has_method("show_floor"):
		main.endless_hud.show_floor(1, 1, false)
	if main.playtest_goal_icon != null and main.playtest_goal_icon.has_method("apply_state"):
		main.playtest_goal_icon.apply_state(C.TIER_DEEPER, false, false, false)
		main.playtest_goal_icon.visible = true
	main._log_open = true
	main._sync_log_panel()
	main._layout_play_field()
	main._sync_reroll_badge()
	for i in 8:
		await process_frame

	## 1) Hide log / ? clear of goal ring.
	_check("log_btn exists", main.log_btn != null and main.log_btn.visible)
	_check("rules_btn exists", main.rules_btn != null and main.rules_btn.visible)
	_check("goal exists", main.playtest_goal_icon != null and main.playtest_goal_icon.visible)
	if main.log_btn != null and main.playtest_goal_icon != null:
		var lr: Rect2 = main.log_btn.get_global_rect()
		var gr: Rect2 = main.playtest_goal_icon.get_global_rect()
		_check("live hide-log clear of goal", not lr.intersects(gr), "log=%s goal=%s" % [lr, gr])
		_check("live hide-log y>=104", lr.position.y >= 103.5, "y=%s" % lr.position.y)
		_check("live hide-log in viewport",
			lr.position.x >= 0.0 and lr.end.x <= VIEW.x + 2.0 and lr.position.y >= 0.0 and lr.end.y <= VIEW.y + 2.0)
	if main.rules_btn != null and main.playtest_goal_icon != null:
		var rr: Rect2 = main.rules_btn.get_global_rect()
		var gr2: Rect2 = main.playtest_goal_icon.get_global_rect()
		_check("live ? clear of goal", not rr.intersects(gr2), "rules=%s goal=%s" % [rr, gr2])
		_check("live ? in viewport",
			rr.position.x >= 0.0 and rr.end.x <= VIEW.x + 2.0 and rr.position.y >= 0.0 and rr.end.y <= VIEW.y + 2.0)
	if main.log_btn != null and main.log_label != null and main.log_label.visible:
		_check("hide-log clear of combat log panel",
			not main.log_btn.get_global_rect().intersects(main.log_label.get_global_rect()))

	## 2) Endless floor labels inside plaque.
	if main.endless_hud != null and main.endless_hud.visible:
		var plaque: Control = main.endless_hud.get_node_or_null("Root/EndlessPlaque") as Control
		var n_lab: Label = main.endless_hud.get_node_or_null("Root/DungeonN") as Label
		var best_lab: Label = main.endless_hud.get_node_or_null("Root/Best") as Label
		if plaque != null and n_lab != null and best_lab != null:
			var pr: Rect2 = plaque.get_global_rect()
			_check("live floor inside plaque", pr.grow(1.0).encloses(n_lab.get_global_rect()))
			_check("live best inside plaque", pr.grow(1.0).encloses(best_lab.get_global_rect()))

	## 3) Combat HUD reroll badge hidden (draft still has its own control).
	if main.reroll_badge != null:
		_check("combat HUD reroll hidden", not main.reroll_badge.visible)
	## Draft reroll wiring still present.
	_check("draft ui exists", main.delve_draft_ui != null)

	## 4) Living seats: plant stale collapse, open Pick-2 path chrome reset.
	if main.wheel_view != null and main.wheel.size() >= 1:
		main.wheel_view.slay_index = 0
		main.wheel_view.collapse = 0.9
		if main.wheel_view.has_method("ensure_living_chrome"):
			main.wheel_view.ensure_living_chrome()
		_check("live living chrome cleared slay", int(main.wheel_view.slay_index) < 0)
		_check("live living chrome cleared collapse", float(main.wheel_view.collapse) <= 0.001)
		## Every living seat still reports monster + hp for chrome draw.
		var living := 0
		for s in main.wheel:
			if typeof(s) != TYPE_DICTIONARY:
				continue
			if str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
				living += 1
		_check("living seats present", living >= 1, "living=%s" % living)


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed = true
		print("  FAIL ", label, ((" — " + detail) if detail != "" else ""))
