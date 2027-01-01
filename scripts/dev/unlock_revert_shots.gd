extends SceneTree
## Capture 1680×1040 unlock screenshots with REAL Pool 1 / Will catalog data.
## MUST run windowed (xvfb + opengl3) — headless dummy viewport gives null texture.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy -s res://scripts/dev/unlock_revert_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT_DIR := "user://unlock_revert_shots"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20260101-unlock-reveal-revert/shots"
const ARTIFACTS := "/opt/cursor/artifacts/unlock-revert"

var lib
var main


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)

	lib = LIB.new()
	if not await lib.boot(self):
		print("UNLOCK_REVERT_SHOTS_FAIL main boot")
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
	print("POOL1 loot=%d foes=%d" % [loot.size(), foes.size()])
	if loot.is_empty() or foes.is_empty():
		print("UNLOCK_REVERT_SHOTS_FAIL empty pool1")
		quit(1)
		return

	if main._bucket_reveal == null:
		print("UNLOCK_REVERT_SHOTS_FAIL no bucket_reveal")
		quit(1)
		return

	## --- Pool 1 mid-fly-out ---
	var br = main._bucket_reveal
	br.visible = true
	br.set_process(true)
	br.process_mode = Node.PROCESS_MODE_ALWAYS
	br._playing = true
	br._go = false
	br.call("_fit")
	br.call("_apply_portal_ctx", {})
	br._title.modulate.a = 1.0
	br._next.modulate.a = 0.0
	br._next.disabled = true
	br._anim_slots.clear()
	var cards: Array = []
	cards.append_array(br.call("_fill_tiers", br._loot_grids, loot, 1))
	cards.append_array(br.call("_fill_tiers", br._foe_grids, foes, 1))
	if br._item_trunk_host != null:
		br._item_trunk_host.visible = true
	if br._item_trunk != null:
		br._item_trunk.modulate.a = 1.0
		br._item_trunk.visible = true
	br._fitted = Vector2(-1, -1)
	br.call("_fit_cards")
	if br.has_method("_place_trunk_overlay"):
		br.call("_place_trunk_overlay")
	if br._foe_beams != null:
		br._foe_beams.strength = 1.0
	if br.has_method("_refresh_foe_beams"):
		br.call("_refresh_foe_beams")
	await _frames(12)
	## Kick fly and freeze mid-arc (card-back ghosts + open trunk still up).
	br._fly_items_from_trunk(cards)
	## Sample while several ghosts are still arcing (staggered starts).
	await _frames(22)
	if br.has_method("_refresh_foe_beams"):
		br.call("_refresh_foe_beams")
	await _frames(2)
	await _shot("01_pool1_mid_fly.png")

	## Finish fly, clear any leftover ghosts, then force settled readable state.
	Engine.time_scale = 12.0
	await _frames(220)
	Engine.time_scale = 1.0
	if br._fly_layer != null:
		for g in br._fly_layer.get_children():
			g.queue_free()
	await _frames(2)
	for c in cards:
		var slot: Control = c.get("slot")
		if slot == null:
			continue
		slot.top_level = false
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
	if br._item_trunk_host != null:
		br._item_trunk_host.visible = false
	if br._foe_beams != null:
		br._foe_beams.strength = 1.0
	if br.has_method("_refresh_foe_beams"):
		br.call("_refresh_foe_beams")
	br._next.modulate.a = 1.0
	br._next.disabled = false
	await _frames(14)
	await _shot("02_pool1_settled.png")
	br.visible = false
	br._playing = false

	## --- Will mid-fly + settled (monster + item) ---
	if main.will_card == null:
		main.will_card = (load("res://scripts/ui/will_reveal_card.gd") as GDScript).new()
		main.add_child(main.will_card)
	var card = main.will_card
	card.sfx_node = main.sfx
	var will_cards: Array = [_will_item(loot[0]), _will_monster(foes[0])]
	var progress := {
		"n": 1,
		"total": 12,
		"left": 11,
		"area": "Verdant Hollow",
		"timeline": {
			"segments": [],
			"total": 12,
			"n": 1,
			"left": 11,
			"area": "Verdant Hollow",
			"final": false,
			"items_before": 0,
			"monsters_before": 0,
			"items_total": 1,
			"monsters_total": 1,
		},
	}
	## Start play without waiting for clicks — we drive summon/skip ourselves.
	card.play(will_cards, {}, "", func(_n): pass, progress)
	await _frames(30)
	## Cut the intro and run a summon we can freeze mid-arc.
	card._step_gen += 1
	card._busy = true
	card._revealing = true
	var gen: int = card._step_gen
	var mine: int = card._showing
	if card._slots.is_empty():
		card.call("_lay_unlocks", [will_cards[0]], [will_cards[1]])
		await _frames(4)
	card._chest.visible = true
	card._chest.modulate.a = 1.0
	card.call_deferred("_summon_pair", 0, gen, mine)
	await _frames(12)
	await _shot("03_will_mid_fly.png")
	Engine.time_scale = 8.0
	await _frames(100)
	Engine.time_scale = 1.0
	## Settled face-up — force monster cone + floor pool on.
	if card.has_method("skip_to"):
		card.skip_to(card._slots.size())
	await _frames(10)
	for cand in card._slots:
		if str(cand.kind) == "monster" and cand.has_method("fade_spotlight"):
			cand.fade_spotlight(1.0, 0.0)
			if cand._spotlight != null:
				cand._spotlight.visible = true
				cand._spotlight.queue_redraw()
	if card.has_method("_refresh_will_beams"):
		card.call("_refresh_will_beams")
	await _frames(10)
	await _shot("04_will_settled.png")
	## Hover a face-up card.
	for cand2 in card._slots:
		if cand2.flipped:
			if cand2.has_method("_on_in"):
				cand2._on_in()
			if main.has_method("_on_unlock_card_hovered"):
				main._on_unlock_card_hovered(str(cand2.kind), str(cand2.card_id), cand2)
			break
	await _frames(8)
	await _shot("05_will_settled_hover.png")

	_copy_out()
	print("UNLOCK_REVERT_SHOTS_OK")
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
