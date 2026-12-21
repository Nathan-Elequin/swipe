extends SceneTree
## Web budget for Grandpa's Map living walkers (cabin open path).
## Caps spawn to designed lanes, caches facing SpriteFrames, pauses when hidden.
## Idle-open web path: no fog/glow loop tweens, no bob `_process`, static walkers
## (no facing strip / patrol), cabin backdrop freeze API for main to call.
## Run: godot --headless --path . --script res://scripts/dev/held_map_web_budget_selftest.gd
## Expect: HELD_MAP_WEB_BUDGET_OK
## Does not boot main.gd. Does not preload scripts/dev from shipped game code.

const OK_MARK := "HELD_MAP_WEB_BUDGET_OK"
const FAIL_MARK := "HELD_MAP_WEB_BUDGET_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CAMPAIGN_MAP := preload("res://scripts/campaign_map.gd")
const HELD := preload("res://scripts/cabin/held_map.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = await _runtime_budget() or failed
	## Extra idle frames so Tween / AnimatedSprite teardown finishes before quit
	## (Godot 4.7 headless can abort on consolidating after HELD_MAP_WEB_BUDGET_OK).
	await process_frame
	await process_frame
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var held_src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "budget.helper", held_src.find("living_walker_budget") >= 0) or failed
	failed = _check(failed, "frames.cache", held_src.find("_facing_frames") >= 0) or failed
	failed = _check(failed, "pause.active", held_src.find("set_map_active") >= 0) or failed
	failed = _check(failed, "lane.cap", held_src.find("max_slots") >= 0) or failed
	failed = _check(failed, "no.get_image.badge", held_src.find("get_image()") < 0) or failed
	failed = _check(failed, "visibility.pause", held_src.find("NOTIFICATION_VISIBILITY_CHANGED") >= 0) or failed
	failed = _check(failed, "web_idle.flag", held_src.find("_web_idle") >= 0) or failed
	failed = _check(failed, "web_idle.opt", held_src.find("web_idle_budget") >= 0) or failed
	failed = _check(failed, "idle.loop.count", held_src.find("idle_loop_tween_count") >= 0) or failed
	failed = _check(failed, "idle.bob.count", held_src.find("living_bob_process_count") >= 0) or failed
	failed = _check(failed, "idle.body.count", held_src.find("living_body_playing_count") >= 0) or failed
	failed = _check(failed, "idle.patrol.count", held_src.find("living_patrol_running_count") >= 0) or failed
	failed = _check(failed, "cabin.freeze.api", cabin_src.find("set_map_backdrop_frozen") >= 0) or failed
	failed = _check(failed, "main.freeze.wire", main_src.find("_set_cabin_map_backdrop_frozen") >= 0) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("held_map_web_budget_selftest.gd") >= 0) or failed
	## Tip smoke must accept OK even when Godot aborts on shutdown (exit 134).
	failed = _check(failed, "tip_smoke.ok_token", smoke.find("HELD_MAP_WEB_BUDGET_OK") >= 0) or failed
	## Budget matches designed LANES (1+2+2+2+3).
	failed = _check(failed, "budget.value", HELD.living_walker_budget() == 10) or failed
	return failed


