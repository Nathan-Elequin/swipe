extends SceneTree
## Headless 1680×1040 shots of the Carry-3 pack screen (0/1/3 picked + hover).
## Usage:
##   godot --path . --script res://scripts/dev/pack_screen_polish_shots.gd
##   PACK_SHOT_TAG=before|after  (default after)
## Prefer xvfb + opengl3 so ViewportTexture is real (pure --headless yields blank).
## Writes design/visual/pack_polish/<tag>-{0,1,3,hover}.png
## Also writes <tag>-sprites.png proving item icons resolve via dungeon_art.

const PACK_SCREEN := preload("res://scripts/cabin/pack_screen.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const OUT_DIR := "res://design/visual/pack_polish"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var tag := str(OS.get_environment("PACK_SHOT_TAG")).strip_edges()
	if tag == "":
		tag = "after"
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	var host := Control.new()
	host.name = "Host"
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var bg := ColorRect.new()
	bg.color = Color("100e0c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(bg)

	var cabin := _MockCabin.new()
	cabin.name = "MockCabin"
	host.add_child(cabin)

	var art = DUNGEON_ART.new()
	art.name = "DungeonArt"
	host.add_child(art)
	art.setup()

	var ui = PACK_SCREEN.new()
	host.add_child(ui)
	ui.setup(cabin, art, null)
	await process_frame
	await process_frame

	var items: Array = _pool_items()
	cabin.claimed["da_boot"] = true

	## 0 picked
	ui.open_overlay(items, [])
	await _settle()
	_shot(tag, "0")

	## Hover Boot on a clean pool (no chosen chrome stealing the eye).
	var hovered := _force_hover_middle(ui)
	await _settle()
	## Snap the lift tween so the shot shows the hovered scale, not mid-tween.
	if hovered != null:
		var bump := float(hovered.get_meta("pack_hover_bump", 1.03)) if hovered.has_meta("pack_hover_bump") else 1.03
		var rest_s: Vector2 = hovered.get("_rest_scale") as Vector2
		hovered.scale = rest_s * bump
	await process_frame
	_shot(tag, "hover")
	_clear_hover(ui)

	## 1 picked
	ui._toggle(101)
	await _settle()
	_shot(tag, "1")
	## Dedicated sprite-proof frame while icons are on screen.
	_shot(tag, "sprites")

	## 3 picked
	ui.open_overlay(items, [101, 202, 404])
	await _settle()
	_shot(tag, "3")

	print("PACK_POLISH_SHOTS_OK tag=%s" % tag)
	quit(0)


func _settle() -> void:
	for i in 6:
		await process_frame


func _shot(tag: String, kind: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:
		print("PACK_POLISH_SHOTS_FAIL no viewport image")
		quit(1)
		return
	if img.get_size() != Vector2i(1680, 1040):
		img.resize(1680, 1040, Image.INTERPOLATE_NEAREST)
	var abs_path := ProjectSettings.globalize_path("%s/%s-%s.png" % [OUT_DIR, tag, kind])
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err := img.save_png(abs_path)
	print("shot %s-%s → %s (%s)" % [tag, kind, abs_path, err])


func _force_hover_middle(ui) -> Control:
	var pool: Control = ui.get_node_or_null("LeavePool") as Control
	if pool == null:
		pool = ui.find_child("LeavePool", true, false) as Control
	if pool == null:
		return null
	var cards: Array = []
	_collect_cards(pool, cards)
	if cards.is_empty():
		return null
	## Prefer Boot (da_boot) so the after-hover shot matches Nathan's brief.
	var mid: Control = cards[mini(1, cards.size() - 1)]
	for c in cards:
		if str(c.card_id) == "da_boot":
			mid = c
			break
	## Clear other cells' chosen/hover chrome so Boot's in-cell hover reads clearly.
	var pool_host: Control = mid.get_parent().get_parent() as Control if mid.get_parent() else null
	if pool_host:
		for wrap0 in pool_host.get_children():
			if wrap0 is Control:
				(wrap0 as Control).z_index = 0
				var other_rim: CanvasItem = wrap0.get_node_or_null("HoverRim") as CanvasItem
				if other_rim:
					other_rim.visible = false
	if mid.has_method("_on_in"):
		mid.call("_on_in")
	elif mid.has_signal("hovered"):
		mid.emit_signal("hovered")
	## Raise wrap z so hover reads in the shot even without scale.
	var wrap: Control = mid.get_parent() as Control
	if wrap:
		wrap.z_index = 20
		var rim: CanvasItem = wrap.get_node_or_null("HoverRim") as CanvasItem
		if rim:
			rim.visible = true
	return mid


func _clear_hover(ui) -> void:
	var pool: Control = ui.find_child("LeavePool", true, false) as Control
	if pool == null:
		return
	var cards: Array = []
	_collect_cards(pool, cards)
	for c in cards:
		if c.has_method("_on_out"):
			c.call("_on_out")
		var wrap: Control = c.get_parent() as Control
		if wrap:
			wrap.z_index = 0
			var rim: CanvasItem = wrap.get_node_or_null("HoverRim") as CanvasItem
			if rim:
				rim.visible = false


func _collect_cards(node: Node, out: Array) -> void:
	for ch in node.get_children():
		if ch is Control and ch.get_script() == ITEM_CARD:
			out.append(ch)
		_collect_cards(ch, out)


func _pool_items() -> Array:
	return [
		{"uid": 101, "card_id": "crossbow", "name": "Crossbow", "ability": "Deal 3. Pick a seat.", "number": "3", "pack_tier": 2, "tier": 2, "pool": 2},
		{"uid": 202, "card_id": "da_boot", "name": "Boot", "ability": "Defeat if Attack is 1 or less.", "number": "", "pack_tier": 1, "tier": 1, "pool": 1},
		{"uid": 303, "card_id": "net", "name": "Net", "ability": "Spin again.", "number": "", "pack_tier": 1, "tier": 1, "pool": 1},
		{"uid": 404, "card_id": "longbow", "name": "Longbow", "ability": "Deal 5 Attack to the monster directly across from you.", "number": "5", "pack_tier": 2, "tier": 2, "pool": 2},
		{"uid": 505, "card_id": "throwing_knife", "name": "Throwing Knife", "ability": "ATK 3, or ATK 1 and Keep this Item.", "number": "3", "pack_tier": 1, "tier": 1, "pool": 1},
		{"uid": 606, "card_id": "counting_beads", "name": "Counting Beads", "ability": "(1), (2), (3), (4) or (5) ATK.", "number": "", "pack_tier": 2, "tier": 2, "pool": 2},
	]


class _MockCabin extends Node:
	var claimed: Dictionary = {}
	var items_by_id: Dictionary = {
		"crossbow": {"id": "crossbow", "pool": 2, "status": "live", "name": "Crossbow"},
		"da_boot": {"id": "da_boot", "pool": 1, "status": "live", "name": "Boot"},
		"net": {"id": "net", "pool": 1, "status": "live", "name": "Net"},
		"longbow": {"id": "longbow", "pool": 2, "status": "live", "name": "Longbow"},
		"throwing_knife": {"id": "throwing_knife", "pool": 1, "status": "live", "name": "Throwing Knife"},
		"counting_beads": {"id": "counting_beads", "pool": 2, "status": "live", "name": "Counting Beads"},
	}
	var sfx = null
	var swiped: Dictionary = {}
	func is_cabinet_claimed(id: String) -> bool:
		return bool(claimed.get(str(id), false))
	func is_swiped(id: String) -> bool:
		return bool(swiped.get(str(id), false)) or is_cabinet_claimed(id)
