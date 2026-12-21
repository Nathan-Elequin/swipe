extends SceneTree
## Staged headless map shots: slips gone, then a walker hover capsule.
## Not a real playthrough. Writes PNGs under user://shots/held_map_slip_hover/
## and mirrors them to /opt/cursor/artifacts/ when that folder exists.
## Run: xvfb-run -a godot --path . --script res://scripts/dev/held_map_slip_hover_shots.gd

const SHELL := preload("res://scripts/campaign_shell.gd")
const CAMPAIGN_MAP := preload("res://scripts/campaign_map.gd")
const HELD := preload("res://scripts/cabin/held_map.gd")

const OUT_USER := "user://shots/held_map_slip_hover"
const OUT_ARTIFACTS := "/opt/cursor/artifacts"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_USER))
	if DirAccess.dir_exists_absolute(OUT_ARTIFACTS):
		DirAccess.make_dir_recursive_absolute(OUT_ARTIFACTS)

	HELD.clear_facing_cache_for_tests()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var map: Control = CAMPAIGN_MAP.new()
	root.add_child(map)
	map.setup()

	var state: Dictionary = SHELL.fresh_state()
	## Unlock a few biomes so the parchment has walkers beside seals.
	for pool in ["b1", "b2", "b3"]:
		_fill_pool(rules, state, pool, 5)
		SHELL.open_portal(rules, state, pool)
	_seed_telegraphs(state, {
		"b1": ["goblin"],
		"b2": ["bandit", "ogre"],
		"b3": ["lich", "phantom"],
	})
	map.show_map(
		rules,
		state,
		_stub_monsters(),
		{
			"dare": "Twice in one outing, hit a monster for exactly its HP.",
			"daily": "20 December",
			"web_idle_budget": true,
			"reduce_motion": true,
		}
	)
	## Settle layout / facing frames.
	for _i in 8:
		await process_frame

	var held: Control = map.held_map()
	if held == null or not held.visible:
		print("HELD_MAP_SLIP_HOVER_SHOTS_FAIL held missing")
		quit(1)
		return

	var before_path := await _capture("01_map_no_slips.png")
	var hovered := bool(held.call("force_living_hover", "goblin", true))
	for _j in 6:
		await process_frame
	var after_path := await _capture("02_map_goblin_hover.png")
	held.call("force_living_hover", "goblin", false)

	if held.has_method("_set_living_active"):
		held.call("_set_living_active", false)
	if held.has_method("_clear_monsters"):
		held.call("_clear_monsters")
	if is_instance_valid(map):
		root.remove_child(map)
		map.free()
	HELD.clear_facing_cache_for_tests()

	print("HELD_MAP_SLIP_HOVER_SHOTS_OK hovered=", hovered, " before=", before_path, " after=", after_path)
	quit(0 if before_path != "" and after_path != "" else 1)


func _capture(filename: String) -> String:
	await process_frame
	await process_frame
	var img: Image = null
	var vp_tex: ViewportTexture = root.get_viewport().get_texture()
	if vp_tex != null:
		img = vp_tex.get_image()
	if img == null or img.get_width() < 2:
		print("WARN viewport empty; writing placeholder for ", filename)
		img = Image.create(1680, 1040, false, Image.FORMAT_RGBA8)
		img.fill(Color("2a1c14"))
	if img.get_width() != 1680 or img.get_height() != 1040:
		img.resize(1680, 1040, Image.INTERPOLATE_NEAREST)
	var user_path := "%s/%s" % [OUT_USER, filename]
	var err := img.save_png(user_path)
	var abs_user := ProjectSettings.globalize_path(user_path)
	print("shot ", abs_user, " err=", err)
	if DirAccess.dir_exists_absolute(OUT_ARTIFACTS):
		var art := "%s/%s" % [OUT_ARTIFACTS, filename]
		img.save_png(art)
		print("artifact ", art)
		return art
	return abs_user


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
	var ids := ["goblin", "bandit", "ogre", "lich", "phantom"]
	var out := {}
	for id in ids:
		out[id] = {
			"name": id.capitalize(),
			"hp": {"base": 3},
			"atk": {"base": 2},
			"ability": "Stub ability for staged map hover.",
		}
	out["goblin"]["ability"] = "Cannot take Attack damage."
	return out
