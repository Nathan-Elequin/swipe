extends "res://scripts/ui/parchment_card.gd"
## The "What's new" note: a short list of what changed since the player last looked,
## with the build number at the bottom. The words live in data/whats-new.json, newest
## note first; give each new note a new id and returning players are shown it once.
##
## A note may also carry "you_asked": changes that came from playtest feedback. Each entry
## is either {"change": "...", "from": "..."} (what changed, and the kind of feedback that
## caused it) or one whole line as a plain string. They show under their own heading
## after the note's lines. Leave the list empty, or leave it out, to show no such section.

const COPY := preload("res://scripts/player_copy.gd")
const NOTES_PATH := "res://data/whats-new.json"
const CARD_SIZE := Vector2(820, 640)

static var _cache: Array = []
static var _cache_loaded: bool = false

var _btn_close: Button


## Every note, newest first: [{id, title, lines, you_asked}].
## Optional gazette fields (nib_intro, bartleby_letter, draft) are ignored here so
## the What's New panel stays the short newest-only list it has always been.
static func notes() -> Array:
	var full: Array = notes_for_gazette()
	var out: Array = []
	for n in full:
		out.append({
			"id": n.get("id", ""),
			"title": n.get("title", ""),
			"lines": n.get("lines", []),
			"you_asked": n.get("you_asked", []),
		})
	return out


## Full notes for the Workbench Gazette, including optional fields.
## Newest first. Missing optional fields are empty / false (backward-compatible).
static func notes_for_gazette() -> Array:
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
		var d: Dictionary = n as Dictionary
		var id: String = str(d.get("id", "")).strip_edges()
		var lines: Array = []
		var raw_lines: Variant = d.get("lines", [])
		if typeof(raw_lines) == TYPE_ARRAY:
			for l in raw_lines:
				var s: String = str(l).strip_edges()
				if s != "":
					lines.append(s)
		var asked: Array = you_asked_lines(d)
		if id == "" or (lines.is_empty() and asked.is_empty()):
			continue
		_cache.append({
			"id": id,
			"title": str(d.get("title", "")).strip_edges(),
			"lines": lines,
			"you_asked": asked,
			"nib_intro": str(d.get("nib_intro", "")).strip_edges(),
			"bartleby_letter": str(d.get("bartleby_letter", "")).strip_edges(),
			"draft": bool(d.get("draft", false)),
		})
	return _cache


## The "You asked. I changed it." lines of one note, ready to show. Pure: no scene needed.
static func you_asked_lines(note: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = note.get("you_asked", [])
	if typeof(raw) != TYPE_ARRAY:
		return out
	for e in raw:
		if typeof(e) == TYPE_DICTIONARY:
			var change: String = str((e as Dictionary).get("change", "")).strip_edges()
			var said: String = str((e as Dictionary).get("from", "")).strip_edges()
			if change == "":
				continue
			if said == "":
				out.append(change)
			else:
				out.append(COPY.fill("whats_new.you_asked.line", {"from": said, "change": change}, "You said {from}. {change}"))
		else:
			var s: String = str(e).strip_edges()
			if s != "":
				out.append(s)
	return out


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
	var asked: Array = note.get("you_asked", [])
	if not asked.is_empty():
		var head: String = COPY.text("whats_new.you_asked.title", "You asked. I changed it.")
		var part: PackedStringArray = []
		for l in asked:
			part.append("•  " + str(l))
		out.append("[b]%s[/b]\n\n%s" % [head, "\n\n".join(part)])
	_body.text = "\n\n".join(out)
	set_foot(COPY.fill("whats_new.build", {"build": build}, "Build {build}") if build.strip_edges() != "" else "")
	_btn_close.text = COPY.text("whats_new.close", "Close")
	show_card()
