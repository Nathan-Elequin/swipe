extends SceneTree
## What is holding the picture memory right after the game starts? Walks every node,
## collects each distinct picture it can reach, and lists the biggest by size in memory
## (width x height x 4) and the totals by folder.
## Not a test; prints numbers. Needs a real window (the headless renderer loads nothing).
## Run with the save redirected (see AGENTS.md):
##   godot --path . --rendering-driver opengl3 --resolution 1680x1040 --script res://tools/bench/picture_memory.gd
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var seen: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _note(t: Variant, who: String) -> void:
	if t == null or not (t is Texture2D):
		return
	var tex: Texture2D = t
	if tex is AtlasTexture:
		_note((tex as AtlasTexture).atlas, who)
		return
	var rid: int = tex.get_rid().get_id()
	if seen.has(rid):
		seen[rid]["n"] += 1
		return
	var w: int = tex.get_width()
	var h: int = tex.get_height()
	seen[rid] = {"bytes": w * h * 4, "w": w, "h": h, "path": tex.resource_path, "who": who, "n": 1}

func _walk(n: Node) -> void:
	for prop in ["texture", "texture_normal", "texture_hover", "texture_pressed", "texture_under", "texture_progress", "icon"]:
		if prop in n:
			_note(n.get(prop), n.name)
	if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames != null:
		var sf: SpriteFrames = (n as AnimatedSprite2D).sprite_frames
		for a in sf.get_animation_names():
			for i in sf.get_frame_count(a):
				_note(sf.get_frame_texture(a, i), n.name)
	for c in n.get_children():
		_walk(c)

func _report(tag: String) -> void:
	seen = {}
	_walk(root)
	var rows: Array = seen.values()
	rows.sort_custom(func(a, b): return int(a["bytes"]) > int(b["bytes"]))
	var total := 0
	for r in rows:
		total += int(r["bytes"])
	var used: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("TEX %s reachable_from_nodes=%d textures %.1f MB ; renderer says %.1f MB" % [tag, rows.size(), float(total) / 1048576.0, float(used) / 1048576.0])
	for i in mini(22, rows.size()):
		var r: Dictionary = rows[i]
		print("TEX   %6.1f MB  %dx%d  x%d  %s  [%s]" % [float(r["bytes"]) / 1048576.0, r["w"], r["h"], r["n"], str(r["path"]).trim_prefix("res://"), r["who"]])
	## By folder.
	var by: Dictionary = {}
	for r in rows:
		var p: String = str(r["path"]).trim_prefix("res://")
		var parts: PackedStringArray = p.split("/")
		var key: String = "/".join(parts.slice(0, mini(4, parts.size() - 1))) if p != "" else "(made in code)"
		by[key] = int(by.get(key, 0)) + int(r["bytes"])
	var keys: Array = by.keys()
	keys.sort_custom(func(a, b): return int(by[a]) > int(by[b]))
	for i in mini(14, keys.size()):
		print("TEXDIR %6.1f MB  %s" % [float(by[keys[i]]) / 1048576.0, keys[i]])

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	var used0: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("TEX before_boot renderer says %.1f MB" % (float(used0) / 1048576.0))
	var lib = LIB.new()
	await lib.boot(self)
	var main: Node = lib.main
	Engine.time_scale = 1.0
	for i in 60:
		await process_frame
	_report("after_boot")
	print("TEX_DONE")
	quit(0)
