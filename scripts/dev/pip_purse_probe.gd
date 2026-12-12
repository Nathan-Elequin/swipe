extends SceneTree
## Pip purse integration probe: boots the real Main, walks two transition rooms.
## Room 1: 8 pips, default pack, pack one Common, leave the rest → saved pips.
## Room 2: the Common is on its last trip → pays full cost on entry, stays in
## hand for Climb, cannot be packed, leaves the hand on Push. Lantern free.
## Also plays the arrival payout and opens the pack screen (catches runtime errors).
## Dead portal: nothing expires and no bag (Climb is the only way out).
##
## Sandbox only (writes a save): run with APPDATA / LOCALAPPDATA pointed at a temp
## folder. Optional screenshots (needs a window, not --headless):
##   godot --path . --script res://scripts/dev/pip_purse_probe.gd -- --pipshots=C:/some/dir

const MAIN_SCENE := "res://scenes/main.tscn"
const Shell = preload("res://scripts/campaign_shell.gd")
const P = preload("res://scripts/carry_purse.gd")

var _shots := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--pipshots="):
			_shots = str(a).trim_prefix("--pipshots=")
	var appdata := OS.get_environment("APPDATA").to_lower()
	if appdata.find("temp") < 0 and appdata.find("tmp") < 0:
		print("PIP_PURSE_PROBE_FAIL refuse: APPDATA is not a temp sandbox (%s)" % appdata)
		quit(1)
		return
	if change_scene_to_file(MAIN_SCENE) != OK:
		print("PIP_PURSE_PROBE_FAIL change_scene")
		quit(1)
		return
	var main: Node = null
	for i in 300:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and ("_campaign" in main) and main._campaign != null:
			break
	if main == null or main._campaign == null:
		print("PIP_PURSE_PROBE_FAIL boot")
		quit(1)
		return
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if key in main and main.get(key) != null and main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	await process_frame
	var failed := await _walk(main)
	failed = await _dead_portal(main) or failed
	print("PIP_PURSE_PROBE_FAIL" if failed else "PIP_PURSE_PROBE_OK")
	quit(1 if failed else 0)


