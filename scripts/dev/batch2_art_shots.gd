extends SceneTree
## Staged headless renders for overnight art batch 2 (not a real playthrough).
## Run:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/batch2_art_shots.gd -- --outdir=/opt/cursor/artifacts/batch2-art
## Expect: BATCH2_ART_SHOTS_OK

const VIEW := Vector2i(1680, 1040)
const VICTORY := preload("res://scripts/playtest_victory.gd")
const OFFRAMP := preload("res://scripts/playtest_offramp.gd")
const VC := preload("res://scripts/playtest_victory_code.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const Shell = preload("res://scripts/campaign_shell.gd")

var _outdir := "/opt/cursor/artifacts/batch2-art"
var _failed := false


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s.begins_with("--outdir="):
			_outdir = s.trim_prefix("--outdir=")
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEW)
	root.size = Vector2(VIEW)
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(_outdir)

	await _rest_room_shots()
	await _ending_shots()
	await _popup_shots()
	await _intro_talk_shot()

	print("BATCH2_ART_SHOTS_FAIL" if _failed else "BATCH2_ART_SHOTS_OK")
	quit(1 if _failed else 0)


func _rest_room_shots() -> void:
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_ps == null:
		push_error("main.tscn missing")
		_failed = true
		return
	var main = main_ps.instantiate()
	root.add_child(main)
	for _i in 240:
		await process_frame
		if main.get("_campaign") != null:
			break
	if main.get("_campaign") == null:
		push_error("main boot failed")
		_failed = true
		return
	get_root().get_tree().paused = false
	main.descent_save_headless = true
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false

	main._reset_run()
	main._campaign.state = Shell.fresh_state()
	Shell.begin_run(main._campaign.state, 0, false, false)
	main._campaign_on = true
	main.in_delve = true
	main.dungeon_index = 1
	main.dungeons_cleared = 1
	main._fill_delve_pools()
	main.hp = 2
	main.moves_left = 1
	main.hotbar.clear()
	## A few live items so the holding strip has icons.
	var added := 0
	for id in main.items_by_id:
		if added >= 4:
			break
		var c: Dictionary = main.items_by_id[id]
		if str(c.get("status", "live")) != "live" or id == "tithe_lantern":
			continue
		var it: Dictionary = main._make_item(id)
		it["pack_tier"] = int(c.get("tier", 1))
		main.hotbar.append(it)
		added += 1
	main.phase = "rest"
	main._reset_soup_for_rest()
	main._refresh()
	## Open the rest room the same way a clear does, then clear talk / lessons.
	if main.rope_exit != null and not main.rope_exit.visible:
		main.rope_exit.open_exit(main.dungeons_cleared)
	for i in 400:
		if main.rope_exit != null and main.rope_exit.lesson_open():
			if main.rope_exit._dialog != null and main.rope_exit._dialog.has_method("dismiss"):
				main.rope_exit._dialog.dismiss()
			elif main.rope_exit._dialog != null and main.rope_exit._dialog.has_method("advance_or_pick"):
				main.rope_exit._dialog.advance_or_pick()
		if main.rope_exit != null and main.rope_exit.visible and main.rope_exit.soup != null and not main.rope_exit.lesson_open():
			break
		await process_frame
	## Wait out top-up so the pot is idle.
	for j in 400:
		if main.rope_exit != null and main.rope_exit.soup != null and not main.rope_exit.soup._topping:
			break
		await process_frame
	## Dismiss any leftover Nib / caption so boards and the holding strip read clearly.
	if main.rope_exit != null and main.rope_exit._dialog != null and main.rope_exit._dialog.has_method("dismiss"):
		main.rope_exit._dialog.dismiss()
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	await _frames(20)

	var pot = main.rope_exit.soup
	if pot == null or not main.rope_exit.visible:
		push_error("soup pot / rest room missing")
		_failed = true
		return
	## Boss list + holding strip (same board asset) staged like a mid-rest pick.
	var boss_info: Dictionary = main.campaign_next_bosses() if main.has_method("campaign_next_bosses") else {}
	var rows: Array = boss_info.get("rows", [])
	if rows.is_empty():
		rows = [
			{"name": "Spider Queen", "line": "Spins a web around the whole party."},
			{"name": "Damsel In Distress", "line": "Looks helpless. Is not."},
		]
	if pot._bosses != null:
		pot._bosses.show_bosses(str(boss_info.get("area", "Crystal Cavern")), rows, int(boss_info.get("more", 0)))
		pot._bosses.visible = true
	var held_brief: Array = []
	for it in main.hotbar:
		held_brief.append(it)
	if held_brief.is_empty():
		## Keep the strip on screen even if the hand was emptied by soup staging.
		for id in ["smoke_bomb", "boot", "net", "healing_potion"]:
			if main.items_by_id.has(id):
				held_brief.append(main._make_item(id))
	pot._show_held(held_brief)
	pot._held.reset_size()
	pot._held.position = Vector2(840.0 - pot._held.size.x * 0.5, 860.0)
	pot._held.z_index = 80
	## Force soup visible at rest heat.
	pot._soup.visible = true
	pot._fire.visible = true
	pot._front.visible = true
	pot._heat = 0.0
	pot._steam_state = "force"
	await _frames(10)
	await _shot("01-rest-pot-rest.png")

	pot._heat = 0.45
	pot._steam_state = "force"
	await _frames(14)
	await _shot("02-rest-pot-bubble.png")

	pot._heat = 0.9
	pot._steam_state = "force"
	await _frames(14)
	await _shot("03-rest-pot-boil.png")

	## Full rest room: pot + vitals board + Boss list + holding strip.
	await _shot("04-rest-room-full.png")

	main.queue_free()
	await _frames(5)


