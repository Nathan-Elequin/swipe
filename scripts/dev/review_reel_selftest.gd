extends SceneTree
## F9 Review Reel selftest. Loads the real game, turns the reel on with F9, walks every
## stop (staging, then R), and leaves with Esc and with F9.
## Fails on: a stop that does not stage, a script error while the reel is up, Space
## starting a Spin, the caption bar touching the hotbar or the Feedback button on a fight
## stop, a save file that differs after leaving, or shipped code that preloads anything
## under scripts/dev.
##
## Run with the save folder pointed somewhere else (see AGENTS.md "Save safety"):
##   godot --headless --path . --script res://scripts/dev/review_reel_selftest.gd
## Run bare, it still puts every save file back the way it found it before quitting.
## Expect: one "STOP <n> <id> OK" line per stop, then REVIEW_REEL_OK.

const OK_MARK := "REVIEW_REEL_OK"
const FAIL_MARK := "REVIEW_REEL_FAIL"
const MAIN_SCENE := "res://scenes/main.tscn"
const REEL := preload("res://scripts/dev/review_reel.gd")
const PLAYLIST := preload("res://scripts/dev/review_reel_playlist.gd")
const HOOK_FILE := "res://scripts/main.gd"
const FAST := 4.0
## Dev tooling that never ships; a preload of scripts/dev there cannot blank a build.
const SCAN_SKIP := ["res://scripts/dev", "res://tools", "res://addons", "res://.godot", "res://.git"]


class ErrLog extends Logger:
	var rows: Array = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		rows.append({"type": error_type, "where": "%s:%d %s" % [file, line, function], "what": rationale if rationale != "" else code})
		lock.unlock()

	func count() -> int:
		lock.lock()
		var n: int = rows.size()
		lock.unlock()
		return n

	## Script errors (null reference, bad call, ...) logged since row `from`.
	func script_errors(from: int) -> Array:
		var out: Array = []
		lock.lock()
		for i in range(from, rows.size()):
			if int(rows[i]["type"]) == Logger.ERROR_TYPE_SCRIPT:
				out.append("%s (%s)" % [str(rows[i]["what"]), str(rows[i]["where"])])
		lock.unlock()
		return out


var failed := false
var main: Node
var reel: Node
var errs: ErrLog
var _settled: Dictionary = {}
var _replays: Dictionary = {}
var _before: Dictionary = {}
var _restore_checks: int = 0
var _left_n: int = 0
var _spun: bool = false
var _slash_shown: bool = false


func _initialize() -> void:
	errs = ErrLog.new()
	OS.add_logger(errs)
	## Every save file as it is before the game is even loaded; put back at the very end.
	var keep: Dictionary = _read_saves()
	await _run()
	## Take the game down before the files go back, so nothing is left to write after.
	if current_scene != null:
		unload_current_scene()
	await process_frame
	await process_frame
	_write_saves(keep)
	OS.remove_logger(errs)
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	## The engine can crash while tearing down after the game scene was loaded (the known
	## late crash other selftests work around the same way). End here so success exits 0.
	OS.kill(OS.get_process_id())


