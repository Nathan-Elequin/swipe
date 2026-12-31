extends SceneTree
## Locked Dec 24 New Unlocks restore — shared trunk + spotlight view on all routes.
## Run: godot --headless --path . --script res://scripts/dev/unlock_reveal_locked_selftest.gd
## Expect: UNLOCK_REVEAL_LOCKED_OK

const BR := preload("res://scripts/bucket_reveal.gd")
const VIEW := preload("res://scripts/ui/unlock_reveal_view.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const WILL := preload("res://scripts/ui/will_reveal_card.gd")
const VIEWPORT := Vector2(1680, 1040)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEWPORT.x), int(VIEWPORT.y)))
	await process_frame
	failed = _src_contracts() or failed
	failed = await _bucket_routes() or failed
	failed = await _will_route() or failed
	failed = await _containment_cases() or failed
	print("UNLOCK_REVEAL_LOCKED_FAIL" if failed else "UNLOCK_REVEAL_LOCKED_OK")
	quit(1 if failed else 0)


func _check(failed_in: bool, name: String, ok: bool, detail: String = "") -> bool:
	if ok:
		print("OK ", name)
		return failed_in
	print("FAIL ", name, (" — " + detail) if detail != "" else "")
	return true


func _src_contracts() -> bool:
	var failed_local := false
	var view := FileAccess.get_file_as_string("res://scripts/ui/unlock_reveal_view.gd")
	var br := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	var will := FileAccess.get_file_as_string("res://scripts/ui/will_reveal_card.gd")
	var style := FileAccess.get_file_as_string("res://scripts/ui/unlock_reveal_style.gd")
	failed_local = _check(failed_local, "view.exists", view.find("HeirloomTrunkPanel") >= 0) or failed_local
	failed_local = _check(failed_local, "view.stage", view.find("SpotlightStagePanel") >= 0) or failed_local
	failed_local = _check(failed_local, "view.no_giant_star", view.find("new_star") < 0 and view.find("STAR") < 0) or failed_local
	failed_local = _check(failed_local, "style.beams", style.find("draw_spotlight_beam") >= 0) or failed_local
	failed_local = _check(failed_local, "bucket.uses_view", br.find("unlock_reveal_view") >= 0) or failed_local
	failed_local = _check(failed_local, "bucket.portal_only", br.find("portal_only") >= 0) or failed_local
	failed_local = _check(failed_local, "will.uses_view", will.find("UnlockRevealView") >= 0 or will.find("unlock_reveal_view") >= 0) or failed_local
	failed_local = _check(failed_local, "stat_icon_shared", FileAccess.file_exists("res://scripts/ui/unlock_stat_icon.gd")) or failed_local
	failed_local = _check(failed_local, "no_tier_literal", view.find("text = \"Tier\"") < 0) or failed_local
	return failed_local


func _fake_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.2, 0.15, 1))
	return ImageTexture.create_from_image(img)


func _item(id: String, tier: int) -> Dictionary:
	return {"kind": "Loot", "id": id, "name": id.capitalize(), "tier": tier, "ability": "Block 2. Keep.", "tex": _fake_tex()}


func _foe(id: String, tier: int) -> Dictionary:
	return {"kind": "Foe", "id": id, "name": id.capitalize(), "tier": tier, "hp": "4", "atk": "3", "ability": "Attack 2", "call": "Call", "tex": _fake_tex()}


func _wait_frames(n: int = 6) -> void:
	for _i in n:
		await process_frame


func _bucket_routes() -> bool:
	var failed_local := false
	var host := Control.new()
	host.size = VIEWPORT
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	br.size = VIEWPORT
	br.visible = true

	## Full mixed pool sample.
	var entries: Array = []
	for i in 8:
		entries.append(_item("item_%d" % i, (i % 3) + 1))
	for i in 7:
		entries.append(_foe("foe_%d" % i, (i % 3) + 1))
	br.call("_apply_portal_ctx", {})
	var loot: Array = []
	var foes: Array = []
	for e in entries:
		(foes if str(e.kind) == "Foe" else loot).append(e)
	br._fill_tiers(br._loot_grids, loot, 0)
	br._fill_tiers(br._foe_grids, foes, 0)
	await _wait_frames(8)
	failed_local = _check(failed_local, "bucket.trunk", br._view != null and br._view.trunk_panel != null and br._view.trunk_panel.visible) or failed_local
	failed_local = _check(failed_local, "bucket.stage", br._view != null and br._view.stage_panel != null and br._view.stage_panel.visible) or failed_local
	failed_local = _check(failed_local, "bucket.stage_no_trunk", br._view.stage_has_no_trunk()) or failed_local
	failed_local = _check(failed_local, "bucket.reachable", br._view.reachable_count() == entries.size(), str(br._view.reachable_count())) or failed_local
	failed_local = _check(failed_local, "bucket.pages", br._view.page_count() >= 2, str(br._view.page_count())) or failed_local

	## Items only.
	br._fill_tiers(br._loot_grids, [_item("boot", 1), _item("net", 2)], 0)
	br._fill_tiers(br._foe_grids, [], 0)
	await _wait_frames(6)
	failed_local = _check(failed_local, "items_only.trunk", br._view.trunk_panel.visible) or failed_local
	failed_local = _check(failed_local, "items_only.stage_hidden", not br._view.stage_panel.visible) or failed_local

	## Monsters only.
	br._fill_tiers(br._loot_grids, [], 0)
	br._fill_tiers(br._foe_grids, [_foe("goblin", 1), _foe("dragon", 3)], 0)
	await _wait_frames(6)
	failed_local = _check(failed_local, "mons_only.stage", br._view.stage_panel.visible) or failed_local
	failed_local = _check(failed_local, "mons_only.trunk_hidden", not br._view.trunk_panel.visible) or failed_local

	## Portal biome — no trunk/stage.
	br.call("_apply_portal_ctx", {
		"biome_name": "Cinder Forge",
		"biome_slug": "cinder",
		"stirring": [{"name": "Witch", "tex": _fake_tex(), "rank": 2}],
	})
	await _wait_frames(4)
	failed_local = _check(failed_local, "portal.hides_view", br._view != null and br._view.visible == false) or failed_local
	failed_local = _check(failed_local, "portal.stirring", br._stirring != null and br._stirring.visible) or failed_local

	host.queue_free()
	await process_frame
	return failed_local


