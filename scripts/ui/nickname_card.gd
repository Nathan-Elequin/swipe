extends "res://scripts/ui/parchment_card.gd"
## "What should I call you?": one box for a playtester nickname, Save and Skip.
## Opened once when a player picks a longer goal, and again from Settings.
## Unlike the plain card, keys go to the box while it is up: Enter saves, Esc skips.

signal saved(nickname: String)

const COPY := preload("res://scripts/player_copy.gd")
const NICK := preload("res://scripts/playtest_nickname.gd")
const CARD_SIZE := Vector2(760, 420)

var _edit: LineEdit
var _btn_save: Button
var _btn_skip: Button


func setup() -> void:
	if _built:
		return
	build_card("NicknameCard", CARD_SIZE)
	## Same gate as the feedback box: game hotkeys stay quiet while the player types.
	add_to_group("playtest_feedback")
	_edit = LineEdit.new()
	_edit.max_length = NICK.MAX_LEN
	_edit.custom_minimum_size = Vector2(CARD_SIZE.x - 120, 48)
	_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.add_theme_font_size_override("font_size", 24)
	_edit.text_submitted.connect(func(_t: String) -> void: _on_save())
	var col: Node = _buttons.get_parent()
	col.add_child(_edit)
	col.move_child(_edit, _buttons.get_index())
	_btn_save = add_button("", _on_save)
	_btn_skip = add_button("", close_card)


func open_card(current: String = "") -> void:
	setup()
	_title.text = COPY.text("playtest.nickname.title", "What should I call you?")
	_body.text = COPY.text(
		"playtest.nickname.body",
		"I'll put it on the board and in the credits. And on anything we design together. You can change it in Settings."
	)
	_btn_save.text = COPY.text("playtest.nickname.save", "Save")
	_btn_skip.text = COPY.text("playtest.nickname.skip", "Skip")
	_edit.text = NICK.clean(current)
	show_card()
	_edit.grab_focus()
	_edit.caret_column = _edit.text.length()


func entered_name() -> String:
	return NICK.clean(_edit.text) if _edit != null else ""


func _on_save() -> void:
	if not visible:
		return
	saved.emit(entered_name())
	close_card()


## Let typing reach the box. Esc skips; Enter is handled by the box (text_submitted).
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close_card()