func _run() -> void:
	_scan_preloads()
	_hook_contract()
	if not await _boot():
		_check("the game loads", false)
		return
	reel = root.get_node_or_null("ReviewReel")
	_check("the reel is attached to the game", reel != null)
	if reel == null:
		return
	reel.stop_settled.connect(func(i: int, ok: bool, err: String) -> void: _settled[i] = {"ok": ok, "err": err})
	reel.replay_finished.connect(func(i: int, err: String) -> void: _replays[i] = err)
	reel.saves_restored.connect(_on_saves_restored)
	reel.left.connect(func() -> void: _left_n += 1)
	_seed_saves()
	_before = _hash_saves()
	_check("there are save files to protect", _before.size() >= 3, "files=%d" % _before.size())

	## --- F9 turns it on ---
	var total: int = PLAYLIST.STOPS.size()
	_check("the playlist has 12 stops", total == 12, "n=%d" % total)
	_check("off before F9", not reel.active and not reel.visible)
	_key(KEY_F9)
	_check("F9 turns the reel on", reel.active and reel.visible)
	_check("a save backup is on disk while the reel is up", FileAccess.file_exists(REEL.MANIFEST))
	await _wait_settled(0)
	_bar_checks()

	## --- every stop ---
	var dirty := 0
	for i in total:
		var stop: Dictionary = PLAYLIST.STOPS[i]
		var id := str(stop.get("id", "?"))
		var from: int = errs.count()
		if i > 0:
			_settled.erase(i)
			_replays.erase(i)
			if i == 1:
				await _space_does_not_spin()
			elif i % 2 == 0:
				_key(KEY_RIGHT)
			else:
				reel.goto_stop(i)
			await _wait_settled(i)
		var why := ""
		var res: Dictionary = _settled.get(i, {})
		if res.is_empty():
			why = "staging never finished"
		elif not bool(res.get("ok", false)):
			why = str(res.get("err", "did not stage"))
		elif int(reel.index) != i:
			why = "the reel is on stop %d" % (int(reel.index) + 1)
		if why == "":
			why = _staged_check(id)
		if why == "" and str(stop.get("scene", "")) == "fight":
			why = _hotbar_clear_check()
		if why == "":
			var look: Label = reel.get_node("Bar").find_child("Look", true, false) as Label
			if look.get_line_count() > 1:
				why = "the caption wraps to %d lines; shorten it" % look.get_line_count()
			elif reel.bar_rect().size.y > 37.0:
				why = "the caption bar is %d px tall" % int(reel.bar_rect().size.y)
		if why == "":
			why = await _replay_stop(i, stop)
		if why == "":
			why = _replayed_check(id)
		if why == "" and str(stop.get("scene", "")) == "fight":
			why = _hotbar_clear_check()
		var script_errs: Array = errs.script_errors(from)
		if why == "" and not script_errs.is_empty():
			why = "script error: " + str(script_errs[0])
		if why == "":
			print("STOP %d %s OK" % [i + 1, id])
		else:
			failed = true
			print("STOP %d %s FAIL %s" % [i + 1, id, why])
		for note in reel.stop_notes:
			print("  note ", note)
		var now: Dictionary = _hash_saves()
		if now != _before:
			dirty += 1
	print("  stops that had changed a save file by the time they were checked: %d of %d" % [dirty, total])

	## --- Left, T ---
	_settled.erase(total - 2)
	_key(KEY_LEFT)
	await _wait_settled(total - 2)
	_check("Left goes back one stop", int(reel.index) == total - 2 and bool(_settled.get(total - 2, {}).get("ok", false)))
	_key(KEY_T)
	await _frames(3)
	_check("T moves the bar to the top", bool(reel.bar_on_top) and reel.bar_rect().position.y <= 1.0)
	_key(KEY_T)
	await _frames(3)
	_check("T moves the bar back down", not bool(reel.bar_on_top) and absf(reel.bar_rect().end.y - _view().y) <= 1.0)
	_check("a stop that is not a fight leaves the game screen at full height", _game_full_height(), _game_height_text())

	## --- T on a fight stop: the game gets its full height back, then gives it up again ---
	_settled.erase(0)
	reel.goto_stop(0)
	await _wait_settled(0)
	await _frames(6)
	var lifted_y: float = main.hotbar_panel.get_global_rect().position.y
	_check("on a fight stop the bar at the bottom clears the hotbar", _hotbar_clear_check() == "", _hotbar_clear_check())
	_key(KEY_T)
	await _frames(6)
	_check("T on a fight stop gives the game screen its full height back", bool(reel.bar_on_top) and _game_full_height(), _game_height_text())
	_check("with the bar on top the hotbar is back where the game puts it", main.hotbar_panel.get_global_rect().position.y > lifted_y + 1.0,
		"y %s -> %s" % [lifted_y, main.hotbar_panel.get_global_rect().position.y])
	_key(KEY_T)
	await _frames(6)
	_check("T again clears the hotbar again", not bool(reel.bar_on_top) and _hotbar_clear_check() == "", _hotbar_clear_check())

	## --- Esc leaves; the save is as it was ---
	var from_leave: int = errs.count()
	_key(KEY_ESCAPE)
	_check("Esc turns the reel off", not reel.active and not reel.visible)
	_check("after Esc the game is back on the Title", await _wait_title())
	_check("after Esc the game screen is at full height", _game_full_height(), _game_height_text())
	_check("Esc put the save files back byte for byte", _restore_checks == 1)
	_check("the backup is gone after leaving", not FileAccess.file_exists(REEL.MANIFEST))
	_check("no script error while leaving", errs.script_errors(from_leave).is_empty(), str(errs.script_errors(from_leave)))

	## --- F9 again: on, then off ---
	if main != null:
		_settled.clear()
		_key(KEY_F9)
		_check("F9 turns the reel on again after a round trip", reel.active)
		await _wait_settled(0)
		_check("stop 1 stages again", bool(_settled.get(0, {}).get("ok", false)), str(_settled.get(0, {})))
		_key(KEY_F9)
		_check("F9 turns the reel off", not reel.active and not reel.visible)
		_check("after F9 the game is back on the Title", await _wait_title())
		_check("F9 put the save files back byte for byte", _restore_checks == 2)
	_check("left twice", _left_n == 2, "n=%d" % _left_n)


