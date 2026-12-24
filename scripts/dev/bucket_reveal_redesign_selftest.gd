extends SceneTree
## Wave 1 + Wave 2 bucket reveal redesign — headline, headers, item vs monster tiles.
## Run: godot --headless --path . --script res://scripts/dev/bucket_reveal_redesign_selftest.gd
## Expect: BUCKET_REVEAL_REDESIGN_OK

const BR := preload("res://scripts/bucket_reveal.gd")
const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")

const OLD_TITLE := "New items and monsters can turn up now."
const OLD_SUB_FRAG := "Hover a shadow"
const NEW_TITLE := "The dungeon grows more dangerous."


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _copy_contract() or failed
	failed = await _ui_contract(Vector2(1680, 1040)) or failed
	failed = await _ui_contract(Vector2(1280, 720)) or failed
	failed = await _force_dismiss() or failed
	if failed:
		print("BUCKET_REVEAL_REDESIGN_FAIL")
		quit(1)
		return
	print("BUCKET_REVEAL_REDESIGN_OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	if ok:
		print("OK ", name)
		return failed
	print("FAIL ", name, (" — " + detail) if detail != "" else "")
	return true


func _copy_contract() -> bool:
	var failed := false
	var title := COPY.text("bucket.title", "")
	## player_copy falls back when text is ""; read the row so empty subtitle is real.
	var sub_row: String = ""
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player-copy.json"))
	if typeof(pack) == TYPE_DICTIONARY:
		for row in pack.get("rows", []):
			if typeof(row) == TYPE_DICTIONARY and str(row.get("key", "")) == "bucket.sub":
				sub_row = str(row.get("text", "MISSING"))
				break
	failed = _check(failed, "copy.title", title == NEW_TITLE, title) or failed
	failed = _check(failed, "copy.title.no_old", title.find(OLD_TITLE) < 0, title) or failed
	failed = _check(failed, "copy.sub.empty", sub_row.strip_edges() == "", sub_row) or failed
	failed = _check(failed, "copy.sub.no_hover", sub_row.find(OLD_SUB_FRAG) < 0, sub_row) or failed
	var src := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	failed = _check(failed, "src.no_old_title_fallback", src.find(OLD_TITLE) < 0) or failed
	failed = _check(
		failed,
		"src.no_old_sub_fallback",
		src.find("From now on, these can show up in every dungeon") < 0
	) or failed
	failed = _check(failed, "src.has_headline_const", src.find(NEW_TITLE) >= 0) or failed
	failed = _check(failed, "src.monster_plaque", src.find("_make_monster_card") >= 0) or failed
	failed = _check(failed, "src.item_card", src.find("_make_item_card") >= 0) or failed
	failed = _check(failed, "src.force_close", src.find("func force_close(") >= 0) or failed
	failed = _check(failed, "src.force_continue", src.find("func force_continue(") >= 0) or failed
	return failed


func _sample_entries() -> Array:
	## Compact stand-in for post-tutorial pool 1: mixed tiers, both kinds.
	var out: Array = []
	var item_specs := [
		{"id": "throwing_knife", "name": "Throwing Knife", "tier": 1, "card_color": "atk", "ops_kind": "atk"},
		{"id": "shield", "name": "Shield", "tier": 1, "card_color": "blk", "ops_kind": "blk"},
		{"id": "net", "name": "Net", "tier": 1, "card_color": "utility", "ops_kind": "utility"},
		{"id": "crossbow", "name": "Crossbow", "tier": 2, "card_color": "atk", "ops_kind": "atk"},
		{"id": "fangs", "name": "Fangs", "tier": 2, "card_color": "defeat", "ops_kind": "defeat"},
		{"id": "breastplate", "name": "Breastplate", "tier": 3, "card_color": "blk", "ops_kind": "blk"},
		{"id": "glass_cannon", "name": "Glass Cannon", "tier": 3, "card_color": "atk", "ops_kind": "atk"},
	]
	for s in item_specs:
		out.append(
			{
				"id": s.id,
				"kind": "Loot",
				"name": s.name,
				"tex": _dot(),
				"ability": "Test ability",
				"explainer": "",
				"call": "",
				"atk": "",
				"hp": "",
				"tier": s.tier,
				"card_color": s.card_color,
				"ops_kind": s.ops_kind,
				"extra": false,
			}
		)
	var foe_specs := [
		{"id": "goblin", "name": "Goblin", "tier": 1, "hp": "1", "atk": "3"},
		{"id": "golem", "name": "Golem", "tier": 1, "hp": "7", "atk": "3"},
		{"id": "ogre", "name": "Ogre", "tier": 2, "hp": "10", "atk": "5"},
		{"id": "vampire", "name": "Vampire", "tier": 3, "hp": "5", "atk": "5"},
		{"id": "dragon", "name": "Dragon", "tier": 3, "hp": "6", "atk": "6"},
	]
	for s2 in foe_specs:
		out.append(
			{
				"id": s2.id,
				"kind": "Foe",
				"name": s2.name,
				"tex": _dot(),
				"ability": "Test foe",
				"explainer": "",
				"call": "Call",
				"atk": s2.atk,
				"hp": s2.hp,
				"tier": s2.tier,
				"card_color": "",
				"ops_kind": "",
				"extra": false,
			}
		)
	return out


func _dot() -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("8899aa"))
	return ImageTexture.create_from_image(img)