func _ending_shots() -> void:
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main = main_ps.instantiate()
	root.add_child(main)
	for _i in 240:
		await process_frame
		if main.get("home_cabin") != null:
			break
	get_root().get_tree().paused = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	var cabin = main.home_cabin
	if cabin == null:
		push_error("cabin missing for ending")
		_failed = true
		return
	cabin.visible = true
	cabin.intro_seen = true
	cabin.ending_seen = false
	cabin._ext_root.visible = false
	cabin._int_root.visible = true
	cabin._snap_to("main")
	if cabin._cutscene == null:
		push_error("cutscene missing")
		_failed = true
		main.queue_free()
		return
	cabin._cutscene.play("ending")
	for _i in 120:
		await process_frame
		if cabin._cutscene.is_playing():
			break
	if not cabin._cutscene.is_playing():
		push_error("ending cutscene did not start")
		_failed = true
	else:
		_finish_cut_line(cabin._cutscene)
		cabin._cutscene.set_held(true)
		await _wait(0.25)
		await _shot("05-ending-p1.png")
		cabin._cutscene.abort()
		await process_frame
		cabin._cutscene.play("tithe_throw")
		for _j in 90:
			await process_frame
			if cabin._cutscene.is_playing():
				break
		if cabin._cutscene.is_playing():
			_finish_cut_line(cabin._cutscene)
			cabin._cutscene.set_held(true)
			await _wait(0.25)
			await _shot("06-ending-p1-lantern.png")
			cabin._cutscene.abort()
	main.queue_free()
	await _frames(5)


func _finish_cut_line(cut) -> void:
	if cut == null:
		return
	cut._shown = str(cut._full).length()
	cut._typing = false
	if cut._caption:
		cut._caption.visible_characters = -1
		cut._caption.text = cut._full
	if cut._next:
		cut._next.visible = true
	if cut.has_method("_layout_dialog"):
		cut._layout_dialog()


func _popup_shots() -> void:
	DisplayServer.window_set_size(VIEW)
	var host: Window = get_root()
	var stage := ColorRect.new()
	stage.color = Color("15120f")
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(stage)

	var code: String = VC.generate("shot-anon", C.M_BIG)
	var victory: ColorRect = VICTORY.new()
	host.add_child(victory)
	victory.setup()
	victory.open_victory(code, {
		"tier": C.TIER_BIG,
		"run_count": 6,
		"anon_id": "shot-anon",
		"build_id": "batch2",
		"biomes_unlocked": 5,
		"cabinet_count": 12,
		"play_seconds": 12000,
	})
	await _frames(4)
	await _shot("07-victory-full.png")
	victory.close_panel()
	victory.open_code_card(code, {"anon_id": "shot-anon"})
	await _frames(4)
	await _shot("08-victory-code-card.png")
	victory.queue_free()

	var offramp: ColorRect = OFFRAMP.new()
	host.add_child(offramp)
	offramp.setup()
	offramp.open_offramp(C.M_QUICK, {
		"anon_id": "shot-anon",
		"run_count": 2,
		"build_id": "batch2",
	})
	await _frames(4)
	await _shot("09-offramp-quick.png")
	offramp.close_panel()
	offramp.open_offramp(C.M_DEEPER, {
		"anon_id": "shot-anon",
		"run_count": 4,
		"build_id": "batch2",
	})
	await _frames(4)
	await _shot("10-offramp-deeper.png")
	offramp.queue_free()
	stage.queue_free()
	await _frames(3)


func _intro_talk_shot() -> void:
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main = main_ps.instantiate()
	root.add_child(main)
	for _i in 240:
		await process_frame
		if main.get("playtest_intro") != null:
			break
	get_root().get_tree().paused = false
	if main.playtest_hub != null:
		main.playtest_hub.visible = false
	var intro = main.playtest_intro
	if intro == null:
		push_error("playtest_intro missing")
		_failed = true
		return
	intro.open_intro()
	await _frames(8)
	await _shot("11-intro-talk.png")
	intro.close_intro()
	main.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_root().get_viewport().get_texture()
	if tex == null:
		push_error("no viewport for %s" % name)
		_failed = true
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("empty image for %s" % name)
		_failed = true
		return
	if img.get_width() != VIEW.x or img.get_height() != VIEW.y:
		img.resize(VIEW.x, VIEW.y, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s" % [_outdir, name]
	var err := img.save_png(path)
	print("shot %s -> %s (%s) %dx%d" % [name, path, error_string(err), img.get_width(), img.get_height()])
	if err != OK:
		_failed = true
