extends SceneTree
## Godhome Co-Designer Credits Hall — after-layout geometry selftest.
## Adds the hall at 1680×1040, waits for layout/process frames, asserts:
##   - ITEMS (left) / MONSTERS (right) wings sit cleanly with zero overlap
##   - Both staggered plinth rows have positive non-overlapping bounds
##   - Fungal Colony + "by Logan" placard render in the Monsters wing
##   - Hovering Fungal Colony shows a rules card clamped inside 1680×1040
##   - < Back is clickable and exits cleanly
##
## Run: godot --headless --path . --script res://scripts/dev/godhome_credits_hall_selftest.gd
## Expect: GODHOME_CREDITS_HALL_OK

const OK_MARK := "GODHOME_CREDITS_HALL_OK"
const FAIL_MARK := "GODHOME_CREDITS_HALL_FAIL"
const ROOM := preload("res://scripts/cabin/room_codesigner.gd")
const DW := preload("res://scripts/designed_with.gd")
const COPY := preload("res://scripts/player_copy.gd")
const VIEW := Vector2(1680, 1040)

var failed := false
var rows: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	Engine.time_scale = 8.0
	await _geometry_pass()
	_source_contracts()
	_finish()


func _geometry_pass() -> void:
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	_check("catalog.parse", typeof(real) == TYPE_DICTIONARY)
	if typeof(real) != TYPE_DICTIONARY:
		return
	_check("catalog.fungal_logan", _has_designed(DW.cards(real), "fungal_colony", "Logan"))

	var host := Control.new()
	host.name = "HallHost"
	host.size = VIEW
	host.custom_minimum_size = VIEW
	root.add_child(host)

	var room = ROOM.new()
	room.setup(null, real, null)
	host.add_child(room)
	room.open_room(real, null)

	## Wait for layout + process frames (after-layout asserts).
	for _i in 6:
		await process_frame

	_check("hall.visible", room.visible and room.is_open())
	_check("hall.size", room.size.x >= VIEW.x - 1.0 and room.size.y >= VIEW.y - 1.0)

	## Wings: ITEMS left, MONSTERS right, no overlap, inside viewport.
	var items_r: Rect2 = room.wing_bounds("item")
	var mons_r: Rect2 = room.wing_bounds("monster")
	_check("wing.items.exists", items_r.size.x > 0.0 and items_r.size.y > 0.0, str(items_r))
	_check("wing.monsters.exists", mons_r.size.x > 0.0 and mons_r.size.y > 0.0, str(mons_r))
	_check("wing.items.left_of_monsters", items_r.end.x <= mons_r.position.x + 1.0, "items=%s mons=%s" % [items_r, mons_r])
	_check("wing.items.inside", _inside(items_r, VIEW, 2.0), str(items_r))
	_check("wing.monsters.inside", _inside(mons_r, VIEW, 2.0), str(mons_r))
	_check("wing.no_overlap", not items_r.intersects(mons_r), "items=%s mons=%s" % [items_r, mons_r])

	var items_lab = room.get_node_or_null("WingItems/Banner/WingLabel")
	var mons_lab = room.get_node_or_null("WingMonsters/Banner/WingLabel")
	_check("wing.items.label", items_lab != null and str(items_lab.text) == "ITEMS")
	_check("wing.monsters.label", mons_lab != null and str(mons_lab.text) == "MONSTERS")

	## Staggered rows: positive non-overlapping plinth bounds.
	for kind in ["item", "monster"]:
		for row_name in ["back", "front"]:
			var rects: Array = room.plinth_rects(kind, row_name)
			_check("plinths.%s.%s.count" % [kind, row_name], rects.size() == 4, "n=%d" % rects.size())
			for i in rects.size():
				var r: Rect2 = rects[i]
				_check(
					"plinths.%s.%s.%d.positive" % [kind, row_name, i],
					r.size.x > 8.0 and r.size.y > 8.0,
					str(r)
				)
				_check(
					"plinths.%s.%s.%d.inside" % [kind, row_name, i],
					_inside(r, VIEW, 4.0),
					str(r)
				)
				for j in range(i + 1, rects.size()):
					var other: Rect2 = rects[j]
					_check(
						"plinths.%s.%s.%d_vs_%d.no_overlap" % [kind, row_name, i, j],
						not r.intersects(other),
						"%s vs %s" % [r, other]
					)

	## Fungal Colony + by Logan in Monsters wing.
	var shelves: Array = room.shelf_entries()
	_check("hall.plinth_count", shelves.size() == 16, "n=%d" % shelves.size())
	var fungal := {}
	for e in shelves:
		if str(e.get("id", "")) == "fungal_colony":
			fungal = e
			break
	_check("fungal.present", not fungal.is_empty())
	_check("fungal.monster_wing", str(fungal.get("kind", "")) == "monster")
	_check("fungal.plaque_by_logan", str(fungal.get("plaque", "")) == "by Logan")
	var disp = room.get_node_or_null("ShelfHost/Display_fungal_colony")
	_check("fungal.display_node", disp != null)
	if disp != null:
		var plaque = disp.get_node_or_null("Plaque/PlaqueName")
		_check("fungal.plaque_label", plaque != null and str(plaque.text) == "by Logan")
		var fig = disp.get_node_or_null("Figure")
		_check("fungal.figure_tex", fig is TextureRect and (fig as TextureRect).texture != null)
		_check("fungal.inside_mons_wing", mons_r.encloses(Rect2(disp.position, disp.size)) or mons_r.intersects(Rect2(disp.position, disp.size)))

	## Empty Future Co-Designer slots exist and do not break hover.
	var future_n := 0
	for e in shelves:
		if bool(e.get("empty", false)) and str(e.get("plaque", "")) == "Future Co-Designer":
			future_n += 1
	_check("empty.future_slots", future_n >= 14, "n=%d" % future_n)

	## Hover Fungal Colony → rules card clamped in viewport.
	var ok_hover: bool = room.show_hover_for("fungal_colony")
	for _j in 4:
		await process_frame
	_check("hover.fungal_shows", ok_hover and room.inspect_visible())
	if room.inspect_visible():
		var ir: Rect2 = room.inspect_rect()
		_check("hover.card_inside", _inside(ir, VIEW, 0.0), str(ir))
		var inspect = room.get_node_or_null("HoverInspect")
		var blob := _control_text_blob(inspect)
		_check("hover.title_fungal", blob.find("Fungal Colony") >= 0)
		_check("hover.call_spore", blob.find("Spore Outbreak") >= 0)
		_check("hover.ability_poison", blob.find("Poison") >= 0)
		_check("hover.attrib_logan", blob.find("Logan") >= 0)
		_check("hover.no_tier", blob.find("Tier") < 0)
		_check("hover.no_swipe", blob.to_lower().find("swipe") < 0)
		_check("hover.stats_attack_hp", blob.find("Attack") >= 0 and blob.find("HP") >= 0)
		_check("hover.no_atk_abbrev", blob.find("ATK") < 0 and blob.find("atk") < 0)

	## < Back exits cleanly.
	var back: Button = room.back_button()
	_check("back.button_exists", back != null and back.visible)
	_check("back.spots_backdoor", room.spots.has("BackDoor"))
	if back != null:
		back.emit_signal("pressed")
		for _k in 2:
			await process_frame
	_check("back.exits_clean", not room.is_open() and not room.inspect_visible())

	room.queue_free()
	host.queue_free()
	await process_frame


