extends "res://scripts/ui/parchment_card.gd"
## "This will kill you. Do it anyway?" (see scripts/death_ask.gd).
## Two buttons: do it anyway, or go back. Esc, Space, Enter or a click outside go back,
## so a reflex key press never ends the run. Y does it anyway.

signal answered(go: bool)

const COPY := preload("res://scripts/player_copy.gd")
const CARD_SIZE := Vector2(640, 360)

var _go: bool = false


func setup() -> void:
	if _built:
		return
	build_card("DeathAskCard", CARD_SIZE)
	add_button(COPY.text("death_ask.back"), _on_back)
	add_button(COPY.text("death_ask.go"), _on_go)
	closed.connect(_on_closed)


## Ask. `body` is the line under the title (what costs what).
func ask(body: String) -> void:
	setup()
	_go = false
	_title.text = COPY.text("death_ask.title")
	_body.text = "[center]%s[/center]" % body
	set_foot(COPY.text("death_ask.foot"))
	show_card()


func _on_go() -> void:
	_go = true
	close_card()


func _on_back() -> void:
	_go = false
	close_card()


func _on_closed() -> void:
	answered.emit(_go)


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_Y:
		get_viewport().set_input_as_handled()
		_on_go()
		return
	super._input(event)
