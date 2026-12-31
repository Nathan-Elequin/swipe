extends SceneTree
## Staged windowed screenshots: mode-choice tray pinned above Knife (slot 0) and Net (middle).
## Run (xvfb): xvfb-run -a godot --path . --resolution 1680x1040 --script res://scripts/dev/mode_choice_tray_shots.gd
## Writes design/audit-shots/cursor/mode_choice_tray_knife_slot0_staged.png
##         design/audit-shots/cursor/mode_choice_tray_net_mid_staged.png

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT_DIR := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)

var lib
var main


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("boot failed")
		quit(1)
		return
	main = lib.main
	main.rng.seed = 20261231
	seed(20261231)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	OS.kill(OS.get_process_id())
	quit(0)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	## Hide playtest chrome so the delve board fills the shot.
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	paused = false

	## Knife in slot 0 — combat log open + faced monster inspect (face panel) up.
	var staged: String = str(main.qa_staging_fight(
		["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"],
		"golem",
		["throwing_knife", "shield", "net", "lantern", "helmet"],
		true
	))
	print("stage knife: ", staged)
	main.in_delve = true
	main._refresh()
	await _wait(20)
	_force_monster_inspect()
	await _open_choice("throwing_knife")
	await _wait(24)
	await _shot("mode_choice_tray_knife_slot0_staged.png")

	## Net in a middle slot (index 2) with the same crowded chrome.
	staged = str(main.qa_staging_fight(
		["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"],
		"golem",
		["shield", "lantern", "net", "helmet", "throwing_knife"],
		true
	))
	print("stage net: ", staged)
	main.in_delve = true
	main._refresh()
	await _wait(20)
	_force_monster_inspect()
	await _open_choice("net")
	await _wait(24)
	await _shot("mode_choice_tray_net_mid_staged.png")


func _force_monster_inspect() -> void:
	## Faced monster callout / inspect plate on the right.
	if main.has_method("_show_fight_portrait"):
		main._show_fight_portrait()
	if main.has_method("_refresh_face"):
		main._refresh_face()
	if main.face_box != null:
		main.face_box.visible = true
	main._refresh()


func _open_choice(card_id: String) -> void:
	var it: Dictionary = {}
	for row_v in main.hotbar:
		if typeof(row_v) == TYPE_DICTIONARY and str(row_v.get("card_id", "")) == card_id:
			it = row_v
			break
	if it.is_empty():
		push_error("missing " + card_id)
		return
	var uid: int = int(it.get("uid", -1))
	## Clear any leftover selector, then open the choose tray the same way a click would.
	if main.has_method("_cancel_item_selector"):
		main._cancel_item_selector()
	main._item_hold = false
	main._item_resolve_depth = 0
	var ops: Dictionary = {}
	if main.has_method("_ops_of"):
		ops = main._ops_of(it)
	var opts: Array = ops.get("options", []) if typeof(ops.get("options", [])) == TYPE_ARRAY else []
	if opts.is_empty() and card_id == "throwing_knife":
		opts = [
			{"id": "throw", "label": "Attack 3, discard", "atk": 3, "keep": false},
			{"id": "nick", "label": "Attack 1, keep", "atk": 1, "keep": true},
		]
	if opts.is_empty() and card_id == "net":
		opts = [
			{"id": "drop1", "label": "-1 Attack", "atk_drop": 1},
			{"id": "drop2", "label": "-2 Attack", "atk_drop": 2},
			{"id": "drop3", "label": "-3 Attack", "atk_drop": 3},
		]
	main.pending_choice = {"uid": uid, "options": opts}
	main._sync_buttons()
	main._refresh()
	await _wait(6)
	if main.has_method("_place_mode_choice_overlay"):
		main._place_mode_choice_overlay()
	await _wait(16)
	if main.mode_choice_layer != null:
		print(
			"choice open=", main.mode_choice_layer.visible,
			" layout=", main.mode_choice_layer._layout,
			" card=", card_id,
			" slot_uid=", uid
		)


func _shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path: String = OUT_DIR.path_join(fname)
	var err: Error = img.save_png(path)
	print("shot ", path, " err=", err, " size=", img.get_width(), "x", img.get_height())


func _wait(n: int) -> void:
	for _i in n:
		await process_frame
