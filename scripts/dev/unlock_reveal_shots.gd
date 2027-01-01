extends SceneTree
## Capture 1680×1040 unlock screenshots with REAL Pool 1 catalog entries + art.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy -s res://scripts/dev/unlock_reveal_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT_DIR := "user://unlock_reveal_shots"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20261231-unlock-reveal-locked/shots"

var lib
var main


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(OUT_REPO)

	lib = LIB.new()
	if not await lib.boot(self):
		print("UNLOCK_REVEAL_SHOTS_FAIL main boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	## Hide hub / cabin chrome that would steal the frame.
	for key in ["playtest_hub", "playtest_intro", "home_cabin", "campaign_map"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false

	var entries: Array = main._bucket_entries(1)
	var loot: Array = []
	var foes: Array = []
	for e in entries:
		if str(e.get("kind", "")) == "Foe":
			foes.append(e)
		else:
			loot.append(e)
	print("POOL1 loot=%d foes=%d" % [loot.size(), foes.size()])
	if loot.is_empty() or foes.is_empty():
		print("UNLOCK_REVEAL_SHOTS_FAIL empty pool1")
		quit(1)
		return

	## Ensure bucket reveal exists and is full-screen.
	if main._bucket_reveal == null:
		print("UNLOCK_REVEAL_SHOTS_FAIL no bucket_reveal")
		quit(1)
		return
	var br = main._bucket_reveal
	br.visible = true
	br.set_process(true)
	br.process_mode = Node.PROCESS_MODE_ALWAYS
	br.call("_fit")
	br.call("_apply_portal_ctx", {})
	br._title.text = str(br._title.text)
	br._next.disabled = false
	br._next.modulate.a = 1.0
	br._title.modulate.a = 1.0
	if br._view != null:
		br._view.visible = true
		if not br._view._built:
			br._view.build()
		br._view.set_entries(loot, foes)
	await _frames(10)
	_settle(br)
	await _frames(8)
	await _shot("01_pool1_first_page.png")
	await _shot("01_pool1_first_page_staged.png")

	## Last page.
	if br._view != null:
		br._view.goto_page(br._view.page_count() - 1)
		_settle(br)
	await _frames(8)
	await _shot("02_pool1_last_page.png")
	await _shot("02_pool1_last_page_staged.png")

	## Items only — wait for full-width panel layout before sizing the arc.
	br._view.set_entries(loot.slice(0, mini(3, loot.size())), [])
	await _frames(12)
	_settle(br)
	await _frames(10)
	await _shot("05_items_only.png")
	await _shot("03_items_only_staged.png")

	## Monsters only.
	br._view.set_entries([], foes.slice(0, mini(3, foes.size())))
	await _frames(12)
	_settle(br)
	await _frames(10)
	await _shot("06_monsters_only.png")
	await _shot("04_monsters_only_staged.png")

	## Biome portal unchanged.
	br.call("_apply_portal_ctx", {
		"biome_name": "Crystal Cavern",
		"biome_slug": "crystal",
		"progress": "0/5",
		"reminder": "Find 5 unique things.",
		"stirring": _stir_sample(foes),
	})
	br._next.modulate.a = 1.0
	br._title.modulate.a = 1.0
	await _frames(10)
	await _shot("07_biome_portal.png")
	await _shot("05_biome_portal_staged.png")

	## Mixed hover-ready (settled).
	br.call("_apply_portal_ctx", {})
	br._view.visible = true
	br._view.set_entries(loot.slice(0, mini(3, loot.size())), foes.slice(0, mini(3, foes.size())))
	_settle(br)
	await _frames(8)
	await _shot("06_mixed_hover_ready_staged.png")

	## Will notch — real cards via _will_show_notch.
	br.visible = false
	var will_items: Array = []
	var will_mons: Array = []
	for e2 in loot:
		if will_items.size() >= 2:
			break
		will_items.append(str(e2.get("id", "")))
	for e3 in foes:
		if will_mons.size() >= 2:
			break
		will_mons.append(str(e3.get("id", "")))
	main._campaign_on = true
	main._campaign.rules["will"]["on"] = true
	var notch := {
		"items": will_items,
		"monsters": will_mons,
		"opens": "",
		"pool": "b1",
		"rank": 1,
		"cost": 1,
		"at": 1,
	}
	main._will_show_notch(notch)
	await _until(func() -> bool: return main.will_card != null and main.will_card.is_open(), 240)
	await _until(func() -> bool:
		return main.will_card != null and main.will_card._unlock_view != null and main.will_card._unlock_view.visible
	, 240)
	await _frames(8)
	## Ensure the view is fitted inside the Will card before mid capture.
	if main.will_card != null and main.will_card.has_method("_fit_unlock_view_in_will"):
		main.will_card._fit_unlock_view_in_will()
		main.will_card._raise_will_chrome()
	await _frames(4)
	await _shot("03_will_mid.png")
	if main.will_card != null and main.will_card._unlock_view != null:
		var uv = main.will_card._unlock_view
		uv._kill_active_tweens()
		uv._reveal_all_immediate()
		uv._size_trunk()
		uv.call("_layout_item_arc")
		uv.call("_layout_monster_row")
		if main.will_card.has_method("_fit_unlock_view_in_will"):
			main.will_card._fit_unlock_view_in_will()
		if main.will_card.has_method("_finish_reveal"):
			main.will_card._finish_reveal()
		if main.will_card.has_method("_raise_will_chrome"):
			main.will_card._raise_will_chrome()
	await _frames(16)
	await _shot("03_will_settled.png")
	## Hover the first revealed item/monster for the hover shot.
	if main.will_card != null and main.will_card._unlock_view != null:
		var slots: Array = main.will_card._unlock_view._item_slots
		if slots.is_empty():
			slots = main.will_card._unlock_view._monster_slots
		if not slots.is_empty() and slots[0] is Control:
			var slot: Control = slots[0]
			if main.has_method("_on_unlock_card_hovered"):
				var entry: Dictionary = slot.get_meta("entry", {})
				main._on_unlock_card_hovered(str(slot.get_meta("card_kind", "item")), str(entry.get("id", "")), slot)
			elif slot.has_signal("mouse_entered"):
				slot.mouse_entered.emit()
	await _frames(6)
	await _shot("04_will_settled_hover.png")

	_copy_to_repo()
	_copy_will_to_artifacts()
	print("UNLOCK_REVEAL_SHOTS_OK dir=", ProjectSettings.globalize_path(OUT_DIR))
	OS.kill(OS.get_process_id())


func _stir_sample(foes: Array) -> Array:
	var out: Array = []
	for e in foes:
		if out.size() >= 2:
			break
		out.append({"name": str(e.get("name", "")), "tex": e.get("tex", null), "rank": int(e.get("tier", 1))})
	return out


func _settle(br) -> void:
	if br != null and br._view != null:
		br._view._kill_active_tweens()
		br._view._reveal_all_immediate()
		br._view._size_trunk()
		br._view.call("_layout_item_arc")
		br._view.call("_layout_monster_row")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _until(test: Callable, frames: int = 200) -> bool:
	for _i in frames:
		if test.call():
			return true
		await process_frame
	return test.call()


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		print("SHOT_FAIL ", name)
		return
	## Reject solid-black frames (broken Will / empty viewport).
	if _is_mostly_black(img):
		print("SHOT_BLACK ", name)
	var path := "%s/%s" % [OUT_DIR, name]
	img.save_png(path)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), "%s/%s" % [OUT_REPO, name])
	print("SHOT ", ProjectSettings.globalize_path(path), " ", img.get_width(), "x", img.get_height())


func _is_mostly_black(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	if w < 8 or h < 8:
		return true
	var dark := 0
	var samples := 0
	for y in range(0, h, maxi(1, h / 12)):
		for x in range(0, w, maxi(1, w / 12)):
			var c := img.get_pixel(x, y)
			samples += 1
			if c.r + c.g + c.b < 0.12:
				dark += 1
	return samples > 0 and float(dark) / float(samples) > 0.92


func _copy_to_repo() -> void:
	var src := ProjectSettings.globalize_path(OUT_DIR)
	var dest := OUT_REPO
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


## Fresh Will shots into /opt/cursor/artifacts (stale 17:22 copies must not linger).
func _copy_will_to_artifacts() -> void:
	var src := ProjectSettings.globalize_path(OUT_DIR)
	var dest := "/opt/cursor/artifacts/unlock-reveal"
	DirAccess.make_dir_recursive_absolute(dest)
	for name in ["03_will_mid.png", "03_will_settled.png", "04_will_settled_hover.png"]:
		var from_path := "%s/%s" % [src, name]
		if FileAccess.file_exists(from_path):
			DirAccess.copy_absolute(from_path, "%s/%s" % [dest, name])
			print("ARTIFACT ", dest, "/", name)
