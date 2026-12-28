extends SceneTree
## Headless Ctrl+F9 Will-unlock reel walk: attach, enter playlist, wait for each stop to settle.
## Fails if a prior overlay still covers the intended screen, or if a stop stages with errors.
## Run: godot --headless --path . --script res://scripts/dev/will_unlock_reel_walk_selftest.gd
## Expect WILL_UNLOCK_REEL_WALK_OK.

const REEL_PATH := "res://scripts/dev/review_reel.gd"
const MAIN_SCENE := "res://scenes/main.tscn"
const SHOT_DIR := "res://playtest/repot/outbox/REQ-20261228-will-unlock-copy/shots"

var failed := false
var _settled_i: int = -999
var _settled_ok: bool = false
var _settled_err: String = ""
var _script_errors: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	## Catch runtime errors printed while walking (read-only assign, etc.).
	if not Engine.is_editor_hint():
		pass
	await process_frame
	var err: Error = change_scene_to_file(MAIN_SCENE)
	if err != OK:
		_fail("could not load main scene (%s)" % err)
		_done()
		return
	for _i in 90:
		await process_frame
	var main: Node = _find_main()
	if main == null:
		_fail("main scene node missing")
		_done()
		return
	var reel_script: Script = load(REEL_PATH) as Script
	if reel_script == null or not reel_script.can_instantiate():
		_fail("review_reel.gd failed to load/instantiate")
		_done()
		return
	## Guard: never preload cabin runtime scripts from this walk either.
	if FileAccess.get_file_as_string(REEL_PATH).find("cabin_kit.gd") >= 0:
		_fail("review_reel.gd still references cabin_kit.gd")
		_done()
		return
	reel_script.call("attach", main)
	await process_frame
	await process_frame
	var reel: Node = root.get_node_or_null("ReviewReel")
	if reel == null or not reel.has_method("enter_will_unlock"):
		_fail("ReviewReel did not attach")
		_done()
		return
	if not reel.stop_settled.is_connected(_on_settled):
		reel.stop_settled.connect(_on_settled)
	_settled_i = -999
	reel.call("enter_will_unlock")
	## Wait for stop 0 to settle.
	if not await _wait_settled(reel, 0, 600):
		_fail("will-unlock reel never settled stop 0")
		_done()
		return
	var stops: Array = reel.get("stops")
	if stops.is_empty():
		_fail("will-unlock playlist is empty")
		_done()
		return
	print("WALK stops=", stops.size())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	for i in stops.size():
		if int(reel.get("index")) != i:
			_settled_i = -999
			reel.call("_go", i)
			if not await _wait_settled(reel, i, 600):
				_fail("stop %d never settled" % i)
				continue
		## Extra frames so deferred tip re-pin and talk bar paint settle.
		for _k in 30:
			await process_frame
		var sid: String = str(stops[i].get("id", "?"))
		print(
			"WALK stop ", i, " id=", sid,
			" ok=", _settled_ok, " err=", _settled_err
		)
		if not _settled_ok:
			_fail("%s staging failed: %s" % [sid, _settled_err])
			continue
		if _settled_err.find("read-only") >= 0 or _settled_err.find("Invalid assignment") >= 0:
			_fail("%s reported assign error: %s" % [sid, _settled_err])
		_assert_no_stale_overlay(main, sid)
		match sid:
			"will_doc_cabin":
				_check_will_cover(main)
			"will_locked_arch":
				_check_locked_arch(main)
			"will_map_locked":
				_check_map_locked(main)
			"will_map_abyss_lantern":
				_check_map_abyss_lantern(main)
			"will_rest_tags":
				_check_rest_will_tags(main)
			"will_area_reveal":
				_check_will_area_reveal(main)
			"will_return_hall":
				_check_will_hall(main)
			"will_return_mission":
				_check_return_mission(main)
			"starter_hand_balance":
				_check_starter_hand_balance(main)
		_try_shot(sid)
	if reel.has_method("leave"):
		reel.call("leave")
	_done()


func _assert_no_stale_overlay(main: Node, sid: String) -> void:
	## Map must not cover non-map stops (Abyss Lantern tip is a held-map stop).
	if sid != "will_map_locked" and sid != "will_map_abyss_lantern" and not sid.begins_with("slice8_map_"):
		if main.campaign_map != null and bool(main.campaign_map.visible):
			_fail("%s: Grandpa's Map still open from a prior stop" % sid)
	## Will parchment must not cover non-cover stops.
	if sid != "will_doc_cabin":
		var cabin = main.get("home_cabin")
		var will_n = cabin.get("_will") if cabin != null else null
		if will_n != null and bool(will_n.visible):
			_fail("%s: Will parchment still open from a prior stop" % sid)
	## Unlock reveal cave splash must not linger into later cabin stops.
	if sid != "will_area_reveal":
		var card = main.get("will_card")
		if card != null and bool(card.visible):
			_fail("%s: Will unlock reveal still covering the screen" % sid)


