extends RefCounted
## "Designed with (nickname)" (B04). A card made with a code holder carries the playtester's
## nickname in its catalog row as "designed_with" (an optional text field; no field, or an
## empty one, means an ordinary card). This script reads it; nothing else needs a copy:
##   - the journal adds "Designed with {name}." under the card's entry,
##   - the workshop door / cabinet (and title Credits → Designed with Friends)
##     opens the Godhome Co-Designer Credits Hall (scripts/cabin/room_codesigner.gd),
##     which places every such card on a stone plinth in the matching wing.
## Pure: no scene, so scripts/dev/designed_with_selftest.gd checks it headless.

const COPY := preload("res://scripts/player_copy.gd")
const FIELD := "designed_with"
const MAX_LEN := 24


## The nickname on a catalog row, cleaned to one short line. "" for an ordinary card.
static func of(card: Dictionary) -> String:
	var s: String = str(card.get(FIELD, "")).replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()
	while s.find("  ") >= 0:
		s = s.replace("  ", " ")
	if s.length() > MAX_LEN:
		s = s.substr(0, MAX_LEN).strip_edges()
	return s


## The journal line for a card, or "" when it was not designed with anyone.
static func journal_line(card: Dictionary) -> String:
	var n: String = of(card)
	if n == "":
		return ""
	return COPY.fill("journal.designed_with", {"name": n}, "Designed with {name}.")


## Every live designed-with card in the catalog: [{id, kind, name, with}], items first,
## then monsters, each by name. A card still being made (not "live") stays a surprise.
static func cards(catalog: Dictionary) -> Array:
	var out: Array = []
	for kind in ["items", "monsters"]:
		var rows: Variant = catalog.get(kind, [])
		if typeof(rows) != TYPE_ARRAY:
			continue
		var found: Array = []
		for r in rows:
			if typeof(r) != TYPE_DICTIONARY:
				continue
			var n: String = of(r)
			if n == "" or str(r.get("status", "live")) != "live":
				continue
			var shown: String = str(r.get("call_name", "")).strip_edges()
			if shown == "":
				shown = str(r.get("name", r.get("id", ""))).strip_edges()
			found.append({"id": str(r.get("id", "")), "kind": "item" if kind == "items" else "monster", "name": shown, "with": n})
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
		out.append_array(found)
	return out


## The cabinet card's body: one line per card, or the empty-shelf words.
static func cabinet_text(catalog: Dictionary) -> String:
	var list: Array = cards(catalog)
	if list.is_empty():
		return COPY.text("cabin.designed_with.empty", "Nothing on these shelves yet.\nClear the Shadow Abyss. Then we design one together.")
	var lines: PackedStringArray = []
	for c in list:
		lines.append(COPY.fill("cabin.designed_with.row", {"card": str(c["name"]), "name": str(c["with"])}, "{card}, designed with {name}"))
	return "\n".join(lines)
