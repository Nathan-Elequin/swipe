extends SceneTree
## Capture 1680×1040 unlock screenshots with REAL Pool 1 / Will catalog data.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy -s res://scripts/dev/unlock_strip_shots.gd
##
## Optional env UNLOCK_STRIP_TAG=before|after (default after).

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT_DIR := "user://unlock_strip_shots"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20260101-unlock-strip/shots"
const ARTIFACTS := "/opt/cursor/artifacts/unlock-strip"

var lib
var main
var _tag := "after"


func _init() -> void:
	var env_tag := OS.get_environment("UNLOCK_STRIP_TAG").strip_edges()
	if env_tag != "":
		_tag = env_tag
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)

	lib = LIB.new()
	if not await lib.boot(self):
		print("UNLOCK_STRIP_SHOTS_FAIL main boot")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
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
	print("POOL1 loot=%d foes=%d tag=%s" % [loot.size(), foes.size(), _tag])
	if loot.is_empty() or foes.is_empty():
		print("UNLOCK_STRIP_SHOTS_FAIL empty pool1")
		quit(1)
		return

	if main._bucket_reveal == null:
		print("UNLOCK_STRIP_SHOTS_FAIL no bucket_reveal")
		quit(1)
		return

	## --- Pool 1 settled ---
	var br = main._bucket_reveal
	br.visible = true
	br.set_process(true)
	br.process_mode = Node.PROCESS_MODE_ALWAYS
	br._playing = true
	br._go = false
	br.call("_fit")
	br.call("_apply_portal_ctx", {})
	br._title.modulate.a = 1.0
	br._next.modulate.a = 1.0
	br._next.disabled = false
	br._anim_slots.clear()
	var cards: Array = []
	cards.append_array(br.call("_fill_tiers", br._loot_grids, loot, 1))
	cards.append_array(br.call("_fill_tiers", br._foe_grids, foes, 1))
	br._fitted = Vector2(-1, -1)
	br.call("_fit_cards")
	await _frames(10)
	for c in cards:
		var slot: Control = c.get("slot")
		if slot == null:
			continue
		slot.modulate.a = 1.0
		slot.scale = Vector2.ONE
		slot.rotation = 0.0
		br.call("_mark_revealed", slot.get_meta("panel") if slot.has_meta("panel") else null)
		var tex: TextureRect = c.get("tex")
		if tex != null:
			tex.modulate = Color.WHITE
		if c.has("name") and c["name"] is CanvasItem:
			(c["name"] as CanvasItem).modulate.a = 1.0
		if slot.has_meta("stats"):
			(slot.get_meta("stats") as CanvasItem).modulate.a = 1.0
		if slot.has_meta("chips"):
			(slot.get_meta("chips") as CanvasItem).modulate.a = 1.0
	await _frames(14)
	await _shot("%s_pool1_settled.png" % _tag)
	br.visible = false
	br._playing = false

	## --- Will mid-flip + settled (monster + item) ---
	if main.will_card == null:
		main.will_card = (load("res://scripts/ui/will_reveal_card.gd") as GDScript).new()
		main.add_child(main.will_card)
	var card = main.will_card
	card.sfx_node = main.sfx
	var will_cards: Array = [_will_item(loot[0]), _will_monster(foes[0])]
	var where_line := "New threats join the mountain: Goblin.  New finds for your next soup: Boot.  Unlock 1 of 77."
	var progress := {
		"n": 1,
		"total": 77,
		"left": 76,
		"area": "Verdant Hollow",
		"timeline": {
			"segments": [],
			"total": 77,
			"n": 1,
			"left": 76,
			"area": "Verdant Hollow",
			"final": false,
			"items_before": 0,
			"monsters_before": 0,
			"items_total": 1,
			"monsters_total": 1,
		},
	}
	card.play(will_cards, {}, where_line, func(_n): pass, progress)
	await _frames(30)
	card._step_gen += 1
	card._busy = true
	card._revealing = true
	var gen: int = card._step_gen
	var mine: int = card._showing
	if card._slots.is_empty():
		card.call("_lay_unlocks", [will_cards[0]], [will_cards[1]])
		await _frames(4)
	card.call_deferred("_summon_pair", 0, gen, mine)
	await _frames(18)
	if not card._slots.is_empty():
		var s0 = card._slots[0]
		if s0.kind == "item":
			card._busy = true
			card.call_deferred("_flip_item", s0, gen, mine)
			await _frames(10)
	await _shot("%s_will_mid_flip.png" % _tag)
	Engine.time_scale = 8.0
	await _frames(120)
	Engine.time_scale = 1.0
	if card.has_method("skip_to"):
		card.skip_to(card._slots.size())
	await _frames(16)
	await _shot("%s_will_settled.png" % _tag)

	_copy_out()
	print("UNLOCK_STRIP_SHOTS_OK tag=%s" % _tag)
	OS.kill(OS.get_process_id())


func _will_item(e: Dictionary) -> Dictionary:
	return {
		"id": str(e.get("id", "")),
		"kind": "item",
		"name": str(e.get("name", "")),
		"rank": clampi(int(e.get("tier", 1)), 1, 3),
		"tex": e.get("tex", null),
		"line": str(e.get("ability", "")),
		"frames": [],
	}


func _will_monster(e: Dictionary) -> Dictionary:
	return {
		"id": str(e.get("id", "")),
		"kind": "monster",
		"name": str(e.get("name", "")),
		"rank": clampi(int(e.get("tier", 1)), 1, 3),
		"tex": e.get("tex", null),
		"line": str(e.get("ability", "")),
		"call": str(e.get("call", "")),
		"hp": str(e.get("hp", "")),
		"atk": str(e.get("atk", "")),
		"frames": [],
	}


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
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), "%s/%s" % [OUT_REPO, name])
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), "%s/%s" % [ARTIFACTS, name])
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())


func _copy_out() -> void:
	var src := ProjectSettings.globalize_path(OUT_DIR)
	for dest in [OUT_REPO, ARTIFACTS]:
		DirAccess.make_dir_recursive_absolute(dest)
		var d := DirAccess.open(src)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if f.ends_with(".png"):
				DirAccess.copy_absolute("%s/%s" % [src, f], "%s/%s" % [dest, f])
			f = d.get_next()
