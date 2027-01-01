extends SceneTree
## Biome splash chrome title uses map stamp wax colors (BiomeColors.WAX).
## Run: godot --headless --path . --script res://scripts/dev/biome_hud_title_color_selftest.gd
## Expect: BIOME_HUD_TITLE_COLOR_OK


const OK_MARK := "BIOME_HUD_TITLE_COLOR_OK"
const FAIL_MARK := "BIOME_HUD_TITLE_COLOR_FAIL"
const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")
const COPY := preload("res://scripts/player_copy.gd")

const BIOMES := [
	{"id": "b1", "name": "Verdant Hollow"},
	{"id": "b2", "name": "Crystal Cavern"},
	{"id": "b3", "name": "Ashen Crypt"},
	{"id": "b4", "name": "Cinder Forge"},
	{"id": "b5", "name": "Shadow Abyss"},
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	var failed := false
	failed = _source_locks() or failed
	failed = await _chrome_matches_wax() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var splash := FileAccess.get_file_as_string("res://scripts/ui/biome_splash.gd")
	var colors := FileAccess.get_file_as_string("res://scripts/ui/biome_colors.gd")
	var held := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "colors.script", colors.find('Color("7fa9c4")') >= 0) or failed
	failed = _check(failed, "colors.of_id", colors.find("func of_id") >= 0) or failed
	failed = _check(failed, "held.uses_biome_colors", held.find("biome_colors.gd") >= 0 and held.find("WAX") >= 0) or failed
	failed = _check(failed, "splash.uses_biome_colors", splash.find("BIOME_COLORS") >= 0) or failed
	failed = _check(failed, "splash.apply_title_tint", splash.find("BIOME_COLORS.of_id") >= 0) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("biome_hud_title_color_selftest.gd") >= 0) or failed
	## No scripts/dev preload from shipped scripts.
	failed = _check(failed, "no.dev.preload.splash", splash.find('preload("res://scripts/dev/') < 0) or failed
	failed = _check(failed, "no.dev.preload.colors", colors.find('preload("res://scripts/dev/') < 0) or failed
	## Exact wax hexes locked to the map stamp table (Crystal = icy #7fa9c4).
	var expect := {
		"b1": Color("5f8f3c"),
		"b2": Color("7fa9c4"),
		"b3": Color("7a463c"),
		"b4": Color("d06828"),
		"b5": Color("3c3488"),
	}
	for id in expect.keys():
		failed = _check(
			failed,
			"wax.%s" % id,
			BIOME_COLORS.of_id(str(id)).is_equal_approx(expect[id] as Color)
		) or failed
	return failed


func _chrome_matches_wax() -> bool:
	var failed := false
	var BiomeSplash = load("res://scripts/ui/biome_splash.gd")
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	for b in BIOMES:
		var id: String = str(b["id"])
		var bname: String = str(b["name"])
		var splash = BiomeSplash.new()
		host.add_child(splash)
		await splash.play_in(id, {"biome_name": bname, "dungeon_index": 2, "delves": 0})
		await process_frame
		## Parchment corner plate (2026-12-21+): biome title + dungeon/delves use dark ink.
		## Wax biome colors still tint other splash art; chrome labels stay readable brown.
		var plated: bool = ResourceLoader.exists("res://assets/dungeon/home/ui/tooltip_parchment_9.png")
		var title_ink: Color = Color("2a1810") if plated else BIOME_COLORS.of_id(id)
		var line_ink: Color = Color("3a2414") if plated else Color("EFE0B6")
		var got: Color = Color.WHITE
		if splash._chrome_biome != null:
			got = splash._chrome_biome.get_theme_color("font_color")
		failed = _check(failed, "%s.title_color" % id, got.is_equal_approx(title_ink)) or failed
		failed = _check(
			failed,
			"%s.outline" % id,
			splash._chrome_biome != null
			and splash._chrome_biome.get_theme_constant("outline_size") >= 2
		) or failed
		if splash._chrome_dungeon != null:
			var dun: Color = splash._chrome_dungeon.get_theme_color("font_color")
			failed = _check(failed, "%s.dungeon_ink" % id, dun.is_equal_approx(line_ink)) or failed
		splash.queue_free()
		await process_frame
	host.queue_free()
	await process_frame
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
