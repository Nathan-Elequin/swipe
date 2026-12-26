extends "res://scripts/ui/parchment_card.gd"
## Credits, opened from the title screen: Nathan's note (who he is, and that he
## playtests and reviews other people's games), the art and sound credits, and a
## "Playtested by" list read from data/playtested-by.json (empty until Nathan fills it).
## "Designed with Friends" opens the Godhome Co-Designer Credits Hall.

signal designed_with_requested

const COPY := preload("res://scripts/player_copy.gd")
const NAMES_PATH := "res://data/playtested-by.json"
const CARD_SIZE := Vector2(860, 700)

var _btn_close: Button
var _btn_friends: Button


## The playtester names, in file order. Blank and repeated names are skipped.
static func playtester_names(path: String = NAMES_PATH) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var raw: Variant = (parsed as Dictionary).get("names", [])
	if typeof(raw) != TYPE_ARRAY:
		return out
	for n in raw:
		var s: String = str(n).strip_edges()
		if s != "" and not out.has(s):
			out.append(s)
	return out


## The whole card body as plain lines (BBCode only for the two headings).
static func compose_body(names: Array) -> String:
	var parts: Array = []
	parts.append(COPY.text("credits.note", ""))
	parts.append("[i]%s[/i]" % COPY.text("credits.signed", "Nathan"))
	parts.append("")
	parts.append(COPY.text("cabin.credits.body", ""))
	parts.append("")
	parts.append("[b]%s[/b]" % COPY.text("credits.playtested.title", "Playtested by"))
	if names.is_empty():
		parts.append(COPY.text("credits.playtested.empty", ""))
	else:
		var safe: Array = []
		for n in names:
			safe.append(str(n).replace("[", "[lb]"))
		parts.append(", ".join(PackedStringArray(safe)))
	return "\n".join(PackedStringArray(parts))


func setup() -> void:
	if _built:
		return
	build_card("CreditsCard", CARD_SIZE)
	_btn_friends = add_button("", _on_designed_with)
	_btn_close = add_button("", close_card)


func open_card() -> void:
	setup()
	_title.text = COPY.text("credits.title", "Credits")
	_body.text = compose_body(playtester_names())
	_btn_friends.text = COPY.text("cabin.designed_with.title", "Designed with Friends")
	_btn_close.text = COPY.text("cabin.credits.close", "Close")
	show_card()


func _on_designed_with() -> void:
	designed_with_requested.emit()
	close_card()