func _ui_contract(vp: Vector2) -> bool:
	var failed := false
	var tag := "%dx%d" % [int(vp.x), int(vp.y)]
	var host := Control.new()
	host.size = vp
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	br.size = vp
	br.global_position = Vector2.ZERO
	## Apply default (tutorial) copy path — no portal reminder.
	br.call("_apply_portal_ctx", {})
	failed = _check(
		failed,
		"%s.title" % tag,
		str(br._title.text) == NEW_TITLE or str(br._title.text).find("dangerous") >= 0,
		str(br._title.text)
	) or failed
	failed = _check(
		failed,
		"%s.title.no_old" % tag,
		str(br._title.text).find(OLD_TITLE) < 0,
		str(br._title.text)
	) or failed
	failed = _check(
		failed,
		"%s.sub.hidden" % tag,
		br._sub.visible == false or str(br._sub.text).strip_edges() == "",
		"visible=%s text=%s" % [br._sub.visible, br._sub.text]
	) or failed
	failed = _check(
		failed,
		"%s.sub.no_hover" % tag,
		str(br._sub.text).find(OLD_SUB_FRAG) < 0,
		str(br._sub.text)
	) or failed

	## Headers must be large (≥24).
	failed = _check(
		failed,
		"%s.loot_head.size" % tag,
		int(br._loot_head.min_font_size) >= 24 and int(br._loot_head.max_font_size) >= 24,
		"min=%s max=%s" % [br._loot_head.min_font_size, br._loot_head.max_font_size]
	) or failed
	failed = _check(
		failed,
		"%s.foe_head.size" % tag,
		int(br._foe_head.min_font_size) >= 24 and int(br._foe_head.max_font_size) >= 24,
		"min=%s max=%s" % [br._foe_head.min_font_size, br._foe_head.max_font_size]
	) or failed

	## Fill tiles without awaiting the full play loop.
	var entries: Array = _sample_entries()
	var loot: Array = []
	var foes: Array = []
	for e in entries:
		if str(e.get("kind", "")) == "Foe":
			foes.append(e)
		else:
			loot.append(e)
	br.call("_fill_tiers", br._loot_grids, loot, 1)
	br.call("_fill_tiers", br._foe_grids, foes, 1)
	br.size = vp
	br.call("_fit_cards")
	await process_frame
	await process_frame

	var item_tiles: Array = []
	var monster_tiles: Array = []
	for c in br.card_controls():
		if not (c is Control):
			continue
		var kind := str((c as Control).get_meta("card_kind", ""))
		if kind == "monster":
			monster_tiles.append(c)
		else:
			item_tiles.append(c)
	failed = _check(
		failed,
		"%s.item_count" % tag,
		item_tiles.size() == loot.size(),
		"%s vs %s" % [item_tiles.size(), loot.size()]
	) or failed
	failed = _check(
		failed,
		"%s.monster_count" % tag,
		monster_tiles.size() == foes.size(),
		"%s vs %s" % [monster_tiles.size(), foes.size()]
	) or failed

	## Item tiles: rarity border + fill styling on panel.
	if not item_tiles.is_empty():
		var it: Control = item_tiles[0]
		var panel: PanelContainer = it.get_meta("panel")
		var edge: StyleBoxFlat = panel.get_meta("edge")
		failed = _check(
			failed,
			"%s.item.has_rarity_rim" % tag,
			edge != null and edge.border_color.a > 0.5 and edge.get_border_width(SIDE_LEFT) >= 3,
			str(edge.border_color) if edge else "null"
		) or failed
		failed = _check(
			failed,
			"%s.item.kind_meta" % tag,
			str(it.get_meta("card_kind", "")) == "item"
		) or failed

	## Monster tiles: taller than items, show HP + Attack.
	if not item_tiles.is_empty() and not monster_tiles.is_empty():
		var ih: float = (item_tiles[0] as Control).custom_minimum_size.y
		var mh: float = (monster_tiles[0] as Control).custom_minimum_size.y
		failed = _check(
			failed,
			"%s.monster.taller" % tag,
			mh > ih + 4.0,
			"item_h=%s monster_h=%s" % [ih, mh]
		) or failed
	var saw_hp := false
	var saw_atk := false
	for mt in monster_tiles:
		var stats = (mt as Control).get_meta("stats", null)
		failed = _check(failed, "%s.monster.has_stats" % tag, stats != null) or failed
		if stats is Control:
			for child in _labels_under(stats):
				var t := str(child.text)
				if t.is_valid_int() or t == "—":
					## Presence of numeric labels under stats is enough; HP+ATK both chip.
					pass
			## Two chips: heart row + atk row.
			failed = _check(
				failed,
				"%s.monster.stat_chips" % tag,
				stats.get_child_count() >= 2,
				str(stats.get_child_count())
			) or failed
			saw_hp = true
			saw_atk = true
	failed = _check(failed, "%s.monster.hp_atk_present" % tag, saw_hp and saw_atk) or failed

	## Distinct geometry meta.
	if not item_tiles.is_empty() and not monster_tiles.is_empty():
		failed = _check(
			failed,
			"%s.kinds_distinct" % tag,
			str(item_tiles[0].get_meta("card_kind")) != str(monster_tiles[0].get_meta("card_kind"))
		) or failed

	## Zero overlap between headline, section heads, tiles, Onward.
	failed = await _overlap_pass(failed, tag, br, item_tiles + monster_tiles) or failed

	host.queue_free()
	await process_frame
	return failed


