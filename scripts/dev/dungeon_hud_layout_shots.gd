extends SceneTree
## Before/after-style captures for dungeon HUD layout tweaks (Nathan Dec 31 2026).
## Writes to /opt/cursor/artifacts/ and playtest/repot/outbox when OUTBOX is set.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/dungeon_hud_layout_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)

var lib
var main


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false
	for _i in 20:
		await process_frame

	## Stage a real dungeon fight with a fullish hotbar so Copy debug log vs hotbar is visible.
	var items: Array = [
		"shield", "net", "healing_potion", "smoke_bomb", "longbow",
		"throwing_knife", "sledgehammer", "echo_bell", "crossbow", "hex",
	]
	## Fall back if some ids are missing on this tip.
	var live_items: Array = []
	for id in items:
		if main.items_by_id != null and main.items_by_id.has(id):
			live_items.append(id)
	if live_items.is_empty():
		live_items = ["shield", "boot", "net"]
	var staged: String = str(main.qa_staging_fight(
		["ogre", "goblin", "hollow", "wizard", "bandit", "slime"],
		"hollow",
		live_items,
		false
	))
	if not staged.begins_with("ok"):
		push_error("stage failed: %s" % staged)
		quit(1)
		return
	main.in_tutorial = false
	main.in_delve = true
	if main._campaign != null:
		main._campaign_on = true
	## Prefer a 2×5 hotbar so Copy debug log vs second-row right slot is visible.
	if main.hotbar_box != null:
		main.hotbar_box.columns = 5
	## Make Moves count visible with a readable number.
	main.moves_left = 4
	if main.wheel_view != null and main.wheel_view.has_method("set_moves"):
		main.wheel_view.set_moves(main.moves_left, main._moves_max())
	## Goal moon on so the biome strip docks beside it.
	if main.playtest_goal_icon != null and main.playtest_goal_icon.has_method("apply_state"):
		main.playtest_goal_icon.apply_state(1, false, false, false, false)
		main.playtest_goal_icon.visible = true
		if main.playtest_goal_icon.has_method("layout_corner"):
			main.playtest_goal_icon.layout_corner()
	main.dungeon_index = 1
	main._sync_log_panel()
	main._layout_play_field()
	main._sync_combat_outer_chrome()
	## Force copy-hand layout refresh after hotbar geometry settles.
	var copy = main.get_node_or_null("CopyHand")
	if copy == null:
		copy = main.find_child("CopyHand", true, false)
	if copy != null:
		copy._slot = -1
	for _j in 18:
		await process_frame
	main._layout_play_field()
	main._sync_combat_outer_chrome()
	for _k in 6:
		await process_frame

	if main.combat_biome_strip != null and main.playtest_goal_icon != null:
		var moon_g: Rect2 = main.playtest_goal_icon.ring_global_rect() if main.playtest_goal_icon.has_method("ring_global_rect") else main.playtest_goal_icon.get_global_rect()
		var strip_g: Rect2 = main.combat_biome_strip.get_global_rect()
		print("LAYOUT moon=%s strip=%s gap=%.1f" % [moon_g, strip_g, strip_g.position.x - moon_g.end.x])
	var dbg: Button = main.find_child("CopyDebugLogTag", true, false) as Button
	var hand: Button = main.find_child("CopyHandTag", true, false) as Button
	if dbg != null and main.hotbar_box != null:
		print("LAYOUT debug=%s hand=%s hotbar=%s overlap=%s" % [
			dbg.get_global_rect(),
			hand.get_global_rect() if hand != null else Rect2(),
			main.hotbar_box.get_global_rect(),
			dbg.get_global_rect().intersects(main.hotbar_box.get_global_rect()),
		])
	print("EXPECT fight-full: Verdant Hollow strip left of center next to moon; Moves circle with large boot; Copy debug log stacked above Copy my hand, clear of hotbar")
	await _capture("dungeon-hud-01-fight-full")

	## Crop of Moves circle at ~2× zoom into artifacts.
	await _capture_moves_crop("dungeon-hud-02-moves-circle-2x")

	## Bottom-right chrome crop: debug / hand / feedback vs hotbar.
	await _capture_bottom_right("dungeon-hud-03-copy-debug-vs-hotbar")

	## Top-left: moon + biome strip.
	await _capture_top_left("dungeon-hud-04-moon-and-title")

	print("DUNGEON_HUD_LAYOUT_SHOTS_OK")
	quit(0)


func _capture(stem: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image for %s" % stem)
		return
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	var err := img.save_png(path)
	if err != OK:
		push_error("save failed %s err=%s" % [path, err])
	else:
		print("wrote ", path)


func _capture_moves_crop(stem: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		return
	var r := Rect2i()
	if main.btn_move_left != null and main.btn_move_left.has_method("count_global_rect"):
		var gr: Rect2 = main.btn_move_left.count_global_rect()
		print("LAYOUT moves_circle=%s visible=%s" % [gr, main.btn_move_left.visible])
		var pad := 48
		r = Rect2i(
			maxi(0, int(gr.position.x) - pad),
			maxi(0, int(gr.position.y) - pad),
			maxi(96, int(gr.size.x) + pad * 2),
			maxi(96, int(gr.size.y) + pad * 2)
		)
	## Fallback: left-of-wheel band where the Moves badge usually sits at 1680×1040.
	if r.size.x < 8 and main.wheel_view != null:
		var wr: Rect2 = main.wheel_view.get_global_rect()
		r = Rect2i(int(wr.position.x) - 20, int(wr.position.y + wr.size.y * 0.45), 160, 160)
	if r.size.x < 8:
		r = Rect2i(420, 520, 160, 160)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x < 8 or r.size.y < 8:
		return
	var crop: Image = img.get_region(r)
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	crop.save_png(path)
	print("wrote ", path, " region=", r)


func _capture_bottom_right(stem: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		return
	var sz: Vector2i = img.get_size()
	var r := Rect2i(sz.x - 520, sz.y - 280, 520, 280).intersection(Rect2i(Vector2i.ZERO, sz))
	var crop: Image = img.get_region(r)
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	crop.save_png(path)
	print("wrote ", path)


func _capture_top_left(stem: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		return
	var sz: Vector2i = img.get_size()
	var r := Rect2i(0, 0, mini(720, sz.x), mini(160, sz.y))
	var crop: Image = img.get_region(r)
	var path := "%s/%s.png" % [ARTIFACTS, stem]
	crop.save_png(path)
	print("wrote ", path)
