extends SceneTree
## Pictures for Wave 3 Batch 5 (the Biome Entry Splash). Needs a window (not --headless);
## point the save folder somewhere else first.
## godot --path . --resolution 1680x1040 --script res://scripts/dev/wave3_batch5_shots.gd -- <folder> [which]
## `which` picks pictures by number ("1,5"); leave it out for all five.
##
## Pictures 1 to 4 are reached the way a player reaches them: a campaign outing is started
## on an area, the game deals its wheel and puts the splash up, a real click walks through
## it, and the wheel that follows is checked against the six monsters the splash showed.
## Picture 5 is the F9 Review Reel's stop, opened with a real F9 key press.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const SAVE := "user://wave3_batch5_sandbox.json"
const AREAS := [
	{"n": "1", "index": 0, "file": "01_verdant_hollow"},
	{"n": "2", "index": 1, "file": "02_crystal_cavern"},
	{"n": "3", "index": 3, "file": "03_cinder_forge"},
	## Shadow Abyss cannot be started from the map: it is walked into from Cinder Forge's
	## Rest Area, so this one takes the game's "push deeper" road.
	{"n": "4", "index": 3, "file": "04_shadow_abyss", "push": true},
	## Boss scenes: the sandboxed deal is set before entering, then the real path is walked.
	{"n": "6", "index": 0, "file": "06_verdant_bosses", "monsters": ["dragon", "mouse", "almighty_worm", "goblin", "vampire", "fairy"]},
	{"n": "7", "index": 1, "file": "07_crystal_bosses", "monsters": ["almighty_worm", "bookworm", "snowball", "vampire", "wizard", "wallflower"]},
	{"n": "8", "index": 3, "file": "08_cinder_bosses", "monsters": ["vampire", "imp", "dragon", "skeleton", "admirer", "dire_wolf"]},
	{"n": "9", "index": 3, "file": "09_shadow_bosses", "push": true, "monsters": ["dragon", "almighty_worm", "vampire", "lich", "slime_boss", "phoenix"]},
]
var lib
var main
var dir := ""
var which := ""
var bad := 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dir = args[0]
	which = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("WAVE3_BATCH5_SHOTS_%s problems=%d" % ["OK" if bad == 0 else "FAIL", bad])
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _want(n: String) -> bool:
	return which == "" or which.split(",").has(n)


func wait(n: int) -> void:
	for i in n:
		await process_frame


func _splash_node() -> Node:
	for c in main.get_children():
		if c.name == "BiomeSplash" or str(c.name).begins_with("BiomeSplash") or str(c.name).begins_with("@CanvasLayer"):
			if c.has_method("splash_monster_ids") and not c.is_queued_for_deletion():
				return c
	return null


func _run() -> void:
	main.home_cabin._save_path_override = SAVE
	main._playtest_middle()
	await wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	paused = false
	main.descent_save_headless = true
	## Nib's one-time lessons belong to the dungeon after the splash; they are marked as
	## heard so none is left talking over the next area's picture.
	var cabin = main.home_cabin
	for prop in cabin.get_property_list():
		var pname := str(prop.get("name", ""))
		if pname.begins_with("lesson_") and pname.ends_with("_said") and typeof(cabin.get(pname)) == TYPE_BOOL:
			cabin.set(pname, true)
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will", "rest_hello", "loot_reroll"]:
		cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS + RUN_COACH.HINTS:
		cabin.lesson_flags["coach." + str(h)] = true
	## Grandpa's Will has opened every area, so each one can be walked into from the map.
	main._dev_will_jump("", false)
	for area in AREAS:
		if _want(str(area["n"])):
			await _area(area)
	if _want("5"):
		await _reel()


