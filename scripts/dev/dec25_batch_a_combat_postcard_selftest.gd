extends SceneTree
## Dec 25 Batch A — Combat + Victory Postcard visual audit assertions.
## Viewport 1680×1040. Wheel layout must not move. Never invent "Tier".
## Run: godot --headless --path . --script res://scripts/dev/dec25_batch_a_combat_postcard_selftest.gd
## Expect: DEC25_BATCH_A_OK

const VIEW := Vector2(1680.0, 1040.0)
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")
const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const POSTCARD := preload("res://scripts/ui/postcard_card.gd")
const RECORD := preload("res://scripts/run_record.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_deck_shoe()
	await _check_combat_log_entity_sprites()
	await _check_postcard()
	_check_hornet_fill()
	print("DEC25_BATCH_A_FAIL" if failed else "DEC25_BATCH_A_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_src_contracts() -> void:
	var deck := _src("res://scripts/dungeon_deck.gd")
	_check("STACK_STEP thick shoe", deck.find("STACK_STEP := Vector2(12, 12)") >= 0 or deck.find("STACK_STEP := Vector2(11, 10)") >= 0)
	_check("FOOTPRINT 168×196", deck.find("FOOTPRINT := Vector2(168, 196)") >= 0)
	_check("crimson wax helper", deck.find("_crimson_wax_seal") >= 0)
	var main := _src("res://scripts/main.gd")
	_check("dismiss inspect for pick-2", main.find("_dismiss_inspect_for_pick2") >= 0)
	_check("deck size 168×196 in layout", main.find("Vector2(168, 196)") >= 0)
	_check("wheel rect lock preserved", main.find("_wheel_rect_locked") >= 0)
	var log := _src("res://scripts/combat_log.gd")
	_check("entity tex helper", log.find("_entity_tex_for") >= 0)
	_check("tight crop helper", log.find("_tight_crop") >= 0)
	_check("reject generic doc", log.find("_looks_like_generic_doc") >= 0)
	_check("no Tier in deck UI", deck.find("\"Tier\"") < 0)
	var pc := _src("res://scripts/ui/postcard_card.gd")
	_check("postcard empty slot helper", pc.find("_empty_item_slot") >= 0)
	_check("postcard strong dim", pc.find('Color("100e0cf0")') >= 0)


func _check_deck_shoe() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.show_count = true
	deck.position = Vector2(1480, 24)
	deck.size = DUNGEON_DECK.FOOTPRINT
	host.add_child(deck)
	## Fake wheel that must not move.
	var wheel := ColorRect.new()
	wheel.position = Vector2(580, 170)
	wheel.size = Vector2(520, 520)
	host.add_child(wheel)
	var wheel_before := Rect2(wheel.position, wheel.size)
	deck.set_count(9)
	deck.set_peek(null, "Ogre", 3)
	deck._face_up = true
	for _i in 4:
		await process_frame
	var thick: float = deck.stack_thickness_px()
	_check("shoe thickness ≥36", thick >= 36.0, "thickness=%s" % thick)
	_check("wax seal loaded", deck.get("_wax_seal") != null)
	var face: Rect2 = deck.face_global_rect()
	var badge: Rect2 = deck.count_global_rect()
	_check("face inside 1680×1040", _rect_inside(face, VIEW, 0.0))
	_check("badge inside 1680×1040", _rect_inside(badge, VIEW, 0.0))
	_check("shoe footprint FOOTPRINT", deck.size.is_equal_approx(DUNGEON_DECK.FOOTPRINT))
	_check("wheel untouched by shoe", Rect2(wheel.position, wheel.size).is_equal_approx(wheel_before))
	## No overlap with a left-side log stand-in.
	var log := ColorRect.new()
	log.position = Vector2(8, 72)
	log.size = Vector2(248, 560)
	host.add_child(log)
	var shoe_r := Rect2(deck.position, deck.size)
	_check("shoe does not overlap log", not shoe_r.intersects(Rect2(log.position, log.size)))
	deck.queue_free()
	host.queue_free()
	await process_frame


func _check_combat_log_entity_sprites() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.size = Vector2(260, 600)
	root.add_child(lg)
	lg.setup()
	for _i in 3:
		await process_frame
	## Monster capsule with card_id — must use entity sprite, not SVG/doc stand-in.
	var mon_path: String = str(DUNGEON_ART.MONSTER_PNG.get("hornet_swarm", ""))
	var mon_tex: Texture2D = load(mon_path) as Texture2D if mon_path != "" and ResourceLoader.exists(mon_path) else null
	lg.begin_proc({
		"kind": "monster",
		"title": "Double Strike",
		"subtitle": "Hornet Swarm",
		"tier": 2,
		"special_id": "double_hit",
		"icon": mon_tex,
		"highlight": {"card_id": "hornet_swarm", "wheel": 0},
	})
	lg.end_proc()
	await process_frame
	var mon_cap: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("monster capsule", mon_cap != null)
	if mon_cap != null:
		var ent := _first_tex(mon_cap)
		_check("monster capsule has TextureRect", ent != null)
		if ent != null:
			_check("monster sprite Nearest", ent.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
			_check("monster sprite readable size", ent.custom_minimum_size.x >= 26.0)
			_check("monster sprite not SVG path",
				ent.texture == null or not str(ent.texture.resource_path).ends_with(".svg"))

	## Item capsule with card_id.
	var item_path: String = str(DUNGEON_ART.ITEM_PNG.get("shield", ""))
	var item_tex: Texture2D = load(item_path) as Texture2D if item_path != "" and ResourceLoader.exists(item_path) else null
	lg.begin_proc({
		"kind": "item",
		"title": "Shield",
		"tier": 1,
		"used": true,
		"icon": item_tex,
		"highlight": {"card_id": "shield", "item_uid": 1},
	})
	lg.end_proc()
	await process_frame
	var item_cap: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("item capsule", item_cap != null)
	if item_cap != null:
		var it := _first_tex(item_cap)
		_check("item capsule has TextureRect", it != null)
		if it != null:
			_check("item sprite Nearest", it.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
			_check("item sprite readable size", it.custom_minimum_size.x >= 26.0)

	## Resolve from card_id alone when icon missing.
	lg.begin_proc({
		"kind": "item",
		"title": "Net",
		"tier": 1,
		"used": true,
		"highlight": {"card_id": "net", "item_uid": 2},
	})
	lg.end_proc()
	await process_frame
	var net_cap: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("net capsule resolves without icon arg", net_cap != null and _first_tex(net_cap) != null)

	lg.queue_free()
	await process_frame


func _check_postcard() -> void:
	var card = POSTCARD.new()
	root.add_child(card)
	card.setup()
	var dim: ColorRect = card.get_node_or_null("ModalDim") as ColorRect
	_check("postcard ModalDim present", dim != null)
	if dim != null:
		_check("postcard dim nearly opaque", dim.color.a >= 0.88, "a=%s" % dim.color.a)
	var rec: Dictionary = RECORD.build({
		"when": "2026-12-25",
		"outcome": "home",
		"start": "Verdant Hollow",
		"area": "Verdant Hollow",
		"dungeons": 1,
		"items": ["Shield", "Sai"],
		"new": ["Sai"],
		"bosses": ["Dragon"],
		"moment": "exact",
	})
	card.open_postcard(rec)
	for _i in 4:
		await process_frame
	_check("postcard open", card.is_open())
	_check("postcard fits viewport", card.fits_viewport(VIEW))
	var item_row: HBoxContainer = card.get("_item_row")
	_check("items row", item_row != null and item_row.get_child_count() >= 1)
	if item_row != null:
		for cell in item_row.get_children():
			_check("no solid yellow empty tile name", str(cell.name) != "YellowTile")
			if cell is PanelContainer:
				var sb: StyleBoxFlat = (cell as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
				if sb != null:
					## Mount fill must stay dark oak — never a solid gold/yellow void.
					var bright_yellow := sb.bg_color.r > 0.85 and sb.bg_color.g > 0.7 and sb.bg_color.b < 0.45
					_check("item mount not solid yellow fill", not bright_yellow, str(sb.bg_color))
				var icon: TextureRect = cell.get_node_or_null("Icon") as TextureRect
				if icon != null:
					_check("item cell has art", icon.texture != null)
	## Empty items → styled empty slot, not yellow void.
	var empty_rec: Dictionary = RECORD.build({
		"outcome": "home",
		"area": "Verdant Hollow",
		"items": [],
		"bosses": [],
	})
	card.open_postcard(empty_rec)
	for _j in 3:
		await process_frame
	var row2: HBoxContainer = card.get("_item_row")
	_check("empty items row has styled slot", row2 != null and row2.get_child_count() >= 1)
	if row2 != null and row2.get_child_count() >= 1:
		_check("empty slot named", str(row2.get_child(0).name) == "EmptyItemSlot")
	card.close_card()
	card.queue_free()
	await process_frame


func _check_hornet_fill() -> void:
	## Wheel / facing plates must fill most of the 48×48 canvas (Dec 25 muddy cluster).
	for path in [
		"res://assets/dungeon/anim/wheel/hornet_swarm_wheel_base.png",
		"res://assets/dungeon/anim/facing/hornet_swarm_facing_idle_f0.png",
	]:
		_check("hornet asset exists " + path, ResourceLoader.exists(path))
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		_check("hornet tex loads " + path, tex != null)
		if tex == null:
			continue
		var img: Image = tex.get_image()
		if img == null:
			_check("hornet image " + path, false)
			continue
		if img.is_compressed():
			img.decompress()
		var used: Rect2i = img.get_used_rect()
		var area: float = float(img.get_width() * img.get_height())
		var fill: float = float(used.size.x * used.size.y) / maxf(1.0, area)
		_check(
			"hornet keeps original wide swarm " + path.get_file(),
			used.size.x >= 40 and used.size.y <= 24,  # original wide swarm, never stretched (Nathan 2026-12-31)
			"fill=%.2f used=%s" % [fill, used]
		)
		_check("hornet native 48×48 " + path.get_file(), img.get_width() == 48 and img.get_height() == 48)


func _first_tex(n: Node) -> TextureRect:
	for c in _walk(n):
		if c is TextureRect and (c as TextureRect).texture != null:
			return c as TextureRect
	return null


func _walk(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out


func _rect_inside(r: Rect2, view: Vector2, pad: float) -> bool:
	return r.position.x >= -pad \
		and r.position.y >= -pad \
		and r.end.x <= view.x + pad \
		and r.end.y <= view.y + pad
