extends SceneTree
## Real rendered proof: postcard Bosses beaten portraits match wheel portraits
## for Phoenix Egg, Slime Boss, Vampire, Spider Queen, Dragon; also the share picture.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy \
##     -s res://scripts/dev/postcard_portrait_match_shots.gd

const ART := preload("res://scripts/dungeon_art.gd")
const CARD := preload("res://scripts/ui/postcard_card.gd")
const PIC := preload("res://scripts/ui/postcard_picture.gd")

const VIEW := Vector2i(1680, 1040)
const OUT_REPO := "res://design/audit-shots/cursor/postcard-portrait-match"
const OUT_ART := "/opt/cursor/artifacts/postcard-portrait-match"

const BOSSES := [
	{"id": "phoenix_egg", "name": "Phoenix Egg"},
	{"id": "slime_boss", "name": "Slime Boss"},
	{"id": "vampire", "name": "Vampire"},
	{"id": "spider_queen", "name": "Spider Queen"},
	{"id": "dragon", "name": "Dragon"},
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEW)
	await process_frame
	if DisplayServer.get_name() == "headless":
		push_error("need xvfb + opengl3 (not --headless)")
		print("POSTCARD_PORTRAIT_SHOTS_FAIL headless")
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)

	var art = ART.new()
	art.setup()
	var failed := false

	## --- Side-by-side: postcard face vs wheel portrait for each boss ---
	var compare := Control.new()
	compare.name = "CompareRoot"
	compare.size = Vector2(VIEW)
	root.add_child(compare)
	var bg := ColorRect.new()
	bg.color = Color("1a1410")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	compare.add_child(bg)
	var title := Label.new()
	title.text = "Postcard Bosses beaten  |  Wheel portrait  (must match)"
	title.position = Vector2(40, 24)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("ffd84a"))
	compare.add_child(title)

	var x0 := 48
	var cell_w := 300
	for i in BOSSES.size():
		var id: String = str(BOSSES[i]["id"])
		var nm: String = str(BOSSES[i]["name"])
		var face: Texture2D = ART.monster_face(id)
		var wheel: Texture2D = art.monster_portrait_tex(id)
		if face == null or wheel == null:
			print("FAIL missing tex ", id)
			failed = true
			continue
		if not _same_pixels(face, wheel):
			print("FAIL pixel mismatch ", id)
			failed = true
		var col_x: int = x0 + i * cell_w
		_tex_plate(compare, face, Vector2(col_x, 100), nm + " postcard")
		_tex_plate(compare, wheel, Vector2(col_x, 420), nm + " wheel")
		## Old MONSTER_PNG still for contrast (labeled, not used by postcard).
		var old_path: String = str(ART.MONSTER_PNG.get(id, ""))
		if old_path != "" and ResourceLoader.exists(old_path):
			var old_tex: Texture2D = load(old_path) as Texture2D
			_tex_plate(compare, old_tex, Vector2(col_x, 740), nm + " OLD extra (unused)")

	for _f in 4:
		await RenderingServer.frame_post_draw
	failed = (not await _capture(compare, "01-compare-postcard-vs-wheel")) or failed

	## --- Live postcard card with those five bosses ---
	compare.visible = false
	var host := Control.new()
	host.name = "PostcardHost"
	host.size = Vector2(VIEW)
	root.add_child(host)
	var dim := ColorRect.new()
	dim.color = Color("100e0cf0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(dim)
	var card: Control = CARD.new()
	host.add_child(card)
	var rec := {
		"when": "2027-01-01",
		"area": "Verdant Hollow",
		"start": "Verdant Hollow",
		"outcome": "win",
		"dungeons": 3,
		"bosses": ["Phoenix Egg", "Slime Boss", "Vampire", "Spider Queen", "Dragon"],
		"items": ["Shield", "Boot", "Sai"],
		"new": [],
		"moment": "",
		"bests": [],
		"score": 42,
	}
	card.open_postcard(rec)
	card.visible = true
	for _g in 6:
		await RenderingServer.frame_post_draw
	failed = (not await _capture(host, "02-postcard-five-bosses")) or failed

	## --- Share picture (postcard_picture.render) ---
	var share_img: Image = await PIC.render(host, rec)
	if share_img == null or share_img.is_empty():
		print("FAIL share picture null")
		failed = true
	else:
		failed = (not _save_img(share_img, "03-share-picture")) or failed

	if failed:
		print("POSTCARD_PORTRAIT_SHOTS_FAIL")
		quit(1)
	else:
		print("POSTCARD_PORTRAIT_SHOTS_OK")
		quit(0)


func _tex_plate(parent: Control, tex: Texture2D, pos: Vector2, caption: String) -> void:
	var wrap := VBoxContainer.new()
	wrap.position = pos
	wrap.custom_minimum_size = Vector2(260, 260)
	wrap.add_theme_constant_override("separation", 8)
	parent.add_child(wrap)
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(180, 180)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("24180f")
	sb.border_color = Color("c9a45c")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	plate.add_theme_stylebox_override("panel", sb)
	wrap.add_child(plate)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.custom_minimum_size = Vector2(160, 160)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.add_child(icon)
	var lab := Label.new()
	lab.text = caption
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", Color("f4ede3"))
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.custom_minimum_size = Vector2(240, 0)
	wrap.add_child(lab)


func _capture(node: Control, stem: String) -> bool:
	await RenderingServer.frame_post_draw
	var img: Image = null
	if node.get_viewport() != null and node.get_viewport().get_texture() != null:
		img = node.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("FAIL capture null ", stem)
		return false
	return _save_img(img, stem)


func _save_img(img: Image, stem: String) -> bool:
	var name := "%s.png" % stem
	var ok := true
	for path in [
		ProjectSettings.globalize_path(OUT_REPO.path_join(name)),
		OUT_ART.path_join(name),
	]:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var err: Error = img.save_png(path)
		print("shot ", path, " err=", err)
		if err != OK:
			ok = false
	return ok


func _same_pixels(a: Texture2D, b: Texture2D) -> bool:
	if a == b:
		return true
	var ia: Image = a.get_image()
	var ib: Image = b.get_image()
	if ia == null or ib == null:
		return false
	if ia.is_compressed():
		ia.decompress()
	if ib.is_compressed():
		ib.decompress()
	if ia.get_width() != ib.get_width() or ia.get_height() != ib.get_height():
		return false
	return ia.get_data() == ib.get_data()
