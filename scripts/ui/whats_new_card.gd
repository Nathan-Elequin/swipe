extends "res://scripts/ui/parchment_card.gd"
## The "What's new" note: a short list of what changed since the player last looked,
## with the build number at the bottom. The words live in data/whats-new.json, newest
## note first; give each new note a new id and returning players are shown it once.

const COPY := preload("res://scripts/player_copy.gd")
const NOTES_PATH := "res://data/whats-new.json"
const CARD_SIZE := Vector2(820, 640)

static var _cache: Array = []
static var _cache_loaded: bool = false

var _btn_close: Button


## Every note, newest first: [{id, title, lines}].
static func notes() -> Array:
	if _cache_loaded:
		return _cache
	_cache_loaded = true
	_cache = []
	if not FileAccess.file_exists(NOTES_PATH):
		return _cache
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NOTES_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return _cache
	var raw: Variant = (parsed as Dictionary).get("notes", [])
	if typeof(raw) != TYPE_ARRAY:
		return _cache
	for n in raw:
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var id: String = str((n as Dictionary).get("id", "")).strip_edges()
		var lines: Array = []
		var raw_lines: Variant = (n as Dictionary).get("lines", [])
		if typeof(raw_lines) == TYPE_ARRAY:
			for l in raw_lines:
				var s: String = str(l).strip_edges()
				if s != "":
					lines.append(s)
		if id == "" or lines.is_empty():
			continue
		_cache.append({"id": id, "title": str((n as Dictionary).get("title", "")).strip_edges(), "lines": lines})
	return _cache


static func latest_id() -> String:
	var all: Array = notes()
	return str(all[0].get("id", "")) if not all.is_empty() else ""


## The name a note is remembered under once the player has read it.
static func seen_key(id: String) -> String:
	return "whats_new." + id


func setup() -> void:
	if _built:
		return
	build_card("WhatsNewCard", CARD_SIZE)
	_btn_close = add_button("", close_card)


## Shows the newest note. `build` is the build number printed at the bottom.
func open_card(build: String = "") -> void:
	setup()
	var all: Array = notes()
	if all.is_empty():
		return
	var note: Dictionary = all[0]
	var title: String = str(note.get("title", ""))
	_title.text = title if title != "" else COPY.text("whats_new.title", "What's new")
	var out: PackedStringArray = []
	for l in note.get("lines", []):
		out.append("•  " + str(l))
	_body.text = "\n\n".join(out)
	set_foot(COPY.fill("whats_new.build", {"build": build}, "Build {build}") if build.strip_edges() != "" else "")
	_btn_close.text = COPY.text("whats_new.close", "Close")
	show_card()
