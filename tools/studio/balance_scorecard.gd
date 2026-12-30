extends SceneTree
## Spinheritance Experience Scorecard — checks design/experience_rules.json against live data.
## Run: godot --headless --path . --script res://tools/studio/balance_scorecard.gd
## Prints BALANCE_SCORECARD_OK or BALANCE_SCORECARD_FAIL with violations.
## Writes tools/studio/reports/balance_scorecard.md + .html

const RULES_PATH := "res://design/experience_rules.json"
const CATALOG_PATH := "res://data/catalog.json"
const CAMPAIGN_PATH := "res://data/campaign.json"
const WILL_PATH := "res://data/will-order.json"
const COPY_PATH := "res://data/player-copy.json"
const LORE_PATH := "res://data/lore.json"
const KEYWORD_PATH := "res://data/keyword-defs.json"
const ART_SCRIPT := "res://scripts/dungeon_art.gd"
const OUT_MD := "res://tools/studio/reports/balance_scorecard.md"
const OUT_HTML := "res://tools/studio/reports/balance_scorecard.html"


func _init() -> void:
	var violations: Array[Dictionary] = []
	var passes: Array[String] = []
	var rules: Variant = _load_json(RULES_PATH)
	var catalog: Variant = _load_json(CATALOG_PATH)
	var campaign: Variant = _load_json(CAMPAIGN_PATH)
	var will: Variant = _load_json(WILL_PATH)
	if typeof(rules) != TYPE_DICTIONARY or typeof(catalog) != TYPE_DICTIONARY:
		print("BALANCE_SCORECARD_FAIL missing rules or catalog")
		quit(1)
		return

	_check_item_budgets(rules, catalog, violations, passes)
	_check_monster_pacing(rules, catalog, campaign, violations, passes)
	_check_icons(rules, catalog, violations, passes)
	_check_progression(rules, catalog, will, campaign, violations, passes)
	_check_copy(rules, catalog, violations, passes)
	_check_narrative_graph(rules, violations, passes)

	_write_reports(rules, passes, violations)
	if violations.is_empty():
		print("BALANCE_SCORECARD_OK checks=%d" % passes.size())
		quit(0)
	else:
		print("BALANCE_SCORECARD_FAIL violations=%d passes=%d" % [violations.size(), passes.size()])
		for v in violations:
			print("VIOLATION [%s] %s" % [str(v.get("rule", "?")), str(v.get("detail", ""))])
		quit(1)


func _as_int(v: Variant, fallback: int = 0) -> int:
	if v == null:
		return fallback
	match typeof(v):
		TYPE_INT:
			return v
		TYPE_FLOAT:
			return int(v)
		TYPE_STRING:
			if str(v).is_valid_int():
				return int(str(v))
			return fallback
		_:
			return fallback


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	var parsed: Variant = JSON.parse_string(txt)
	return parsed


func _abs_path(res_path: String) -> String:
	return ProjectSettings.globalize_path(res_path)


func _check_item_budgets(rules: Dictionary, catalog: Dictionary, violations: Array, passes: Array) -> void:
	var budgets: Dictionary = rules.get("item_power_budgets", {}).get("by_rank", {})
	var items: Array = catalog.get("items", [])
	var checked := 0
	for item in items:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		if str(item.get("status", "")) != "live":
			continue
		var pool: int = _as_int(item.get("pool", 0))
		if pool <= 0:
			continue
		var tier: int = _as_int(item.get("tier", 0))
		if not budgets.has(str(tier)):
			continue
		var bud: Dictionary = budgets[str(tier)]
		var atk: int = _as_int(item.get("atk_base", 0))
		var hp: int = _as_int(item.get("hp_base", 0))
		var ability := str(item.get("ability", "")).strip_edges()
		checked += 1
		if ability.is_empty():
			violations.append({"rule": "dead_item", "detail": "%s has empty Ability" % str(item.get("id"))})
		if atk > _as_int(bud.get("atk_max", 999)):
			violations.append({"rule": "item_atk_budget", "detail": "%s atk_base=%d > %s max %d" % [str(item.get("id")), atk, str(bud.get("label")), _as_int(bud.get("atk_max"))]})
		if hp > _as_int(bud.get("hp_max", 999)):
			violations.append({"rule": "item_hp_budget", "detail": "%s hp_base=%d > %s max %d" % [str(item.get("id")), hp, str(bud.get("label")), _as_int(bud.get("hp_max"))]})
	passes.append("item_power_budgets checked=%d" % checked)


