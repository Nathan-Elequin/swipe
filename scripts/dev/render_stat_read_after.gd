extends SceneTree
## Before/after contact for stat-read tip glyphs (red ring → attack/HP/Block tip).
## Writes design/visual/icon-audit/stat_read_after.png
## Run:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/render_stat_read_after.gd

const CARD := preload("res://scripts/item_card.gd")
const OUT_REL := "design/visual/icon-audit/stat_read_after.png"
const PAD := 12
const CELL_W := 200
const CELL_H := 180
const COLS := 6


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = _rows()
	var sheet_w: int = COLS * CELL_W + PAD * 2
	var sheet_h: int = 2 * CELL_H + PAD * 3 + 28

	var vp := SubViewport.new()
	vp.size = Vector2i(sheet_w, sheet_h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	vp.handle_input_locally = false
	root.add_child(vp)

	var host := Control.new()
	host.size = Vector2(sheet_w, sheet_h)
	host.custom_minimum_size = host.size
	vp.add_child(host)

	var bg := ColorRect.new()
	bg.color = Color("1a1410")
	bg.size = host.size
	host.add_child(bg)

	_label(host, "BEFORE (red ring / bare number)", PAD, 4)
	_label(host, "AFTER (stat tip at arrow)", PAD, PAD + CELL_H + 18)

	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var id: String = str(row["id"])
		var title: String = str(row["title"])
		_place_card(host, id, title + " · before", row["before"], PAD + i * CELL_W, 24)
		_place_card(
			host,
			id,
			title + " · after",
			row["after"],
			PAD + i * CELL_W,
			PAD + CELL_H + 36
		)

	for _f in range(6):
		await process_frame

	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("STAT_READ_SHEET_FAIL no viewport texture")
		print("STAT_READ_SHEET_FAIL")
		quit(1)
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("STAT_READ_SHEET_FAIL empty image")
		print("STAT_READ_SHEET_FAIL")
		quit(1)
		return

	var abs_path: String = ProjectSettings.globalize_path("res://") + OUT_REL
	var err: Error = img.save_png(abs_path)
	if err != OK:
		push_error("STAT_READ_SHEET_FAIL save %s path=%s" % [err, abs_path])
		print("STAT_READ_SHEET_FAIL")
		quit(1)
		return
	print("STAT_READ_SHEET_OK -> %s (%sx%s)" % [OUT_REL, img.get_width(), img.get_height()])
	quit(0)


func _rows() -> Array:
	return [
		{
			"id": "bracers",
			"title": "Right Bracer",
			"before": [[_fg("shield", "—"), _fg("icon", "", "", "", "", "target_right")]],
			"after": [[_fg("shield", "—"), _fg("icon", "", "", "", "", "read_atk_right")]],
		},
		{
			"id": "left_bracer",
			"title": "Left Bracer",
			"before": [[_fg("shield", "—"), _fg("icon", "", "", "", "", "target_left")]],
			"after": [[_fg("shield", "—"), _fg("icon", "", "", "", "", "read_atk_left")]],
		},
		{
			"id": "helmet",
			"title": "Helmet",
			"before": [[_fg("shield", "6")]],
			"after": [[_fg("shield", "6"), _fg("icon", "", "", "", "", "read_hp_either")]],
		},
		{
			"id": "grimoire",
			"title": "Grimoire",
			"before": [[_fg("impact", "0")]],
			"after": [[_fg("impact", "0"), _fg("icon", "", "", "", "", "read_atk_either")]],
		},
		{
			"id": "double_buckler",
			"title": "Buckler",
			"before": [[_fg("shield", "—"), _fg("icon", "", "", "", "", "read_atk_either")]],
			"after": [[_fg("take_hit"), _fg("shield", "—")]],
		},
		{
			"id": "miasma",
			"title": "Miasma",
			"before": [[_fg("drop", "0")]],
			"after": [[_fg("drop", "0"), _fg("icon", "", "", "", "", "read_hp_either")]],
		},
	]


func _fg(k: String, t: String = "", tint: String = "", border: String = "", sup: String = "", icon: String = "") -> Dictionary:
	return {"k": k, "t": t, "tint": tint, "border": border, "sup": sup, "id": icon}


func _label(host: Control, text: String, x: float, y: float) -> void:
	var lab := Label.new()
	lab.text = text
	lab.position = Vector2(x, y)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.add_theme_font_size_override("font_size", 16)
	host.add_child(lab)


func _place_card(host: Control, id: String, title: String, glyphs: Array, x: float, y: float) -> void:
	var card: PanelContainer = CARD.new()
	host.add_child(card)
	card.setup(1, id, "", null, Color("5c2626"), Color("c0c0c0"), title, Color.WHITE, "ATK", null)
	card.set_glyphs(glyphs)
	card.position = Vector2(x, y)
	card.size = Vector2(CARD.CARD_W, CARD.CARD_H)
