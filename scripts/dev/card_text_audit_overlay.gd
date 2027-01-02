extends CanvasLayer
## Dev-only paint layer for the card-text audit. Never preloaded by runtime.

const OUTLINE := 3.0

var labels: Array = [] ## {rect, friendly, color, dashed, tag}
var legend_title: String = ""


func setup() -> void:
	name = "CardTextAuditOverlay"
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	var paint := Control.new()
	paint.name = "Paint"
	paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paint.draw.connect(_on_draw)
	add_child(paint)


func set_labels(rows: Array, title: String = "") -> void:
	labels = rows
	legend_title = title
	var paint: Control = get_node_or_null("Paint")
	if paint:
		paint.queue_redraw()


func _on_draw() -> void:
	var paint: Control = get_node_or_null("Paint")
	if paint == null:
		return
	for row in labels:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var r: Rect2 = row.get("rect", Rect2())
		if r.size.x < 2.0 or r.size.y < 2.0:
			continue
		var col: Color = row.get("color", Color.WHITE)
		var dashed: bool = bool(row.get("dashed", false))
		_outline(paint, r, col, dashed)
		var tag: String = str(row.get("tag", row.get("friendly", "")))
		if tag != "":
			_tag(paint, r, tag, col)
	_legend(paint)


func _outline(paint: Control, r: Rect2, col: Color, dashed: bool) -> void:
	var grow := r.grow(2.0)
	if dashed:
		_dash_rect(paint, grow, col, OUTLINE)
	else:
		paint.draw_rect(grow, col, false, OUTLINE)


func _dash_rect(paint: Control, r: Rect2, col: Color, width: float) -> void:
	var segs: Array = [
		[r.position, Vector2(r.end.x, r.position.y)],
		[Vector2(r.end.x, r.position.y), r.end],
		[r.end, Vector2(r.position.x, r.end.y)],
		[Vector2(r.position.x, r.end.y), r.position],
	]
	for seg in segs:
		_dash_line(paint, seg[0], seg[1], col, width, 8.0, 5.0)


func _dash_line(paint: Control, a: Vector2, b: Vector2, col: Color, width: float, on_len: float, off_len: float) -> void:
	var delta: Vector2 = b - a
	var total: float = delta.length()
	if total < 1.0:
		return
	var dir: Vector2 = delta / total
	var t := 0.0
	var draw_on := true
	while t < total:
		var step: float = on_len if draw_on else off_len
		var t2: float = minf(t + step, total)
		if draw_on:
			paint.draw_line(a + dir * t, a + dir * t2, col, width, true)
		t = t2
		draw_on = not draw_on


func _tag(paint: Control, r: Rect2, text: String, col: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var fs := 12
	var pad := Vector2(6, 3)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font else float(text.length() * 7)
	var th: float = float(fs + 4)
	var box := Rect2(r.position + Vector2(0, -th - 6), Vector2(tw + pad.x * 2.0, th + pad.y * 2.0))
	if box.position.y < 4.0:
		box.position.y = r.end.y + 4.0
	paint.draw_rect(box, Color(0.06, 0.05, 0.04, 0.88), true)
	paint.draw_rect(box, col, false, 2.0)
	if font:
		paint.draw_string(font, box.position + Vector2(pad.x, pad.y + fs), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _legend(paint: Control) -> void:
	if labels.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var fs := 13
	var seen := {}
	var rows: Array = []
	for row in labels:
		var key: String = str(row.get("friendly", ""))
		if key == "" or seen.has(key):
			continue
		seen[key] = true
		rows.append(row)
	var x := 12.0
	var y := 12.0
	var w := 280.0
	var h: float = 28.0 + float(rows.size()) * 18.0 + (18.0 if legend_title != "" else 0.0)
	paint.draw_rect(Rect2(x, y, w, h), Color(0.05, 0.04, 0.03, 0.82), true)
	paint.draw_rect(Rect2(x, y, w, h), Color(0.9, 0.85, 0.75, 0.55), false, 1.5)
	var cy := y + 18.0
	if legend_title != "" and font:
		paint.draw_string(font, Vector2(x + 10, cy), legend_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0e6d8"))
		cy += 18.0
	for row in rows:
		var col: Color = row.get("color", Color.WHITE)
		paint.draw_rect(Rect2(x + 10, cy - 10, 14, 14), col, true)
		if bool(row.get("dashed", false)):
			paint.draw_rect(Rect2(x + 10, cy - 10, 14, 14), Color.WHITE, false, 1.5)
		if font:
			paint.draw_string(font, Vector2(x + 30, cy), str(row.get("friendly", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0e6d8"))
		cy += 18.0