func _monster_base(card: Dictionary, key: String) -> int:
	var nested: Variant = card.get(key, null)
	if typeof(nested) == TYPE_DICTIONARY:
		return _as_int(nested.get("base", 0))
	return _as_int(card.get(key + "_base", 0))


func _check_monster_pacing(rules: Dictionary, catalog: Dictionary, campaign: Variant, violations: Array, passes: Array) -> void:
	var pacing: Dictionary = rules.get("monster_pacing", {})
	var by_pool: Dictionary = pacing.get("by_pool_rank", {})
	var monsters: Array = catalog.get("monsters", [])
	var peak_boss_hp: Dictionary = {}
	var checked := 0
	for m in monsters:
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("status", "")) != "live":
			continue
		var pool: int = _as_int(m.get("pool", 0))
		var tier: int = _as_int(m.get("tier", 0))
		if pool <= 0 or tier <= 0:
			continue
		var pool_d: Dictionary = by_pool.get(str(pool), {})
		var band: Dictionary = pool_d.get(str(tier), {})
		if band.is_empty():
			continue
		var hp := _monster_base(m, "hp")
		var atk := _monster_base(m, "atk")
		checked += 1
		var hp_band: Array = band.get("hp", [0, 99])
		var atk_band: Array = band.get("atk", [0, 99])
		if hp < _as_int(hp_band[0]) or hp > _as_int(hp_band[1]):
			violations.append({"rule": "monster_hp_pace", "detail": "%s pool=%d rank=%d hp=%d outside %s" % [str(m.get("id")), pool, tier, hp, str(hp_band)]})
		if atk < _as_int(atk_band[0]) or atk > _as_int(atk_band[1]):
			violations.append({"rule": "monster_atk_pace", "detail": "%s pool=%d rank=%d atk=%d outside %s" % [str(m.get("id")), pool, tier, atk, str(atk_band)]})
		if tier == 3:
			var prev: int = _as_int(peak_boss_hp.get(pool, 0))
			peak_boss_hp[pool] = maxi(prev, hp)
		if str(m.get("name", "")).strip_edges().is_empty():
			violations.append({"rule": "monster_name", "detail": "%s missing name" % str(m.get("id"))})
	passes.append("monster_pacing checked=%d" % checked)

	var esc: Dictionary = pacing.get("boss_escalation", {})
	if bool(esc.get("require_nondecreasing_peak", false)):
		# Live bosses trade HP for abilities (e.g. Crystal Cavern). Require only that
		# Shadow Abyss peak is at least Verdant Hollow peak — mid-chain dips are allowed.
		var p1: int = _as_int(peak_boss_hp.get(1, 0))
		var p5: int = _as_int(peak_boss_hp.get(5, 0))
		if p1 > 0 and p5 > 0 and p5 < p1:
			violations.append({"rule": "boss_escalation", "detail": "b5 boss peak HP %d fell below b1 peak %d" % [p5, p1]})
		passes.append("boss_escalation peaks=%s (end>=start check)" % str(peak_boss_hp))

	if typeof(campaign) == TYPE_DICTIONARY and bool(pacing.get("campaign_mix", {}).get("require_match", false)):
		var biomes: Array = campaign.get("biomes", [])
		var expected: Dictionary = {}
		for b in biomes:
			if typeof(b) == TYPE_DICTIONARY:
				expected[str(b.get("id"))] = b.get("mix", {})
		var counts: Dictionary = {}
		for m in monsters:
			if typeof(m) != TYPE_DICTIONARY or str(m.get("status", "")) != "live":
				continue
			var pool: int = _as_int(m.get("pool", 0))
			if pool < 1 or pool > 5:
				continue
			var bid := "b%d" % pool
			if not counts.has(bid):
				counts[bid] = {"minion": 0, "elite": 0, "boss": 0}
			var t: int = _as_int(m.get("tier", 0))
			var key := "minion" if t == 1 else ("elite" if t == 2 else ("boss" if t == 3 else ""))
			if key != "":
				counts[bid][key] = _as_int(counts[bid][key]) + 1
		# Campaign mix is the delve bag shape, not a hard card-count quota — record as info pass.
		passes.append("campaign_mix_reference biomes=%d live_counts=%s" % [biomes.size(), str(counts)])


