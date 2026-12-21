extends Control
## "What just happened": a short strip of the chain's steps beside the cascade rail.
##
## Rows appear as each ability finishes, so every step stays on screen long enough to
## read and says what it did, not only its name. When the chain ends the strip stays
## until the player's next click or key, then fades. Never takes input.

const CHAIN_STEPS := preload("res://scripts/chain_steps.gd")

const WIDTH := 380.0
const ROW_FONT := 17
const PAD := 10.0
const GAP_TO_RAIL := 8.0
const FADE_S := 0.25
## Fallback spot when there is no room left of the rail: under the moment banner.
const TOP_Y := 58.0

var steps = CHAIN_STEPS.new()
var _box: PanelContainer
var _rows: VBoxContainer
var _paper: bool = false
var _rail: Control = null
var _lingering: bool = false
var _tw: Tween = null


func setup(rail: Control = null) -> void:
	name = "ChainStrip"
	_rail = rail
	top_level = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 46
	visible = false
	_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.067, 0.051, 0.039, 0.86)
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(PAD)
	## Polish: chain strip on the shared tooltip parchment instead of a flat dark box.
	const PAPER := "res://assets/dungeon/home/ui/tooltip_parchment_9.png"
	if ResourceLoader.exists(PAPER):
		var pb := StyleBoxTexture.new()
		pb.texture = load(PAPER) as Texture2D
		for m in ["left", "right", "top", "bottom"]:
			pb.set("texture_margin_" + m, 12)
		pb.set_content_margin_all(PAD)
		_box.add_theme_stylebox_override("panel", pb)
		_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_paper = true
	else:
		_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", 4)
	_box.add_child(_rows)


## A new chain: clear anything left from the last one.
func begin() -> void:
	hide_now()
	steps.begin()


func step(step_name: String) -> void:
	steps.step(step_name)
	_refresh()


func note(kind: String, raw: String) -> void:
	if not steps.is_open():
		return
	steps.note(kind, raw)
	_refresh()


## The chain is over: keep the strip up until the next click or key.
func finish() -> void:
	steps.finish()
	if visible:
		_lingering = true


func is_showing() -> bool:
	return visible


func row_texts() -> Array[String]:
	return steps.rows()


func hide_now() -> void:
	_lingering = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	visible = false
	modulate.a = 1.0


func _refresh() -> void:
	if not steps.worth_showing():
		return
	var texts: Array[String] = steps.rows()
	while _rows.get_child_count() < texts.size():
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(WIDTH - PAD * 2.0, 0)
		l.add_theme_font_size_override("font_size", ROW_FONT)
		l.add_theme_color_override("font_color", Color("3a2414") if _paper else Color("f0e6d8"))
		l.add_theme_color_override("font_outline_color", Color("100e0c"))
		l.add_theme_constant_override("outline_size", 0 if _paper else 3)
		_rows.add_child(l)
	while _rows.get_child_count() > texts.size():
		var extra: Node = _rows.get_child(_rows.get_child_count() - 1)
		_rows.remove_child(extra)
		extra.queue_free()
	for i in texts.size():
		var lab := _rows.get_child(i) as Label
		lab.text = texts[i]
		## Older steps sit back a little; the newest reads brightest.
		lab.modulate.a = 1.0 if i == texts.size() - 1 else 0.78
	if _tw != null and _tw.is_valid():
		_tw.kill()
	modulate.a = 1.0
	visible = true
	_place()


func _place() -> void:
	_box.reset_size()
	var h: float = _box.get_combined_minimum_size().y
	_box.size = Vector2(WIDTH, h)
	size = _box.size
	var pos := Vector2.ZERO
	var view := Vector2(1680, 1040)
	if get_viewport() != null:
		view = get_viewport().get_visible_rect().size
	if _rail != null and is_instance_valid(_rail) and _rail.visible:
		var r: Rect2 = _rail.get_global_rect()
		pos = Vector2(r.position.x - GAP_TO_RAIL - WIDTH, r.position.y)
	if pos.x < 8.0:
		pos = Vector2((view.x - WIDTH) * 0.5, TOP_Y)
	pos.y = clampf(pos.y, 8.0, maxf(8.0, view.y - h - 8.0))
	global_position = pos


func _input(event: InputEvent) -> void:
	if not _lingering or not visible:
		return
	var click: bool = event is InputEventMouseButton and event.pressed
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if not click and not key:
		return
	## Never eat the click: it still does what it was for.
	_lingering = false
	_tw = create_tween()
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.tween_property(self, "modulate:a", 0.0, FADE_S)
	_tw.tween_callback(hide_now)
