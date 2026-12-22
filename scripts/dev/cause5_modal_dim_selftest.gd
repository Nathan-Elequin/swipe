extends SceneTree
## Cause 5 — dim HUD / signs while any visible `key_modal` pop-up is open.
## Boots real Main. With no modal: goal / Will strip / modal_dim stay undimmed.
## Opening Welcome, Settings/Pause, Will reveal, or Commitment picker dims
## background HUD (goal box alpha ~0.28) while the modal stays at full brightness.
## Closing restores. Nib talk / playfield are never key_modal.
## Run: godot --headless --path . --script res://scripts/dev/cause5_modal_dim_selftest.gd
## Expect: CAUSE5_MODAL_DIM_OK

const OK_MARK := "CAUSE5_MODAL_DIM_OK"
const FAIL_MARK := "CAUSE5_MODAL_DIM_FAIL"
const MODAL_DIM := preload("res://scripts/ui/modal_dim.gd")
const INTRO := preload("res://scripts/playtest_intro.gd")
const WILL_CARD := preload("res://scripts/ui/will_reveal_card.gd")
const MAIN_SCENE := "res://scenes/main.tscn"
const VIEW := Vector2(1680.0, 1040.0)
const DIM_LO := 0.24
const DIM_HI := 0.34


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_source(rows, failed) or failed
	failed = await _check_real_main(rows, failed) or failed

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


func _approx_dim(a: float) -> bool:
	return a >= DIM_LO and a <= DIM_HI