func _source_contracts() -> void:
	var room_src := FileAccess.get_file_as_string("res://scripts/cabin/room_codesigner.gd")
	var credits_src := FileAccess.get_file_as_string("res://scripts/ui/credits_card.gd")
	var title_src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("src.spinheritance_brand", room_src.find("Spinheritance") >= 0)
	## Brand label text is only Spinheritance (no alternate game titles assigned).
	_check("src.brand_label_spinheritance", room_src.find('brand.text = "Spinheritance"') >= 0)
	_check("src.candlelit_torches", room_src.find("_add_torch") >= 0 and room_src.find("_start_torch_flicker") >= 0)
	_check("src.grand_risers", room_src.find("PLINTHS_PER_WING") >= 0 and room_src.find("stagger") >= 0)
	_check("src.future_placard", room_src.find("Future Co-Designer") >= 0)
	_check("src.by_designer_plaque", room_src.find("by %s") >= 0)
	_check("src.clamp_inspect", room_src.find("_place_inspect_clamped") >= 0)
	_check("src.credits_opens_hall", credits_src.find("designed_with_requested") >= 0)
	_check("src.title_wires_hall", title_src.find("open_codesigner_hall") >= 0)
	_check("src.cabin_still_opens_room", cabin_src.find("_codesigner.open_room") >= 0)
	_check("src.combat_untouched_marker", room_src.find("does not change unlock") >= 0 or room_src.find("Presentation only") >= 0)


func _has_designed(list: Array, id: String, with_n: String) -> bool:
	for e in list:
		if typeof(e) == TYPE_DICTIONARY and str(e.get("id", "")) == id and str(e.get("with", "")) == with_n:
			return true
	return false


func _inside(r: Rect2, view: Vector2, pad: float) -> bool:
	return (
		r.position.x >= -pad
		and r.position.y >= -pad
		and r.end.x <= view.x + pad
		and r.end.y <= view.y + pad
	)


func _control_text_blob(n: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	_walk_text(n, parts)
	return " ".join(parts)


func _walk_text(n: Node, parts: PackedStringArray) -> void:
	if n == null:
		return
	if n is Label:
		parts.append(str((n as Label).text))
	elif n is RichTextLabel:
		parts.append(str((n as RichTextLabel).get_parsed_text()))
		parts.append(str((n as RichTextLabel).text))
	elif n is Button:
		parts.append(str((n as Button).text))
	for c in n.get_children():
		_walk_text(c, parts)


func _check(label: String, ok: bool, detail: String = "") -> void:
	rows.append({"id": label, "ok": ok, "detail": detail})
	if not ok:
		failed = true
		print("FAIL ", label, (" · " + detail) if detail != "" else "")


func _finish() -> void:
	for r in rows:
		if not bool(r.get("ok", false)):
			print("  · ", r.get("id", "?"), " ", r.get("detail", ""))
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)