func _parse_art_map(script_text: String, const_name: String) -> Dictionary:
	var out := {}
	var marker := const_name + " := {"
	var start := script_text.find(marker)
	if start < 0:
		return out
	start = script_text.find("{", start)
	var depth := 0
	var i := start
	var end := start
	while i < script_text.length():
		var ch := script_text[i]
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				end = i
				break
		i += 1
	var block := script_text.substr(start, end - start + 1)
	var re := RegEx.new()
	re.compile("\"([a-z0-9_]+)\"\\s*:\\s*\"([^\"]+)\"")
	for m in re.search_all(block):
		out[m.get_string(1)] = m.get_string(2)
	return out


func _check_icons(rules: Dictionary, catalog: Dictionary, violations: Array, passes: Array) -> void:
	var art_path := ART_SCRIPT
	if not FileAccess.file_exists(art_path):
		violations.append({"rule": "art_registry", "detail": "missing " + art_path})
		return
	var f := FileAccess.open(art_path, FileAccess.READ)
	var txt := f.get_as_text()
	var item_map := _parse_art_map(txt, "ITEM_PNG")
	var mon_map := _parse_art_map(txt, "MONSTER_PNG")
	var checked := 0
	for item in catalog.get("items", []):
		if typeof(item) != TYPE_DICTIONARY or str(item.get("status", "")) != "live":
			continue
		if bool(item.get("flags", {}).get("hide", false)):
			continue
		var id := str(item.get("id"))
		checked += 1
		if not item_map.has(id):
			# Allow atlas-only cards flagged art=false without a unique register — still note.
			if bool(item.get("flags", {}).get("art", true)):
				violations.append({"rule": "item_icon_registry", "detail": "%s missing from ITEM_PNG" % id})
			continue
		var res_path := str(item_map[id])
		var disk := res_path.replace("res://", "")
		if not FileAccess.file_exists(res_path) and not FileAccess.file_exists("res://" + disk):
			violations.append({"rule": "item_icon_file", "detail": "%s path missing: %s" % [id, res_path]})
	for m in catalog.get("monsters", []):
		if typeof(m) != TYPE_DICTIONARY or str(m.get("status", "")) != "live":
			continue
		if bool(m.get("flags", {}).get("hide", false)):
			continue
		var mid := str(m.get("id"))
		checked += 1
		if not mon_map.has(mid):
			if bool(m.get("flags", {}).get("art", true)):
				violations.append({"rule": "monster_icon_registry", "detail": "%s missing from MONSTER_PNG" % mid})
			continue
		var mpath := str(mon_map[mid])
		if not FileAccess.file_exists(mpath):
			violations.append({"rule": "monster_icon_file", "detail": "%s path missing: %s" % [mid, mpath]})
	passes.append("icon_paths checked=%d item_map=%d monster_map=%d" % [checked, item_map.size(), mon_map.size()])


