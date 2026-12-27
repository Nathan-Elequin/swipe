extends SceneTree
## Keyword BBCode formatter: no leaked res:// paths, idempotent, balanced [img] tags.
## Run: godot --headless --path . --script res://scripts/dev/keyword_format_selftest.gd
##
## Covers every item + monster ability in data/catalog.json (incl. Spiked Shield),
## double-pass paint / with_def_link, and RichTextLabel parsed text.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	KeywordDefs.reload(true)
	failed = _check_attack_block_double_wrap() or failed
	failed = _check_paint_idempotent() or failed
	failed = _check_with_def_link_idempotent() or failed
	failed = _check_catalog_abilities() or failed
	if failed:
		push_error("keyword_format self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK keyword_format")
		quit(0)


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok


## The live Spiked Shield bug: Attack/Block have no [url], so a second with_def_link
## used to strip [img] and leave res://…kw_attack.png in the visible word.
func _check_attack_block_double_wrap() -> bool:
	var failed := false
	var spiked := "Attack 3 first. After each Item you use, this flips between Attack 3 and Block 3."
	var once: String = UxStyle.paint(spiked)
	var twice: String = UxStyle.paint(once)
	failed = _check("spiked_paint_idempotent", once == twice) or failed
	failed = _assert_clean_bbcode("spiked_once", once) or failed
	failed = _assert_clean_bbcode("spiked_twice", twice) or failed
	## Exact old main.gd path: chip() → with_def_link → with_def_link again (no [url] on Attack).
	var via_bb: String = UxStyle.chip("Attack", "#E07A7A")
	via_bb = UxStyle.with_def_link(via_bb, "Attack", "#E07A7A", false, true)
	var via_bb2: String = UxStyle.with_def_link(via_bb, "Attack", "", false, true)
	failed = _check("main_bb_path_idempotent", via_bb == via_bb2) or failed
	failed = _assert_clean_bbcode("main_bb_path", via_bb2) or failed
	failed = _check("main_bb_has_img", via_bb2.find("kw_attack.png") >= 0) or failed
	failed = _check("main_bb_bold_is_attack", via_bb2.find("[b]Attack[/b]") >= 0) or failed
	## Wave 3 (Nathan, 2026-12-26): no tinted highlight box behind a keyword any more.
	failed = _check("main_bb_no_highlight_box", via_bb2.find("[bgcolor") < 0) or failed
	failed = _check("main_bb_keeps_colour", via_bb2.find("[color=") >= 0) or failed
	## Simulate the old main.gd double with_def_link on Attack/Block chips.
	var atk_chip: String = UxStyle.chip_bbcode("Attack", "attack", "#E07A7A", false, true)
	var atk_again: String = UxStyle.with_def_link(atk_chip, "Attack", "#E07A7A", false, true)
	failed = _check("attack_with_def_link_idempotent", atk_chip == atk_again) or failed
	failed = _assert_clean_bbcode("attack_chip", atk_chip) or failed
	failed = _assert_clean_bbcode("attack_again", atk_again) or failed
	failed = _check("attack_chip_no_highlight_box", atk_chip.find("[bgcolor") < 0 and atk_chip.find("[color=") >= 0) or failed
	var blk_chip: String = UxStyle.chip_bbcode("Block", "block", "#6BB3D9", false, true)
	var blk_again: String = UxStyle.with_def_link(blk_chip, "Block", "#6BB3D9", false, true)
	failed = _check("block_with_def_link_idempotent", blk_chip == blk_again) or failed
	failed = _assert_clean_bbcode("block_chip", blk_chip) or failed
	failed = _check("block_chip_no_highlight_box", blk_chip.find("[bgcolor") < 0 and blk_chip.find("[color=") >= 0) or failed
	## Corrupted input (path glued to word) must still recover a clean chip.
	var leaked := "res://assets/ui/keyword/kw_attack.png Attack"
	var repaired: String = UxStyle.chip_bbcode(leaked, "attack", "#E07A7A", false, true)
	failed = _check("repaired_no_res_in_bold", repaired.find("[b]res://") < 0) or failed
	failed = _assert_clean_bbcode("repaired_attack", repaired) or failed
	failed = _check("repaired_has_attack_word", repaired.find("[b]Attack[/b]") >= 0) or failed
	## main.gd must not call with_def_link unconditionally after _bb (the original leak).
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var rewrite_at: int = main_src.find("func _rewrite_keywords")
	failed = _check("main_has_rewrite", rewrite_at >= 0) or failed
	if rewrite_at >= 0:
		var next_fn: int = main_src.find("\nfunc ", rewrite_at + 10)
		var chunk: String = main_src.substr(rewrite_at, next_fn - rewrite_at if next_fn > rewrite_at else 4000)
		## Old bug was: shown = _bb(...)\n\t\tshown = UxStyle.with_def_link(...) at the same indent.
		var old_double: bool = (
			chunk.find("shown = _bb(hex, shown, with_icon)\n\t\tshown = UxStyle.with_def_link") >= 0
			or chunk.find("shown = _bb(hex, shown, with_icon)\r\n\t\tshown = UxStyle.with_def_link") >= 0
		)
		failed = _check("main_rewrite_has_bb", chunk.find("shown = _bb(") >= 0) or failed
		failed = _check("main_rewrite_no_double_link", not old_double) or failed
	return failed


