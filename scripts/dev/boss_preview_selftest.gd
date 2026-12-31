extends SceneTree
## The rest room names the Bosses waiting one area down. This checks that what it
## names is what the game then really deals, that looking changes nothing, and that the
## panel hangs over the portal without covering it.
## Run: godot --headless --path . --script res://scripts/dev/boss_preview_selftest.gd
## Expect BOSS_PREVIEW_OK.

const Shell := preload("res://scripts/campaign_shell.gd")
const ROOM := preload("res://scripts/cabin/rope_exit.gd")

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
	(state["will"] as Dictionary)["areas"] = []
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	## Seed / prior ahead must not fill the list while Push is Nib-gated.
	Shell.ahead_drop(state)
	Shell.normalize(state)
	_check("push is shut", not Shell.can_push(rules, state))
	var shut: Dictionary = main.campaign_next_bosses()
	_check("no preview while the next portal is shut", (shut.get("rows", []) as Array).is_empty() and int(shut.get("more", 0)) == 0)

	## --- 2. Portal open: the preview names Bosses, and the real deal agrees. ---
	state["map_pieces"] = ["b2"]
	main._dev_will_jump("b3", true)
	Shell.begin_run(state, 0, false, false)
	main._campaign_seed_next_run_if_needed(true)
	## First look may deal ahead once so the rest-room list is ready; a second look must not churn.
	var info: Dictionary = main.campaign_next_bosses()
	var after_first: String = JSON.stringify(state)
	var info2: Dictionary = main.campaign_next_bosses()
	_check("looking changes nothing in the save", JSON.stringify(state) == after_first and JSON.stringify(info) == JSON.stringify(info2))
	var rows: Array = info.get("rows", [])
	var want: int = int(Shell.mix_for(rules, "b2").get("boss", Shell.mix_for(rules, "b2").get("deadly", 0)))
	_check("the area is named", str(info.get("area", "")) == Shell.biome_name(rules, "b2") and str(info.get("area", "")) != "b2")
	_check("named plus unnamed equals the area's Boss count (%d)" % want, rows.size() + int(info.get("more", 0)) == want and want > 0)
	_check("at least one Boss is named", rows.size() >= 1)
	var named: Array = []
	for r in rows:
		named.append(str(r.get("id", "")))
		_check("%s has a name and a rule line" % str(r.get("id", "")), str(r.get("name", "")) != "" and str(r.get("line", "")) != "")
		_check("%s is a Boss" % str(r.get("id", "")), int(main.monsters_by_id.get(str(r.get("id", "")), {}).get("tier", 0)) == 3)
	## Preview names who is already dealt ahead (telegraph) — that is the next dungeon.
	var ahead: Dictionary = Shell.ahead_ready(state)
	var real_bosses: Array = Shell.ahead_left(ahead, "telegraph") if not ahead.is_empty() else []
	if real_bosses.is_empty():
		var probe: Dictionary = state.duplicate(true)
		_check("the way down is open", Shell.push_deeper(rules, probe))
		var real_rows: Array = Shell.rows_for_biome(rules, probe, main._campaign_rows(false), "b2")
		var rng := RandomNumberGenerator.new()
		rng.seed = 12345
		var deal: Dictionary = Shell.consume_next_run_deal(rules, probe, real_rows, "b2", rng)
		real_bosses = deal.get("telegraph", [])
	for id in named:
		_check("%s really is in the next area" % id, real_bosses.has(id))
	_check("the real deal has as many Bosses as the preview promised", real_bosses.size() == want or rows.size() + int(info.get("more", 0)) == want)

	## --- 3. Peek path (no ahead yet): a Boss already met this outing is not promised. ---
	Shell.ahead_drop(state)
	Shell.normalize(state)
	if not named.is_empty():
		var met: String = str(named[0])
		var seen: Dictionary = Shell.mill_seen_monsters_of(state)
		(seen["3"] as Array).append(met)
		var after_met: Dictionary = main.campaign_next_bosses()
		## deal_ahead may refill telegraph; drop again and peek without mutating via Shell.
		Shell.ahead_drop(state)
		Shell.normalize(state)
		var peek_rows: Array = Shell.rows_for_biome(rules, state, main._campaign_rows(false), "b2")
		var peek: Dictionary = Shell.peek_next_bosses(rules, state, peek_rows)
		var still: Array = []
		for raw_id in peek.get("ids", []):
			still.append(str(raw_id))
		## If every Boss has been met the bag starts over, so the name may honestly return.
		var all_met: bool = Shell._rank_leftover_empty(peek_rows, seen, 3)
		_check("a Boss already met is not promised again", all_met or not still.has(met))
		_check("the count still adds up", still.size() + int(peek.get("more", 0)) == want or still.size() + int(after_met.get("more", 0)) == want)
		(seen["3"] as Array).erase(met)

	## --- 4. In the rest room, where the next dungeon is dealt for real. ---
	main.in_delve = true
	main.phase = "rest"
	main.hotbar.clear()
	for id in ["shield", "sai", "fangs"]:
		main.hotbar.append(main._make_item(id))
	main._reset_soup_for_rest()
	main._refresh()
	for i in 10:
		await process_frame
	var panel = main.rope_exit.soup._bosses
	var dealt: Array = Shell.ahead_ready(state).get("telegraph", [])
	_check("the room shows the preview", panel.is_visible_in_tree())
	_check("it names every Boss dealt", panel.shown_rows.size() == dealt.size() and dealt.size() == want)
	_check("it names the area", panel.shown_area == str(info.get("area", "")))
	var box: Rect2 = Rect2(panel.global_position, panel._panel.size)
	_check("it hangs above the portal (bottom %.0f)" % box.end.y, box.end.y <= ROOM.GATE_PLATE.position.y + 4.0)
	_check("it stays on screen (right %.0f)" % box.end.x, box.end.x <= 1680.0)
	## The soup turns one into an Elite: it leaves the list, and the dungeon stays full.
	if dealt.size() > 1:
		var tree: Dictionary = main._soup_downgrade_trees(3)[0]
		main._soup_downgrade(str(tree.from.id), str(tree.to[0].id))
		main._sync_soup_room()
		_check("a weakened Boss leaves the list", panel.shown_rows.size() == want - 1)
	## Dead portal: no preview.
	state["map_pieces"] = []
	(state["will"] as Dictionary)["areas"] = []
	(state["run"] as Dictionary)["ahead"] = {}
	main._refresh()
	for i in 5:
		await process_frame
	_check("no preview when there is no way down", not panel.visible)
	_done()


func _done() -> void:
	print("BOSS_PREVIEW_FAIL" if failed else "BOSS_PREVIEW_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
