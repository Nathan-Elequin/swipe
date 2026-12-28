extends SceneTree
## Slice 5 stuck helper — live main.tscn checks for pulse visibility, hint overlap,
## and clear-on-stop. Catches Cherry fails that source-only tests miss.
##
## Run: godot --headless --path . --script res://scripts/dev/stuck_helper_live_selftest.gd
## Expect STUCK_HELPER_LIVE_OK.
##
## Never preload this from runtime code (web export excludes scripts/dev).

const MAIN_SCENE := "res://scenes/main.tscn"

var failed := false
var main: Node = null


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await _boot()
	if main == null:
		_fail("main did not boot")
		_done()
		return
	await _pulse_lands_on_visible_spin()
	await _hint_waits_and_clears_hud()
	await _clear_drops_hint_before_settings()
	_done()


func _boot() -> void:
	var err: Error = change_scene_to_file(MAIN_SCENE)
	if err != OK:
		return
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for _i in 30:
		await process_frame
	paused = false


## Cherry: pulse=false because clear ran after assigning the target.
func _pulse_lands_on_visible_spin() -> void:
	var staged: String = str(main.qa_staging_fight(["mouse", "goblin", "dragon"], "mouse", ["shield", "sai"], false))
	_check("stage quiet board", staged.begins_with("ok"), staged)
	if main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	main.stuck_helper_review_pulse()
	for _i in 8:
		await process_frame
	_check("pulse_active true", bool(main.stuck_helper_pulse_active()))
	var spin = main.get("btn_spin")
	_check("Spin visible under pulse", spin != null and bool(spin.visible))
	var target = main.get("_stuck_pulse_target")
	_check("pulse target is Spin", target == spin)
	_check("pulse tween or reduce tint kept target", target != null and is_instance_valid(target))


## Cherry: hint covered Dragon / Firebreather; must wait for lamp click.
func _hint_waits_and_clears_hud() -> void:
	var staged: String = str(main.qa_staging_fight(["dragon", "goblin", "mouse"], "dragon", ["shield", "sai"], false))
	_check("stage lethal board", staged.begins_with("ok"), staged)
	main.hp = 1
	main.blk = 0
	main.moves_left = maxi(2, int(main.moves_left))
	main.phase = "fighting"
	if "in_delve" in main:
		main.in_delve = true
	## Clear busy flags that make stuck_helper.hint return {}.
	if "_spin_inflight" in main:
		main._spin_inflight = false
	if "_item_hold" in main:
		main._item_hold = false
	if main.has_method("_refresh"):
		main._refresh()
	for _i in 6:
		await process_frame
	if main.has_method("stuck_helper_review_clear"):
		main.stuck_helper_review_clear()
	main.stuck_helper_review_hint()
	for _i in 6:
		await process_frame
	_check("lamp waiting (hint hidden)", bool(main.stuck_helper_lamp_waiting()))
	## Click the lamp the same way the player does.
	if main.has_method("_stuck_on_lamp_pressed"):
		main._stuck_on_lamp_pressed()
	for _i in 8:
		await process_frame
	var hint_r: Rect2 = main.stuck_helper_hint_rect() if main.has_method("stuck_helper_hint_rect") else Rect2()
	var hint_txt := ""
	var tip = main.get("_stuck_hint_label")
	if tip != null:
		hint_txt = str(tip.text)
	_check("hint visible after click", hint_r.size.x > 1.0 and hint_r.size.y > 1.0, "rect=%s text=%s" % [str(hint_r), hint_txt])
	_check("hint clear of HUD keepouts", bool(main.stuck_helper_hint_clear_of_hud()))
	## Monster board band (center) — the Dragon plate lives here, not the whole wheel node.
	if hint_r.size.x > 1.0:
		var vp: Vector2 = root.get_visible_rect().size
		var board := Rect2(vp.x * 0.18, vp.y * 0.08, vp.x * 0.64, vp.y * 0.55)
		_check("hint does not cover monster board", not hint_r.intersects(board), "hint=%s board=%s" % [str(hint_r), str(board)])
	var copy_btn: Control = main.get_node_or_null("CopyHandTag") as Control
	if copy_btn != null and copy_btn.visible and hint_r.size.x > 1.0:
		_check("hint does not cover Copy my hand", not hint_r.intersects(copy_btn.get_global_rect()))


## Cherry: stop-2 hint stayed over Settings stop 3.
func _clear_drops_hint_before_settings() -> void:
	## Assume a hint is already open from the prior case; if not, open one.
	if main.stuck_helper_hint_rect().size == Vector2.ZERO:
		main.stuck_helper_review_hint()
		await process_frame
		main._stuck_on_lamp_pressed()
		for _i in 4:
			await process_frame
	_check("hint up before clear", main.stuck_helper_hint_rect().size.x > 1.0)
	main.stuck_helper_review_settings()
	for _i in 8:
		await process_frame
	_check("hint gone after settings review", main.stuck_helper_hint_rect().size == Vector2.ZERO)
	_check("lamp gone after settings review", not bool(main.get("_stuck_lamp_shown")))
	_check("pulse gone after settings review", not bool(main.stuck_helper_pulse_active()))
	var menu = main.settings_ui
	_check("settings menu open", menu != null and bool(menu.visible))
	if menu != null:
		_check("left pause root", str(menu.get("_page")) == "settings")


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("ok  ", label)
		return
	failed = true
	if detail != "":
		print("FAIL ", label, " — ", detail)
	else:
		print("FAIL ", label)


func _fail(msg: String) -> void:
	failed = true
	print("FAIL ", msg)


func _done() -> void:
	print("STUCK_HELPER_LIVE_FAIL" if failed else "STUCK_HELPER_LIVE_OK")
	quit(1 if failed else 0)
