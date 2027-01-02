extends SceneTree
## Headless: matchup_catalog filters + text/stats.
## Run: godot --headless --path . --script res://scripts/dev/matchup_catalog_selftest.gd

const CAT_PATH := "res://scripts/matchup/matchup_catalog.gd"
const CATALOG_JSON := "res://data/catalog.json"
const BUCKET := preload("res://scripts/bucket_rules.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	if not ResourceLoader.exists(CAT_PATH):
		push_error("missing matchup_catalog.gd")
		quit(1)
		return
	var CatScr = load(CAT_PATH)
	var cat = CatScr.new()
	var items: Dictionary = {}
	var monsters: Dictionary = {}
	_load_catalog(items, monsters)
	cat.setup(items, monsters, null)

	var item_n := {1: 0, 2: 0, 3: 0}
	var mon_n := {1: 0, 2: 0, 3: 0}
	for g in [1, 2, 3]:
		item_n[g] = cat.cards("item", g).size()
		mon_n[g] = cat.cards("monster", g).size()

	## Counts from live catalog mill pools (matchup groups = rarity bands).
	failed = _check("item_g1", int(item_n[1]) == 34) or failed
	failed = _check("item_g2", int(item_n[2]) == 39) or failed
	failed = _check("item_g3", int(item_n[3]) == 19) or failed
	## Fairweather flipped todo → live (2027-01-01 Heal-grow lock): +1 Minion in group 1.
	failed = _check("mon_g1", int(mon_n[1]) == 34) or failed
	failed = _check("mon_g2", int(mon_n[2]) == 30) or failed
	failed = _check("mon_g3", int(mon_n[3]) == 22) or failed
	failed = _check("item_total", int(item_n[1]) + int(item_n[2]) + int(item_n[3]) == 92) or failed
	failed = _check("mon_total", int(mon_n[1]) + int(mon_n[2]) + int(mon_n[3]) == 86) or failed

	## No todo/hold/retired / tokens in the pool.
	for g in [1, 2, 3]:
		for c in cat.cards("item", g):
			var raw: Dictionary = items.get(str(c.get("id", "")), {})
			var st: String = str(raw.get("status", "live"))
			failed = _check("item_live_%s" % c.get("id"), st != "todo" and st != "hold" and st != "retired") or failed
			failed = _check("item_mill_%s" % c.get("id"), BUCKET.counts_for_mill(raw)) or failed
		for c2 in cat.cards("monster", g):
			var raw2: Dictionary = monsters.get(str(c2.get("id", "")), {})
			var st2: String = str(raw2.get("status", "live"))
			failed = _check("mon_live_%s" % c2.get("id"), st2 != "todo" and st2 != "hold" and st2 != "retired") or failed

	var gob = cat.card("monster", "goblin")
	failed = _check("goblin_name", str(gob.get("name", "")) != "") or failed
	failed = _check("goblin_text", str(gob.get("text", "")).find("Attack") >= 0 or str(gob.get("text", "")) != "") or failed
	failed = _check("goblin_stats", str(gob.get("stats", "")).begins_with("HP ")) or failed
	failed = _check("goblin_no_atk_token", str(gob.get("stats", "")).find("ATK") < 0 and str(gob.get("stats", "")).find("atk") < 0) or failed

	failed = _check("group_item_1", cat.group_name("item", 1) == "Common") or failed
	failed = _check("group_mon_3", cat.group_name("monster", 3) == "Boss") or failed

	## Smoke / token / aside should not appear.
	failed = _check("no_bracers", cat.card("item", "bracers").is_empty() or not _in_pool(cat, "item", "bracers")) or failed

	if failed:
		push_error("matchup_catalog self-test failed")
		quit(1)
	else:
		print("MATCHUP_CATALOG_OK")
		quit(0)


func _in_pool(cat, kind: String, id: String) -> bool:
	for g in [1, 2, 3]:
		for c in cat.cards(kind, g):
			if str(c.get("id", "")) == id:
				return true
	return false


func _load_catalog(items: Dictionary, monsters: Dictionary) -> void:
	var f := FileAccess.open(CATALOG_JSON, FileAccess.READ)
	if f == null:
		push_error("cannot read catalog.json")
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for it in (data as Dictionary).get("items", []):
		if typeof(it) == TYPE_DICTIONARY and str(it.get("id", "")) != "":
			items[str(it["id"])] = it
	for m in (data as Dictionary).get("monsters", []):
		if typeof(m) == TYPE_DICTIONARY and str(m.get("id", "")) != "":
			monsters[str(m["id"])] = m


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok
