extends CanvasLayer
## Secret soft-lock ending: ribbon banner from the top + scrawled parchment.
## Built from existing plates (parchment_panel_9, nameplate) plus runtime ribbon
## tails/gold trim — no new PNG bytes. Swappable stems still honored when present.

const STALEMATE := preload("res://scripts/stalemate_break.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

## Handwritten-leaning face already in the tree (legacy, still OFL).
const SCRAWL_FONT := "res://assets/ui/fonts/grenze/Grenze-Bold.ttf"

signal finished
signal ribbon_settled
signal parchment_settled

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
	_dim.color = Color(0.05, 0.03, 0.02, 0.45)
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


## Force a settled frame for verification shots (ribbon / paper / both).
func show_settled(which: String = "both") -> void:
	visible = true
	_ribbon_label.text = STALEMATE.RIBBON_LINE
	_paper_label.text = STALEMATE.PARCHMENT_LINE
	_dim.modulate.a = 1.0
	_ribbon.position.y = 28.0
	_ribbon.modulate.a = 1.0
	_ribbon.visible = which != "paper_only"
	if which == "ribbon":
		_paper.modulate.a = 0.0
		_paper.scale = Vector2(1.0, 0.08)
		_paper.visible = false
	else:
		_paper.visible = true
		_paper.modulate.a = 1.0
		_paper.scale = Vector2.ONE


func play(host: Node = null) -> void:
	if _busy:
		return
	_busy = true
	visible = true
	_ribbon.visible = true
	_paper.visible = true
	_ribbon_label.text = STALEMATE.RIBBON_LINE
	_paper_label.text = STALEMATE.PARCHMENT_LINE
	_ribbon.position = Vector2(_ribbon.position.x, -140.0)
	_ribbon.modulate.a = 1.0
	_paper.modulate.a = 0.0
	_paper.scale = Vector2(1.0, 0.08)
	_paper.pivot_offset = Vector2(_paper.size.x * 0.5, 0.0)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_ribbon, "position:y", 28.0, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished
	ribbon_settled.emit()
	tw = create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(0.35)
	tw.tween_property(_paper, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(_paper, "scale:y", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	await tw.finished
	parchment_settled.emit()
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


func _scrawl_font() -> Font:
	if ResourceLoader.exists(SCRAWL_FONT):
		return load(SCRAWL_FONT) as Font
	return GAME_FONTS.body_bold()


func _make_ribbon() -> Control:
	var root := Control.new()
	root.name = "Ribbon"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	root.offset_left = -460.0
	root.offset_right = 460.0
	root.offset_top = -140.0
	root.offset_bottom = -20.0
	## Prefer a Pixel-authored stem when it lands; otherwise compose a ribbon
	## from red cloth + gold trim + folded V-tails (runtime geometry).
	var tex_path: String = STALEMATE.RIBBON_TEX
	if ResourceLoader.exists(tex_path):
		var np := NinePatchRect.new()
		np.name = "Plate"
		np.texture = load(tex_path) as Texture2D
		np.patch_margin_left = 48
		np.patch_margin_right = 48
		np.patch_margin_top = 16
		np.patch_margin_bottom = 16
		np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(np)
	else:
		_compose_ribbon_geometry(root)
	_ribbon_label = Label.new()
	_ribbon_label.name = "Line"
	_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ribbon_label.add_theme_font_override("font", GAME_FONTS.body_extra() if GAME_FONTS.body_extra() != null else GAME_FONTS.body_bold())
	_ribbon_label.add_theme_font_size_override("font_size", 30)
	_ribbon_label.add_theme_color_override("font_color", Color("fff4c8"))
	_ribbon_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	_ribbon_label.add_theme_constant_override("outline_size", 4)
	_ribbon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	## Keep label inside the center cloth, clear of the folded tails.
	_ribbon_label.offset_left = 90.0
	_ribbon_label.offset_right = -90.0
	_ribbon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_ribbon_label)
	return root


## Red cloth band + gold rim + left/right folded tails (V notch), all Controls.
func _compose_ribbon_geometry(root: Control) -> void:
	var cloth := Color("7a1d16")
	var cloth_dark := Color("4e0f0c")
	var cloth_lit := Color("a52a22")
	var gold := Color("e8c36a")
	var gold_dark := Color("9a6f28")
	## Center band.
	var band := ColorRect.new()
	band.name = "Cloth"
	band.color = cloth
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.offset_left = 70.0
	band.offset_right = -70.0
	root.add_child(band)
	## Top highlight stripe.
	var hi := ColorRect.new()
	hi.color = cloth_lit
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hi.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hi.offset_left = 70.0
	hi.offset_right = -70.0
	hi.offset_top = 0.0
	hi.offset_bottom = 6.0
	root.add_child(hi)
	## Bottom shadow stripe.
	var sh := ColorRect.new()
	sh.color = cloth_dark
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sh.offset_left = 70.0
	sh.offset_right = -70.0
	sh.offset_top = -8.0
	sh.offset_bottom = 0.0
	root.add_child(sh)
	## Gold trim top + bottom.
	for pair in [[0.0, 3.0], [-3.0, 0.0]]:
		var trim := ColorRect.new()
		trim.color = gold
		trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if float(pair[0]) == 0.0:
			trim.set_anchors_preset(Control.PRESET_TOP_WIDE)
			trim.offset_top = float(pair[0])
			trim.offset_bottom = float(pair[1])
		else:
			trim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			trim.offset_top = float(pair[0])
			trim.offset_bottom = float(pair[1])
		trim.offset_left = 70.0
		trim.offset_right = -70.0
		root.add_child(trim)
	## Inner gold hairline under the top trim.
	var hair := ColorRect.new()
	hair.color = gold_dark
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hair.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hair.offset_left = 74.0
	hair.offset_right = -74.0
	hair.offset_top = 3.0
	hair.offset_bottom = 5.0
	root.add_child(hair)
	## Folded tails — Polygon2D in local ribbon space.
	_add_tail(root, true, cloth, cloth_dark, gold)
	_add_tail(root, false, cloth, cloth_dark, gold)


func _add_tail(root: Control, left: bool, cloth: Color, cloth_dark: Color, gold: Color) -> void:
	var poly := Polygon2D.new()
	poly.name = "Tail%s" % ("L" if left else "R")
	poly.color = cloth
	## Ribbon height ~120; tail folds back under the band.
	## Left: points from band edge out into a V-notch fold.
	var w: float = 920.0
	var h: float = 120.0
	var x0: float = 0.0 if left else w - 70.0
	var x1: float = 70.0 if left else w
	var mid_x: float = 18.0 if left else w - 18.0
	var notch_x: float = 52.0 if left else w - 52.0
	poly.polygon = PackedVector2Array([
		Vector2(x0, 0.0),
		Vector2(x1, 0.0),
		Vector2(x1, h),
		Vector2(notch_x, h * 0.55),
		Vector2(x0, h),
	])
	root.add_child(poly)
	## Darker fold underside triangle.
	var fold := Polygon2D.new()
	fold.name = "Fold%s" % ("L" if left else "R")
	fold.color = cloth_dark
	if left:
		fold.polygon = PackedVector2Array([
			Vector2(x1, 8.0),
			Vector2(mid_x + 8.0, h * 0.5),
			Vector2(x1, h - 8.0),
		])
	else:
		fold.polygon = PackedVector2Array([
			Vector2(x0, 8.0),
			Vector2(mid_x - 8.0, h * 0.5),
			Vector2(x0, h - 8.0),
		])
	root.add_child(fold)
	## Gold edge along the outer vertical.
	var edge := ColorRect.new()
	edge.color = gold
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.position = Vector2(0.0 if left else w - 3.0, 0.0)
	edge.size = Vector2(3.0, h)
	root.add_child(edge)


func _make_paper() -> Control:
	var root := Control.new()
	root.name = "Parchment"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.offset_left = -380.0
	root.offset_right = 380.0
	root.offset_top = -20.0
	root.offset_bottom = 200.0
	var tex_path: String = STALEMATE.PARCHMENT_TEX
	if not ResourceLoader.exists(tex_path):
		tex_path = STALEMATE.PARCHMENT_FALLBACK
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/ui/panel/parchment_panel_9.png"
	if ResourceLoader.exists(tex_path):
		var np := NinePatchRect.new()
		np.name = "Plate"
		np.texture = load(tex_path) as Texture2D
		np.patch_margin_left = 20
		np.patch_margin_right = 20
		np.patch_margin_top = 20
		np.patch_margin_bottom = 20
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
	_paper_label.add_theme_font_override("font", _scrawl_font())
	_paper_label.add_theme_font_size_override("font_size", 28)
	_paper_label.add_theme_color_override("font_color", Color("2a1a10"))
	_paper_label.add_theme_color_override("font_shadow_color", Color(0.55, 0.42, 0.28, 0.55))
	_paper_label.add_theme_constant_override("shadow_offset_x", 1)
	_paper_label.add_theme_constant_override("shadow_offset_y", 2)
	_paper_label.add_theme_constant_override("outline_size", 0)
	_paper_label.rotation_degrees = -3.0
	_paper_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	_paper_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_paper_label)
	return root