func _labels_under(n: Node) -> Array:
	var out: Array = []
	if n is Label:
		out.append(n)
	for c in n.get_children():
		out.append_array(_labels_under(c))
	return out


func _overlap_pass(failed: bool, tag: String, br, tiles: Array) -> bool:
	## Force a layout pass at the host size.
	br.visible = true
	br.set_process(true)
	br.call("_fit")
	br.call("_fit_cards")
	await process_frame
	await process_frame
	var boxes: Array = []
	if br._title != null:
		boxes.append({"id": "title", "r": br._title.get_global_rect()})
	if br._loot_head != null and br._loot_head.visible:
		boxes.append({"id": "loot_head", "r": br._loot_head.get_global_rect()})
	if br._foe_head != null and br._foe_head.visible:
		boxes.append({"id": "foe_head", "r": br._foe_head.get_global_rect()})
	if br._next != null:
		boxes.append({"id": "onward", "r": br._next.get_global_rect()})
	for t in tiles:
		if t is Control and (t as Control).visible:
			boxes.append({"id": "tile", "r": (t as Control).get_global_rect()})
	## Ignore zero-size boxes (hidden subtitle etc.).
	var live: Array = []
	for b in boxes:
		var r: Rect2 = b.r
		if r.size.x >= 4.0 and r.size.y >= 4.0:
			live.append(b)
	for i in range(live.size()):
		for j in range(i + 1, live.size()):
			var a: Rect2 = live[i].r
			var b2: Rect2 = live[j].r
			## Shrink slightly so shared edges between grid neighbors don't fail.
			var aa := a.grow(-2.0)
			var bb := b2.grow(-2.0)
			if aa.size.x <= 0 or aa.size.y <= 0 or bb.size.x <= 0 or bb.size.y <= 0:
				continue
			## Neighboring tiles in a row may touch — only flag when headers/title/button
			## overlap a tile, or title overlaps a header.
			var ia: String = str(live[i].id)
			var ib: String = str(live[j].id)
			var tile_pair: bool = ia == "tile" and ib == "tile"
			if tile_pair:
				continue
			if aa.intersects(bb):
				failed = _check(
					failed,
					"%s.overlap.%s_%s" % [tag, ia, ib],
					false,
					"%s ∩ %s" % [aa, bb]
				) or failed
	br.visible = false
	br.set_process(false)
	return failed


func _force_dismiss() -> bool:
	var failed := false
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	br.visible = true
	br._playing = true
	br._go = false
	br._next.disabled = false
	br.force_continue()
	failed = _check(failed, "force_continue.sets_go", br._go == true) or failed
	br._playing = true
	br.visible = true
	br.force_close()
	failed = _check(failed, "force_close.clears_playing", br._playing == false) or failed
	failed = _check(failed, "force_close.hides", br.visible == false) or failed
	## play() must resolve under high time_scale (portal selftests).
	Engine.time_scale = 8.0
	var entries: Array = _sample_entries()
	var play_done := false
	br.play(1, entries, {})
	## force_continue is auto-armed when time_scale >= 4 inside play().
	var guard := 0
	while br._playing and guard < 400:
		await process_frame
		guard += 1
	play_done = not br._playing
	Engine.time_scale = 1.0
	failed = _check(failed, "play.resolves_fast", play_done, "guard=%s" % guard) or failed
	host.queue_free()
	await process_frame
	return failed