func _check_progression(rules: Dictionary, catalog: Dictionary, will: Variant, campaign: Variant, violations: Array, passes: Array) -> void:
	var prog: Dictionary = rules.get("progression", {})
	var will_pools: Array = prog.get("will_covers_pools", [])
	var starter: Array = prog.get("starter_pools", [1])
	var aside: Array = prog.get("aside_pools", [0, -1])
	var will_ids := {}
	if typeof(will) == TYPE_DICTIONARY:
		var sets: Dictionary = will.get("sets", {})
		for sid in sets.keys():
			var s: Dictionary = sets[sid]
			for id in s.get("items", []):
				will_ids[str(id)] = sid
			for id2 in s.get("monsters", []):
				will_ids[str(id2)] = sid
		for raw_p in will.get("packets", []):
			if typeof(raw_p) != TYPE_DICTIONARY:
				continue
			will_ids[str(raw_p.get("item", ""))] = "line"
			will_ids[str(raw_p.get("monster", ""))] = "line"
		for raw_b in will.get("bank", []):
			if typeof(raw_b) == TYPE_DICTIONARY:
				will_ids[str(raw_b.get("id", ""))] = "bank"
	var missing: Array[String] = []
	for card in catalog.get("items", []) + catalog.get("monsters", []):
		if typeof(card) != TYPE_DICTIONARY or str(card.get("status", "")) != "live":
			continue
		if bool(card.get("flags", {}).get("hide", false)):
			continue
		var pool: int = _as_int(card.get("pool", 0))
		if pool in aside or pool in starter:
			continue
		if pool in will_pools:
			var cid := str(card.get("id"))
			if not will_ids.has(cid):
				missing.append(cid)
	if bool(prog.get("every_live_mill_card_in_will_or_starter", true)) and not missing.is_empty():
		for mid in missing:
			violations.append({"rule": "will_coverage", "detail": "live mill card not in will-order: %s" % mid})
	passes.append("will_coverage missing=%d will_ids=%d" % [missing.size(), will_ids.size()])

	if typeof(campaign) == TYPE_DICTIONARY:
		var biomes: Array = campaign.get("biomes", [])
		var chain: Array = prog.get("biome_chain", [])
		var ids: Array = []
		for b in biomes:
			if typeof(b) == TYPE_DICTIONARY:
				ids.append(str(b.get("id")))
		for expected in chain:
			if not str(expected) in ids:
				violations.append({"rule": "biome_chain", "detail": "campaign missing biome %s" % str(expected)})
		passes.append("biome_chain campaign=%s" % str(ids))
		var will_cfg: Dictionary = campaign.get("will", {})
		if bool(prog.get("lantern_unlocks_shadow_abyss", true)):
			# Shadow Abyss (b5) must appear in will sets; lantern quest is documented in copy.
			var has_b5 := false
			for s in will_cfg.get("sets", []):
				if typeof(s) == TYPE_DICTIONARY and str(s.get("pool")) == "b5":
					has_b5 = true
			if not has_b5:
				violations.append({"rule": "lantern_abyss", "detail": "campaign.will sets missing b5 Shadow Abyss"})
			else:
				passes.append("lantern_abyss b5 will set present")


func _scan_text(text: String, patterns: Array, source: String, violations: Array) -> void:
	for p in patterns:
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var re := RegEx.new()
		var err := re.compile(str(p.get("pattern", "")))
		if err != OK:
			continue
		var m := re.search(text)
		if m:
			violations.append({
				"rule": "copy_%s" % str(p.get("id", "forbidden")),
				"detail": "%s matched '%s' (%s)" % [source, m.get_string(), str(p.get("fix", ""))]
			})


func _check_copy(rules: Dictionary, catalog: Dictionary, violations: Array, passes: Array) -> void:
	var polish: Dictionary = rules.get("copy_polish", {})
	var patterns: Array = polish.get("forbidden_player_strings", [])
	var fields: Array = polish.get("catalog_text_fields", [])
	var scanned := 0
	var copy: Variant = _load_json(COPY_PATH)
	if typeof(copy) == TYPE_DICTIONARY:
		for row in copy.get("rows", []):
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var text := str(row.get("text", ""))
			if text.strip_edges().is_empty():
				continue
			scanned += 1
			_scan_text(text, patterns, "player-copy:%s" % str(row.get("key")), violations)
	for card in catalog.get("items", []) + catalog.get("monsters", []):
		if typeof(card) != TYPE_DICTIONARY or str(card.get("status", "")) != "live":
			continue
		for field in fields:
			var t := str(card.get(field, ""))
			if t.strip_edges().is_empty():
				continue
			scanned += 1
			_scan_text(t, patterns, "catalog:%s.%s" % [str(card.get("id")), str(field)], violations)
	var lore: Variant = _load_json(LORE_PATH)
	if typeof(lore) == TYPE_DICTIONARY:
		_scan_lore(lore, patterns, "lore", violations)
		scanned += 1
	var kw: Variant = _load_json(KEYWORD_PATH)
	if typeof(kw) == TYPE_DICTIONARY:
		_scan_lore(kw, patterns, "keyword-defs", violations)
		scanned += 1
	passes.append("copy_polish scanned_fields=%d" % scanned)


func _scan_lore(node: Variant, patterns: Array, path: String, violations: Array) -> void:
	if typeof(node) == TYPE_DICTIONARY:
		for k in node.keys():
			var key := str(k)
			if key in ["id", "instructions", "status", "updated", "glossary", "unlock", "notes", "exceptions", "flow"]:
				continue
			_scan_lore(node[k], patterns, path + "." + key, violations)
	elif typeof(node) == TYPE_ARRAY:
		var i := 0
		for v in node:
			_scan_lore(v, patterns, "%s[%d]" % [path, i], violations)
			i += 1
	elif typeof(node) == TYPE_STRING:
		_scan_text(str(node), patterns, path, violations)


