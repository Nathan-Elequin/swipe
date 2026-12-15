extends SceneTree
## Counts draw calls, objects and picture memory on the map, in the cabin and in a
## six-monster fight, and times loading every animation frame of those monsters.
## Not a test; prints numbers. Needs a real window (the headless renderer draws nothing).
## Run with the save redirected (see AGENTS.md):
##   godot --path . --rendering-driver opengl3 --resolution 1680x1040 --script res://tools/bench/draw_calls.gd
const LIB := preload("res://scripts/dev/every_card_lib.gd")

func _init() -> void:
	call_deferred("_run")

func _sample(tag: String) -> void:
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var dc: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var tex: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("PROBE %s draw_calls=%d objects=%d texture_mb=%.1f fps=%d" % [tag, dc, ob, float(tex) / 1048576.0, Engine.get_frames_per_second()])

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	var lib = LIB.new()
	await lib.boot(self)
	var main: Node = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	if main.playtest_intro:
		main.playtest_intro.close_intro()
	main._mark_playtest_intro_seen()
	main._close_playtest_teaser()
	main._playtest_middle()
	for i in 200:
		Engine.time_scale = 1.0
		await process_frame
	await _sample("map")
	main.campaign_map.hide_map()
	await _sample("cabin")
	## Time loading every frame of six monsters, cold.
	var ids := ["goblin", "skeleton", "ogre", "lich", "bandit", "dire_wolf"]
	var t0: int = Time.get_ticks_usec()
	var n := 0
	for id in ids:
		for pat in ["res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png", "res://assets/dungeon/anim/wheel/%s_wheel_idle_f%d.png", "res://assets/dungeon/anim/slash/%s_slash_f%d.png"]:
			for f in 8:
				var p: String = pat % [id, f]
				if ResourceLoader.exists(p):
					var t: Texture2D = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
					if t != null:
						n += 1
	var dt: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("PROBE load frames=%d total_ms=%.1f per_frame_ms=%.3f" % [n, dt, dt / maxf(1.0, float(n))])
	lib.stage(ids, "goblin", ["shield", "sai", "double_axe"])
	await lib.settle()
	Engine.time_scale = 1.0
	await _sample("fight")
	print("PROBE_DONE")
	quit(0)
