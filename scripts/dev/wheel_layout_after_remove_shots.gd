extends SceneTree
## Real-renderer proof: empty-deck defeat → equal 5-slice wheel; next Spin
## centers the facing Monster. Must use OpenGL (not headless dummy).
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/wheel_layout_after_remove_shots.gd

const ARTIFACTS := "/opt/cursor/artifacts"
const OUT_DIR := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const MAIN_SCENE := "res://scenes/main.tscn"

var main: Node


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	change_scene_to_file(MAIN_SCENE)
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		push_error("main boot failed")
		quit(1)
		return
	for _w in 30:
		await process_frame
	paused = false
	Engine.time_scale = 3.0
	Engine.max_fps = 60

	## 1) Smoke leave on a full wheel (no seat remove) — then empty-deck defeat.
	if not await _stage(["slime_boss", "living_armor", "cloud_of_daggers", "golem", "skeleton", "wizard"], "slime_boss", ["smoke_bomb", "sai"], true):
		quit(1)
		return
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "cloud_of_daggers":
			main.wheel[i]["winded_swings"] = 4
	main._sync_wheel_stats()
	main._refresh()
	_hide_chrome()
	await process_frame

	var smoke: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "smoke_bomb":
			smoke = it
			break
	if smoke.is_empty():
		push_error("no smoke")
		quit(1)
		return
	main._item_resolve_depth += 1
	await main._apply_ops(smoke, main._ops_of(smoke), {})
	await main._end_item_resolve()
	var t_smoke: float = Time.get_ticks_msec() / 1000.0
	while main.phase != "fighting" and Time.get_ticks_msec() / 1000.0 - t_smoke < 20.0:
		await process_frame
	for _s in 16:
		await process_frame
	print("  after_smoke n=", main.wheel.size(), " face=", main.facing_index)

	## Empty-deck defeat under item-depth hold (the live bug window).
	var face: int = main.facing_index
	if face < 0:
		push_error("no face after smoke")
		quit(1)
		return
	main.wheel[face]["hp"] = 0
	main.wheel[face]["hp_locked"] = true
	main.last_mob_hp = 1
	main._item_resolve_depth = 1
	main._arm_item_hold()
	main._await_first_spin = true
	var done := {"v": false}
	var wrap := func() -> void:
		await main._begin_slay()
		done["v"] = true
	wrap.call()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while not bool(done["v"]) and Time.get_ticks_msec() / 1000.0 - t0 < 40.0:
		await process_frame
	if not bool(done["v"]):
		push_error("begin_slay timed out")
		quit(1)
		return
	main._item_resolve_depth = 0
	main._item_hold = false
	main._hold_holes = 0
	main._await_first_spin = false
	main.phase = "ready"
	main._flush_deferred_refresh()
	main._ensure_wheel_layout_synced()
	## Drop qa_instant for a real painted frame, then shoot.
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)
	main._refresh()
	for _f in 20:
		await process_frame
	print("  after_defeat n=", main.wheel.size(), " spans=", _span_summary(), " collapse=", main.wheel_view.collapse)
	if main.wheel.size() != 5:
		push_error("want wheel 5 after empty-deck defeat, got %s" % main.wheel.size())
		quit(1)
		return
	if not await _shot("01_after_empty_deck_defeat.png"):
		quit(1)
		return

	## 2) Next Spin — facing Monster centered on equal wedges.
	await main._maybe_auto_spin()
	for _g in 40:
		await process_frame
	main._ensure_wheel_layout_synced()
	for _h in 12:
		await process_frame
	print("  after_spin n=", main.wheel.size(), " face=", main.facing_index, " spans=", _span_summary())
	if main.wheel.size() != 5 or main.facing_index < 0:
		push_error("spin layout bad n=%s face=%s" % [main.wheel.size(), main.facing_index])
		quit(1)
		return
	if not await _shot("02_after_next_spin.png"):
		quit(1)
		return
	print("WHEEL_LAYOUT_AFTER_REMOVE_SHOTS_OK")
	quit(0)


func _stage(mobs: Array, face_id: String, items: Array, empty_deck: bool) -> bool:
	var staged: String = str(main.qa_staging_fight(mobs, face_id, items, false))
	if not staged.begins_with("ok"):
		push_error("staging failed: " + staged)
		return false
	main.in_tutorial = false
	main.in_delve = true
	main.delve_deck.clear()
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(0 if empty_deck else main.delve_deck.size())
	main.blk = 0
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._slay_busy = false
	main._on_spin_stack_open = false
	main._ending_seat_uid = -1
	main._auto_spin_lock = false
	main._auto_spin_again = false
	main._await_first_spin = false
	## Instant resolve for the combat chain; OpenGL still paints the settled wheel.
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
		main.wheel_view.busy = false
		main.wheel_view.snap_to_index(main.facing_index)
	return true


func _hide_chrome() -> void:
	for n in ["PlaytestHub", "FeedbackLayer", "Coach", "Toast"]:
		var node: Node = main.get_node_or_null(n)
		if node is CanvasItem:
			(node as CanvasItem).visible = false


func _span_summary() -> String:
	if main.wheel_view == null:
		return "[]"
	var parts: PackedStringArray = PackedStringArray()
	for i in main.wheel_view.slices.size():
		parts.append("%.3f" % float(main.wheel_view._span(i)))
	return "[" + ",".join(parts) + "]"


func _shot(filename: String) -> bool:
	var vp: Viewport = root.get_viewport()
	if vp == null:
		push_error("no viewport")
		return false
	await process_frame
	await process_frame
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("no texture")
		return false
	var img: Image = tex.get_image()
	if img == null:
		push_error("no image")
		return false
	img.convert(Image.FORMAT_RGBA8)
	var abs_art: String = ARTIFACTS.path_join(filename)
	var abs_repo: String = ProjectSettings.globalize_path(OUT_DIR.path_join(filename))
	var err: Error = img.save_png(abs_art)
	if err != OK:
		push_error("save artifact failed %s" % abs_art)
		return false
	img.save_png(abs_repo)
	print("  wrote ", filename, " ", img.get_width(), "x", img.get_height())
	return true