## --- per-stop checks: is the real thing on screen? ---

func _staged_check(id: String) -> String:
	match id:
		"combat_overhaul":
			if not main.in_delve or not main._hotbar_uses_seats():
				return "the hotbar is not the leather belt"
			for want in ["shield", "sai", "net"]:
				if _hand(want).is_empty():
					return "%s is not in the hotbar" % want
			if _log_rows() < 2:
				return "the Combat Log has %d entries, want 2 or more" % _log_rows()
			if main.log_label == null or not main.log_label.visible:
				return "the Combat Log is not showing"
			if main.log_btn == null or not main.log_btn.visible or main.log_btn.text.find("Hide log") < 0:
				return "the Hide log button is not showing"
			if main.rules_btn == null or not main.rules_btn.visible:
				return "the ? button is not showing"
			if main.endless_hud == null or not main.endless_hud.visible:
				return "the Endless floor plaque is not showing"
			var n_lab: Label = main.endless_hud.get_node_or_null("Root/DungeonN") as Label
			var plaque: Control = main.endless_hud.get_node_or_null("Root/EndlessPlaque") as Control
			if n_lab == null or plaque == null or not plaque.get_global_rect().grow(1.0).encloses(n_lab.get_global_rect()):
				return "the floor number is not inside the plaque"
			var goal = main.playtest_goal_icon
			if goal == null or not goal.visible:
				return "the goal ring is not showing"
			if main.log_btn.get_global_rect().intersects(goal.get_global_rect()) or main.rules_btn.get_global_rect().intersects(goal.get_global_rect()):
				return "Hide log or ? overlaps the goal ring"
			if main.reroll_badge != null and main.reroll_badge.visible:
				return "the blue reroll counter is showing beside the deck"
		"pick2_slabs":
			var draft = main.delve_draft_ui
			if draft == null or not draft.visible:
				return "the Pick-2 is not open"
			var ids := [str(draft.left_it.get("card_id", "")), str(draft.right_it.get("card_id", ""))]
			if ids != ["sledgehammer", "grief_jar"]:
				return "the Pick-2 shows %s" % str(ids)
			var face: Dictionary = main.wheel[main.facing_index]
			if str(face.get("card_id", "")) != "bounty_hunter" or int(face.get("hp", 0)) <= 0:
				return "the 12 o'clock monster is not alive"
			if main.wheel_view != null and (int(main.wheel_view.slay_index) >= 0 or float(main.wheel_view.collapse) > 0.001):
				return "the 12 o'clock seat is drawn collapsed"
		"poison_fx":
			var poisoned := 0
			for m in main.wheel:
				if int(m.get("poison", 0)) > 0:
					poisoned += 1
			if poisoned < 2:
				return "%d monsters carry Poison, want 2" % poisoned
		"blood_bank_swear_jar":
			if _hand("blood_bank").is_empty() or _hand("grief_jar").is_empty():
				return "Blood Bank or Swear Jar is not in the hotbar"
		"frozen_infinite":
			if not main._item_stoned(_hand("spinning_top")) or not main._item_stoned(_hand("grief_jar")):
				return "Spinning Top or Swear Jar is not Frozen"
			if not bool(_hand("sai").get("infinite", false)):
				return "Sai is not Infinite"
		"rubber_vest_item_fx":
			for want in ["rubber_vest", "freeze_ray", "homunculus", "throwing_knife"]:
				if _hand(want).is_empty():
					return "%s is not in the hotbar" % want
		"compass_rail", "rest_area":
			var rx = main.rope_exit
			if rx == null or not rx.visible or str(main.phase) != "rest":
				return "the rest room is not open"
			if rx._chain == null or not rx._chain.is_visible_in_tree():
				return "the compass rail is not showing"
			var sign: Node = rx.find_child("BiomeSign", true, false)
			if sign == null or not (sign as CanvasItem).visible:
				return "the hanging area sign is not showing"
			if sign.get_node_or_null("ChainLeft") == null or sign.get_node_or_null("ChainRight") == null:
				return "the sign has no ceiling chains"
		"damsel_slash", "monster_slashes":
			if main.ability_slash == null:
				return "the cut-in layer is missing"
			## Stop 6 Spins the wheel for real; the next fight must still face its enemy.
			var w = main.wheel_view
			if absf(angle_difference(float(w.rot), float(w.rotation_for_index(int(main.facing_index))))) > 0.01:
				return "the wheel is not turned to the enemy"
		"will_hall":
			var c = main.home_cabin
			if c == null or not c.visible or str(c._current_room) != "hall":
				return "the hall is not open"
		"credits_hall":
			var hall = reel._credits_hall()
			if hall == null or not hall.is_open() or not hall.is_visible_in_tree():
				return "the hall is not open"
			if hall.get_node_or_null("ShelfHost/Display_fungal_colony") == null:
				return "Fungal Colony is not on a plinth"
	return ""