func _area(area: Dictionary) -> void:
	var index: int = int(area["index"])
	main.home_cabin.visible = false
	if area.has("monsters") and not bool(area.get("push", false)):
		var bid: String = main._campaign_biome_id_for_start(index, false)
		var deals: Dictionary = (main._campaign.state.get("next_run", {}) as Dictionary).get("deals", {})
		if deals.has(bid):
			_set_deal(deals[bid], area["monsters"])
		else:
			print("FAIL no deal for ", bid)
			bad += 1
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	if not main._campaign_launch_allowed(index, false, false):
		print("FAIL area %d cannot be started from the map" % index)
		bad += 1
		return
	## The map's own "start here" (not awaited: it runs on while the splash is read).
	main._on_campaign_start(index, false, false)
	var splash: Node = null
	if bool(area.get("push", false)):
		var err: String = await _push_deeper(area.get("monsters", []))
		if err != "":
			print("FAIL %s: %s" % [str(area["file"]), err])
			bad += 1
			return
	for i in 600:
		await process_frame
		splash = _splash_node()
		if splash != null and bool(splash.get("_play_in_finished")) and splash.current_alpha() > 0.99:
			break
	if splash == null:
		print("FAIL area %d: no splash came up" % index)
		bad += 1
		return
	await wait(40)
	var ids: Array = Array(splash.splash_monster_ids())
	var flips: Array = []
	var faces: Array = []
	for id in ids:
		flips.append(splash.splash_flip_h(str(id)))
		faces.append(splash.splash_face(str(id)))
	var ground: float = splash.ground_y()
	var feet: Array = []
	for i in splash.monster_count():
		feet.append(splash.monster_visible_rect(i).end.y)
	var sizes: Array = []
	for i in splash.monster_count():
		sizes.append(splash.monster_visible_rect(i))
	print("  %s sprout %s monster rects %s" % [str(area["file"]), str(splash.sprout_visible_rect()), str(sizes)])
	if area.has("monsters") and not _same_set(ids, area["monsters"]):
		print("FAIL %s did not show the requested bosses" % str(area["file"]))
		bad += 1
	print("area %s: monsters %s art faces %s mirrored %s seed %d ground %.1f feet %s" % [
		str(area["file"]), str(ids), str(faces), str(flips), int(splash.layout_seed()), ground, str(feet)])
	if ids.size() != 6:
		print("FAIL %s shows %d monsters" % [str(area["file"]), ids.size()])
		bad += 1
	await _black_check(splash, str(area["file"]))
	await shot(str(area["file"]))
	## Walk through the pages with real clicks, then check the wheel that is dealt.
	for i in 12:
		if not is_instance_valid(splash) or splash.was_skipped():
			break
		await click(Vector2(900, 420))
		await wait(20)
	Engine.time_scale = 12.0
	## What the game deals once the splash is gone: the wheel itself.
	var dealt: Array = []
	for i in 3600:
		await process_frame
		dealt = _dealt_ids()
		if dealt.size() >= 6:
			break
	Engine.time_scale = 1.0
	var same: bool = _same_set(ids, dealt)
	print("  %s on the wheel after the splash: %s  (the same six: %s)" % [str(area["file"]), str(dealt), str(same)])
	if not same:
		bad += 1
	if str(area["n"]) == "6":
		Engine.time_scale = 1.0
		await wait(120)
		await shot("10_wheel_reference")
	## Back out of the outing so the next area can be started from the map.
	main._campaign_abort()
	main._campaign_on = false
	main.in_delve = false
	main._reset_run()
	main.phase = "title"
	main.set("_splash_busy", false)
	main.set("_delve_busy", false)
	await wait(20)


func _set_deal(deal: Dictionary, wanted: Array) -> void:
	var ids: Array = wanted.duplicate()
	for id in deal.get("ids", []):
		if not ids.has(str(id)) and ids.size() < (deal.get("ids", []) as Array).size():
			ids.append(id)
	deal["ids"] = ids
	if deal.has("swaps"):
		deal["swaps"] = {}


func _dealt_ids() -> Array:
	var out: Array = []
	for m in main.wheel:
		if typeof(m) == TYPE_DICTIONARY and str(m.get("card_id", "")) != "":
			out.append(str(m.get("card_id", "")))
	return out


func _same_set(a: Array, b: Array) -> bool:
	var x: Array = a.duplicate()
	var y: Array = b.slice(0, a.size())
	x.sort()
	y.sort()
	return x == y


