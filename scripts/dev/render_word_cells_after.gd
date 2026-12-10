extends SceneTree
## Before/after contact for the five word-cell retirements (Across/Move/Eject/Fill).
## Writes design/visual/icon-audit/word_cells_after.png
## Run:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/render_word_cells_after.gd

const CARD := preload("res://scripts/item_card.gd")
const OUT_REL := "design/visual/icon-audit/word_cells_after.png"
const PAD := 12
const CELL_W := 200
const CELL_H := 180
const COLS := 5


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = _rows()
	## Two bands: BEFORE (top) and AFTER (bottom).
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

	_label(host, "BEFORE (word cells)", PAD, 4)
	_label(host, "AFTER (icons only)", PAD, PAD + CELL_H + 18)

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
		push_error("WORD_CELLS_SHEET_FAIL no viewport texture")
		print("WORD_CELLS_SHEET_FAIL")
		quit(1)
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("WORD_CELLS_SHEET_FAIL empty image")
		print("WORD_CELLS_SHEET_FAIL")
		quit(1)
		return

	var abs_path: String = ProjectSettings.globalize_path("res://") + OUT_REL
	var err: Error = img.save_png(abs_path)
	if err != OK:
		push_error("WORD_CELLS_SHEET_FAIL save %s path=%s" % [err, abs_path])
		print("WORD_CELLS_SHEET_FAIL")
		quit(1)
		return
	print("WORD_CELLS_SHEET_OK -> %s (%sx%s)" % [OUT_REL, img.get_width(), img.get_height()])
	quit(0)


func _rows() -> Array:
	return [
		{
			"id": "pocketwatch",
			"title": "Pocketwatch",
			"before": [[_fg("text", "Across")]],
			"after": [[_fg("icon", "", "", "", "", "across")]],
		},
		{
			"id": "tesla_coil",
			"title": "Tesla Coil",
			"before": [[_fg("skull"), _fg("text", "Across")]],
			"after": [[_fg("skull"), _fg("icon", "", "", "", "", "across")]],
		},
		{
			"id": "grappling_hook",
			"title": "Grappling Hook",
			"before": [[_fg("text", "Move"), _fg("icon", "", "", "", "", "draw")]],
			"after": [[_fg("icon", "", "", "", "", "move_rand"), _fg("icon", "", "", "", "", "draw")]],
		},
		{
			"id": "catapult",
			"title": "Catapult",
			"before": [[_fg("text", "Eject"), _fg("icon", "", "", "", "", "draw")]],
			"after": [[_fg("icon", "", "", "", "", "eject"), _fg("icon", "", "", "", "", "draw")]],
		},
		{
			"id": "bag_of_marbles",
			"title": "Bag Of Marbles",
			"before": [[_fg("text", "Fill")]],
			"after": [[_fg("icon", "", "", "", "", "fill")]],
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
