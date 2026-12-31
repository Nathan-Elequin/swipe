extends CanvasLayer
## Secret soft-lock ending: ribbon banner from the top + scrawled parchment.
## Textures are swappable from STALEMATE_BREAK.RIBBON_TEX / PARCHMENT_TEX.

const STALEMATE := preload("res://scripts/stalemate_break.gd")

signal finished

var _dim: ColorRect
var _ribbon: Control
var _ribbon_label: Label
var _paper: Control
var _paper_label: Label
var _busy: bool = false


func setup() -> void:
	name = "StalemateBreakBanner"
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.05, 0.03, 0.02, 0.55)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.modulate.a = 0.0
	add_child(_dim)
	_ribbon = _make_ribbon()
	add_child(_ribbon)
	_paper = _make_paper()
	add_child(_paper)
	visible = false


func is_busy() -> bool:
	return _busy


func play(host: Node = null) -> void:
	if _busy:
		return
	_busy = true
	visible = true
	_ribbon_label.text = STALEMATE.RIBBON_LINE
	_paper_label.text = STALEMATE.PARCHMENT_LINE
	_ribbon.position = Vector2(_ribbon.position.x, -120.0)
	_ribbon.modulate.a = 1.0
	_paper.modulate.a = 0.0
	_paper.scale = Vector2(1.0, 0.08)
	_paper.pivot_offset = Vector2(_paper.size.x * 0.5, 0.0)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_ribbon, "position:y", 28.0, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(_paper, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(_paper, "scale:y", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	await tw.finished
	## Short hold so screenshots / selftests can see the settled frame.
	if host != null and host.get_tree() != null:
		await host.get_tree().create_timer(0.35, true, false, true).timeout
	_busy = false
	finished.emit()


func hide_now() -> void:
	_busy = false
	visible = false
	if _dim != null:
		_dim.modulate.a = 0.0


func _make_ribbon() -> Control:
	var root := Control.new()
	root.name = "Ribbon"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	root.offset_left = -420.0
	root.offset_right = 420.0
	root.offset_top = -120.0
	root.offset_bottom = -40.0
	var tex_path: String = STALEMATE.RIBBON_TEX
	if not ResourceLoader.exists(tex_path):
		tex_path = STALEMATE.RIBBON_FALLBACK
	if ResourceLoader.exists(tex_path):
		var np := NinePatchRect.new()
		np.name = "Plate"
		np.texture = load(tex_path) as Texture2D
		np.patch_margin_left = 24
		np.patch_margin_right = 24
		np.patch_margin_top = 12
		np.patch_margin_bottom = 12
		np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(np)
	else:
		var plate := ColorRect.new()
		plate.color = Color("7a1d16")
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(plate)
		var rim := ColorRect.new()
		rim.color = Color("e8c36a")
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(rim)
	_ribbon_label = Label.new()
	_ribbon_label.name = "Line"
	_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ribbon_label.add_theme_font_size_override("font_size", 28)
	_ribbon_label.add_theme_color_override("font_color", Color("f3dc9a") if not ResourceLoader.exists(STALEMATE.RIBBON_TEX) else Color("3a2414"))
	_ribbon_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	_ribbon_label.add_theme_constant_override("outline_size", 3)
	_ribbon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	_ribbon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_ribbon_label)
	return root


func _make_paper() -> Control:
	var root := Control.new()
	root.name = "Parchment"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.offset_left = -360.0
	root.offset_right = 360.0
	root.offset_top = -40.0
	root.offset_bottom = 160.0
	var tex_path: String = STALEMATE.PARCHMENT_TEX
	if not ResourceLoader.exists(tex_path):
		tex_path = STALEMATE.PARCHMENT_FALLBACK
	if ResourceLoader.exists(tex_path):
		var np := NinePatchRect.new()
		np.name = "Plate"
		np.texture = load(tex_path) as Texture2D
		np.patch_margin_left = 16
		np.patch_margin_right = 16
		np.patch_margin_top = 16
		np.patch_margin_bottom = 16
		np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(np)
	else:
		var plate := ColorRect.new()
		plate.color = Color("e8d4a8")
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(plate)
	_paper_label = Label.new()
	_paper_label.name = "Scrawl"
	_paper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paper_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_paper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_paper_label.add_theme_font_size_override("font_size", 22)
	_paper_label.add_theme_color_override("font_color", Color("3a2414"))
	_paper_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	_paper_label.add_theme_constant_override("outline_size", 0)
	_paper_label.rotation_degrees = -2.5
	_paper_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	_paper_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_paper_label)
	return root
