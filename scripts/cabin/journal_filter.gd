extends RefCounted
## Search and sort for the journal's monster and item pages. Pure: no scene needed.
## Rows are catalog cards (dictionaries with id, name, call_name, tier).

## book: the catalog's own order. seen: the newest met or found first.
const SORTS := ["book", "name", "rank", "seen"]


static func shown_name(row: Dictionary) -> String:
	var s: String = str(row.get("call_name", "")).strip_edges()
	if s == "":
		s = str(row.get("name", row.get("id", ""))).strip_edges()
	return s


## Every word typed must appear somewhere in the name.
static func matches(row: Dictionary, query: String) -> bool:
	var q := query.strip_edges().to_lower()
	if q == "":
		return true
	var hay := (shown_name(row) + " " + str(row.get("name", ""))).to_lower()
	for word in q.split(" ", false):
		if not hay.contains(word):
			return false
	return true


## Minion 1 to Boss 3 for monsters, Common 1 to Rare 3 for items. 0 when unknown.
static func tier(row: Dictionary) -> int:
	var t = row.get("tier", 0)
	if typeof(t) == TYPE_INT or typeof(t) == TYPE_FLOAT:
		return int(t)
	if typeof(t) == TYPE_STRING and (t as String).is_valid_int():
		return int(t)
	return 0


static func next_sort(sort: String) -> String:
	var i := SORTS.find(sort)
	return SORTS[(i + 1) % SORTS.size()]


## `seen_order` lists ids from first met to last met.
static func apply(rows: Array, query: String, sort: String, seen_order: Array = []) -> Array:
	var keep: Array = []
	for i in rows.size():
		var r = rows[i]
		if typeof(r) == TYPE_DICTIONARY and matches(r, query):
			keep.append({"row": r, "at": i})
	var when := {}
	for i in seen_order.size():
		when[str(seen_order[i])] = i
	match sort:
		"name":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var na := shown_name(a.row).to_lower()
				var nb := shown_name(b.row).to_lower()
				return na < nb if na != nb else a.at < b.at)
		"rank":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ta := tier(a.row)
				var tb := tier(b.row)
				if ta != tb:
					return ta < tb
				var na := shown_name(a.row).to_lower()
				var nb := shown_name(b.row).to_lower()
				return na < nb if na != nb else a.at < b.at)
		"seen":
			keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var wa: int = int(when.get(str(a.row.get("id", "")), -1))
				var wb: int = int(when.get(str(b.row.get("id", "")), -1))
				return wa > wb if wa != wb else a.at < b.at)
	var out: Array = []
	for k in keep:
		out.append(k.row)
	return out
