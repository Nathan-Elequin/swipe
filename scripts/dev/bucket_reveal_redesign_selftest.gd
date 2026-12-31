extends SceneTree
## Wave 1 + Wave 2 bucket reveal redesign — headline, headers, item vs monster tiles.
## Run: godot --headless --path . --script res://scripts/dev/bucket_reveal_redesign_selftest.gd
## Expect: BUCKET_REVEAL_REDESIGN_OK

const BR := preload("res://scripts/bucket_reveal.gd")
const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")

const OLD_TITLE := "New items and monsters can turn up now."
const OLD_SUB_FRAG := "Hover a shadow"
## Live Spin copy (bucket.title). Fallback const in bucket_reveal.gd is the Dec-24 line.
const NEW_TITLE := "Grandpa's Will fills — new heirlooms await"
const FALLBACK_TITLE := "The dungeon grows more dangerous."


func _init() -> void:
	COPY.reload()
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _copy_contract() or failed
	failed = await _ui_contract(Vector2(1680, 1040)) or failed
	failed = await _ui_contract(Vector2(1280, 720)) or failed
	failed = await _ui_contract(Vector2(1920, 1080)) or failed
	failed = await _portal_ignition() or failed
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
	failed = _check(
		failed,
		"copy.title",
		title == NEW_TITLE or title == FALLBACK_TITLE or title.find("heirlooms") >= 0 or title.find("dangerous") >= 0,
		title
	) or failed
	failed = _check(failed, "copy.title.no_old", title.find(OLD_TITLE) < 0, title) or failed
	failed = _check(failed, "copy.sub.empty", sub_row.strip_edges() == "", sub_row) or failed
	failed = _check(failed, "copy.sub.no_hover", sub_row.find(OLD_SUB_FRAG) < 0, sub_row) or failed
	var src := FileAccess.get_file_as_string("res://scripts/bucket_reveal.gd")
	var view_src := FileAccess.get_file_as_string("res://scripts/ui/unlock_reveal_view.gd")
	var style_src := FileAccess.get_file_as_string("res://scripts/ui/unlock_reveal_style.gd")
	failed = _check(failed, "src.no_old_title_fallback", src.find(OLD_TITLE) < 0) or failed
	failed = _check(
		failed,
		"src.no_old_sub_fallback",
		src.find("From now on, these can show up in every dungeon") < 0
	) or failed
	failed = _check(
		failed,
		"src.has_headline_const",
		src.find(FALLBACK_TITLE) >= 0 or src.find("bucket.title") >= 0
	) or failed
	failed = _check(
		failed,
		"src.monster_plaque",
		view_src.find("_make_monster_card") >= 0 or src.find("_make_monster_card") >= 0
	) or failed
	failed = _check(
		failed,
		"src.item_card",
		view_src.find("_make_item_card") >= 0 or src.find("_make_item_card") >= 0
	) or failed
	failed = _check(failed, "src.force_close", src.find("func force_close(") >= 0) or failed
	failed = _check(failed, "src.force_continue", src.find("func force_continue(") >= 0) or failed
	## Visual Picker: Heirloom Trunk + Spotlight Stage + Portal Ignition / Stirring Next.
	failed = _check(failed, "src.trunk_style", src.find("unlock_reveal_style") >= 0 or view_src.find("unlock_reveal_style") >= 0) or failed
	failed = _check(
		failed,
		"src.rarity_badge",
		view_src.find("rarity_badge") >= 0 or style_src.find("rarity_badge") >= 0 or src.find("rarity_badge") >= 0
	) or failed
	failed = _check(failed, "src.stirring", src.find("Stirring") >= 0 or src.find("stirring") >= 0) or failed
	failed = _check(failed, "src.portal_mode", src.find("_portal_mode") >= 0) or failed
	failed = _check(failed, "src.shared_view", src.find("UnlockRevealView") >= 0 or src.find("unlock_reveal_view") >= 0) or failed
	## Player-facing UI must not invent a "Tier" label string in card builders.
	failed = _check(
		failed,
		"src.no_tier_label_literal",
		src.find("text = \"Tier\"") < 0 and src.find("text=\"Tier\"") < 0
		and view_src.find("text = \"Tier\"") < 0
	) or failed
	return failed


