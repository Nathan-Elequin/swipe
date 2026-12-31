extends SceneTree
## Capture 1680×1040 staged unlock screenshots for the locked two-panel restore.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 -s res://scripts/dev/unlock_reveal_shots.gd
##
## Writes under user://unlock_reveal_shots/ and copies to playtest/repot/outbox when possible.

const BR := preload("res://scripts/bucket_reveal.gd")
const WILL := preload("res://scripts/ui/will_reveal_card.gd")
const OUT_DIR := "user://unlock_reveal_shots"
const VIEWPORT := Vector2i(1680, 1040)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.size = Vector2(VIEWPORT)
	root.add_child(host)

	var br = BR.new()
	host.add_child(br)
	br.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	br.size = Vector2(VIEWPORT)
	br.visible = true
	br.set_process(true)
	await _frames(4)

	var items: Array = []
	var foes: Array = []
	for i in 17:
		items.append(_item("item_%d" % i, (i % 3) + 1))
	for i in 14:
		foes.append(_foe("foe_%d" % i, (i % 3) + 1))

	## Full post-tutorial first page — settle so VERIFY shots show full cards.
	br.call("_apply_portal_ctx", {})
	br._title.text = "The dungeon grows more dangerous."
	br._fill_tiers(br._loot_grids, items, 0)
	br._fill_tiers(br._foe_grids, foes, 0)
	br._next.disabled = false
	br._next.modulate.a = 1.0
	await _frames(8)
	_settle(br)
	await _frames(4)
	await _shot("01_pool1_first_page_staged.png")
	await _shot("01_pool1_first_page.png")

	## Last page.
	if br._view != null:
		br._view.goto_page(br._view.page_count() - 1)
	await _frames(6)
	_settle(br)
	await _frames(4)
	await _shot("02_pool1_last_page_staged.png")
	await _shot("02_pool1_last_page.png")

	## Items only.
	br._fill_tiers(br._loot_grids, items.slice(0, 3), 0)
	br._fill_tiers(br._foe_grids, [], 0)
	await _frames(6)
	_settle(br)
	await _frames(4)
	await _shot("03_items_only_staged.png")
	await _shot("05_items_only.png")

	## Monsters only.
	br._fill_tiers(br._loot_grids, [], 0)
	br._fill_tiers(br._foe_grids, foes.slice(0, 3), 0)
	await _frames(6)
	_settle(br)
	await _frames(4)
	await _shot("04_monsters_only_staged.png")
	await _shot("06_monsters_only.png")

	## Portal biome unchanged.
	br.call("_apply_portal_ctx", {
		"biome_name": "Crystal Cavern",
		"biome_slug": "crystal",
		"progress": "0/5",
		"reminder": "Find 5 unique things.",
		"stirring": [
			{"name": "Witch", "tex": _tex(), "rank": 2},
			{"name": "Dragon", "tex": _tex(), "rank": 3},
		],
	})
	br._next.modulate.a = 1.0
	await _frames(8)
	await _shot("05_biome_portal_staged.png")
	await _shot("07_biome_portal.png")

	## Mixed mid-reveal (animation in flight) then settled hover-ready.
	br.call("_apply_portal_ctx", {})
	br._fill_tiers(br._loot_grids, items.slice(0, 3), 0)
	br._fill_tiers(br._foe_grids, foes.slice(0, 3), 0)
	await _frames(6)
	await _shot("06_mixed_hover_ready_staged.png")
	_settle(br)
	await _frames(4)
	await _shot("04_will_settled_hover.png")

	## Will notch path — mid animation + settled.
	br.visible = false
	var card = WILL.new()
	host.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.size = Vector2(VIEWPORT)
	card.visible = true
	if card.has_method("setup"):
		card.setup()
	await _frames(6)
	var will_items: Array = [
		_item("Boot", 1),
		_item("Net", 1),
		_item("Shield", 2),
	]
	var will_mons: Array = [
		_foe("Goblin", 1),
		_foe("Hornet", 2),
		_foe("Dragon", 3),
	]
	## Drive unlocks layout directly (skip full play orchestration).
	if card.has_method("_lay_unlocks"):
		card.call("_lay_unlocks", will_items, will_mons)
	await _frames(8)
	await _shot("03_will_mid.png")
	if card._unlock_view != null:
		card._unlock_view._kill_active_tweens()
		card._unlock_view._reveal_all_immediate()
	await _frames(6)
	await _shot("03_will_settled.png")
	## Prefer settled Will as the hover-ready plate when available.
	await _shot("04_will_settled_hover.png")

	_copy_to_repo()
	print("UNLOCK_REVEAL_SHOTS_OK dir=", ProjectSettings.globalize_path(OUT_DIR))
	quit(0)


func _settle(br) -> void:
	if br != null and br._view != null:
		br._view._kill_active_tweens()
		br._view._reveal_all_immediate()


func _item(id: String, tier: int) -> Dictionary:
	return {
		"kind": "Loot",
		"id": id.to_lower().replace(" ", "_"),
		"name": id.replace("_", " ").capitalize(),
		"tier": tier,
		"ability": "Block 2. Keep. Neighbor.",
		"tex": _tex(),
	}


func _foe(id: String, tier: int) -> Dictionary:
	return {
		"kind": "Foe",
		"id": id.to_lower().replace(" ", "_"),
		"name": id.replace("_", " ").capitalize(),
		"tier": tier,
		"hp": "5",
		"atk": "3",
		"ability": "When you Spin me, Attack 2",
		"call": "Call",
		"tex": _tex(),
	}


func _tex() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.3, 0.2, 1))
	return ImageTexture.create_from_image(img)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		print("SHOT_FAIL ", name)
		return
	var path := "%s/%s" % [OUT_DIR, name]
	img.save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path), " ", img.get_width(), "x", img.get_height())


func _copy_to_repo() -> void:
	var src := ProjectSettings.globalize_path(OUT_DIR)
	var dest := ProjectSettings.globalize_path("res://playtest/repot/outbox/REQ-20261231-unlock-reveal-locked/shots")
	DirAccess.make_dir_recursive_absolute(dest)
	var d := DirAccess.open(src)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if f.ends_with(".png"):
			DirAccess.copy_absolute("%s/%s" % [src, f], "%s/%s" % [dest, f])
		f = d.get_next()