func _runtime_budget() -> bool:
	var failed := false
	HELD.clear_facing_cache_for_tests()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var map: Control = CAMPAIGN_MAP.new()
	root.add_child(map)
	map.setup()

	## Locked biomes: desktop fog/glow loops must run; web idle must kill them.
	var locked_state: Dictionary = SHELL.fresh_state()
	map.show_map(rules, locked_state, {}, {})
	await process_frame
	await process_frame
	var held: Control = map.held_map()
	failed = _check(failed, "desktop.web_idle.off", not bool(held.call("web_idle_budget_on"))) or failed
	var desktop_loops: int = int(held.call("idle_loop_tween_count"))
	failed = _check(failed, "desktop.fog.loops", desktop_loops >= 4) or failed

	map.show_map(rules, locked_state, {}, {"web_idle_budget": true})
	await process_frame
	await process_frame
	held = map.held_map()
	failed = _check(failed, "fog.web.idle.on", bool(held.call("web_idle_budget_on"))) or failed
	failed = _check(failed, "fog.web.loops.zero", int(held.call("idle_loop_tween_count")) == 0) or failed

	var state: Dictionary = SHELL.fresh_state()
	## Unlock every biome so all lane slots can spawn (portal stamps next piece;
	## b5 also startable once Cinder cabinet is at quota).
	for pool in ["b1", "b2", "b3", "b4"]:
		_fill_pool(rules, state, pool, 5)
		SHELL.open_portal(rules, state, pool)

	## Intentionally bloated telegraph lists — spawn must still cap to LANES.
	_seed_telegraphs(state, {
		"b1": ["goblin", "goblin", "goblin", "goblin"],
		"b2": ["bandit", "dragon", "ogre", "hydra", "hornet"],
		"b3": ["lich", "phantom", "shark", "golem"],
		"b4": ["juggernaut", "ogre", "glass_asp", "extra_x"],
		"b5": ["almighty_worm", "cowardly_king", "bodyguard", "spare1", "spare2"],
	})

	map.show_map(rules, state, _stub_monsters(), {})
	await process_frame
	await process_frame

	held = map.held_map()
	failed = _check(failed, "held.present", held != null and held.visible) or failed
	var count: int = int(held.call("living_monster_count"))
	var budget: int = HELD.living_walker_budget()
	failed = _check(failed, "count.le.budget", count <= budget) or failed
	failed = _check(failed, "count.eq.lanes", count == budget) or failed
	failed = _check(failed, "b1.capped", _monster_named(held, "goblin") == 1) or failed
	failed = _check(failed, "b2.capped", _monster_named(held, "bandit") + _monster_named(held, "dragon") == 2) or failed
	## Desktop walkers animate + patrol (unaffected by web idle cuts).
	failed = _check(failed, "desktop.body.playing", int(held.call("living_body_playing_count")) > 0) or failed
	failed = _check(failed, "desktop.patrol.running", int(held.call("living_patrol_running_count")) > 0) or failed

	## Facing frames cached: second present must reuse SpriteFrames instance.
	var first_frames: SpriteFrames = _first_body_frames(held, "goblin")
	failed = _check(failed, "frames.first", first_frames != null) or failed
	map.show_map(rules, state, _stub_monsters(), {})
	await process_frame
	var second_frames: SpriteFrames = _first_body_frames(held, "goblin")
	failed = _check(failed, "frames.cached.reuse", first_frames != null and first_frames == second_frames) or failed
	failed = _check(failed, "frames.helper.same", HELD.facing_frames_same("goblin", first_frames)) or failed

	## Web idle on unlocked map: static figures, zero per-frame walker work.
	map.show_map(rules, state, _stub_monsters(), {"web_idle_budget": true})
	await process_frame
	await process_frame
	held = map.held_map()
	failed = _check(failed, "web.idle.on", bool(held.call("web_idle_budget_on"))) or failed
	failed = _check(failed, "web.loops.zero", int(held.call("idle_loop_tween_count")) == 0) or failed
	failed = _check(failed, "web.bob.zero", int(held.call("living_bob_process_count")) == 0) or failed
	failed = _check(failed, "web.body.zero", int(held.call("living_body_playing_count")) == 0) or failed
	failed = _check(failed, "web.patrol.zero", int(held.call("living_patrol_running_count")) == 0) or failed
	failed = _check(failed, "web.count.still.lanes", int(held.call("living_monster_count")) == budget) or failed

	## Cabin freeze is source-locked above (home_cabin + main wire). Do not
	## instantiate home_cabin here — it pulls the full room tree.

	## Hide pauses walkers (no idle/_process/patrol while off-screen).
	map.hide_map()
	await process_frame
	failed = _check(failed, "hidden.held", held != null and not held.visible) or failed
	## hide_map only sets visible=false; children remain until next present.
	failed = _check(failed, "hidden.paused", bool(held.call("living_monsters_paused"))) or failed

	## Detach before quit — looping patrol tweens + shared SpriteFrames under
	## SceneTree.quit abort some CI hosts after the OK mark (exit 134).
	if held != null and held.has_method("_set_living_active"):
		held.call("_set_living_active", false)
	if held != null and held.has_method("_clear_monsters"):
		held.call("_clear_monsters")
	if is_instance_valid(map):
		root.remove_child(map)
		map.free()
		map = null
	await process_frame
	await process_frame
	HELD.clear_facing_cache_for_tests()
	return failed


func _fill_pool(rules: Dictionary, state: Dictionary, pool: String, n: int) -> void:
	var ids: Array = []
	var pools: Dictionary = {}
	for i in n:
		var id := "%s_%d" % [pool, i]
		ids.append(id)
		pools[id] = pool
	SHELL.bank(rules, state, ids, pools)


func _seed_telegraphs(state: Dictionary, by_pool: Dictionary) -> void:
	var deals: Dictionary = {}
	for pool in by_pool.keys():
		deals[str(pool)] = {"ids": [], "telegraph": (by_pool[pool] as Array).duplicate()}
	state["next_run"] = {"seed": 1, "deals": deals}


func _stub_monsters() -> Dictionary:
	var ids := [
		"goblin", "bandit", "dragon", "ogre", "hydra", "hornet", "lich", "phantom",
		"shark", "golem", "juggernaut", "glass_asp", "extra_x",
		"almighty_worm", "cowardly_king", "bodyguard", "spare1", "spare2",
	]
	var out := {}
	for id in ids:
		out[id] = {"name": id.capitalize(), "hp": {"base": 2}, "atk": {"base": 1}, "ability": "---"}
	return out


func _monster_named(held: Control, monster_id: String) -> int:
	var host: Node = held.get_node_or_null("Sheet/Monsters")
	if host == null:
		return 0
	var n := 0
	var want := "MapMonster_%s" % monster_id
	for child in host.get_children():
		if child.name == want:
			n += 1
	return n


func _first_body_frames(held: Control, monster_id: String) -> SpriteFrames:
	var host: Node = held.get_node_or_null("Sheet/Monsters")
	if host == null:
		return null
	var want := "MapMonster_%s" % monster_id
	for child in host.get_children():
		if child.name != want:
			continue
		var body: AnimatedSprite2D = child.get_node_or_null("Body") as AnimatedSprite2D
		if body != null:
			return body.sprite_frames
	return null


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
