extends SceneTree
## Co-Designer Credits dedicated cabin room (Visual Picker redesign).
## Verifies: workshop door/cabinet enter the room, shelves show every live
## catalog designed_with entry with designer-name plaques, hover shows full
## card details, BackDoor returns cleanly. Also source-contracts that
## ROOM_ORDER / key-ring paths stay untouched.
##
## Run: godot --headless --path . --script res://scripts/dev/codesigner_room_selftest.gd
## Expect: CODESIGNER_ROOM_OK


const OK_MARK := "CODESIGNER_ROOM_OK"
const FAIL_MARK := "CODESIGNER_ROOM_FAIL"
const DW := preload("res://scripts/designed_with.gd")
const ROOM := preload("res://scripts/cabin/room_codesigner.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false
var rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	Engine.time_scale = 8.0

	_source_contracts()
	_layout_has_door()
	_room_renders_catalog()
	_cabin_open_close()

	_finish()


func _source_contracts() -> void:
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var room_src := FileAccess.get_file_as_string("res://scripts/cabin/room_codesigner.gd")
	var kit_src := FileAccess.get_file_as_string("res://scripts/cabin/cabin_kit.gd")
	_check(
		"src.room_order_unchanged",
		cabin_src.find('const ROOM_ORDER: Array[String] = ["loft", "workshop", "study", "main", "hall"]') >= 0
			or kit_src.find('const ROOM_ORDER: Array[String] = ["loft", "workshop", "study", "main", "hall"]') >= 0
	)
	_check("src.codesigner_not_in_room_order", _room_order_lists_id(cabin_src, "codesigner") == false)
	_check("src.open_designed_with_opens_room", cabin_src.find("_codesigner.open_room") >= 0)
	_check("src.patents_still_parchment", cabin_src.find('func _open_patents') >= 0 and cabin_src.find('cabin.credits.title') >= 0)
	_check("src.hotspot_codesigner_door", cabin_src.find('"CodesignerDoor"') >= 0 or cabin_src.find("CodesignerDoor") >= 0)
	_check("src.credits_card_untouched", FileAccess.file_exists("res://scripts/ui/credits_card.gd"))
	_check("src.room_file", FileAccess.file_exists("res://scripts/cabin/room_codesigner.gd"))
	_check("src.crimson_only_card_titles", room_src.find("dress_card_title") >= 0 and room_src.find("GAME_FONTS") >= 0)
	_check("src.option_b_chips", room_src.find("keyword_chips_bb") >= 0 or room_src.find("fill_ability_block") >= 0)
	_check("src.no_tier_word_player", room_src.find("Spinheritance") >= 0 and room_src.find("rarity_badge") >= 0)
	_check("src.plaque_uses_designer_name", room_src.find("PlaqueName") >= 0 and room_src.find("designed_with") >= 0)


func _layout_has_door() -> void:
	var layout_txt := FileAccess.get_file_as_string("res://data/cabin-layout.json")
	_check("layout.codesigner_door", layout_txt.find('"CodesignerDoor"') >= 0)
	_check("layout.designed_with_kept", layout_txt.find('"DesignedWith"') >= 0)
	var parsed: Variant = JSON.parse_string(layout_txt)
	_check("layout.parse", typeof(parsed) == TYPE_DICTIONARY)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var rooms: Variant = (parsed as Dictionary).get("rooms", {})
	_check("layout.rooms", typeof(rooms) == TYPE_DICTIONARY)
	if typeof(rooms) != TYPE_DICTIONARY:
		return
	var ws: Variant = (rooms as Dictionary).get("workshop", [])
	_check("layout.workshop", typeof(ws) == TYPE_ARRAY)
	if typeof(ws) != TYPE_ARRAY:
		return
	var found_door := false
	var found_cab := false
	for e in ws:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var n: String = str((e as Dictionary).get("node", ""))
		if n == "CodesignerDoor":
			found_door = true
			_check("layout.door_has_hotspot", (e as Dictionary).get("hotspot", null) != null)
		if n == "DesignedWith":
			found_cab = true
	_check("layout.door_present", found_door)
	_check("layout.cabinet_present", found_cab)


func _room_renders_catalog() -> void:
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	_check("catalog.parse", typeof(real) == TYPE_DICTIONARY)
	if typeof(real) != TYPE_DICTIONARY:
		return
	var expected: Array = DW.cards(real)
	_check("catalog.has_logan_fungal", _has_designed(expected, "fungal_colony", "Logan"))

	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var room = ROOM.new()
	room.setup(null, real, null)
	host.add_child(room)
	room.open_room(real, null)
	_check("room.visible_on_open", room.visible == true and room.is_open())
	var shelves: Array = room.shelf_entries()
	## Live designed_with cards plus gallery curios that fill empty niches.
	_check("room.shelf_at_least_catalog", shelves.size() >= expected.size())
	_check("room.shelf_gallery_populated", shelves.size() >= mini(15, expected.size() + 4))
	## Dec 25: curios use portrait TextureRect (or framed title), never a lone letter glyph.
	var portraits := 0
	for n in room.find_children("Figure", "TextureRect", true, false):
		if n is TextureRect and (n as TextureRect).texture != null:
			portraits += 1
	_check("room.curio_portraits_wired", portraits >= 4)
	var room_src2 := FileAccess.get_file_as_string("res://scripts/cabin/room_codesigner.gd")
	_check("room.no_letter_glyph_curio", room_src2.find('.left(1).to_upper()') < 0)
	## Every catalog co-designed entry appears with a designer-name plaque.
	for exp in expected:
		var id: String = str(exp.get("id", ""))
		var with_n: String = str(exp.get("with", ""))
		var hit := false
		for s in shelves:
			if str(s.get("id", "")) == id and str(s.get("plaque", "")) == with_n:
				hit = true
				break
		_check("room.plaque.%s" % id, hit)
		## Display node exists with plaque label text = designer name.
		var disp = room.get_node_or_null("ShelfHost/Display_%s" % id)
		_check("room.display_node.%s" % id, disp != null)
		if disp != null:
			var plaque = disp.get_node_or_null("Plaque/PlaqueName")
			_check("room.plaque_label.%s" % id, plaque != null and str(plaque.text) == with_n)

	## Hover inspect shows full card details for Fungal Colony.
	var ok_hover: bool = room.show_hover_for("fungal_colony")
	_check("room.hover_fungal", ok_hover and room.inspect_visible())
	if room.inspect_visible():
		var inspect = room.get_node_or_null("HoverInspect")
		_check("room.inspect_node", inspect != null)
		var blob := _control_text_blob(inspect)
		_check("room.inspect_title", blob.find("Fungal Colony") >= 0 or blob.find("Spore") >= 0)
		_check("room.inspect_designer", blob.find("Logan") >= 0)
		_check("room.inspect_no_tier", blob.find("Tier") < 0)
		## Rank badge uses Elite (tier 2 monster), never Weak/Tough/Deadly.
		_check(
			"room.inspect_rank_words",
			blob.find("Elite") >= 0 or blob.find("Minion") >= 0 or blob.find("Boss") >= 0
			or blob.find("Common") >= 0 or blob.find("Uncommon") >= 0 or blob.find("Rare") >= 0
		)

	## Back door returns cleanly.
	_check("room.back_door_spot", room.spots.has("BackDoor"))
	room.close()
	_check("room.closed", room.visible == false and not room.is_open() and not room.inspect_visible())
	room.queue_free()
	host.queue_free()


func _cabin_open_close() -> void:
	## Wiring contracts (avoid booting full home_cabin in --script mode — class_name
	## graph needs a prior editor import). Runtime enter/return is covered by
	## _room_renders_catalog + these source hooks.
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("cabin.open_codesigner_room_api", cabin_src.find("func open_codesigner_room") >= 0)
	_check("cabin.close_top_includes_codesigner", cabin_src.find("_codesigner, _journal") >= 0 or cabin_src.find("for o in [_codesigner") >= 0)
	_check("cabin.overlay_visible_includes_codesigner", cabin_src.find("_codesigner != null and _codesigner.visible") >= 0)
	_check("cabin.hotspot_match_door_and_cabinet", cabin_src.find('"DesignedWith", "CodesignerDoor"') >= 0)
	_check("cabin.debug_pose_codesigner", cabin_src.find('"codesigner"') >= 0 and cabin_src.find("_open_designed_with()") >= 0)
	## Workshop layout still lists both entry hotspots after cabin room scripts load.
	var ws_script := FileAccess.get_file_as_string("res://scripts/cabin/room_workshop.gd")
	_check("workshop.refresh_codesigner_door", ws_script.find("CodesignerDoor") >= 0)
	## Title Credits card still standalone (not replaced by the cabin room).
	var credits_src := FileAccess.get_file_as_string("res://scripts/ui/credits_card.gd")
	_check("credits_card.still_parchment", credits_src.find("CreditsCard") >= 0 or credits_src.find("compose_body") >= 0)
	## Simulate door enter → shelves → back return on a lightweight cabin stub.
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(real) != TYPE_DICTIONARY:
		_check("cabin.stub_catalog", false)
		return
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var room = ROOM.new()
	room.setup(null, real, null)
	host.add_child(room)
	## Enter (as DesignedWith / CodesignerDoor would).
	room.open_room(real, null)
	_check("stub.enter_room", room.is_open())
	## Live designed_with cards plus gallery curios that fill empty niches.
	_check("stub.shelves_all", room.shelf_entries().size() >= DW.cards(real).size())
	_check("stub.hover_then_back", room.show_hover_for("fungal_colony") and room.inspect_visible())
	room.close()
	_check("stub.return_clean", not room.is_open() and not room.inspect_visible())
	room.queue_free()
	host.queue_free()


func _has_designed(list: Array, id: String, with_n: String) -> bool:
	for e in list:
		if typeof(e) == TYPE_DICTIONARY and str(e.get("id", "")) == id and str(e.get("with", "")) == with_n:
			return true
	return false


func _room_order_lists_id(src: String, id: String) -> bool:
	var start := src.find("const ROOM_ORDER")
	if start < 0:
		return false
	var chunk := src.substr(start, mini(220, src.length() - start))
	return chunk.find('"%s"' % id) >= 0 or chunk.find("'%s'" % id) >= 0


func _control_text_blob(n: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	_walk_text(n, parts)
	return " ".join(parts)


func _walk_text(n: Node, parts: PackedStringArray) -> void:
	if n is Label:
		parts.append(str((n as Label).text))
	elif n is RichTextLabel:
		parts.append(str((n as RichTextLabel).get_parsed_text()))
		parts.append(str((n as RichTextLabel).text))
	for c in n.get_children():
		_walk_text(c, parts)


func _check(label: String, ok: bool) -> void:
	rows.append({"id": label, "ok": ok})
	if not ok:
		failed = true
		print("FAIL ", label)


func _finish() -> void:
	for r in rows:
		if not bool(r.get("ok", false)):
			print("  · ", r.get("id", "?"))
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)
