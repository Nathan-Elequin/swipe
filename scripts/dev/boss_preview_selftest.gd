extends SceneTree
## The packing screen names the Bosses waiting one area down. This checks that what it
## names is what the game then really deals, that looking changes nothing, and that the
## panel sits beside the backpack without covering it.
## Run: godot --headless --path . --script res://scripts/dev/boss_preview_selftest.gd
## Expect BOSS_PREVIEW_OK.

const Shell := preload("res://scripts/campaign_shell.gd")
const PACK := preload("res://scripts/cabin/carry3_ui.gd")

var failed := false


func _init() -> void:
	_boot.call_deferred()


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main == null:
		_done()
		return
	for i in 30:
		await process_frame
	paused = false
	var rules: Dictionary = main._campaign.rules
	var state: Dictionary = main._campaign.state

	## --- 1. Nothing to preview when the way down is shut. ---
	state["map_pieces"] = []
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main._campaign_seed_next_run_if_needed(true)
	var shut: Dictionary = main.campaign_next_bosses()
	_check("no preview while the next portal is shut", (shut.get("rows", []) as Array).is_empty() and int(shut.get("more", 0)) == 0)

	## --- 2. Portal open: the preview names Bosses, and the real deal agrees. ---
	state["map_pieces"] = ["b2"]
	Shell.begin_run(state, 0, false, false)
	main._campaign_seed_next_run_if_needed(true)
	var before: String = JSON.stringify(state)
	var info: Dictionary = main.campaign_next_bosses()
	_check("looking changes nothing in the save", JSON.stringify(state) == before)
	var rows: Array = info.get("rows", [])
	var want: int = int(Shell.mix_for(rules, "b2").get("deadly", 0))
	_check("the area is named", str(info.get("area", "")) == Shell.biome_name(rules, "b2") and str(info.get("area", "")) != "b2")
	_check("named plus unnamed equals the area's Boss count (%d)" % want, rows.size() + int(info.get("more", 0)) == want and want > 0)
	_check("at least one Boss is named", rows.size() >= 1)
	var named: Array = []
	for r in rows:
		named.append(str(r.get("id", "")))
		_check("%s has a name and a rule line" % str(r.get("id", "")), str(r.get("name", "")) != "" and str(r.get("line", "")) != "")
		_check("%s is a Boss" % str(r.get("id", "")), int(main.monsters_by_id.get(str(r.get("id", "")), {}).get("tier", 0)) == 3)
	## Now do what the game does on the way down and compare.
	var probe: Dictionary = state.duplicate(true)
	_check("the way down is open", Shell.push_deeper(rules, probe))
	var real_rows: Array = Shell.rows_for_biome(rules, probe, main._campaign_rows(false), "b2")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var deal: Dictionary = Shell.consume_next_run_deal(rules, probe, real_rows, "b2", rng)
	var real_bosses: Array = deal.get("telegraph", [])
	for id in named:
		_check("%s really is in the next area" % id, real_bosses.has(id))
	_check("the real deal has as many Bosses as the preview promised", real_bosses.size() == want)

	## --- 3. A Boss already met this outing is not promised. ---
	if not named.is_empty():
		var met: String = str(named[0])
		var seen: Dictionary = Shell.mill_seen_monsters_of(state)
		(seen["3"] as Array).append(met)
		var after_met: Dictionary = main.campaign_next_bosses()
		var still: Array = []
		for r in after_met.get("rows", []):
			still.append(str(r.get("id", "")))
		## If every Boss has been met the bag starts over, so the name may honestly return.
		var all_met: bool = Shell._rank_leftover_empty(Shell.rows_for_biome(rules, state, main._campaign_rows(false), "b2"), seen, 3)
		_check("a Boss already met is not promised again", all_met or not still.has(met))
		_check("the count still adds up", still.size() + int(after_met.get("more", 0)) == want)
		(seen["3"] as Array).erase(met)

	## --- 4. On the packing screen. ---
	main.in_delve = true
	main.phase = "rest"
	main.hotbar.clear()
	for id in ["shield", "sai", "fangs"]:
		main.hotbar.append(main._make_item(id))
	main._reset_carry3_for_rest()
	main._refresh()
	for i in 10:
		await process_frame
	main._on_carry3_bag_pressed()
	for i in 20:
		await process_frame
	var ui = main.carry3_ui
	var panel = ui._bosses
	_check("the packing screen shows the preview", panel != null and panel.visible and panel.is_visible_in_tree())
	if panel != null:
		_check("it names the same Bosses", panel.shown_rows.size() == rows.size() and panel.shown_area == str(info.get("area", "")))
		var box: Rect2 = Rect2(panel.global_position, panel._panel.size)
		_check("it sits right of the backpack (x %.0f)" % box.position.x, box.position.x >= PACK.PANEL.end.x)
		_check("it stays on screen (right %.0f, bottom %.0f)" % [box.end.x, box.end.y], box.end.x <= 1680.0 and box.end.y <= 1040.0)
	await ui.close_overlay()
	for i in 10:
		await process_frame
	_check("it leaves with the packing screen", panel == null or not panel.visible)
	## Dead portal: packing screen opens without it.
	state["map_pieces"] = []
	main._on_carry3_bag_pressed()
	for i in 20:
		await process_frame
	_check("no preview on the packing screen when there is no way down", ui._bosses == null or not ui._bosses.visible)
	_done()


func _done() -> void:
	print("BOSS_PREVIEW_FAIL" if failed else "BOSS_PREVIEW_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