func _replayed_check(id: String) -> String:
	match id:
		"poison_fx":
			var golem_alive := false
			for m in main.wheel:
				if str(m.get("card_id", "")) == "golem" and int(m.get("hp", 0)) > 0:
					golem_alive = true
			if golem_alive:
				return "the poisoned enemy did not die"
		"blood_bank_swear_jar":
			if int(_hand("grief_jar").get("siphon_blk", 0)) < 2:
				return "Swear Jar did not gain +2 Block"
			if int(_hand("blood_bank").get("blood_bank_n", 0)) < 1:
				return "Blood Bank did not bank the lost HP"
		"frozen_infinite":
			if int(_hand("spinning_top").get("spinning_top_n", 0)) != 3:
				return "the Frozen Spinning Top did not tick (it reads %d)" % int(_hand("spinning_top").get("spinning_top_n", 0))
			if int(_hand("grief_jar").get("siphon_blk", 0)) < 2:
				return "the Frozen Swear Jar did not tick"
			var sais := 0
			var fresh := 0
			for it in main.hotbar:
				if str(it.get("card_id", "")) == "sai":
					sais += 1
					if not bool(it.get("spent", false)):
						fresh += 1
			if sais < 2 or fresh < 1:
				return "using the Infinite Sai left no unused copy (%d Sai, %d unused)" % [sais, fresh]
		"rubber_vest_item_fx":
			if bool(main._rubber_vest_due):
				return "the bounce never happened"
			if str(main.phase) != "fighting":
				return "the fight did not come back after the Flee (phase %s)" % str(main.phase)
		"compass_rail":
			if int(main.rope_exit._chain.here()) != 1:
				return "Sprout did not hop to the next area"
		"damsel_slash", "monster_slashes":
			if not _slash_shown:
				return "no cut-in showed"
		"will_hall":
			if int(main._will_visual_hold) != 0:
				return "the Will bar did not take the points"
		"credits_hall":
			var hall = reel._credits_hall()
			if hall == null or not hall.inspect_visible():
				return "the Fungal Colony card did not show"
	return ""


