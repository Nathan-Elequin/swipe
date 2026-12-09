extends SceneTree
## Headless check that Nathan's playtest intro copy and script load.

func _init() -> void:
	var failed: PackedStringArray = PackedStringArray()
	var paths := PackedStringArray([
		"res://scripts/playtest_intro.gd",
		"res://scripts/playtest_hub.gd",
		"res://scripts/playtest_flag.gd",
		"res://scripts/player_copy.gd",
		"res://data/player-copy.json",
		"res://scenes/main.tscn",
	])
	for path in paths:
		if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
			failed.append("missing " + path)
	var copy: GDScript = load("res://scripts/player_copy.gd") as GDScript
	if copy == null:
		failed.append("player_copy.gd failed to load")
	else:
		copy.call("reload")
		var speaker: String = str(copy.call("text", "playtest.intro.speaker", ""))
		if speaker != "Nathan":
			failed.append("speaker=%s" % speaker)
		var beat: String = str(copy.call("text", "playtest.intro.01", ""))
		if beat.find("playtesting") < 0 and beat.find("Spinheritance") < 0 and beat.find("{game_title}") < 0:
			failed.append("intro.01 missing welcome text: " + beat.substr(0, 80))
	var intro_scr: GDScript = load("res://scripts/playtest_intro.gd") as GDScript
	if intro_scr == null:
		failed.append("playtest_intro.gd failed to load")
	else:
		var node: Node = intro_scr.new()
		root.add_child(node)
		if node.has_method("setup"):
			node.call("setup", null, null, null, null)
		if node.has_method("open_intro"):
			node.call("open_intro")
		if not bool(node.get("visible")):
			failed.append("intro not visible after open_intro")
		var beats: Variant = node.get("_beats")
		if typeof(beats) != TYPE_ARRAY or (beats as Array).size() < 16:
			failed.append("intro beats missing")
	if failed.is_empty():
		print("PLAYTEST_INTRO_SMOKE_OK")
		quit(0)
	else:
		for line in failed:
			print("FAIL: " + line)
		quit(1)