func _will_route() -> bool:
	var failed_local := false
	var host := Control.new()
	host.size = VIEWPORT
	root.add_child(host)
	var card = WILL.new()
	host.add_child(card)
	card.setup()
	var items := [{"kind": "item", "id": "boot", "name": "Boot", "line": "Defeat.", "rank": 1, "tex": _fake_tex()}]
	var mons := [{"kind": "monster", "id": "goblin", "name": "Goblin", "line": "Attack.", "rank": 1, "hp": "3", "atk": "2", "tex": _fake_tex()}]
	card._progress = {"n": 1, "total": 10, "timeline": {"n": 1, "total": 10, "segments": [], "left": -1, "area": "", "final": true, "items_before": 0, "monsters_before": 0, "items_total": 1, "monsters_total": 1}}
	card._lay_unlocks(items, mons)
	await _wait_frames(8)
	failed_local = _check(failed_local, "will.view_visible", card._unlock_view != null and card._unlock_view.visible) or failed_local
	failed_local = _check(failed_local, "will.trunk", card._unlock_view.trunk_panel != null and card._unlock_view.trunk_panel.visible) or failed_local
	failed_local = _check(failed_local, "will.stage", card._unlock_view.stage_panel != null and card._unlock_view.stage_panel.visible) or failed_local
	failed_local = _check(failed_local, "will.stage_no_trunk", card._unlock_view.stage_has_no_trunk()) or failed_local
	card._lay_biome()
	await _wait_frames(4)
	failed_local = _check(failed_local, "will.biome_hides_view", card._unlock_view.visible == false) or failed_local
	host.queue_free()
	await process_frame
	return failed_local


func _containment_cases() -> bool:
	var failed_local := false
	var host := Control.new()
	host.size = VIEWPORT
	root.add_child(host)
	var view = VIEW.new()
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.build()
	view.size = VIEWPORT
	## Pool-ish: 17 items + 14 monsters.
	var items: Array = []
	var mons: Array = []
	for i in 17:
		items.append({"kind": "item", "id": "i%d" % i, "name": "Item %d Long Name" % i, "rank": (i % 3) + 1, "ability": "Block %d. Keep. Spin." % ((i % 4) + 1), "tex": _fake_tex()})
	for i in 14:
		mons.append({"kind": "monster", "id": "m%d" % i, "name": "Monster %d" % i, "rank": (i % 3) + 1, "hp": str(2 + i % 5), "atk": str(1 + i % 4), "ability": "When you Spin me, Attack %d" % ((i % 3) + 1), "call": "Call", "tex": _fake_tex()})
	view.set_entries(items, mons)
	await _wait_frames(10)
	failed_local = _check(failed_local, "pool1.reachable", view.reachable_count() == 31, str(view.reachable_count())) or failed_local
	failed_local = _check(failed_local, "pool1.pages", view.page_count() >= 5, str(view.page_count())) or failed_local
	var seen := 0
	for p in view.page_count():
		view.goto_page(p)
		await _wait_frames(6)
		seen += view.card_controls().size()
		var report: Dictionary = await view.assert_layout_ok()
		failed_local = _check(failed_local, "pool1.page_%d.layout" % p, bool(report.get("ok", false)), str(report.get("issues", []))) or failed_local
		## Every card rect inside viewport.
		for c in view.card_controls():
			var r: Rect2 = (c as Control).get_global_rect()
			failed_local = _check(failed_local, "pool1.card_in_view", r.position.x >= -1 and r.end.x <= VIEWPORT.x + 1 and r.position.y >= -1 and r.end.y <= VIEWPORT.y + 1, str(r)) or failed_local
	failed_local = _check(failed_local, "pool1.all_pages_have_cards", seen >= 31, str(seen)) or failed_local
	host.queue_free()
	await process_frame
	return failed_local
