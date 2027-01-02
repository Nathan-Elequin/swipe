extends SceneTree
## Render Fairweather + Powder Keg hover plates with the tip Ability text.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1680x1040 \
##   --script res://scripts/dev/fairweather_keg_hover_shots.gd -- /path/out

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main
var dir := "build/fairweather-keg-hover"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and str(args[0]).strip_edges() != "":
		dir = str(args[0]).strip_edges()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir)
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIRWEATHER_KEG_HOVER_SHOTS_FAIL boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	await _shot_card("fairweather", "01_fairweather_hover.png")
	await _shot_card("powder_keg", "02_powder_keg_hover.png")
	print("FAIRWEATHER_KEG_HOVER_SHOTS_OK ", dir)
	OS.kill(OS.get_process_id())
	quit(0)


func _shot_card(card_id: String, filename: String) -> void:
	if not lib.stage(
		[card_id, "golem", "wizard", "golem", "wizard", "golem"],
		card_id,
		["shield"]
	):
		print("FAIRWEATHER_KEG_HOVER_SHOTS_FAIL stage ", card_id)
		return
	main.in_delve = true
	main.hp = 5
	main.blk = 10
	main._refresh()
	await _wait(12)
	var face: int = main.facing_index
	if main.has_method("_fill_inspect_from_slice"):
		main._fill_inspect_from_slice(face)
	await _wait(20)
	var ability: String = str(main.monsters_by_id.get(card_id, {}).get("ability", ""))
	print("ability ", card_id, " = ", ability)
	if main.fly_tip != null:
		print("fly_tip visible=", main.fly_tip.visible, " text=", _tip_text())
	await _capture(filename)


func _tip_text() -> String:
	if main.fly_tip == null:
		return ""
	var bits: PackedStringArray = []
	for n in main.fly_tip.find_children("*", "RichTextLabel", true, false):
		var rtl := n as RichTextLabel
		if rtl != null:
			var t: String = rtl.get_parsed_text().strip_edges()
			if t != "":
				bits.append(t)
	for n2 in main.fly_tip.find_children("*", "Label", true, false):
		var lab := n2 as Label
		if lab != null:
			var t2: String = lab.text.strip_edges()
			if t2 != "":
				bits.append(t2)
	return " | ".join(bits)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var vp := get_root().get_viewport()
	if vp == null:
		print("FAIRWEATHER_KEG_HOVER_SHOTS_FAIL no viewport")
		return
	var img: Image = vp.get_texture().get_image()
	if img == null:
		print("FAIRWEATHER_KEG_HOVER_SHOTS_FAIL no image")
		return
	var path: String = dir.rstrip("/") + "/" + filename
	var err: int = img.save_png(path)
	print("saved ", path, " err=", err, " size=", img.get_width(), "x", img.get_height())
