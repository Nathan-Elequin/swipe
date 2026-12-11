extends SceneTree
## Render all live item faces with real ItemCard + wired glyphs.
## Writes design/visual/icon-audit/after_all_items.png
## Run:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/render_icon_audit_contact.gd

const CARD := preload("res://scripts/item_card.gd")
const EXPECTED := preload("res://scripts/dev/icon_audit_expected.gd")
const OUT_REL := "design/visual/icon-audit/after_all_items.png"
const COLS := 8
const PAD := 8
const CELL_W := 180
const CELL_H := 168


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ids: Array = _item_ids()
	ids.sort()
	var recipes: Dictionary = EXPECTED.recipes()
	var rows: int = int(ceil(float(ids.size()) / float(COLS)))
	var sheet_w: int = COLS * CELL_W + PAD * 2
	var sheet_h: int = rows * CELL_H + PAD * 2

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

	var i := 0
	for id_v in ids:
		var id: String = str(id_v)
		var col: int = i % COLS
		var row: int = int(i / COLS)
		var card: PanelContainer = CARD.new()
		host.add_child(card)
		var title: String = _title_for(id)
		card.setup(i + 1, id, "", null, Color("5c2626"), Color("c0c0c0"), title, Color.WHITE, "ATK", null)
		var glyphs: Array = []
		if recipes.has(id):
			glyphs = [recipes[id]]
		else:
			glyphs = _fallback_glyph(id)
		card.set_glyphs(glyphs)
		card.position = Vector2(PAD + col * CELL_W, PAD + row * CELL_H)
		card.size = Vector2(CARD.CARD_W, CARD.CARD_H)
		i += 1

	## Let layout + SubViewport paint.
	for _f in range(6):
		await process_frame

	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("CONTACT_SHEET_FAIL no viewport texture")
		print("CONTACT_SHEET_FAIL")
		quit(1)
		return
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		push_error("CONTACT_SHEET_FAIL empty image")
		print("CONTACT_SHEET_FAIL")
		quit(1)
		return

	var abs_path: String = ProjectSettings.globalize_path("res://") + OUT_REL
	var err: Error = img.save_png(abs_path)
	if err != OK:
		push_error("CONTACT_SHEET_FAIL save %s path=%s" % [err, abs_path])
		print("CONTACT_SHEET_FAIL")
		quit(1)
		return
	print("CONTACT_SHEET_OK %s items -> %s (%sx%s)" % [ids.size(), OUT_REL, img.get_width(), img.get_height()])
	quit(0)


func _item_ids() -> Array:
	var path := "res://data/catalog.json"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return EXPECTED.recipes().keys()
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return EXPECTED.recipes().keys()
	## Catalog stores items under `items` (not `cards`).
	var cards: Variant = (data as Dictionary).get("items", [])
	var out: Array = []
	## Audit excludes 4 retired: Dagger, hidden Helmet, Bandana, Caltrops.
	var skip := {"dagger": true, "helmet_hidden": true, "bandana": true, "caltrops": true}
	if typeof(cards) == TYPE_ARRAY:
		for c in cards:
			if typeof(c) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = c
			var st: String = str(d.get("status", "live"))
			if st == "retired":
				continue
			var id: String = str(d.get("id", ""))
			if id == "" or skip.has(id):
				continue
			var flags: Variant = d.get("flags", {})
			if typeof(flags) == TYPE_DICTIONARY and bool((flags as Dictionary).get("hidden", false)):
				continue
			out.append(id)
	if out.is_empty():
		return EXPECTED.recipes().keys()
	return out


func _title_for(id: String) -> String:
	var path := "res://data/catalog.json"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return id
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return id
	for c in (data as Dictionary).get("items", []):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == id:
			return str(c.get("name", id))
	return id


func _fallback_glyph(id: String) -> Array:
	match id:
		"shield", "helmet", "medallion", "mirror_shard", "stone_wall":
			return [[_fg("shield", "4" if id == "shield" else "0")]]
		"da_boot", "sledgehammer", "last_match", "measuring_tape", "tithe_lantern", "orb":
			return [[_fg("skull")]]
		"longbow":
			return [[_fg("impact", "5"), _fg("icon", "", "", "", "", "far")]]
		"double_axe":
			return [[_fg("impact", "2"), _fg("icon", "", "", "", "", "cleave")]]
		"flying_saucer":
			return [[_fg("icon", "", "", "", "", "flee"), _fg("shield", "5")]]
		"hammock":
			return [[_fg("heart", "3"), _fg("icon", "", "", "", "", "flee")]]
		"wastebasket":
			return [[_fg("icon", "", "", "", "", "hand"), _fg("shield", "3")]]
		"spinning_top":
			return [[_fg("skull", "0"), _fg("icon", "", "", "", "", "spin")]]
		"throwing_knife":
			return [[_fg("impact", "3"), _fg("icon", "", "", "", "", "slash"), _fg("impact", "1"), _fg("icon", "", "", "", "", "hand")]]
		"net":
			return [[_fg("impact", "", "blue")]]
		"echo_bell":
			return [[_fg("icon", "", "", "", "", "bagq")]]
		"pocketwatch":
			return [[_fg("icon", "", "", "", "", "across")]]
		"tesla_coil":
			return [[_fg("skull"), _fg("icon", "", "", "", "", "across")]]
		"grappling_hook":
			return [[_fg("icon", "", "", "", "", "move_rand"), _fg("icon", "", "", "", "", "draw")]]
		"catapult":
			return [[_fg("icon", "", "", "", "", "eject"), _fg("icon", "", "", "", "", "draw")]]
		"bag_of_marbles":
			return [[_fg("icon", "", "", "", "", "fill")]]
		"bag_of_holding":
			return [[_fg("text", "Bag")]]
		"sling":
			return [[_fg("text", "0"), _fg("icon", "", "", "", "", "draw")]]
		"recycler":
			return []
		"ale_flagon":
			return [[_fg("heart", "3"), _fg("icon", "", "", "", "", "draw")]]
		"victory_flask", "blood_chalice", "fairy", "fairy_in_a_bottle":
			return [[_fg("heart", "1")]]
		"iron_chain", "bloody_gauntlets", "grimoire":
			return [[_fg("impact", "0")]]
		"chakram":
			return [[_fg("shield", "3"), _fg("impact", "3")]]
		"mute_stone":
			return [[_fg("icon", "", "", "", "", "swap")]]
		_:
			return [[_fg("impact", "0")]]


func _fg(k: String, t: String = "", tint: String = "", border: String = "", sup: String = "", icon: String = "") -> Dictionary:
	return {"k": k, "t": t, "tint": tint, "border": border, "sup": sup, "id": icon}