func _sample_entries() -> Array:
	## Full post-tutorial unlock layout: items mixed; monsters 6 / 5 / 3 by tier.
	var out: Array = []
	var item_specs := [
		{"id": "throwing_knife", "name": "Throwing Knife", "tier": 1, "card_color": "atk", "ops_kind": "atk"},
		{"id": "shield", "name": "Shield", "tier": 1, "card_color": "blk", "ops_kind": "blk"},
		{"id": "net", "name": "Net", "tier": 1, "card_color": "utility", "ops_kind": "utility"},
		{"id": "boot", "name": "Boot", "tier": 1, "card_color": "defeat", "ops_kind": "defeat"},
		{"id": "smoke_bomb", "name": "Smoke Bomb", "tier": 1, "card_color": "utility", "ops_kind": "utility"},
		{"id": "crossbow", "name": "Crossbow", "tier": 2, "card_color": "atk", "ops_kind": "atk"},
		{"id": "fangs", "name": "Fangs", "tier": 2, "card_color": "defeat", "ops_kind": "defeat"},
		{"id": "left_bracer", "name": "Left Bracer", "tier": 2, "card_color": "blk", "ops_kind": "blk"},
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
		{"id": "skeleton", "name": "Skeleton", "tier": 1, "hp": "3", "atk": "2"},
		{"id": "bat", "name": "Bat", "tier": 1, "hp": "2", "atk": "2"},
		{"id": "slime", "name": "Slime", "tier": 1, "hp": "4", "atk": "1"},
		{"id": "rat", "name": "Rat", "tier": 1, "hp": "2", "atk": "1"},
		{"id": "ogre", "name": "Ogre", "tier": 2, "hp": "10", "atk": "5"},
		{"id": "troll", "name": "Troll", "tier": 2, "hp": "8", "atk": "4"},
		{"id": "witch", "name": "Witch", "tier": 2, "hp": "6", "atk": "5"},
		{"id": "knight", "name": "Knight", "tier": 2, "hp": "9", "atk": "4"},
		{"id": "wraith", "name": "Wraith", "tier": 2, "hp": "5", "atk": "6"},
		{"id": "vampire", "name": "Vampire", "tier": 3, "hp": "5", "atk": "5"},
		{"id": "slime_boss", "name": "Slime Boss", "tier": 3, "hp": "12", "atk": "4"},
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
	await process_frame
	await process_frame
	if br._view != null and br.has_method("_wire_view_chrome"):
		br.call("_wire_view_chrome")
	## Apply default (tutorial) copy path — no portal reminder.
	br.call("_apply_portal_ctx", {})
	var title_txt := str(br._title.text)
	failed = _check(
		failed,
		"%s.title" % tag,
		title_txt == NEW_TITLE
		or title_txt == FALLBACK_TITLE
		or title_txt.find("dangerous") >= 0
		or title_txt.find("heirlooms") >= 0,
		title_txt
	) or failed
	failed = _check(
		failed,
		"%s.title.no_old" % tag,
		title_txt.find(OLD_TITLE) < 0,
		title_txt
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

	## Shared two-panel view: trunk + stage present; section titles live on the panels.
	failed = _check(
		failed,
		"%s.trunk_panel" % tag,
		br._view != null and br._view.trunk_panel != null and br._view.trunk_panel.visible
	) or failed
	failed = _check(
		failed,
		"%s.stage_panel" % tag,
		br._view != null and br._view.stage_panel != null and br._view.stage_panel.visible
	) or failed
	failed = _check(
		failed,
		"%s.stage_no_trunk" % tag,
		br._view != null and br._view.stage_has_no_trunk()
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
	if br._view != null:
		br._view._reveal_all_immediate()
	await process_frame
	await process_frame

	## Paginated ~3/side: every unlock reachable; current page shows a few large cards.
	var reachable := 0
	if br._view != null:
		reachable = int(br._view.reachable_count())
	failed = _check(
		failed,
		"%s.reachable" % tag,
		reachable == loot.size() + foes.size(),
		"%s vs %s+%s" % [reachable, loot.size(), foes.size()]
	) or failed
	failed = _check(
		failed,
		"%s.pages" % tag,
		br._view != null and br._view.page_count() >= 2,
		str(br._view.page_count() if br._view else -1)
	) or failed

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
		"%s.item_page_count" % tag,
		item_tiles.size() >= 1 and item_tiles.size() <= 3,
		str(item_tiles.size())
	) or failed
	failed = _check(
		failed,
		"%s.monster_page_count" % tag,
		monster_tiles.size() >= 1 and monster_tiles.size() <= 3,
		str(monster_tiles.size())
	) or failed

	## Item tiles: rarity border + Common/Uncommon/Rare badge (never "Tier").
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
		var saw_rank := false
		for lab in _labels_under(panel):
			var t := str(lab.text)
			if t in ["Common", "Uncommon", "Rare"]:
				saw_rank = true
				failed = _check(failed, "%s.item.no_tier_label" % tag, t.find("Tier") < 0, t) or failed
		failed = _check(failed, "%s.item.rank_badge" % tag, saw_rank) or failed

	## Monster tiles: taller than items, show HP + Attack + Minion/Elite/Boss badge.
	if not item_tiles.is_empty() and not monster_tiles.is_empty():
		var ih: float = (item_tiles[0] as Control).custom_minimum_size.y
		## Compare against a Minion so item cards stay smaller than plaques.
		var t1_h: float = -1.0
		for mt0 in monster_tiles:
			if int((mt0 as Control).get_meta("tier", 1)) == 1:
				t1_h = (mt0 as Control).custom_minimum_size.y
				break
		if t1_h < 0.0:
			t1_h = (monster_tiles[0] as Control).custom_minimum_size.y
		failed = _check(
			failed,
			"%s.monster.taller" % tag,
			t1_h > ih + 4.0,
			"item_h=%s t1_monster_h=%s" % [ih, t1_h]
		) or failed
	var saw_hp := false
	var saw_atk := false
	var saw_monster_rank := false
	for mt in monster_tiles:
		var stats = (mt as Control).get_meta("stats", null)
		failed = _check(failed, "%s.monster.has_stats" % tag, stats != null) or failed
		if stats is Control:
			## Two chips: heart row + atk row.
			failed = _check(
				failed,
				"%s.monster.stat_chips" % tag,
				stats.get_child_count() >= 2,
				str(stats.get_child_count())
			) or failed
			saw_hp = true
			saw_atk = true
		var panel_m = (mt as Control).get_meta("panel", null)
		if panel_m != null:
			for lab in _labels_under(panel_m):
				var rt := str(lab.text)
				if rt in ["Minion", "Elite", "Boss"]:
					saw_monster_rank = true
					failed = _check(failed, "%s.monster.no_tier_label" % tag, rt.find("Tier") < 0, rt) or failed
	failed = _check(failed, "%s.monster.hp_atk_present" % tag, saw_hp and saw_atk) or failed
	failed = _check(failed, "%s.monster.rank_badge" % tag, saw_monster_rank) or failed

	## Progressive rank sizing: sample Minion/Elite/Boss sizes while each page lives.
	var size_by_rank := {1: Vector2.ZERO, 2: Vector2.ZERO, 3: Vector2.ZERO}
	if br._view != null:
		for pi in br._view.page_count():
			br._view.goto_page(pi)
			br._view._kill_active_tweens()
			br._view._reveal_all_immediate()
			await process_frame
			for c2 in br.card_controls():
				if not (c2 is Control):
					continue
				if str((c2 as Control).get_meta("card_kind", "")) != "monster":
					continue
				var rk: int = clampi(int((c2 as Control).get_meta("tier", 1)), 1, 3)
				if (size_by_rank[rk] as Vector2) == Vector2.ZERO:
					size_by_rank[rk] = (c2 as Control).custom_minimum_size
	failed = _tier_size_from_map(failed, tag, size_by_rank) or failed

	## Rebuild current-page tile lists after paging (old Control refs were freed).
	if br._view != null:
		br._view.goto_page(0)
		br._view._kill_active_tweens()
		br._view._reveal_all_immediate()
		await process_frame
		await process_frame
	item_tiles.clear()
	monster_tiles.clear()
	for c3 in br.card_controls():
		if not (c3 is Control) or not is_instance_valid(c3):
			continue
		if str((c3 as Control).get_meta("card_kind", "")) == "monster":
			monster_tiles.append(c3)
		else:
			item_tiles.append(c3)
	## Distinct geometry meta.
	if not item_tiles.is_empty() and not monster_tiles.is_empty():
		failed = _check(
			failed,
			"%s.kinds_distinct" % tag,
			str(item_tiles[0].get_meta("card_kind")) != str(monster_tiles[0].get_meta("card_kind"))
		) or failed

	## Zero overlap between headline, section heads, tiles, Onward (current page).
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


func _tier_size_from_map(failed: bool, tag: String, size_by_rank: Dictionary) -> bool:
	var s1: Vector2 = size_by_rank.get(1, Vector2.ZERO)
	var s2: Vector2 = size_by_rank.get(2, Vector2.ZERO)
	var s3: Vector2 = size_by_rank.get(3, Vector2.ZERO)
	failed = _check(
		failed,
		"%s.rank_rows.populated" % tag,
		s1 != Vector2.ZERO and s2 != Vector2.ZERO and s3 != Vector2.ZERO,
		"t1=%s t2=%s t3=%s" % [s1, s2, s3]
	) or failed
	if s1 == Vector2.ZERO or s2 == Vector2.ZERO or s3 == Vector2.ZERO:
		return failed
	var h1: float = s1.y
	var h2: float = s2.y
	var h3: float = s3.y
	var a1: float = s1.x * h1
	var a2: float = s2.x * h2
	var a3: float = s3.x * h3
	failed = _check(failed, "%s.rank_height.t1_lt_t2" % tag, h1 < h2 - 0.5, "h1=%s h2=%s" % [h1, h2]) or failed
	failed = _check(failed, "%s.rank_height.t2_lt_t3" % tag, h2 < h3 - 0.5, "h2=%s h3=%s" % [h2, h3]) or failed
	failed = _check(failed, "%s.rank_area.t1_lt_t2" % tag, a1 < a2 - 1.0, "a1=%s a2=%s" % [a1, a2]) or failed
	failed = _check(failed, "%s.rank_area.t2_lt_t3" % tag, a2 < a3 - 1.0, "a2=%s a3=%s" % [a2, a3]) or failed
	## Scale bands relative to Minion. Dec 24 audit: Elite ~1.12 / Boss ~1.26.
	var r2: float = s2.x / maxf(s1.x, 1.0)
	var r3: float = s3.x / maxf(s1.x, 1.0)
	failed = _check(failed, "%s.rank_scale.t2_band" % tag, r2 >= 1.08 and r2 <= 1.18, "ratio=%s" % r2) or failed
	failed = _check(failed, "%s.rank_scale.t3_band" % tag, r3 >= 1.20 and r3 <= 1.32, "ratio=%s" % r3) or failed
	return failed


func _tier_size_pass(failed: bool, tag: String, monster_tiles: Array) -> bool:
	## Compat shim for older callers — prefer _tier_size_from_map with live sizes.
	var size_by_rank := {1: Vector2.ZERO, 2: Vector2.ZERO, 3: Vector2.ZERO}
	for mt in monster_tiles:
		if not (mt is Control) or not is_instance_valid(mt):
			continue
		var tier_n: int = clampi(int((mt as Control).get_meta("tier", 1)), 1, 3)
		if (size_by_rank[tier_n] as Vector2) == Vector2.ZERO:
			size_by_rank[tier_n] = (mt as Control).custom_minimum_size
	return _tier_size_from_map(failed, tag, size_by_rank)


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
			var kind := str((t as Control).get_meta("card_kind", "item"))
			boxes.append({"id": "tile_%s" % kind, "r": (t as Control).get_global_rect(), "kind": kind})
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
			var ia: String = str(live[i].id)
			var ib: String = str(live[j].id)
			## Item neighbors may share a hairline edge; still flag real area overlap.
			## Monster plaques must never overlap each other or chrome.
			if not aa.intersects(bb):
				continue
			failed = _check(
				failed,
				"%s.overlap.%s_%s" % [tag, ia, ib],
				false,
				"%s ∩ %s" % [aa, bb]
			) or failed
	if not failed:
		failed = _check(failed, "%s.overlap.none" % tag, true) or failed
	br.visible = false
	br.set_process(false)
	return failed


func _portal_ignition() -> bool:
	var failed := false
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	br.size = Vector2(1680, 1040)
	var stirring := [
		{"name": "Witch", "tex": _dot(), "rank": 2, "tier": 2},
		{"name": "Dragon", "tex": _dot(), "rank": 3, "tier": 3},
	]
	br.call("_apply_portal_ctx", {
		"biome_name": "Cinder Forge",
		"biome_slug": "cinder",
		"slug": "cinder",
		"progress": "0/5",
		"reminder": "Find 5 unique things.",
		"stirring": stirring,
	})
	failed = _check(failed, "portal.title", str(br._title.text).find("Cinder") >= 0, str(br._title.text)) or failed
	failed = _check(failed, "portal.mode", br._portal_mode == true) or failed
	failed = _check(failed, "portal.stirring_visible", br._stirring != null and br._stirring.visible) or failed
	failed = _check(
		failed,
		"portal.stirring_count",
		br._stirring_row != null and br._stirring_row.get_child_count() == 2,
		str(br._stirring_row.get_child_count() if br._stirring_row else -1)
	) or failed
	## Stirring title must be Nathan's locked phrase.
	var stir_title := ""
	if br._stirring != null:
		for c in br._stirring.get_children():
			if c is Label and str(c.name) == "StirringTitle":
				stir_title = str(c.text)
				break
	failed = _check(failed, "portal.stirring_title", stir_title.find("Stirring") >= 0, stir_title) or failed
	host.queue_free()
	await process_frame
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
