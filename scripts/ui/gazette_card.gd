extends "res://scripts/ui/parchment_card.gd"
## Workbench Gazette: every What's New note, newest first, with optional Nib intro,
## "You asked. I changed it.", and a Bartleby letter. Same parchment as What's New.
## Data: data/whats-new.json (backward-compatible optional fields).

const COPY := preload("res://scripts/player_copy.gd")
const WHATS_NEW := preload("res://scripts/ui/whats_new_card.gd")
const CARD_SIZE := Vector2(860, 680)

signal issue_opened(issue_id: String)

var _btn_prev: Button
var _btn_next: Button
var _btn_close: Button
var _index: int = 0
var _masthead: Label
var _issue_line: Label


static func gazette_notes() -> Array:
	## Full notes with optional gazette fields. Newest first.
	return WHATS_NEW.notes_for_gazette()


static func latest_id() -> String:
	var all: Array = gazette_notes()
	return str(all[0].get("id", "")) if not all.is_empty() else ""


func setup() -> void:
	if _built:
		return
	build_card("GazetteCard", CARD_SIZE)
	## Masthead above the usual title slot: replace title look for newspaper chrome.
	_title.visible = false
	var col: VBoxContainer = _panel.get_child(0) as VBoxContainer
	_masthead = Label.new()
	_masthead.name = "Masthead"
	_masthead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_masthead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_masthead.add_theme_font_size_override("font_size", 36)
	const TITLE_FONT := "res://assets/ui/fonts/Nunito-Bold.ttf"
	if ResourceLoader.exists(TITLE_FONT):
		_masthead.add_theme_font_override("font", load(TITLE_FONT) as Font)
	_masthead.add_theme_color_override("font_color", INK)
	_masthead.text = COPY.text("gazette.masthead", "The Workbench Gazette")
	col.add_child(_masthead)
	col.move_child(_masthead, 0)
	_issue_line = Label.new()
	_issue_line.name = "IssueLine"
	_issue_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_issue_line.add_theme_font_size_override("font_size", 18)
	_issue_line.add_theme_color_override("font_color", INK_SOFT)
	col.add_child(_issue_line)
	col.move_child(_issue_line, 1)
	_btn_prev = add_button(COPY.text("gazette.prev", "Prev"), _on_prev)
	_btn_next = add_button(COPY.text("gazette.next", "Next"), _on_next)
	_btn_close = add_button(COPY.text("gazette.close", "Close"), close_card)
	## Prev | Next | Close — put Prev before Next before Close.
	_buttons.move_child(_btn_prev, 0)
	_buttons.move_child(_btn_next, 1)
	_buttons.move_child(_btn_close, 2)


func open_latest() -> void:
	setup()
	var all: Array = gazette_notes()
	if all.is_empty():
		return
	_show_index(0)


func open_at(index: int) -> void:
	setup()
	var all: Array = gazette_notes()
	if all.is_empty():
		return
	_show_index(clampi(index, 0, all.size() - 1))


func current_id() -> String:
	var all: Array = gazette_notes()
	if _index < 0 or _index >= all.size():
		return ""
	return str(all[_index].get("id", ""))


func _show_index(i: int) -> void:
	var all: Array = gazette_notes()
	if all.is_empty():
		return
	_index = clampi(i, 0, all.size() - 1)
	var note: Dictionary = all[_index]
	var nid: String = str(note.get("id", ""))
	var title: String = str(note.get("title", "")).strip_edges()
	var issue_n: int = all.size() - _index
	_masthead.text = COPY.text("gazette.masthead", "The Workbench Gazette")
	var issue_fallback := "Issue {n} · {date}"
	if title != "":
		issue_fallback = "Issue {n} · {date} — {title}"
	_issue_line.text = COPY.fill(
		"gazette.issue",
		{"n": issue_n, "date": nid, "title": title},
		issue_fallback
	)

	var out: PackedStringArray = []
	var intro: String = str(note.get("nib_intro", "")).strip_edges()
	if intro != "":
		out.append("[i]%s[/i]" % intro)
	for l in note.get("lines", []):
		out.append("•  " + str(l))
	var asked: Array = note.get("you_asked", [])
	if not asked.is_empty():
		var head: String = COPY.text("whats_new.you_asked.title", "You asked. I changed it.")
		var part: PackedStringArray = []
		for l in asked:
			part.append("•  " + str(l))
		out.append("[b]%s[/b]\n\n%s" % [head, "\n\n".join(part)])
	var letter: String = str(note.get("bartleby_letter", "")).strip_edges()
	if letter != "":
		var lhead: String = COPY.text("gazette.bartleby.title", "A letter from Bartleby")
		out.append("[b]%s[/b]\n\n[i]%s[/i]" % [lhead, letter])
	_body.text = "\n\n".join(out)
	set_foot("")
	_btn_prev.text = COPY.text("gazette.prev", "Prev")
	_btn_next.text = COPY.text("gazette.next", "Next")
	_btn_close.text = COPY.text("gazette.close", "Close")
	## Next disabled on newest; Prev disabled on oldest — same clear disabled look.
	_set_nav_disabled(_btn_prev, _index >= all.size() - 1)
	_set_nav_disabled(_btn_next, _index <= 0)
	show_card()
	issue_opened.emit(nid)


## Same pressed-in plank + faded ink at either end of the archive.
func _set_nav_disabled(b: Button, off: bool) -> void:
	if b == null:
		return
	b.disabled = off
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if off else Control.CURSOR_POINTING_HAND
	## dress_button already wires the disabled stylebox; reinforce so both ends match.
	b.modulate = Color(0.72, 0.68, 0.62, 1.0) if off else Color.WHITE


func _on_prev() -> void:
	## Older issues (higher index).
	if _btn_prev != null and _btn_prev.disabled:
		return
	_show_index(_index + 1)


func _on_next() -> void:
	## Newer issues (lower index).
	if _btn_next != null and _btn_next.disabled:
		return
	_show_index(_index - 1)