## Click through the area just started, stand in its Rest Area with the dungeon cleared,
## and walk on through the portal: the game puts the next area's splash up by itself.
func _push_deeper(wanted: Array = []) -> String:
	var first: Node = null
	for i in 600:
		await process_frame
		first = _splash_node()
		if first != null and bool(first.get("_play_in_finished")):
			break
	if first == null:
		return "the first area's splash never came up"
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will", "rest_hello"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS + RUN_COACH.HINTS:
		main.home_cabin.lesson_flags["coach." + str(h)] = true
	Engine.time_scale = 12.0
	for i in 12:
		if not is_instance_valid(first) or first.was_skipped():
			break
		await click(Vector2(900, 420))
		await wait(20)
	for i in 3600:
		await process_frame
		if _dealt_ids().size() >= 6 and _splash_node() == null and not bool(main.get("_splash_busy")):
			break
	if _dealt_ids().size() < 6:
		return "the first area's wheel was never dealt"
	await wait(120)
	## The Shadow Abyss door only opens for Grandpa's Lantern: it is in hand.
	if not main._hotbar_has_tithe_lantern():
		main.hotbar.append(main._make_item("tithe_lantern"))
		main._hotbar_sig = ""
	## The dungeon is cleared: the Rest Area, where the game deals the next dungeon.
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	for i in 2400:
		await process_frame
		if main.rope_exit.lesson_open() and i % 20 == 0:
			main.rope_exit._dialog.advance_or_pick()
		if i > 240 and main.soup_waiting() and not bool(main._will_busy):
			break
	var ahead: Dictionary = SHELL.ahead_ready(main._campaign.state)
	print("  dealt ahead in the Rest Area for %s: %s" % [str(ahead.get("biome", "?")), str((ahead.get("ids", []) as Array).slice(0, 6))])
	if not wanted.is_empty() and not ahead.is_empty():
		_set_deal(ahead, wanted)
	Engine.time_scale = 1.0
	## The portal (not awaited: it runs on while the splash is read).
	main._delve_continue()
	await wait(5)
	return ""


## Real pixels, exactly as shown (drifting haze and motes on): every pixel of the screen
## that lies on a monster's shape must be pure black, on the frame showing right now.
func _black_check(splash: Node, label: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var xf: Transform2D = root.get_final_transform()
	var checked := 0
	var not_black := 0
	var worst := 0.0
	for spr in splash.get("_monster_sprites"):
		var anim := spr as AnimatedSprite2D
		var tex: Texture2D = anim.sprite_frames.get_frame_texture("idle", anim.frame)
		var src: Image = tex.get_image()
		if src.is_compressed():
			src.decompress()
		var size: Vector2 = tex.get_size()
		for y in src.get_height():
			for x in src.get_width():
				if src.get_pixel(x, y).a < 0.5:
					continue
				var local := Vector2(float(x) + 0.5, float(y) + 0.5) - size * 0.5
				if anim.flip_h:
					local.x = -local.x
				var at: Vector2 = xf * (anim.position + local * anim.scale)
				var c: Color = img.get_pixel(clampi(int(at.x), 0, img.get_width() - 1), clampi(int(at.y), 0, img.get_height() - 1))
				checked += 1
				var v: float = maxf(c.r, maxf(c.g, c.b))
				worst = maxf(worst, v)
				if v > 0.0:
					not_black += 1
	var kit: Node = splash.hosted_ambient()
	print("  %s black check: %d shape pixels read from the screen, %d not pure black, brightest %.4f (ambient kit on: %s)" % [
		label, checked, not_black, worst, str(kit != null and int(kit.total_particle_amount()) > 0)])
	if checked == 0 or not_black > 0:
		bad += 1


func _reel() -> void:
	var reel: Node = root.get_node_or_null("ReviewReel")
	if reel == null:
		print("FAIL the Review Reel is not in this build")
		bad += 1
		return
	await key(KEY_F9)
	await wait(30)
	var at := -1
	for i in reel.stops.size():
		if str(reel.stops[i].get("id", "")) == "biome_entry_splash":
			at = i
	if at < 0:
		print("FAIL the reel has no Biome Entry Splash stop")
		bad += 1
		return
	reel.goto_stop(at)
	for i in 900:
		await process_frame
		if int(reel.index) == at and not bool(reel._running) and bool(reel.stop_ok):
			break
	await wait(60)
	var splash: Node = reel.splash_node()
	print("reel stop %d of %d '%s' ok=%s error='%s' monsters %s" % [at + 1, reel.stops.size(), str(reel.stops[at].get("title", "")),
		str(reel.stop_ok), str(reel.stop_error), str(splash.splash_monster_ids()) if splash != null else "none"])
	if splash == null or not bool(reel.stop_ok):
		bad += 1
	else:
		await _black_check(splash, "05_review_reel_stop")
	await shot("05_review_reel_stop")
	## Space moves on to the next stop, and the splash is gone with it.
	await key(KEY_SPACE)
	for i in 900:
		await process_frame
		if int(reel.index) == at + 1 and not bool(reel._running):
			break
	print("after Space: stop %d, splash still up: %s" % [int(reel.index) + 1, str(reel.splash_node() != null)])
	if int(reel.index) != at + 1 or reel.splash_node() != null:
		bad += 1
	await key(KEY_ESCAPE)
	await wait(30)


func key(code: int) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await wait(2)


func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await wait(2)


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(dir + "/" + id + ".png")
	print("shot ", id, " ", img.get_width(), "x", img.get_height())
