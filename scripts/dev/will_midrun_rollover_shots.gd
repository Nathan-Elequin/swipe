extends SceneTree
## Rendered frames for Grandpa's Will mid-run rollover.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##   mkdir -p design/audit-shots/cursor/will-midrun-rollover
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/will_midrun_rollover_shots.gd -- design/audit-shots/cursor/will-midrun-rollover
## Frames: before fill, stamp, after rollover, area-seal burst, full-road strip.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const BIOME := preload("res://scripts/ui/biome_colors.gd")

var lib
var main
var dir := ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dir = args[0] if args.size() > 0 else "user://will_midrun_rollover_shots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("user://") else dir)
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_midrun_rollover_shots.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	paused = false
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net", "throwing_knife", "crossbow", "healing_potion", "helmet"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	Engine.time_scale = 1.0
	main._refresh()
	var plan: Array = main._will_plan()
	var first_at: int = int(plan[0]["at"])
	var gold_i := 0
	for i in plan.size():
		if str(plan[i].get("opens", "")) != "":
			gold_i = i
			break
	var gold_at: int = int(plan[gold_i]["at"])
	var opens: String = str(plan[gold_i]["opens"])

	## Hide Nib / lesson overlays so the strip reads cleanly in frames.
	if main.rope_exit != null and main.rope_exit.has_method("hide_exit"):
		main.rope_exit.hide_exit()
	## 01 — bar just before fill (almost full toward the first seal).
	main._outing.will.shown = 0
	main._outing.will.notches = 0
	main._will_teased = 0
	main._will_fill_pool = ""
	main._will_area_home_line = ""
	main._outing.will.points = first_at - 1
	main._will_seen = first_at - 1
	var strip = main._will_scroll()
	strip.show_state(main._will_face(first_at - 1), true)
	strip.go("fight", true)
	await _wait(20)
	await shot("01_before_fill")

	## 02 — stamp on a full seal (freeze mid-press).
	strip.show_state(main._will_face_at(first_at, 0), true)
	strip._shown_share = 1.0
	strip._share = 1.0
	strip._stamp = 1.0
	strip._seal_kick = 1.0
	strip.queue_redraw()
	await _wait(8)
	await shot("02_stamp")

	## 03 — after rollover onto the next notch with leftover points.
	main._will_teased = 1
	main._outing.will.points = first_at + 2
	main._will_seen = first_at + 2
	strip.show_state(main._will_face(first_at + 2), true)
	strip.go("fight", true)
	await _wait(12)
	await shot("03_after_rollover")

	## 04 — area-seal burst + recolour.
	main._will_teased = gold_i
	main._outing.will.points = gold_at
	main._will_seen = gold_at
	main._will_fill_pool = opens
	var area_name: String = SHELL.biome_name(main._campaign.rules, opens)
	var home_line: String = "%s is open — go home to enter" % area_name
	main._will_area_home_line = home_line
	var burst: Dictionary = main._will_face_at(gold_at, gold_i, home_line)
	burst["share"] = 1.0
	burst["gold"] = true
	burst["fill_color"] = BIOME.of_id(opens)
	strip.show_state(burst, true)
	strip._crack = 1.0
	strip._seal_kick = 1.0
	strip._glow = 1.0
	strip.queue_redraw()
	await _wait(10)
	await shot("04_area_seal_burst")

	## 05 — full-road strip with you-are-here marker (settled after area).
	main._will_teased = gold_i + 1
	strip.show_state(main._will_face_at(gold_at + 3, gold_i + 1, home_line), true)
	strip.go("fight", true)
	await _wait(12)
	await shot("05_full_road_strip")

	print("WILL_MIDRUN_ROLLOVER_SHOTS_OK")
	quit(0)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("FAIL shot null texture ", id)
		return
	var path: String = dir.path_join(id + ".png") if dir.find("://") < 0 else ProjectSettings.globalize_path(dir.path_join(id + ".png"))
	img.save_png(path)
	print("shot ", path)
	## Top-right strip crop + padded HUD crop for review.
	var strip = main.will_strip
	if strip == null or img == null:
		return
	var gp: Vector2 = strip.global_position
	var ss: Vector2 = strip.size
	var strip_r := Rect2i(int(gp.x), int(gp.y), int(ss.x), int(ss.y))
	strip_r = strip_r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if strip_r.size.x > 0 and strip_r.size.y > 0:
		img.get_region(strip_r).save_png(path.replace(".png", "_strip.png"))
	var pad := 24
	var tr := Rect2i(int(gp.x) - pad, int(gp.y) - pad, int(ss.x) + pad * 2, int(ss.y) + pad * 2)
	tr = tr.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if tr.size.x > 0 and tr.size.y > 0:
		img.get_region(tr).save_png(path.replace(".png", "_tr.png"))