func _walk(main: Node) -> bool:
	var failed := false
	main._campaign.state = Shell.fresh_state()
	## Endless keeps the portal awake so Push is always legal in this probe.
	Shell.begin_run(main._campaign.state, 0, false, true)
	main._campaign_on = true
	main.adventure = true
	main.phase = "rest"
	main.dungeon_index = 1
	main.hotbar.clear()
	var rare := _make(main, 3)
	var unc := _make(main, 2)
	var com := _make(main, 1)
	failed = _check(failed, "catalog_has_ranks", not rare.is_empty() and not unc.is_empty() and not com.is_empty())
	if failed:
		return true
	var lantern: Dictionary = {}
	if main.items_by_id.has("tithe_lantern"):
		lantern = main._make_item("tithe_lantern")
		lantern["pack_tier"] = 3
	for it in [rare, unc, com, lantern]:
		if not it.is_empty():
			main.hotbar.append(it)

	## --- Room 1 ---
	main._reset_carry3_for_rest()
	failed = _check(failed, "room1_purse_8", main._carry_purse == 8, str(main._carry_purse))
	failed = _check(failed, "room1_nothing_expiring", main._carry_expiring.is_empty())
	var dflt: Array = main.get_carry_bag_selection()
	failed = _check(failed, "room1_default_rare_first", dflt.has(int(rare.uid)), str(dflt))
	if not lantern.is_empty():
		failed = _check(failed, "room1_default_has_lantern", dflt.has(int(lantern.uid)))
	main._refresh()
	await process_frame
	await process_frame
	var rx = main.rope_exit
	failed = _check(failed, "room_visible", rx != null and rx.visible)
	failed = _check(failed, "room_bag_present", rx._carry_bag != null and is_instance_valid(rx._carry_bag))
	failed = _check(failed, "room_map_visible", rx._map_pinned != null and rx._map_pinned.visible)
	await _shot("room_first")
	## Reminder until the bag is opened.
	failed = _check(failed, "portal_reminder_first", main.carry3_on_portal_click() == "reminder")
	if main.carry3_ui:
		main.carry3_ui.hide_reminder()
	## Open the pack screen, pack the Common (+ Lantern).
	main._on_carry3_bag_pressed()
	await process_frame
	await process_frame
	failed = _check(failed, "pack_open", main.carry3_ui.is_overlay_open())
	failed = await _mash_pack(main, com) or failed
	var pick: Array = [int(com.uid)]
	if not lantern.is_empty():
		pick.append(int(lantern.uid))
	main.carry3_ui._selection = pick.duplicate()
	main.carry3_ui._rebuild_lists()
	await process_frame
	var pr = main.carry3_ui._pip_row
	failed = _check(failed, "pack_pips_spent_2", pr != null and int(pr.spent) == 2, "spent=%s" % (pr.spent if pr else -1))
	failed = _check(failed, "pack_ghost_leave_pay_5", pr != null and int(pr.ghost) == 5, "ghost=%s" % (pr.ghost if pr else -1))
	await _shot("pack_screen")
	if main.carry3_ui._dialog != null and main.carry3_ui._dialog.has_method("dismiss"):
		main.carry3_ui._dialog.dismiss()
	await main.carry3_ui.close_overlay()
	failed = _check(failed, "portal_commit", main.carry3_on_portal_click() == "proceed")
	failed = _check(failed, "room1_hand_kept", _uids(main.hotbar) == _sorted(pick), str(_uids(main.hotbar)))
	## A second commit (double press) must not count the trip twice.
	main.commit_carry_selection_from_portal()
	main._on_carry3_delve_requested()
	main._on_carry3_continue_without_packing()
	failed = _check(failed, "double_commit_ignored", int(_find(main.hotbar, int(com.uid)).get("carry_trips", 0)) == 1)
	failed = _check(failed, "room1_saved_11", Shell.carry_saved(main._campaign.state) == 11, str(Shell.carry_saved(main._campaign.state)))
	var com_now: Dictionary = _find(main.hotbar, int(com.uid))
	failed = _check(failed, "common_trip_1", int(com_now.get("carry_trips", 0)) == 1)
	failed = _check(failed, "common_last_trip_flag", main.item_on_last_trip(com_now))
	if not lantern.is_empty():
		failed = _check(failed, "lantern_never_last_trip", not main.item_on_last_trip(_find(main.hotbar, int(lantern.uid))))

	## Hand card shows the marker during the next dungeon.
	main.rope_exit.hide_exit()
	if main.rope_exit._dialog != null and main.rope_exit._dialog.has_method("dismiss"):
		main.rope_exit._dialog.dismiss()
	main.phase = "fighting"
	main._hotbar_sig = ""
	main._refresh()
	await process_frame
	await process_frame
	var marked := false
	if main.hotbar_box != null:
		for c in main.hotbar_box.get_children():
			for n in c.find_children("*", "", true, false) + [c]:
				if n.has_method("is_last_trip") and bool(n.is_last_trip()):
					marked = true
	failed = _check(failed, "hand_card_last_trip_marker", marked)
	await _shot("hand_last_trip")

	## --- Room 2 ---
	main.phase = "rest"
	main.dungeons_cleared = 2
	main._reset_carry3_for_rest()
	failed = _check(failed, "room2_expiring_common", main._carry_expiring == [int(com.uid)], str(main._carry_expiring))
	failed = _check(failed, "room2_purse_21", main._carry_purse == 21, str(main._carry_purse))
	failed = _check(failed, "room2_climb_keeps_item", _uids(main.hotbar).has(int(com.uid)))
	var rows: Array = main._rope_loot_rows()
	var flagged := false
	for r in rows:
		if int(r.get("uid", -1)) == int(com.uid) and bool(r.get("last_trip", false)):
			flagged = true
	failed = _check(failed, "room2_haul_row_flagged", flagged)
	failed = _check(failed, "room2_expiring_not_in_default", not main.get_carry_bag_selection().has(int(com.uid)))
	main._refresh()
	await process_frame
	## Arrival payout plays (once) without errors.
	main._carry_expire_pending = false
	await main.rope_exit.play_carry_purse_arrival(main._carry_expiring, main._carry_expire_pips, main._carry_purse_left())
	failed = _check(failed, "arrival_done", not main.rope_exit.is_purse_anim_running())
	await _shot("room_after_payout")
	## Packing an expiring item is refused (falls back to the default load).
	main.mark_bag_opened_this_transition()
	main.set_carry_bag_selection([int(com.uid)])
	failed = _check(failed, "expiring_cannot_be_packed", main.carry3_on_portal_click() != "proceed" or not _uids(main.hotbar).has(int(com.uid)))
	if _uids(main.hotbar).has(int(com.uid)):
		main.set_carry_bag_selection([])
		failed = _check(failed, "room2_commit", main.carry3_on_portal_click() == "proceed")
	failed = _check(failed, "room2_common_gone", not _uids(main.hotbar).has(int(com.uid)))
	return failed


