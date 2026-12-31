extends SceneTree
## Frame strip of the hole-fill rotate after a facing Defeat.
## Writes before (forced desync = old bug) and after (live fixed path) strips.
##
## Run:
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/defeat_rotate_clear_shots.gd
##
## Outputs:
##   design/audit-shots/cursor/defeat_rotate_before.png
##   design/audit-shots/cursor/defeat_rotate_after.png
##   /opt/cursor/artifacts/defeat_rotate_*.png (copies)

const VIEW := Vector2i(1680, 1040)
const MAIN_SCENE := "res://scenes/main.tscn"
const OUT_DIR := "res://design/audit-shots/cursor"
const ARTIFACTS := "/opt/cursor/artifacts"
const BEFORE := "defeat_rotate_before.png"
const AFTER := "defeat_rotate_after.png"
const CELLS := 6
const CELL := 220

var main: Node


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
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
	for _w in 20:
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	Engine.max_fps = 60

	var before_ok: bool = await _strip(true, BEFORE)
	var after_ok: bool = await _strip(false, AFTER)
	if not before_ok or not after_ok:
		push_error("DEFEAT_ROTATE_SHOTS_FAIL")
		print("DEFEAT_ROTATE_SHOTS_FAIL")
		quit(1)
		return
	print("DEFEAT_ROTATE_SHOTS_OK")
	quit(0)


func _stage() -> int:
	var staged: String = str(main.qa_staging_fight(
		["hornet_swarm", "goblin", "scorpion", "sandbag"],
		"scorpion",
		["shield", "smoke_bomb"],
		false
	))
	if not str(staged).begins_with("ok"):
		push_error("staging failed: " + staged)
		return -1
	main.in_tutorial = false
	main.in_delve = true
	main.delve_deck.clear()
	for id in ["wizard", "golem", "bandit", "slime"]:
		main.delve_deck.append(id)
	if main.dungeon_deck_ui != null and main.dungeon_deck_ui.has_method("set_count"):
		main.dungeon_deck_ui.set_count(main.delve_deck.size())
	main.blk = 20
	main.hp = 6
	main.phase = "fighting"
	main._spin_inflight = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._slay_busy = false
	main._auto_spin_lock = true
	if main.logic_qa != null:
		main.logic_qa.busy = true
	if main.wheel_view != null:
		## Real spin timing — not qa_instant — so the strip shows the ride.
		main.wheel_view.set_meta("qa_instant", false)
		main.wheel_view.busy = false
	main._sync_wheel_stats()
	var face: int = main.facing_index
	main.wheel[face]["hp"] = 1
	main.wheel[face]["hp_max"] = 1
	main.wheel[face]["hp_locked"] = true
	main.last_mob_hp = 1
	main.mobs_defeated = 4
	_hide_chrome()
	main._refresh()
	return face


func _hide_chrome() -> void:
	for n in ["PlaytestHub", "FeedbackLayer", "Coach", "Toast"]:
		var node: Node = main.get_node_or_null(n)
		if node is CanvasItem:
			(node as CanvasItem).visible = false


func _strip(force_desync: bool, filename: String) -> bool:
	var face: int = _stage()
	if face < 0 or main.wheel_view == null:
		return false
	for _f in 10:
		await process_frame
	## Keep a copy of the dead monster dict for the "before" desync demo.
	var corpse: Dictionary = (main.wheel[face] as Dictionary).duplicate(true)
	main._delve_vacate(face)
	if force_desync:
		## Reproduce #1084 bug: wheel empty, painted slices still hold the corpse.
		main.wheel_view.slices[face] = corpse
		main.wheel_view.queue_redraw()
	## Park the vacated seat at ~6 o'clock so the ride to 12 is a full half-turn
	## (facing defeat often leaves the hole already near the top).
	var top_rot: float = main.wheel_view.rotation_for_top(face)
	main.wheel_view.rot = fposmod(top_rot + PI, TAU)
	main.wheel_view.facing_index = -1
	main.wheel_view.queue_redraw()
	await process_frame
	await process_frame
	## First cell: parked before the ride.
	var frames: Array[Image] = []
	var first: Image = _grab_wheel()
	if first != null:
		frames.append(first)

	var rot_done := {"v": false}
	var rotator := func() -> void:
		await main.wheel_view.rotate_index_to_top(face, 0.90)
		rot_done["v"] = true
	rotator.call()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while frames.size() < CELLS and (Time.get_ticks_msec() / 1000.0) - t0 < 3.0:
		await process_frame
		await process_frame
		var img: Image = _grab_wheel()
		if img != null:
			frames.append(img)
	while not rot_done["v"] and (Time.get_ticks_msec() / 1000.0) - t0 < 4.0:
		await process_frame
	## Final settled frame.
	var last: Image = _grab_wheel()
	if last != null and frames.size() < CELLS:
		frames.append(last)
	while frames.size() < CELLS and not frames.is_empty():
		frames.append(frames[frames.size() - 1].duplicate())
	if frames.is_empty():
		push_error("no frames for " + filename)
		return false
	var strip: Image = _build_strip(frames)
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR.path_join(filename))
	var err: Error = strip.save_png(abs_path)
	if err != OK:
		push_error("save failed %s err=%s" % [abs_path, err])
		return false
	strip.save_png(ARTIFACTS.path_join(filename))
	var kind: String = str(main.wheel_view.get_meta("rotate_top_kind", "?"))
	print("  wrote ", filename, " cells=", frames.size(), " rotate_top_kind=", kind, " desync=", force_desync)
	return true


func _grab_wheel() -> Image:
	var vp: Viewport = root.get_viewport()
	if vp == null:
		return null
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		return null
	var full: Image = tex.get_image()
	if full == null:
		return null
	full.convert(Image.FORMAT_RGBA8)
	var wr: Rect2 = main.wheel_view.get_global_rect()
	var x: int = clampi(int(wr.position.x), 0, full.get_width() - 1)
	var y: int = clampi(int(wr.position.y), 0, full.get_height() - 1)
	var w: int = clampi(int(wr.size.x), 1, full.get_width() - x)
	var h: int = clampi(int(wr.size.y), 1, full.get_height() - y)
	var crop := Image.create(w, h, false, Image.FORMAT_RGBA8)
	crop.blit_rect(full, Rect2i(x, y, w, h), Vector2i.ZERO)
	crop.resize(CELL - 8, CELL - 8, Image.INTERPOLATE_NEAREST)
	return crop


func _build_strip(frames: Array[Image]) -> Image:
	var pad := 10
	var w: int = pad * 2 + CELLS * CELL
	var h: int = pad * 2 + CELL + 24
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color("1a1612"))
	for i in mini(CELLS, frames.size()):
		var x: int = pad + i * CELL
		var y: int = pad + 18
		out.blit_rect(frames[i], Rect2i(0, 0, frames[i].get_width(), frames[i].get_height()), Vector2i(x + 4, y + 4))
	return out