func _check_will_cover(main: Node) -> void:
	var cabin2 = main.get("home_cabin")
	var will_n = cabin2.get("_will") if cabin2 != null else null
	if will_n == null or not bool(will_n.visible):
		_fail("will cover stop: Will overlay not visible")
	elif will_n.has_method("cover_visible") and not bool(will_n.cover_visible()):
		_fail("will cover stop: ledger showing instead of cover")
	else:
		print("WALK will cover OK")


func _check_locked_arch(main: Node) -> void:
	var rx = main.get("rope_exit")
	if rx == null:
		_fail("locked-arch stop: rope exit missing")
		return
	if bool(rx.get("_portal_alive")):
		_fail("locked-arch stop: portal still alive")
		return
	var chip_b = rx.get("_chip_biome")
	var chip_c = rx.get("_chip_count")
	if chip_b != null and bool(chip_b.visible):
		_fail("locked-arch stop: cabinet biome chip still visible")
	if chip_c != null and bool(chip_c.visible):
		_fail("locked-arch stop: cabinet count chip still visible")
	## Floor haul should be empty for this Will locked-arch review.
	if int(rx.get("_loot_count")) > 0:
		_fail("locked-arch stop: floor loot shelf still has %d items" % int(rx.get("_loot_count")))

	var tip = rx.get("_hover_tip")
	var tip_on: bool = tip != null and bool(tip.visible)
	if not tip_on:
		_fail("locked-arch stop: tip not visible after settle")
	else:
		print("WALK locked arch OK tip_visible=true chips_hidden=true")


func _check_map_locked(main: Node) -> void:
	if main.campaign_map == null or not bool(main.campaign_map.visible):
		_fail("map stop: Grandpa's Map not visible")
	else:
		print("WALK map locked OK")


func _check_map_abyss_lantern(main: Node) -> void:
	if main.campaign_map == null or not bool(main.campaign_map.visible):
		_fail("abyss lantern stop: Grandpa's Map not visible")
		return
	var held = null
	if main.campaign_map.has_method("held_map"):
		held = main.campaign_map.held_map()
	if held == null:
		held = main.campaign_map.get("_held")
	if held == null:
		_fail("abyss lantern stop: held map missing")
		return
	## Fresh single show (hide first) — catches the first-hover cream-slab size bug.
	if held.has_method("clear_sticky_tip"):
		held.clear_sticky_tip()
	var tip_lab: Label = held.get_node_or_null("Sheet/StampTip") as Label
	if tip_lab != null:
		tip_lab.visible = false
	if held.has_method("show_blocked_tip_for"):
		held.show_blocked_tip_for("b5")
	if held.has_method("tip_is_visible") and not bool(held.tip_is_visible()):
		_fail("abyss lantern stop: on-map tip not visible")
		return
	if tip_lab != null and (tip_lab.size.x > 520.5 or tip_lab.size.y > 280.0 or tip_lab.size.y < 8.0):
		_fail("abyss lantern stop: tip size bad on first show %s" % str(tip_lab.size))
		return
	var tip := ""
	if held.has_method("tip_plain"):
		tip = str(held.tip_plain())
	var low := tip.to_lower()
	if low.find("lantern") < 0 and low.find("bellyvault") < 0:
		_fail("abyss lantern stop: tip missing Lantern/Bellyvault wording")
		return
	if low.find("lever") >= 0:
		_fail("abyss lantern stop: tip still teaches a lever")
		return
	## WhyNot must sit above living walkers so normal hover also works.
	var why = null
	var hits = held.get("_hits")
	if hits != null:
		why = hits.get_node_or_null("WhyNot_b5")
	if why == null:
		_fail("abyss lantern stop: WhyNot_b5 hit missing above monsters")
		return
	print("WALK abyss lantern tip OK size=", tip_lab.size if tip_lab else Vector2.ZERO, " ", tip.substr(0, 90))


func _check_rest_will_tags(main: Node) -> void:
	var rx = main.get("rope_exit")
	if rx == null or not bool(rx.visible):
		_fail("rest will tags: rope exit not visible")
		return
	var grid = rx.get("_loot_grid")
	if grid == null:
		_fail("rest will tags: loot grid missing")
		return
	var tagged := 0
	var wide := 0
	for cell in grid.get_children():
		var lab = cell.get_node_or_null("WillTag")
		if lab == null:
			continue
		tagged += 1
		var txt := str(lab.text)
		## Compact badge only — long "Will home" strings overlap neighboring cells.
		if txt.length() > 6 or txt.to_lower().find("will home") >= 0:
			wide += 1
		## Tag must sit inside the cell, not below it into the next row.
		if float(lab.position.y) >= float(cell.size.y) - 0.5:
			_fail("rest will tags: tag sits outside cell for %s" % str(cell.name))
			return
	if tagged < 1:
		_fail("rest will tags: no WillTag labels on the floor")
		return
	if wide > 0:
		_fail("rest will tags: %d tags are still too wide to share a cell" % wide)
		return
	print("WALK rest will tags OK tagged=", tagged)