func _check_source(rows: Array, failed: bool) -> bool:
	var dim_src := FileAccess.get_file_as_string("res://scripts/ui/modal_dim.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var scan_src := FileAccess.get_file_as_string("res://scripts/keys/key_scan.gd")
	var guide_src := FileAccess.get_file_as_string("res://scripts/tutorial_guide.gd")
	failed = _check(rows, failed, "src.modal_dim_exists",
		dim_src.find("DIM_GROUP") >= 0
		and dim_src.find("key_modal") >= 0
		and dim_src.find("DIM_ALPHA") >= 0) or failed
	failed = _check(rows, failed, "src.main_wires_modal_dim",
		main_src.find("modal_dim") >= 0
		and main_src.find("scripts/ui/modal_dim.gd") >= 0) or failed
	failed = _check(rows, failed, "src.key_modal_unchanged",
		scan_src.find("MODAL_GROUP") >= 0
		and scan_src.find("func blocking_root") >= 0) or failed
	## Nib's normal talk must never join key_modal (Cause 7 contract).
	failed = _check(rows, failed, "src.tutorial_guide_not_key_modal",
		guide_src.find("add_to_group(\"key_modal\")") < 0
		and guide_src.find("add_to_group('key_modal')") < 0) or failed
	return failed


func _boot_main() -> Node:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	return main


func _hide_modal(n: Node) -> void:
	## Force-hide so close tweens cannot leave a key_modal visible_in_tree.
	if n == null or not is_instance_valid(n):
		return
	if n is CanvasItem:
		(n as CanvasItem).visible = false


func _settle(main: Node) -> void:
	_hide_modal(main.playtest_intro)
	if main.playtest_hub != null and main.playtest_hub.visible:
		main.playtest_hub.close_hub()
	_hide_modal(main.settings_ui)
	_hide_modal(main.playtest_commitment_picker)
	_hide_modal(main.playtest_feedback)
	if "will_card" in main:
		_hide_modal(main.will_card)
	## Title settings host (also key_modal) if the hub built it.
	if main.playtest_hub != null:
		var host: Node = main.playtest_hub.get_node_or_null("SettingsScreen")
		_hide_modal(host)
	await process_frame
	await process_frame
	## ModalDim._process runs after visibility flips.
	await process_frame


func _ensure_goal(main: Node) -> CanvasItem:
	if main.playtest_goal_icon == null:
		return null
	main.playtest_goal_icon.visible = true
	main.playtest_goal_icon.modulate = Color.WHITE
	return main.playtest_goal_icon as CanvasItem


func _ensure_will_strip(main: Node) -> CanvasItem:
	var strip = main._will_scroll()
	if strip == null:
		return null
	strip.visible = true
	strip.modulate = Color.WHITE
	return strip as CanvasItem


func _check_undimmed(rows: Array, failed: bool, tag: String, main: Node, goal: CanvasItem, strip: CanvasItem) -> bool:
	failed = _check(rows, failed, "%s.modal_dim_present" % tag,
		main.modal_dim != null) or failed
	if main.modal_dim != null:
		## Let _process run one tick.
		await process_frame
		failed = _check(rows, failed, "%s.not_dimming" % tag,
			not main.modal_dim.is_dimming()) or failed
		failed = _check(rows, failed, "%s.any_modal_false" % tag,
			not MODAL_DIM.any_modal_open(self)) or failed
	if goal != null:
		failed = _check(rows, failed, "%s.goal_full_alpha" % tag,
			goal.modulate.a >= 0.95, "a=%.3f" % goal.modulate.a) or failed
	if strip != null:
		failed = _check(rows, failed, "%s.strip_full_alpha" % tag,
			strip.modulate.a >= 0.95, "a=%.3f" % strip.modulate.a) or failed
	return failed


func _check_dimmed(rows: Array, failed: bool, tag: String, main: Node, goal: CanvasItem, strip: CanvasItem, modal: CanvasItem) -> bool:
	await process_frame
	await process_frame
	failed = _check(rows, failed, "%s.dimming" % tag,
		main.modal_dim != null and main.modal_dim.is_dimming()) or failed
	failed = _check(rows, failed, "%s.any_modal_true" % tag,
		MODAL_DIM.any_modal_open(self)) or failed
	if goal != null:
		failed = _check(rows, failed, "%s.goal_dimmed" % tag,
			_approx_dim(goal.modulate.a), "a=%.3f" % goal.modulate.a) or failed
	if strip != null:
		failed = _check(rows, failed, "%s.strip_dimmed" % tag,
			_approx_dim(strip.modulate.a), "a=%.3f" % strip.modulate.a) or failed
	if modal != null:
		failed = _check(rows, failed, "%s.modal_full_bright" % tag,
			modal.modulate.a >= 0.95, "a=%.3f" % modal.modulate.a) or failed
		failed = _check(rows, failed, "%s.modal_in_key_modal" % tag,
			modal.is_in_group(MODAL_DIM.MODAL_GROUP)) or failed
	return failed


func _check_real_main(rows: Array, failed: bool) -> bool:
	var main: Node = await _boot_main()
	failed = _check(rows, failed, "real_main.boots", main != null) or failed
	if main == null:
		return failed
	for i in 30:
		await process_frame
	paused = false
	await _settle(main)

	var goal: CanvasItem = _ensure_goal(main)
	var strip: CanvasItem = _ensure_will_strip(main)
	failed = _check(rows, failed, "real_main.has_goal", goal != null) or failed
	failed = _check(rows, failed, "real_main.has_will_strip", strip != null) or failed
	failed = _check(rows, failed, "real_main.goal_in_dim_group",
		goal != null and goal.is_in_group(MODAL_DIM.DIM_GROUP)) or failed
	failed = _check(rows, failed, "real_main.strip_in_dim_group",
		strip != null and strip.is_in_group(MODAL_DIM.DIM_GROUP)) or failed

	## --- No modal: undimmed ---
	failed = await _check_undimmed(rows, failed, "idle", main, goal, strip) or failed

	## --- Welcome modal ---
	if main.playtest_intro == null:
		main.playtest_intro = INTRO.new()
		main.add_child(main.playtest_intro)
		main.playtest_intro.setup(null, null, null, null)
	var intro = main.playtest_intro
	intro.open_intro()
	await process_frame
	failed = await _check_dimmed(rows, failed, "welcome", main, goal, strip, intro) or failed
	_hide_modal(intro)
	await process_frame
	await process_frame
	failed = await _check_undimmed(rows, failed, "welcome_closed", main, goal, strip) or failed

	## --- Settings / Pause ---
	failed = _check(rows, failed, "settings.exists", main.settings_ui != null) or failed
	if main.settings_ui != null:
		main.settings_ui.open_menu(true)
		await process_frame
		failed = await _check_dimmed(rows, failed, "settings", main, goal, strip, main.settings_ui) or failed
		## close_menu awaits a slide tween; force-hide so the gate is deterministic.
		_hide_modal(main.settings_ui)
		await process_frame
		await process_frame
		failed = await _check_undimmed(rows, failed, "settings_closed", main, goal, strip) or failed

	## --- Grandpa's Will reveal ---
	if main.will_card == null:
		main.will_card = WILL_CARD.new()
		main.add_child(main.will_card)
	var card = main.will_card
	card.setup()
	card.visible = true
	card.modulate = Color.WHITE
	await process_frame
	failed = await _check_dimmed(rows, failed, "will_reveal", main, goal, strip, card) or failed
	_hide_modal(card)
	await process_frame
	await process_frame
	failed = await _check_undimmed(rows, failed, "will_reveal_closed", main, goal, strip) or failed

	## --- Commitment picker ---
	failed = _check(rows, failed, "commitment.exists",
		main.playtest_commitment_picker != null) or failed
	if main.playtest_commitment_picker != null:
		var pick = main.playtest_commitment_picker
		pick.open_picker("choose")
		await process_frame
		failed = await _check_dimmed(rows, failed, "commitment", main, goal, strip, pick) or failed
		_hide_modal(pick)
		await process_frame
		await process_frame
		failed = await _check_undimmed(rows, failed, "commitment_closed", main, goal, strip) or failed

	## Playfield Main itself must never be key_modal.
	failed = _check(rows, failed, "real_main.not_key_modal",
		not main.is_in_group(MODAL_DIM.MODAL_GROUP)) or failed
	return failed
