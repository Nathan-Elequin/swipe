extends SceneTree
## Moment banners: exact kill, big overkill, Boss fully blocked, last-heart clear.
## Run: godot --headless --path . --script res://scripts/dev/moment_callout_selftest.gd
## Expect MOMENT_CALLOUT_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const RULES := preload("res://scripts/moment_rules.gd")
const COPY := preload("res://scripts/player_copy.gd")

var main: Node
var failed := false


func _initialize() -> void:
	_unit()
	await _boot()
	if main == null:
		_check("main boots", false)
	else:
		await _in_game()
	print("MOMENT_CALLOUT_FAIL" if failed else "MOMENT_CALLOUT_OK")
	quit(1 if failed else 0)


func _unit() -> void:
	_check("exact kill on a real HP pool", RULES.kill_kind(5, 5) == "exact")
	_check("exact needs at least 4 HP", RULES.kill_kind(3, 3) == "" and RULES.kill_kind(4, 4) == "exact")
	_check("small overkill is nothing", RULES.kill_kind(3, 5) == "")
	_check("big overkill", RULES.kill_kind(2, 7) == "overkill" and RULES.kill_kind(2, 6) == "")
	_check("no kill, no moment", RULES.kill_kind(6, 5) == "" and RULES.kill_kind(0, 4) == "")
	_check("Boss fully blocked", RULES.boss_blocked(3, 6, 0, false, 8))
	_check("not for lower ranks", not RULES.boss_blocked(2, 6, 0, false, 8))
	_check("not when damage got through", not RULES.boss_blocked(3, 6, 2, false, 4))
	_check("not when it pierced", not RULES.boss_blocked(3, 6, 0, true, 8))
	_check("not when the Boss had no Attack", not RULES.boss_blocked(3, 0, 0, false, 8))
	_check("not when there was no Block", not RULES.boss_blocked(3, 6, 0, false, 0))
	_check("last heart", RULES.last_heart_clear(1) and not RULES.last_heart_clear(2) and not RULES.last_heart_clear(0))
	for kind in ["exact", "overkill", "boss_blocked", "last_heart"]:
		_check("has text: " + kind, RULES.fallback(kind) != "")


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for i in 30:
		await process_frame
	paused = false


func _in_game() -> void:
	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield"], false))
	_check("fight staged", staged.begins_with("ok"))
	main.in_tutorial = false
	main._moment_used_fight = false

	main._moment("exact")
	await process_frame
	var banner = main.moment_callout
	_check("banner appears", banner != null and banner.is_showing() and banner.text() == _words("exact"))
	if banner == null:
		return
	var rect: Rect2 = banner.get_global_rect()
	var view: Vector2 = main.get_viewport_rect().size
	_check("banner is on screen, top centre", rect.position.y >= 0.0 and rect.end.y <= 80.0 and absf(rect.get_center().x - view.x * 0.5) < 4.0)
	_check("banner never takes clicks", banner.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	main._moment("overkill")
	_check("one per fight", banner.text() == _words("exact"))
	main._moment("last_heart")
	_check("last-heart clear always shows", banner.text() == _words("last_heart"))

	main._moment_used_fight = false
	main.in_tutorial = true
	banner.hide_now()
	main._moment("exact")
	_check("silent in the tutorial", not banner.is_showing())
	main.in_tutorial = false

	## A real exact kill through the damage routine.
	main._moment_used_fight = false
	banner.hide_now()
	var f: int = int(main.facing_index)
	main.wheel[f]["hp"] = 5
	var done := {"v": false}
	var run := func() -> void:
		await main._deal_atk_at(f, 5)
		done["v"] = true
	run.call()
	var t0 := Time.get_ticks_msec()
	while not done["v"] and Time.get_ticks_msec() - t0 < 12000:
		await process_frame
	_check("damage routine returned", done["v"])
	_check("an exact kill raises the banner", banner.is_showing() and banner.text() == _words("exact"))

	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("a new Spin re-arms the banner", src.find("_await_first_spin = false\r\n\t_moment_used_fight = false") >= 0 or src.find("_await_first_spin = false\n\t_moment_used_fight = false") >= 0)
	_check("Boss block is hooked", src.find("_moment(\"boss_blocked\")") >= 0)
	_check("Boss block waits for the last hit of a swing", src.find("hit_n >= _hit_total and not _moment_swing_leak and MOMENT_RULES.boss_blocked(") >= 0)
	_check("dungeon-clear cheers (last heart among them) are hooked", src.find("if in_delve:\r\n\t\t_cheer_dungeon_clear()") >= 0 or src.find("if in_delve:\n\t\t_cheer_dungeon_clear()") >= 0)


## What the banner should say: the words file, as the player reads it.
func _words(kind: String) -> String:
	return COPY.text(RULES.copy_key(kind), RULES.fallback(kind))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