## Auto stops replay by themselves on arrival; then R is pressed on every stop.
func _replay_stop(i: int, stop: Dictionary) -> String:
	_slash_shown = false
	if bool(stop.get("auto", false)):
		if not await _wait_replay(i):
			return "the replay on arrival never finished"
		if str(_replays.get(i, "")) != "":
			return "replay on arrival: " + str(_replays[i])
	_replays.erase(i)
	_settled.erase(i)
	_key(KEY_R)
	if not await _wait_replay(i):
		return "R never finished"
	if str(_replays.get(i, "")) != "":
		return "R: " + str(_replays[i])
	if int(reel.index) != i:
		return "R moved the reel"
	if str(stop.get("scene", "")) == "rest":
		## The game redraws the rest room on its own; the rail must outlive that.
		var seat: int = int(main.rope_exit._chain.here())
		main._sync_overlay()
		for f in 6:
			await process_frame
		var rail = main.rope_exit._chain
		if not rail.is_visible_in_tree() or int(rail.here()) != seat:
			return "the rail went away when the game redrew the rest room"
		var sign: Node = main.rope_exit.find_child("BiomeSign", true, false)
		if sign == null or not (sign as CanvasItem).visible:
			return "the area sign went away when the game redrew the rest room"
	return ""


## A fight stop with the bar at the bottom: the bar touches no hotbar item, not the leather
## belt, not the Feedback button, and the game screen ends where the bar begins.
func _hotbar_clear_check() -> String:
	if bool(reel.bar_on_top):
		return "the bar is on top"
	var bar: Rect2 = reel.bar_rect()
	if absf(bar.end.y - _view().y) > 1.0:
		return "the bar is not at the bottom edge (%s)" % str(bar)
	var seen := 0
	for c in main._hotbar_all_cards():
		var card := c as Control
		if card == null or not card.is_visible_in_tree():
			continue
		seen += 1
		if card.get_global_rect().intersects(bar):
			return "the caption bar covers a hotbar item (bar %s, item %s)" % [str(bar), str(card.get_global_rect())]
	if seen == 0:
		return "no hotbar item is showing"
	if main.hotbar_panel == null or not main.hotbar_panel.is_visible_in_tree():
		return "the hotbar is not showing"
	var belt: Rect2 = main.hotbar_panel.get_global_rect()
	if belt.intersects(bar):
		return "the caption bar covers the hotbar's belt (bar %s, belt %s)" % [str(bar), str(belt)]
	var fab: Control = main.playtest_fab as Control
	if fab != null and fab.is_visible_in_tree() and fab.get_global_rect().intersects(bar):
		return "the caption bar covers the Feedback button (bar %s, button %s)" % [str(bar), str(fab.get_global_rect())]
	if absf((main as Control).get_global_rect().end.y - bar.position.y) > 1.0:
		return "the game screen does not end where the bar begins (%s)" % _game_height_text()
	return ""


func _game_full_height() -> bool:
	return main != null and absf((main as Control).get_global_rect().end.y - _view().y) <= 0.5 and absf(float(reel.lift())) <= 0.01


func _game_height_text() -> String:
	return "game %s, bar %s, lift %s" % [str((main as Control).get_global_rect()) if main != null else "gone", str(reel.bar_rect()), str(reel.lift())]