func _check_will_area_reveal(main: Node) -> void:
	var card = main.get("will_card")
	if card == null or not card.has_method("is_open") or not bool(card.is_open()):
		_fail("area reveal: unlock card not open")
		return
	var shown := ""
	if card.get("_title") != null and "text" in card._title:
		shown = str(card._title.text)
	if shown.strip_edges() == "":
		_fail("area reveal: title missing on screen")
		return
	if shown.to_lower().find("dangerous") >= 0:
		_fail("area reveal: title still frames danger")
		return
	print("WALK area reveal title OK: ", shown.substr(0, 80))


func _check_will_hall(main: Node) -> void:
	if main.campaign_map != null and bool(main.campaign_map.visible):
		_fail("will hall: Grandpa's Map still covering the board")
		return
	var cabin = main.get("home_cabin")
	if cabin == null or not bool(cabin.visible):
		_fail("will hall: cabin not visible")
		return
	if str(cabin.get("_current_room")) != "hall":
		_fail("will hall: room is %s, expected hall" % str(cabin.get("_current_room")))
		return
	print("WALK will hall OK (map closed)")


func _check_starter_hand_balance(main: Node) -> void:
	## Slice 6 stop: fight hand shows the after-swap example (Shield in, Ale Flagon out).
	## Node.get takes the property name only (Dictionary.get is the 2-arg form).
	if str(main.get("phase")) == "":
		_fail("starter hand balance: main has no phase")
		return
	var ids: Array = []
	for raw in main.hotbar:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		ids.append(str(raw.get("card_id", "")))
	if not ids.has("shield"):
		_fail("starter hand balance: expected Shield in the after hand")
		return
	if ids.has("ale_flagon"):
		_fail("starter hand balance: Ale Flagon should be the replaced before-card")
		return
	print("WALK starter hand balance OK hand=", ids)


func _check_return_mission(main: Node) -> void:
	var cabin = main.get("home_cabin")
	var dialog = cabin.get("_dialog") if cabin != null else null
	var open_ok: bool = dialog != null and bool(dialog.visible)
	if dialog != null and dialog.has_method("is_open"):
		open_ok = bool(dialog.is_open())
	if not open_ok:
		_fail("return-mission stop: talk bar not open")
		return
	var body: String = str(dialog.get("_full")) if dialog.get("_full") != null else ""
	if body.find("Grandpa's Will") < 0:
		_fail("return-mission stop: talk bar missing Grandpa's Will")
	else:
		print("WALK return-mission talk OK: ", body.substr(0, 100))


func _try_shot(sid: String) -> void:
	## Best-effort: headless may have no drawable viewport.
	var win: Window = root
	if win == null:
		return
	var img: Image = win.get_viewport().get_texture().get_image() if win.get_viewport() != null and win.get_viewport().get_texture() != null else null
	if img == null or img.get_width() < 8:
		print("WALK shot skip (no viewport image) for ", sid)
		return
	var path: String = "%s/walk-%s.png" % [SHOT_DIR, sid]
	var abs_path: String = ProjectSettings.globalize_path(path)
	var save_err: Error = img.save_png(abs_path)
	if save_err != OK:
		print("WALK shot save failed ", save_err, " ", abs_path)
	else:
		print("WALK shot ", abs_path)


func _on_settled(i: int, ok: bool, error: String) -> void:
	_settled_i = i
	_settled_ok = ok
	_settled_err = error


func _wait_settled(reel: Node, want: int, max_frames: int) -> bool:
	## Frame counts race the chain stops when frames are short. Wait on elapsed
	## time instead, long enough for every chain stop, and still fail if a stop
	## never settles. max_frames stays a floor so the wait cannot be shorter
	## than the old frame budget.
	var deadline := Time.get_ticks_msec() + 60000
	var frames := 0
	while Time.get_ticks_msec() < deadline or frames < max_frames:
		frames += 1
		await process_frame
		if _settled_i == want:
			return true
		## Also accept if the reel already painted this stop and is idle.
		if int(reel.get("index")) == want and not bool(reel.get("_running")) and bool(reel.get("active")):
			## Give stop_settled a couple more frames to fire.
			for _j in 30:
				await process_frame
				if _settled_i == want:
					return true
			## Fallback: read stop_ok from the reel itself.
			_settled_i = want
			_settled_ok = bool(reel.get("stop_ok"))
			_settled_err = str(reel.get("stop_error"))
			return true
	return false


func _find_main() -> Node:
	for n in root.get_children():
		if n != null and n.has_method("_attach_review_reel"):
			return n
		if n != null:
			for c in n.get_children():
				if c != null and c.has_method("_attach_review_reel"):
					return c
	return null


func _fail(msg: String) -> void:
	failed = true
	print("FAIL ", msg)


func _done() -> void:
	print("WILL_UNLOCK_REEL_WALK_FAIL" if failed else "WILL_UNLOCK_REEL_WALK_OK")
	quit(1 if failed else 0)