func _check_paint_idempotent() -> bool:
	var failed := false
	var samples: PackedStringArray = PackedStringArray([
		"Atk 3, or Atk 1 and Keep this item",
		"Mark a Neighbor with 4 Poison.",
		"I Attack you for 2 Damage each time I take Attack Damage.",
		"Defeat your enemy if you are fully Blocking them",
		"When you Spin me, I Freeze your highest Attack item.",
		"Gain 2 Block. Keep.",
		"Lose 2 HP, then Attack 4.",
	])
	for s in samples:
		var a: String = UxStyle.paint(s)
		var b: String = UxStyle.paint(a)
		failed = _check("paint_idempotent_%s" % s.substr(0, 24).replace(" ", "_"), a == b) or failed
		failed = _assert_clean_bbcode("paint_%s" % s.substr(0, 24).replace(" ", "_"), a) or failed
	return failed


func _check_with_def_link_idempotent() -> bool:
	var failed := false
	for id in ["flee", "spin", "keep", "neighbor", "poison", "attack", "block", "hp"]:
		var word: String = id.capitalize() if id != "hp" else "HP"
		if id == "flee":
			word = "Flee"
		var chip: String = UxStyle.chip_bbcode(word, id, "#E8C36A", false, true)
		var again: String = UxStyle.with_def_link(chip, word, "#E8C36A", false, true)
		failed = _check("idl_%s" % id, chip == again) or failed
		failed = _assert_clean_bbcode("idl_%s_bb" % id, again) or failed
	return failed


func _check_catalog_abilities() -> bool:
	var failed := false
	var path := "res://data/catalog.json"
	if not FileAccess.file_exists(path):
		return _check("catalog_exists", false)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _check("catalog_open", false)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return _check("catalog_dict", false)
	var root: Dictionary = parsed
	var items: Variant = root.get("items", [])
	var monsters: Variant = root.get("monsters", [])
	var rows: Array = []
	_collect_rows(items, "item", rows)
	_collect_rows(monsters, "monster", rows)
	failed = _check("catalog_rows", rows.size() > 50) or failed
	var spiked_seen := false
	var leak_count := 0
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.visible = false
	get_root().add_child(rtl)
	for row in rows:
		var kind: String = str(row["kind"])
		var cid: String = str(row["id"])
		var ability: String = str(row["ability"]).strip_edges()
		if ability == "":
			continue
		if cid == "spiked_shield":
			spiked_seen = true
		var painted: String = UxStyle.paint(ability)
		var painted2: String = UxStyle.paint(painted)
		if painted != painted2:
			push_error("paint not idempotent: %s:%s" % [kind, cid])
			leak_count += 1
		if _bbcode_leaks_to_player(painted, rtl):
			push_error("leaked path in %s:%s → %s" % [kind, cid, painted.substr(0, 160)])
			leak_count += 1
		if not _imgs_balanced_and_exist(painted):
			push_error("bad [img] in %s:%s → %s" % [kind, cid, painted.substr(0, 160)])
			leak_count += 1
	rtl.queue_free()
	failed = _check("spiked_shield_in_catalog", spiked_seen) or failed
	failed = _check("catalog_zero_leaks", leak_count == 0) or failed
	print("CASE catalog_abilities checked=%s leaks=%s" % [rows.size(), leak_count])
	return failed


func _collect_rows(src: Variant, kind: String, out: Array) -> void:
	if typeof(src) == TYPE_DICTIONARY:
		for k in (src as Dictionary).keys():
			var row: Variant = (src as Dictionary)[k]
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = row
			out.append({
				"kind": kind,
				"id": str(d.get("id", k)),
				"ability": str(d.get("ability", "")),
			})
	elif typeof(src) == TYPE_ARRAY:
		for row2 in src as Array:
			if typeof(row2) != TYPE_DICTIONARY:
				continue
			var d2: Dictionary = row2
			out.append({
				"kind": kind,
				"id": str(d2.get("id", "")),
				"ability": str(d2.get("ability", "")),
			})


func _assert_clean_bbcode(label: String, bb: String) -> bool:
	var failed := false
	failed = _check("%s_imgs_ok" % label, _imgs_balanced_and_exist(bb)) or failed
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.visible = false
	get_root().add_child(rtl)
	failed = _check("%s_parsed_clean" % label, not _bbcode_leaks_to_player(bb, rtl)) or failed
	rtl.queue_free()
	return failed


## Parsed player-visible text must never show res://, kw_, or raw [img] tags.
func _bbcode_leaks_to_player(bb: String, rtl: RichTextLabel) -> bool:
	rtl.clear()
	rtl.text = bb
	## Let the RTL parse the BBCode.
	var parsed: String = rtl.get_parsed_text()
	if parsed.find("res://") >= 0:
		return true
	if parsed.find("kw_") >= 0:
		return true
	if parsed.find("[img") >= 0 or parsed.find("[/img]") >= 0:
		return true
	## Raw BBCode string must also not leave a path glued into a bold word.
	if bb.find("[b]res://") >= 0:
		return true
	return false


func _imgs_balanced_and_exist(bb: String) -> bool:
	var open_n: int = 0
	var close_n: int = 0
	var i: int = 0
	while true:
		var a: int = bb.find("[img", i)
		if a < 0:
			break
		open_n += 1
		var close_bracket: int = bb.find("]", a)
		if close_bracket < 0:
			return false
		var end_tag: int = bb.find("[/img]", close_bracket)
		if end_tag < 0:
			return false
		close_n += 1
		var path: String = bb.substr(close_bracket + 1, end_tag - close_bracket - 1).strip_edges()
		## Only keyword icons are expected from paint / chip_bbcode.
		if not path.begins_with("res://assets/ui/keyword/"):
			## Allow empty (no icon) — should not happen for open tags with body.
			if path != "" and not path.begins_with("res://assets/ui/"):
				return false
		if path != "" and not (path.ends_with(".png") and FileAccess.file_exists(path)):
			## Resource may exist via import even if FileAccess is picky — also try ResourceLoader.
			if not ResourceLoader.exists(path):
				return false
		i = end_tag + 6
	return open_n == close_n
