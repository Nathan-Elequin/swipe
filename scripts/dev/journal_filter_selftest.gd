extends SceneTree
## The journal's search box and sort button: what a search keeps, and each sort order.
## Run: godot --headless --path . --script res://scripts/dev/journal_filter_selftest.gd
## Expect JOURNAL_FILTER_OK.

const F := preload("res://scripts/cabin/journal_filter.gd")

var failed := false


func _initialize() -> void:
	var rows := [
		{"id": "wizard", "name": "Wizard", "tier": 2},
		{"id": "goblin", "name": "Goblin", "tier": 1},
		{"id": "dragon", "name": "Dragon", "tier": 3},
		{"id": "imp", "name": "Imp", "call_name": "Grumpy Imp", "tier": 1},
		{"id": "odd", "name": "Odd Thing", "tier": null},
	]
	_check("no search, book order keeps everything as it was", _ids(F.apply(rows, "", "book")) == ["wizard", "goblin", "dragon", "imp", "odd"])
	_check("search ignores case", _ids(F.apply(rows, "DRAG", "book")) == ["dragon"])
	_check("search reads the shown name", _ids(F.apply(rows, "grumpy", "book")) == ["imp"])
	_check("every word must match", _ids(F.apply(rows, "odd thing", "book")) == ["odd"] and F.apply(rows, "odd wizard", "book").is_empty())
	_check("spaces alone are no search", F.apply(rows, "   ", "book").size() == 5)
	_check("name sort is A to Z by the shown name", _ids(F.apply(rows, "", "name")) == ["dragon", "goblin", "imp", "odd", "wizard"])
	_check("rank sort is low to high, then by name", _ids(F.apply(rows, "", "rank")) == ["odd", "goblin", "imp", "wizard", "dragon"])
	_check("newest seen comes first, never seen last", _ids(F.apply(rows, "", "seen", ["goblin", "dragon", "wizard"])) == ["wizard", "dragon", "goblin", "imp", "odd"])
	_check("search and sort together", _ids(F.apply(rows, "i", "name")) == ["goblin", "imp", "odd", "wizard"])
	_check("the sort button goes round", F.next_sort("book") == "name" and F.next_sort("name") == "rank" and F.next_sort("rank") == "seen" and F.next_sort("seen") == "book")
	_check("an odd sort falls back to the first", F.next_sort("nonsense") == "book")
	_check("a string rank still counts", F.tier({"tier": "2"}) == 2 and F.tier({}) == 0)
	_check("rows that are not cards are dropped", F.apply(["x", null, rows[0]], "", "book").size() == 1)
	print("JOURNAL_FILTER_FAIL" if failed else "JOURNAL_FILTER_OK")
	quit(1 if failed else 0)


func _ids(a: Array) -> Array:
	var out: Array = []
	for r in a:
		out.append(str(r.get("id", "")))
	return out


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
