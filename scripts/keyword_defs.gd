extends Object
class_name KeywordDefs
## Loads data/keyword-defs.json. Hot-reloads when the file mtime changes.
## Bodies are Nathan's authored definitions — never invent or restyle them here.

const PATH := "res://data/keyword-defs.json"

static var _cache: Dictionary = {}
static var _mtime: int = -1


static func ids() -> PackedStringArray:
	return PackedStringArray([
		"any", "eject", "enter", "across", "bear_trap", "move", "flee", "defeated", "marked",
		"poison", "spin", "on_spin", "spin_me", "always", "swap", "loaded", "unplayable", "rust", "exhaustion", "bounty", "decay", "ballistic_knives",
		"gaze", "freeze", "curse", "shroud", "silence", "toll", "hex",
		"neighbor", "keep", "attack", "block",
		"bag", "marble", "draw", "transform", "lifelink", "thorns", "overkill", "fully_blocking",
		"infinite",
	])


## The one keyword word list (audit D04, 2026-12-20). Card text, Nib's lines, the
## tutorial and the fight log all look words up here, so a word pops up everywhere
## or nowhere. Each id lists its exact word forms in lower case. Two-word forms are
## matched before single words ("fully blocking" before "blocking").
const WORDS := {
	"any": ["any monster", "any"],
	"eject": ["eject", "ejects", "ejected", "ejecting"],
	"enter": ["enter", "enters", "entered", "entering"],
	"across": ["across"],
	"bear_trap": ["bear trap", "bear traps"],
	"ballistic_knives": ["ballistic knives", "ballistic knifes"],
	"move": ["move", "moves", "movement"],
	"flee": ["flee", "flees", "fled", "fleeing"],
	"defeated": ["defeat", "defeats", "defeated", "defeating"],
	"marked": ["mark", "marks", "marked"],
	"poison": ["poison", "poisons", "poisoned"],
	"spin": ["spin", "spins", "spun", "spinning"],
	## Audit D08: "On Spin" is any Spin; "When you Spin me" is a Spin that lands on this monster.
	"on_spin": ["on spin"],
	"spin_me": ["when you spin me", "spin me"],
	"always": ["always"],
	"swap": ["swap", "swaps", "swapped"],
	"loaded": ["loaded"],
	"unplayable": ["unplayable"],
	"rust": ["rust"],
	"exhaustion": ["exhaustion"],
	"bounty": ["bounty", "bounties"],
	"decay": ["decay", "decayed"],
	"gaze": ["gaze", "gazes", "gazed"],
	"freeze": ["freeze", "freezes", "frozen", "thaw", "thaws", "thawed", "petrify", "petrifies", "petrified"],
	"curse": ["curse", "curses", "cursed"],
	"shroud": ["shroud", "shrouds", "shrouded"],
	"silence": ["silence", "silences", "silenced"],
	"toll": ["toll"],
	"hex": ["hex"],
	"neighbor": ["neighbor", "neighbors", "neighboring"],
	"keep": ["keep", "kept"],
	"attack": ["attack", "attacks", "attacked", "attacking"],
	"block": ["block", "blocks", "blocked", "blocking", "defend", "defends", "defending"],
	"bag": ["bag", "bags", "bagged"],
	"marble": ["marble", "marbles"],
	"draw": ["draw", "draws"],
	"transform": ["transform", "transforms", "transformed"],
	"lifelink": ["lifelink"],
	"thorns": ["thorns", "thorn"],
	"overkill": ["overkill"],
	"fully_blocking": ["fully blocking", "fully block", "fully blocked", "fully blocks"],
	"infinite": ["infinite"],
}

static var _word_to_id: Dictionary = {}
static var _words_sorted: PackedStringArray = PackedStringArray()


static func _ensure_words() -> void:
	if not _word_to_id.is_empty():
		return
	var all: Array = []
	for id in WORDS.keys():
		for w in WORDS[id]:
			_word_to_id[str(w)] = str(id)
			all.append(str(w))
	## Longest first, so a regex built from the list prefers phrases and long forms.
	all.sort_custom(func(a, b): return a.length() > b.length() or (a.length() == b.length() and a < b))
	_words_sorted = PackedStringArray(all)


static func words() -> PackedStringArray:
	## Every word form, longest first.
	_ensure_words()
	return _words_sorted


static func single_words() -> PackedStringArray:
	var out := PackedStringArray()
	for w in words():
		if w.find(" ") < 0:
			out.append(w)
	return out


static func phrases() -> PackedStringArray:
	var out := PackedStringArray()
	for w in words():
		if w.find(" ") >= 0:
			out.append(w)
	return out


static func id_of_word(piece: String) -> String:
	## Keyword id for a word or a short run of words ("Attack 3", "4 Poison").
	## Exact form first, then a two-word form inside it, then the first word that is a form.
	_ensure_words()
	var low: String = piece.strip_edges().to_lower()
	if low == "":
		return ""
	if _word_to_id.has(low):
		return str(_word_to_id[low])
	if low.find(" ") < 0:
		return ""
	for ph in phrases():
		if low.find(ph) >= 0:
			return str(_word_to_id[ph])
	for bit in low.split(" ", false):
		var b: String = bit.strip_edges()
		if _word_to_id.has(b):
			return str(_word_to_id[b])
	return ""


static var _checked_ms: int = -100000
## Perf: every def lookup used to stat the JSON (1–2 filesystem hits) to catch
## edits. Hover/refresh paths do dozens of lookups; check mtime at most 1/sec.
const RECHECK_MS := 1000