func _space_does_not_spin() -> void:
	var was_phase := str(main.phase)
	var was_face: int = int(main.facing_index)
	_spun = false
	_key(KEY_SPACE)
	_check("Space goes to the next stop", int(reel._want) == 1)
	for _i in 6:
		await process_frame
		_watch()
	_check("Space did not start a Spin", not _spun, "phase %s -> %s, facing %d -> %d" % [was_phase, str(main.phase), was_face, int(main.facing_index)])


func _bar_checks() -> void:
	var bar: Control = reel.get_node_or_null("Bar") as Control
	_check("the bar exists", bar != null)
	if bar == null:
		return
	var r: Rect2 = bar.get_global_rect()
	_check("the bar is pinned to the bottom edge", absf(r.end.y - _view().y) <= 1.0 and r.position.x <= 1.0 and r.end.x >= _view().x - 1.0, str(r))
	_check("the bar is slim", r.size.y <= 37.0, "h=%s" % r.size.y)
	_check("the reel draws above the game", int(reel.layer) >= 200)
	_check("the bar never takes the mouse", _all_ignore(bar))
	var title: Label = bar.find_child("Title", true, false) as Label
	var legend: Label = bar.find_child("Legend", true, false) as Label
	var look: Label = bar.find_child("Look", true, false) as Label
	_check("the bar reads Stop 1 / 12", title != null and title.text.begins_with("Stop 1 / 12 — "), title.text if title != null else "")
	_check("the bar has the key legend", legend != null and legend.text.find("Space / → Next") >= 0 and legend.text.find("← Prev") >= 0 \
		and legend.text.find("Prev") >= 0 and legend.text.find("R Replay FX") >= 0 and legend.text.find("T Move Bar") >= 0 and legend.text.find("Esc Exit") >= 0)
	_check("the bar says what to look at", look != null and look.text.length() > 20)
	for s in PLAYLIST.STOPS:
		_check("stop '%s' has a title and a caption" % str(s.get("id", "?")), str(s.get("title", "")) != "" and str(s.get("look", "")).length() > 20 and str(s.get("look", "")).length() <= 300)


func _all_ignore(n: Node) -> bool:
	if n is Control and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for c in n.get_children():
		if not _all_ignore(c):
			return false
	return true


## --- source rules ---

func _scan_preloads() -> void:
	var hits: Array = []
	var tooling: Array = []
	_walk("res://", hits, tooling)
	for h in hits:
		print("  preload of scripts/dev outside scripts/dev: ", h)
	_check("no shipped script preloads anything under scripts/dev", hits.is_empty(), "%d found" % hits.size())
	if not tooling.is_empty():
		print("  note: %d dev-tool scripts under tools/ preload scripts/dev (never shipped, not counted)" % tooling.size())


func _walk(path: String, hits: Array, tooling: Array) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		var full: String = path.path_join(n)
		if d.current_is_dir():
			if not n.begins_with(".") and full != "res://scripts/dev":
				_walk(full, hits, tooling)
		elif n.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(full)
			if text.find("preload(\"res://scripts/dev/") >= 0 or text.find("preload('res://scripts/dev/") >= 0:
				var skip := false
				for s in SCAN_SKIP:
					if full.begins_with(str(s) + "/"):
						skip = true
				if skip:
					tooling.append(full)
				else:
					hits.append(full)
		n = d.get_next()
	d.list_dir_end()


func _hook_contract() -> void:
	var src := FileAccess.get_file_as_string(HOOK_FILE)
	var at: int = src.find("func _attach_review_reel()")
	_check("main.gd has the reel hook", at >= 0)
	if at < 0:
		return
	var body: String = src.substr(at, src.find("\nfunc ", at + 10) - at)
	_check("the hook is off in web builds", body.find("OS.has_feature(\"web\")") >= 0)
	_check("the hook checks the reel script is there", body.find("ResourceLoader.exists(\"res://scripts/dev/review_reel.gd\")") >= 0)
	_check("the hook loads by path", body.find("load(\"res://scripts/dev/review_reel.gd\")") >= 0 and body.find("preload(") < 0)
	_check("the hook is tiny", body.split("\n").size() <= 14, "lines=%d" % body.split("\n").size())
	_check("the text audit moved to Shift+F9", src.find("event.keycode == KEY_F9 and event.shift_pressed") >= 0)
	for name in ["review_reel.gd", "review_reel_playlist.gd", "review_reel_selftest.gd"]:
		_check("%s is under scripts/dev" % name, FileAccess.file_exists("res://scripts/dev/" + name))


