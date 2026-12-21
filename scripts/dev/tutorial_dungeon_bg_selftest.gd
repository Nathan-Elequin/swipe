extends SceneTree
## Headless checks for tutorial ambush dungeon plate.
## Run: godot --headless --path . -s res://scripts/dev/tutorial_dungeon_bg_selftest.gd
## Does not boot main.tscn. No player-facing copy. No layout / wheel changes.


func _init() -> void:
	var failed := false
	var Hall = load("res://scripts/dungeon_bg.gd")
	var Ambient = load("res://scripts/fx/biome_ambient.gd")
	var root_n := Node.new()
	root.add_child(root_n)

	var art := _StubArt.new()
	var hall = Hall.new()
	root_n.add_child(hall)
	hall.setup(art)
	hall.size = Vector2(1680, 1040)

	var tut_path := "res://assets/ui/biome_full/bg_wheel_tutorial.png"
	failed = _check(failed, "tutorial png exists", ResourceLoader.exists(tut_path)) or failed
	var tut_tex: Texture2D = load(tut_path) as Texture2D
	failed = _check(failed, "tutorial png loads Texture2D", tut_tex != null) or failed
	if tut_tex != null:
		failed = _check(failed, "tutorial size 1680x1040",
			tut_tex.get_width() == 1680 and tut_tex.get_height() == 1040) or failed

	hall.set_biome("tutorial")
	var rect: TextureRect = hall.get_node_or_null("BiomeTint") as TextureRect
	failed = _check(failed, "BiomeTint present", rect != null) or failed
	failed = _check(failed, "tutorial plate visible", rect != null and rect.visible) or failed
	failed = _check(failed, "tutorial plate texture set",
		rect != null and rect.texture != null) or failed
	failed = _check(failed, "tutorial plate is full-art MIX",
		hall.get("_biome_full") == true) or failed
	if rect != null and rect.material is CanvasItemMaterial:
		var mat: CanvasItemMaterial = rect.material as CanvasItemMaterial
		failed = _check(failed, "tutorial MIX blend",
			mat.blend_mode == CanvasItemMaterial.BLEND_MODE_MIX) or failed
		failed = _check(failed, "tutorial alpha ~1",
			is_equal_approx(rect.modulate.a, 1.0)) or failed

	## Ambient must not invent FX for the fake "tutorial" id.
	var amb = Ambient.new()
	root_n.add_child(amb)
	amb.setup(Vector2(1680, 1040))
	amb.set_enabled(true)
	amb.set_biome("tutorial")
	failed = _check(failed, "ambient builds no FX for tutorial", amb.layer_count() == 0) or failed
	failed = _check(failed, "ambient no shaft for tutorial", not amb.shaft_present()) or failed

	## Switching back to a real biome / empty clears the ambush plate.
	hall.set_biome("b1")
	failed = _check(failed, "b1 plate after tutorial",
		rect != null and rect.visible and rect.texture != null) or failed
	failed = _check(failed, "b1 not tutorial tex",
		rect != null and rect.texture != tut_tex) or failed
	hall.set_biome("")
	failed = _check(failed, "empty clears plate",
		rect != null and not rect.visible) or failed
	failed = _check(failed, "empty biome id", str(hall.get("_biome_id")) == "") or failed

	## main.gd wiring: sync prefers tutorial while in_tutorial.
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main gates sync on in_tutorial",
		main_src.find('dungeon_bg.set_biome("tutorial")') >= 0) or failed
	failed = _check(failed, "main syncs plate at tutorial start",
		main_src.find("Ambush night-hill plate behind the wheel") >= 0) or failed

	if failed:
		print("FAIL: tutorial dungeon bg selftest")
		quit(1)
	else:
		print("PASS: tutorial dungeon bg selftest")
		quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("  ok  %s" % label)
		return failed
	print("  FAIL %s" % label)
	return true


class _StubArt:
	var ready_ok: bool = true
	var vfx: Dictionary = {}

	func tile(_name: String) -> Texture2D:
		return null