static func reload(force: bool = false) -> void:
	var now_ms: int = Time.get_ticks_msec()
	if not force and not _cache.is_empty() and now_ms - _checked_ms < RECHECK_MS:
		return
	_checked_ms = now_ms
	var abs_path: String = ProjectSettings.globalize_path(PATH)
	var m: int = -1
	if FileAccess.file_exists(PATH):
		m = int(FileAccess.get_modified_time(PATH))
	elif FileAccess.file_exists(abs_path):
		m = int(FileAccess.get_modified_time(abs_path))
	if not force and m == _mtime and not _cache.is_empty():
		return
	_mtime = m
	_cache.clear()
	if not FileAccess.file_exists(PATH):
		push_warning("KeywordDefs: missing %s" % PATH)
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_warning("KeywordDefs: cannot read %s" % PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("KeywordDefs: invalid JSON in %s" % PATH)
		return
	for k in (parsed as Dictionary).keys():
		var id: String = str(k)
		var row: Variant = (parsed as Dictionary)[k]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = row
		_cache[id] = {
			"title": str(d.get("title", id.capitalize())),
			"body": str(d.get("body", "")),
			"player_show": bool(d.get("player_show", true)),
			"category": str(d.get("category", _default_category(id))).strip_edges().to_lower(),
		}


static func all_ids() -> PackedStringArray:
	reload()
	return ids()


static func _resolve_id(id: String) -> String:
	## Petrify→Freeze rename: old id still resolves for mid-fight / editor leftovers.
	var key: String = id.strip_edges().to_lower()
	if key == "petrify":
		return "freeze"
	return key


static func title_of(id: String) -> String:
	reload()
	var key: String = _resolve_id(id)
	if _cache.has(key):
		return str((_cache[key] as Dictionary).get("title", key.capitalize()))
	return key.capitalize()


static func def_of(id: String) -> String:
	reload()
	var key: String = _resolve_id(id)
	if _cache.has(key):
		return str((_cache[key] as Dictionary).get("body", ""))
	return ""


static func entry(id: String) -> Dictionary:
	reload()
	var key: String = _resolve_id(id)
	if _cache.has(key):
		return (_cache[key] as Dictionary).duplicate()
	return {"title": key.capitalize(), "body": "", "player_show": true, "category": _default_category(key)}


static func _default_category(id: String) -> String:
	## Fallback when JSON has no category yet.
	match id.strip_edges().to_lower():
		"marble", "bag", "transform", "rust", "exhaustion", "bounty", "decay", "curse", "hex", "toll", "infinite":
			return "items"
		"enter", "across", "bear_trap", "poison", "gaze", "freeze", "petrify", "shroud", "silence", \
		"marked", "eject", "any", "lifelink", "thorns", "overkill":
			return "monsters"
		_:
			return "core"


static func category_of(id: String) -> String:
	reload()
	var key: String = id.strip_edges().to_lower()
	if _cache.has(key):
		var c: String = str((_cache[key] as Dictionary).get("category", "")).strip_edges().to_lower()
		if c == "items" or c == "monsters" or c == "core":
			return c
	return _default_category(key)


static func save_all(entries: Dictionary) -> bool:
	## Pretty-printed, stable key order matching ids() (not alphabetical).
	## Godot's JSON.stringify sorts object keys — build the document by hand.
	var lines: PackedStringArray = PackedStringArray()
	lines.append("{")
	var all: PackedStringArray = ids()
	for i in all.size():
		var id: String = all[i]
		var row: Variant = entries.get(id, _cache.get(id, {}))
		if typeof(row) != TYPE_DICTIONARY:
			row = {"title": id.capitalize(), "body": "", "player_show": true}
		var d: Dictionary = row
		var title: String = str(d.get("title", id.capitalize()))
		var body: String = str(d.get("body", ""))
		var show: bool = bool(d.get("player_show", true))
		var cat: String = str(d.get("category", _default_category(id))).strip_edges().to_lower()
		if cat != "items" and cat != "monsters":
			cat = "core"
		var comma: String = "," if i < all.size() - 1 else ""
		lines.append("  %s: {" % JSON.stringify(id))
		lines.append("    \"title\": %s," % JSON.stringify(title))
		lines.append("    \"body\": %s," % JSON.stringify(body))
		lines.append("    \"player_show\": %s," % ("true" if show else "false"))
		lines.append("    \"category\": %s" % JSON.stringify(cat))
		lines.append("  }%s" % comma)
	lines.append("}")
	lines.append("")
	var text: String = "\n".join(lines)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("KeywordDefs: cannot write %s" % PATH)
		return false
	f.store_string(text)
	f.close()
	reload(true)
	return true


static func player_shows(id: String) -> bool:
	## False = no chip, no inspect capsule, no callout hover card.
	reload()
	var key: String = id.strip_edges().to_lower()
	if not _cache.has(key):
		return false
	var d: Dictionary = _cache[key]
	if not bool(d.get("player_show", true)):
		return false
	return str(d.get("body", "")).strip_edges() != ""


static func icon_path(id: String) -> String:
	return "res://assets/ui/keyword/kw_%s.png" % id.strip_edges().to_lower()


static func card_icon_path(id: String) -> String:
	return "res://assets/ui/keyword/kw_%s_card.png" % id.strip_edges().to_lower()