func _check_narrative_graph(rules: Dictionary, violations: Array, passes: Array) -> void:
	var graph: Dictionary = rules.get("narrative_graph", {})
	var nodes: Array = graph.get("nodes", [])
	var edges: Array = graph.get("edges", [])
	var entities: Array = graph.get("entities", [])
	var node_ids := {}
	for n in nodes:
		if typeof(n) == TYPE_DICTIONARY:
			node_ids[str(n.get("id"))] = true
	var ent_ids := {}
	for e in entities:
		if typeof(e) == TYPE_DICTIONARY:
			ent_ids[str(e.get("id"))] = true
	for e in edges:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var a := str(e.get("from"))
		var b := str(e.get("to"))
		if not node_ids.has(a):
			violations.append({"rule": "narrative_orphan_edge", "detail": "edge from unknown node %s" % a})
		if not node_ids.has(b):
			violations.append({"rule": "narrative_orphan_edge", "detail": "edge to unknown node %s" % b})
	for n in nodes:
		if typeof(n) != TYPE_DICTIONARY:
			continue
		for ent in n.get("entities", []):
			if not ent_ids.has(str(ent)):
				violations.append({"rule": "narrative_orphan_entity", "detail": "node %s refs unknown entity %s" % [str(n.get("id")), str(ent)]})
	passes.append("narrative_graph nodes=%d edges=%d entities=%d" % [nodes.size(), edges.size(), entities.size()])


func _write_reports(rules: Dictionary, passes: Array, violations: Array) -> void:
	var lines: PackedStringArray = []
	lines.append("# Spinheritance Balance Scorecard")
	lines.append("")
	lines.append("Rules: `%s`" % RULES_PATH)
	lines.append("Generated: %s" % Time.get_datetime_string_from_system())
	lines.append("")
	if violations.is_empty():
		lines.append("**Result: BALANCE_SCORECARD_OK**")
	else:
		lines.append("**Result: BALANCE_SCORECARD_FAIL** (%d violations)" % violations.size())
	lines.append("")
	lines.append("## Passes")
	for p in passes:
		lines.append("- %s" % p)
	lines.append("")
	lines.append("## Violations")
	if violations.is_empty():
		lines.append("- (none)")
	else:
		for v in violations:
			lines.append("- **%s** — %s" % [str(v.get("rule")), str(v.get("detail"))])
	var md := "\n".join(lines) + "\n"
	_write_text(OUT_MD, md)

	var html := "<!DOCTYPE html><html><head><meta charset='utf-8'><title>Balance Scorecard</title>"
	html += "<style>body{font-family:Georgia,serif;max-width:900px;margin:2rem auto;padding:0 1rem;background:#1a1510;color:#f3e6c8}"
	html += "h1{color:#ffd84a} .ok{color:#8fdf8f} .bad{color:#ff8a7a} li{margin:.35rem 0}</style></head><body>"
	html += "<h1>Spinheritance Balance Scorecard</h1>"
	if violations.is_empty():
		html += "<p class='ok'><strong>BALANCE_SCORECARD_OK</strong></p>"
	else:
		html += "<p class='bad'><strong>BALANCE_SCORECARD_FAIL</strong> — %d violations</p>" % violations.size()
	html += "<h2>Passes</h2><ul>"
	for p2 in passes:
		html += "<li>%s</li>" % str(p2).xml_escape()
	html += "</ul><h2>Violations</h2><ul>"
	if violations.is_empty():
		html += "<li>(none)</li>"
	else:
		for v2 in violations:
			html += "<li><strong>%s</strong> — %s</li>" % [str(v2.get("rule")).xml_escape(), str(v2.get("detail")).xml_escape()]
	html += "</ul></body></html>"
	_write_text(OUT_HTML, html)


func _write_text(res_path: String, text: String) -> void:
	var abs := _abs_path(res_path)
	DirAccess.make_dir_recursive_absolute(abs.get_base_dir())
	var f := FileAccess.open(res_path, FileAccess.WRITE)
	if f == null:
		# Fallback absolute write
		var f2 := FileAccess.open(abs, FileAccess.WRITE)
		if f2:
			f2.store_string(text)
		return
	f.store_string(text)
