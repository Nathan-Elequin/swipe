extends SceneTree
## Grandpa's Will mid-run rollover: bar seals stamp, leftover share matches, waiting pips
## count, area-seal recolour, full-road marker. Covers one notch, an area-opening notch,
## and a multi-notch gain.
## Run: godot --headless --path . --script res://scripts/dev/will_midrun_rollover_selftest.gd
## Expect WILL_MIDRUN_ROLLOVER_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const MODEL := preload("res://scripts/ui/will_strip_model.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")

var main: Node
var failed := false


func _initialize() -> void:
	## --- Pure model checks (no scene). ---
	_model_checks()
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_MIDRUN_ROLLOVER_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_midrun_rollover_selftest.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	main.campaign_map.hide_map()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	main.home_cabin.lesson_flags["soup_pot"] = true
	paused = false
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	Engine.time_scale = 8.0

	var plan: Array = main._will_plan()
	_check("plan has notches", plan.size() >= 4)
	var first_at: int = int(plan[0]["at"])
	var second_at: int = int(plan[1]["at"])
	var gold_i: int = -1
	for i in plan.size():
		if str(plan[i].get("opens", "")) != "":
			gold_i = i
			break
	_check("an area-opening notch exists", gold_i >= 0)

	## --- One notch: fill to the seal, stamp, leftover share, one waiting pip. ---
	_fight(lib)
	main._outing.will.shown = 0
	main._outing.will.notches = 0
	main._will_teased = 0
	main._outing.will.points = first_at - 1
	main._will_seen = first_at - 1
	main._will_scroll().show_state(main._will_face(first_at - 1), true)
	main.phase = "ready"
	## `_will_note` does not add points — bump the total, then wake the strip.
	main._outing.will.points = first_at
	main._will_note("beaten", 1)
	_check("one-notch: scroll comes out", await _until(func() -> bool: return main.will_strip != null and main.will_strip.visible))
	_check("one-notch: tease cursor advanced", await _until(func() -> bool: return main._will_teased >= 1 and not main._will_busy))
	_check("one-notch: shown stayed shut", int(main._outing.will.shown) == 0)
	var face1: Dictionary = main._will_face(main._will_display_points())
	var expect_share: float = MODEL.leftover_share(plan, first_at, 0)
	## After rollover, bar faces notch 1 with leftover 0 (exactly at the seal) or the true leftover.
	_check("one-notch: leftover share matches model", absf(float(face1.get("share", -1.0)) - expect_share) < 0.02 or absf(main.will_strip.share_shown() - expect_share) < 0.02)
	_check("one-notch: waiting pip count", int(face1.get("waiting", -1)) == 1 and main.will_strip.waiting_pips() == 1)
	_check("one-notch: road marker moved", float(face1.get("road_share", 0.0)) > 0.0)
	_check("one-notch: stamp fired", main.will_strip.stamp_hooks >= 1)

	## --- Multi-notch gain: jump past two seals in one tick. ---
	main._will_seen = first_at
	main._will_teased = 1
	main._outing.will.points = second_at + 1
	main.phase = "ready"
	main._will_busy = false
	main._will_note("beaten", 1)
	_check("multi: both teases done", await _until(func() -> bool: return main._will_teased >= 2 and not main._will_busy))
	_check("multi: shown still shut", int(main._outing.will.shown) == 0)
	var face2: Dictionary = main._will_face(main._will_display_points())
	var left2: float = MODEL.share_toward(plan, second_at + 1, 2)
	_check("multi: leftover share after two seals", absf(float(face2.get("share", -1.0)) - clampf(left2, 0.0, 1.0)) < 0.03)
	_check("multi: waiting pips == 2", int(face2.get("waiting", -1)) == 2)

	## --- Area-opening notch: bigger burst + recolour + go-home line. ---
	if gold_i >= 0:
		var gold_at: int = int(plan[gold_i]["at"])
		var opens: String = str(plan[gold_i]["opens"])
		main._will_teased = gold_i
		main._outing.will.points = gold_at - 1
		main._will_seen = gold_at - 1
		main._outing.will.points = gold_at
		main.phase = "ready"
		main._will_busy = false
		main.will_strip.area_burst_hooks = 0
		main._will_note("beaten", 1)
		_check("area: tease + stamp finished", await _until(func() -> bool: return main._will_teased >= gold_i + 1 and not main._will_busy))
		_check("area: shown still shut (home owns open)", int(main._outing.will.shown) == 0)
		var next_line: String = str(main.will_strip._next_line)
		_check("area: go-home line names the area", next_line.contains("go home") or next_line.to_lower().contains("open"))
		_check("area: strip recorded a burst", main.will_strip.area_burst_hooks >= 1)
		var want_col: Color = preload("res://scripts/ui/biome_colors.gd").of_id(opens)
		_check("area: fill colour matches opened pool", main.will_strip.fill_color_shown().is_equal_approx(want_col))
		_check("area: fill is not gold", not main.will_strip.fill_color_shown().is_equal_approx(Color("f2c14e")))

	## Rest still opens for real (shown advances) — smoke the existing path briefly.
	main.phase = "rest"
	main._outing.will.points = first_at
	main._outing.will.notches = 0
	main._will_reveal()
	_check("rest: notches bump without mid-run open", int(main._outing.will.notches) >= 1 and int(main._outing.will.shown) == 0)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_midrun_rollover_selftest.json"))
	print("WILL_MIDRUN_ROLLOVER_FAIL" if failed else "WILL_MIDRUN_ROLLOVER_OK")
	quit(1 if failed else 0)


func _model_checks() -> void:
	var plan: Array = [
		{"at": 8, "cost": 8, "opens": "", "pool": "b1", "items": ["a"], "monsters": ["m"]},
		{"at": 18, "cost": 10, "opens": "b2", "pool": "b2", "items": ["b"], "monsters": ["n"]},
		{"at": 30, "cost": 12, "opens": "", "pool": "b2", "items": ["c"], "monsters": ["o"]},
	]
	_check("model: share mid first notch", absf(MODEL.share_toward(plan, 2, 0) - 0.25) < 0.001)
	_check("model: leftover after first seal", absf(MODEL.leftover_share(plan, 10, 0) - 0.2) < 0.001)
	_check("model: waiting pips", MODEL.waiting_count(plan, 18, 0) == 2)
	_check("model: crossed two", MODEL.crossed_notches(plan, 0, 18, 0).size() == 2)
	var road: Dictionary = MODEL.road_marker(plan, 10, {"b1": "Verdant Hollow", "b2": "Crystal Cavern"})
	_check("model: road marker between 0 and 1", float(road.get("share", -1.0)) > 0.0 and float(road.get("share", 2.0)) < 1.0)


func _fight(lib) -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	main._refresh()


func _until(what: Callable) -> bool:
	var end: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await process_frame
	return false


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
	else:
		print("ok ", what)