## Real mouse clicks on the pack screen, mashed the way a player would.
## Any "locked" / "freed" engine error shows in the log; the wrapper greps for it.
func _mash_pack(main: Node, com: Dictionary) -> bool:
	var failed := false
	var ui = main.carry3_ui
	failed = _check(failed, "mash_map_blocked_while_packing", not main._can_peek_campaign_map())
	## Esc while Nib is talking: screen and Nib both go away.
	if ui._dialog != null and ui._dialog.is_open():
		_key(KEY_ESCAPE)
		await _frames(3)
		failed = _check(failed, "mash_esc_closes_with_nib", not ui.is_overlay_open() and not ui._dialog.is_open())
		## Reopen at once, while the close fade is still running.
		main._on_carry3_bag_pressed()
		await _frames(3)
		await create_timer(0.3).timeout
		failed = _check(failed, "mash_fast_reopen_really_shown", ui.is_overlay_open() and ui._scrim.visible and ui._pool_scroll.visible)
	## 1) Click a packed row in the bag: it unpacks (this is what used to error).
	var before: Array = ui._selection.duplicate()
	if ui._slots.size() > 0:
		var row: Control = ui._slots[0]
		var row_uid: int = int(row.get_meta("uid", -1))
		_click(row)
		await _frames(3)
		failed = _check(failed, "mash_bag_row_unpacks", not ui._selection.has(row_uid), str(ui._selection))
	## 2) Double click a pool card in one frame: toggles once, not twice.
	var cell: Control = _pool_cell(ui, int(com.uid))
	var had: bool = ui._selection.has(int(com.uid))
	_click(cell)
	_click(cell)
	await _frames(3)
	failed = _check(failed, "mash_double_click_once", ui._selection.has(int(com.uid)) != had)
	## 3) Mash: card, its bag row, card again, a frame apart (flights still in the air).
	for k in 6:
		var target: Control = _pool_cell(ui, int(com.uid))
		if k % 2 == 1:
			for r in ui._slots:
				if is_instance_valid(r) and int(r.get_meta("uid", -1)) == int(com.uid):
					target = r
		_click(target)
		await _frames(2)
		if not (ui.is_overlay_open() and ui._scrim.visible):
			failed = _check(failed, "mash_screen_stays_up_%d" % k, false)
	## 4) Toggle and close at once (flight lands after the screen is gone), then reopen.
	_click(_pool_cell(ui, int(com.uid)))
	await process_frame
	_key(KEY_ESCAPE)
	await _frames(20)
	failed = _check(failed, "mash_closed", not ui.is_overlay_open())
	failed = _check(failed, "mash_no_stray_ghosts", ui.find_children("CarryGhost", "", true, false).is_empty())
	main._on_carry3_bag_pressed()
	await _frames(3)
	failed = _check(failed, "mash_reopened", ui.is_overlay_open())
	failed = _check(failed, "mash_never_climbed", main.phase == "rest" and main._campaign_on, main.phase)
	## While the pack screen is up the room below takes no clicks at all.
	failed = _check(failed, "mash_room_blocked", main.rope_exit._input_blocked())
	ui._selection = before
	ui._rebuild_lists()
	await _frames(2)
	return failed


func _pool_cell(ui, uid: int) -> Control:
	for c in ui._pool_host.get_children():
		if c is Control and int(c.get_meta("uid", -1)) == uid:
			var card: Control = c.get_node_or_null("ItemCard")
			return card if card != null else c
	return null


func _click(ctl: Control) -> void:
	if ctl == null or not is_instance_valid(ctl) or not ctl.is_inside_tree():
		return
	var at: Vector2 = ctl.get_global_transform_with_canvas() * (ctl.size * 0.5)

	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv, true)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)


func _key(code: int) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Dead portal: only Climb is possible, so nothing expires or pays out, no bag.
func _dead_portal(main: Node) -> bool:
	var failed := false
	main._campaign.state = Shell.fresh_state()
	Shell.begin_run(main._campaign.state, 0, false, false)
	var worn := _make(main, 2)
	worn["carry_trips"] = 1
	main.hotbar = [worn]
	main.phase = "rest"
	main._reset_carry3_for_rest()
	failed = _check(failed, "dead_portal_no_expiry", main._carry_expiring.is_empty())
	failed = _check(failed, "dead_portal_purse_8", main._carry_purse == 8, str(main._carry_purse))
	main._refresh()
	await process_frame
	failed = _check(failed, "dead_portal_no_bag", main.rope_exit._carry_bag == null)
	return failed


func _make(main: Node, tier: int) -> Dictionary:
	for id in main.items_by_id.keys():
		var card: Dictionary = main.items_by_id[id]
		if int(card.get("tier", 0)) != tier or str(id) == "tithe_lantern":
			continue
		if bool(card.get("curse", false)) or str(card.get("status", "live")) != "live":
			continue
		if float(card.get("pool", 1)) < 0.0:
			continue
		var it: Dictionary = main._make_item(str(id))
		it["pack_tier"] = tier
		if main._item_is_curse(it):
			continue
		return it
	return {}


func _find(hand: Array, uid: int) -> Dictionary:
	for it in hand:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == uid:
			return it
	return {}


func _uids(hand: Array) -> Array:
	var out: Array = []
	for it in hand:
		if typeof(it) == TYPE_DICTIONARY:
			out.append(int(it.get("uid", -1)))
	out.sort()
	return out


func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


func _shot(label: String) -> void:
	if _shots == "" or DisplayServer.get_name() == "headless":
		return
	for i in 20:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_shots, label])
	print("SHOT ", label)


func _check(failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	return failed or not ok