## --- driving the game ---

func _boot() -> bool:
	change_scene_to_file(MAIN_SCENE)
	return await _wait_title()


## The game scene is up, on the Title, and the old one is gone.
func _wait_title() -> bool:
	main = null
	var end_ms: int = Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null and m == current_scene:
			main = m
			break
	if main == null:
		return false
	for _i in 30:
		await process_frame
	paused = false
	Engine.time_scale = FAST
	return str(main.phase) == "title"


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		root.push_input(ev)


func _wait_settled(i: int, secs: float = 90.0) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if _settled.has(i) and int(reel.index) == i:
			return true
		await process_frame
		_watch()
	return false


func _wait_replay(i: int, secs: float = 90.0) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if _replays.has(i):
			return true
		await process_frame
		_watch()
	return false


## Things only visible in passing: a Spin, a cut-in on screen. Also keeps the run quick.
func _watch() -> void:
	if Engine.time_scale < FAST:
		Engine.time_scale = FAST
	if main == null or not is_instance_valid(main):
		return
	if str(main.phase) == "spinning" or bool(main._spin_inflight):
		_spun = true
	if main.ability_slash != null and main.ability_slash.visible:
		_slash_shown = true


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _view() -> Vector2:
	return root.get_visible_rect().size


func _hand(id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _log_rows() -> int:
	if main.log_label == null or main.log_label.get("_col") == null:
		return 0
	return int(main.log_label._col.get_child_count())


## --- save files ---

## A fresh save folder has little in it. Have the game write its own files once, so there
## is something real to compare. Files that are already there are left alone.
func _seed_saves() -> void:
	if not FileAccess.file_exists("user://campaign_save.json") and main._campaign != null:
		main._campaign.write()
	if not FileAccess.file_exists("user://home_cabin.json") and main.home_cabin != null:
		main.home_cabin._save()
	if not FileAccess.file_exists("user://playtest_meta.json"):
		main._save_playtest_meta({})
	if not FileAccess.file_exists("user://bucket_progress.json"):
		main._save_bucket_progress()


func _on_saves_restored() -> void:
	var now: Dictionary = _hash_saves()
	var same: bool = now == _before
	if same:
		_restore_checks += 1
	else:
		for k in now.keys():
			if not _before.has(k):
				print("  save file left behind: ", k)
			elif _before[k] != now[k]:
				print("  save file changed: ", k)
		for k in _before.keys():
			if not now.has(k):
				print("  save file missing: ", k)
	_check("save files are byte-identical after leaving", same)


func _hash_saves() -> Dictionary:
	var out: Dictionary = {}
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		var bytes := FileAccess.get_file_as_bytes("user://" + str(rel))
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		if bytes.size() > 0:
			ctx.update(bytes)
		out[str(rel)] = "%d:%s" % [bytes.size(), ctx.finish().hex_encode()]
	return out


func _read_saves() -> Dictionary:
	var out: Dictionary = {}
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		out[str(rel)] = FileAccess.get_file_as_bytes("user://" + str(rel))
	return out


func _write_saves(keep: Dictionary) -> void:
	var files: Array = []
	REEL._user_files("", files)
	for rel in files:
		if not keep.has(str(rel)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + str(rel)))
	for rel in keep.keys():
		var path: String = "user://" + str(rel)
		if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == keep[rel]:
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(keep[rel])
			f.close()


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed = true
		print("  FAIL ", label, ((" — " + detail) if detail != "" else ""))
