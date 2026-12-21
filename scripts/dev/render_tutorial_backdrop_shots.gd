extends SceneTree
## Staged headless renders of dungeon_bg plates (NOT a real playthrough).
## Writes:
##   design/audit-shots/cursor/staged-tutorial-ambush-bg.png
##   design/audit-shots/cursor/staged-campaign-b1-bg.png
## Run:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/render_tutorial_backdrop_shots.gd

const OUT_DIR := "design/audit-shots/cursor"
const W := 1680
const H := 1040


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://") + OUT_DIR)
	var ok_a: bool = await _shot("tutorial", "%s/staged-tutorial-ambush-bg.png" % OUT_DIR)
	var ok_b: bool = await _shot("b1", "%s/staged-campaign-b1-bg.png" % OUT_DIR)
	if ok_a and ok_b:
		print("STAGED_TUTORIAL_BG_OK")
		quit(0)
	else:
		print("STAGED_TUTORIAL_BG_FAIL")
		quit(1)


func _shot(biome_id: String, rel: String) -> bool:
	var Hall = load("res://scripts/dungeon_bg.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	vp.handle_input_locally = false
	root.add_child(vp)

	var host := Control.new()
	host.size = Vector2(W, H)
	host.custom_minimum_size = host.size
	vp.add_child(host)

	var art := _StubArt.new()
	var hall = Hall.new()
	host.add_child(hall)
	hall.setup(art)
	hall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hall.size = Vector2(W, H)
	hall.set_biome(biome_id)

	## Caption so the PNG is obviously a staged plate, not F5.
	var cap := Label.new()
	cap.text = "STAGED RENDER — dungeon_bg.set_biome(\"%s\") — not a playthrough" % biome_id
	cap.position = Vector2(24, 24)
	cap.size = Vector2(1600, 36)
	cap.add_theme_font_size_override("font_size", 22)
	cap.add_theme_color_override("font_color", Color(1, 0.92, 0.55, 1))
	cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	cap.add_theme_constant_override("outline_size", 4)
	host.add_child(cap)

	for _f in range(8):
		await process_frame

	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("no viewport texture for %s" % biome_id)
		vp.queue_free()
		return false
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("empty image for %s" % biome_id)
		vp.queue_free()
		return false
	var abs_path: String = ProjectSettings.globalize_path("res://") + rel
	var err: Error = img.save_png(abs_path)
	vp.queue_free()
	if err != OK:
		push_error("save failed %s -> %s" % [err, abs_path])
		return false
	print("STAGED_SHOT_OK -> %s (%sx%s)" % [rel, img.get_width(), img.get_height()])
	return true


class _StubArt:
	var ready_ok: bool = true
	var vfx: Dictionary = {}

	func tile(_name: String) -> Texture2D:
		return null
