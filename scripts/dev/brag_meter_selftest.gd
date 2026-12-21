extends SceneTree
## The Brag-o-Meter's rows: empty rows stay hidden, filled rows show, "Monsters met"
## counts against the monsters the campaign can really deal, the Lantern row reads right.
## Run: godot --headless --path . --script res://scripts/dev/brag_meter_selftest.gd
## Expect BRAG_METER_OK.

const B := preload("res://scripts/cabin/brag_meter.gd")

var failed := false


func _init() -> void:
	## --- Rows show once they have something in them. ---
	var fresh: Array[String] = B.rows({"delves": 0})
	_check("a fresh save shows only Delves", fresh.size() == 1 and fresh[0].contains("0"))
	var full: Array[String] = B.rows({"delves": 7, "hauls": 3, "deepest": 2, "home": 12, "home_total": 90, "met": 20, "met_total": 78, "lantern": 3})
	_check("every filled row shows", full.size() == 6)
	_check("Deepest shows its number", _has(full, "2"))
	_check("Monsters met counts out of 78", _has(full, "20 of 78"))
	_check("Lantern row says 3 areas", _has(full, "3 areas"))
	_check("one area reads singular", _has(B.rows({"lantern": 1}), "1 area") and not _has(B.rows({"lantern": 1}), "1 areas"))
	_check("met never passes its total", _has(B.rows({"met": 40, "met_total": 35}), "40 of 40"))

	## --- The real pool: data/runtime.json against the catalog. ---
	var runtime: Dictionary = _read("res://data/runtime.json")
	var catalog: Dictionary = _read("res://data/catalog.json")
	var live: Array = runtime.get("monsters", [])
	var pool: int = B.monster_pool(catalog.get("monsters", []), live, {})
	_check("the pool is the live list, give or take set-aside cards (%d of %d)" % [pool, live.size()], pool > 35 and pool <= live.size())
	var mons := [
		{"id": "a", "pool": 1},
		{"id": "b", "pool": 2, "status": "retired"},
		{"id": "c", "pool": 0},
		{"id": "d", "pool": 3},
		{"id": "e", "pool": 1},
	]
	_check("set-aside, retired and not-live cards are left out", B.monster_pool(mons, ["a", "b", "c", "d"], {}) == 2)
	_check("a monster met some other way still counts", B.monster_pool(mons, ["a", "d"], {"zzz": true, "a": true}) == 3)

	## --- Old saves: deepest area named in the journal. ---
	var names := ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt"]
	var hist := [{"area": "Verdant Hollow"}, {"area": "Ashen Crypt"}, {"area": "nowhere"}]
	_check("deepest from the journal", B.deepest_from_history(hist, names) == 3)
	_check("no outings, no depth", B.deepest_from_history([], names) == 0)

	print("BRAG_METER_FAIL" if failed else "BRAG_METER_OK")
	quit(1 if failed else 0)


func _has(rows: Array[String], bit: String) -> bool:
	for r in rows:
		if r.contains(bit):
			return true
	return false


func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if typeof(v) == TYPE_DICTIONARY else {}


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
