extends SceneTree
## Before/after-style captures for dungeon HUD layout tweaks (Nathan Dec 31 2026).
## Writes to /opt/cursor/artifacts/.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/dungeon_hud_layout_shots.gd
## Must call _sync_move_ui after staging so the Moves circle is visible.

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
	main.phase = "fighting"
	if main._campaign != null:
		main._campaign_on = true
	if main.hotbar_box != null:
		main.hotbar_box.columns = 5

	## Goal moon on so the biome strip docks beside it.
	if main.playtest_goal_icon != null and main.playtest_goal_icon.has_method("apply_state"):
		main.playtest_goal_icon.apply_state(1, false, false, false, false)
		main.playtest_goal_icon.visible = true
		if main.playtest_goal_icon.has_method("layout_corner"):
			main.playtest_goal_icon.layout_corner()
	main.dungeon_index = 1

	## Moves = 4 (primary verification). Must sync move UI — setting moves_left alone is not enough.
	await _stage_moves(4)

	main._sync_log_panel()
	main._layout_play_field()
	main._sync_combat_outer_chrome()
	## Re-sync after layout so arrow guides match the settled wheel.
	await _stage_moves(4)

	var copy = main.get_node_or_null("CopyHand")
	if copy == null:
		copy = main.find_child("CopyHand", true, false)
	if copy != null:
		copy._slot = -1
	for _j in 18:
		await process_frame
	main._layout_play_field()
	main._sync_combat_outer_chrome()
	await _stage_moves(4)
	for _k in 6:
		await process_frame

	_print_layout(4)
	print("EXPECT fight-full Moves=4: Moves circle left of wheel with count 4 + enlarged boot; strip by moon; Copy debug clear of hotbar")
	await _capture("dungeon-hud-01-fight-full")
	await _capture_moves_crop("dungeon-hud-02-moves-circle-2x", 4)
	await _capture_bottom_right("dungeon-hud-03-copy-debug-vs-hotbar")
	await _capture_top_left("dungeon-hud-04-moon-and-title")

	## Second pass: two-digit Moves must still fit the diagonal pair.
	await _stage_moves(10)
	for _m in 8:
		await process_frame
	_print_layout(10)
	print("EXPECT fight-full Moves=10: same circle with two-digit count still inside the gold ring")
	await _capture("dungeon-hud-05-fight-full-moves-10")
	await _capture_moves_crop("dungeon-hud-06-moves-circle-10-2x", 10)

	print("DUNGEON_HUD_LAYOUT_SHOTS_OK")
	quit(0)


func _stage_moves(n: int) -> void:
	main.moves_left = n
	main.in_delve = true
	main.phase = "fighting"
	if main.has_method("_sync_move_ui"):
		main._sync_move_ui()
	elif main.has_method("_place_move_arrows"):
		main._place_move_arrows()
	if main.wheel_view != null and main.wheel_view.has_method("set_moves"):
		main.wheel_view.set_moves(main.moves_left, main._moves_max())
	for _i in 4:
		await process_frame


func _print_layout(expect_n: int) -> void:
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
	## Undo vs hotbar — note only; do not change layout in this PR.
	if main.btn_undo != null and main.hotbar_box != null:
		var ur: Rect2 = main.btn_undo.get_global_rect()
		var hr: Rect2 = main.hotbar_box.get_global_rect()
		print("LAYOUT undo=%s hotbar=%s undo_hotbar_overlap=%s visible=%s" % [
			ur, hr, ur.intersects(hr), main.btn_undo.visible,
		])
	if main.btn_move_left != null:
		var gr: Rect2 = main.btn_move_left.count_global_rect() if main.btn_move_left.has_method("count_global_rect") else Rect2()
		print("LAYOUT Moves=%d visible=%s show_count=%s moves_n=%s count_rect=%s" % [
			expect_n,
			main.btn_move_left.visible,
			main.btn_move_left.show_count if "show_count" in main.btn_move_left else "?",
			main.btn_move_left.moves_n if "moves_n" in main.btn_move_left else "?",
			gr,
		])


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


func _capture_moves_crop(stem: String, expect_n: int) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		return
	var r := Rect2i()
	if main.btn_move_left == null or not main.btn_move_left.visible:
		push_error("moves crop: btn_move_left hidden at Moves=%d" % expect_n)
		return
	if not bool(main.btn_move_left.show_count):
		push_error("moves crop: show_count false at Moves=%d" % expect_n)
		return
	if int(main.btn_move_left.moves_n) != expect_n:
		push_error("moves crop: moves_n=%s want %d" % [str(main.btn_move_left.moves_n), expect_n])
	var gr: Rect2 = main.btn_move_left.count_global_rect()
	print("LAYOUT moves_circle Moves=%d rect=%s" % [expect_n, gr])
	if gr.size.x < 8.0 or gr.size.y < 8.0:
		push_error("moves crop: empty count_global_rect at Moves=%d" % expect_n)
		return
	## Tight pad around the badge — do not expand into neighboring card stars.
	var pad := 20
	r = Rect2i(
		maxi(0, int(gr.position.x) - pad),
		maxi(0, int(gr.position.y) - pad),
		maxi(72, int(gr.size.x) + pad * 2),
		maxi(72, int(gr.size.y) + pad * 2)
	)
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
