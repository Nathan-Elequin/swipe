extends Control
## Comic balloon: sits up-right of the speaker, tail joins the oval and points at the sprite.
## Flee / Swap / Poison in the sentence use the same definition hover as the inspect plate.

const AwaitUtil := preload("res://scripts/await_util.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")

var _mouth: Vector2 = Vector2.ZERO
var _text: String = ""
var _rim: Color = Color("c4a574")
var _ink: Color = Color("1c120c")
var _paper: Color = Color("f7ecda")
var _font_sz := 21
var _rad := 28.0
var _body: RichTextLabel
var _kw_tip: Node = null
var _present_tw: Tween = null


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 96
	top_level = true
	visible = false
	texture_filter = TEXTURE_FILTER_NEAREST
	_kw_tip = KEYWORD_TIP.new()
	add_child(_kw_tip)
	if _kw_tip.has_method("setup"):
		_kw_tip.setup()
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.meta_underlined = false
	_body.add_theme_font_size_override("normal_font_size", _font_sz)
	_body.add_theme_font_size_override("bold_font_size", _font_sz)
	_body.add_theme_color_override("default_color", _ink)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	UxStyle.wire_def_hover(_body, _kw_tip, self)


func present(mouth_global: Vector2, text: String, look: Dictionary = {}, prefer_left: bool = false, keep_left_of: float = -1.0) -> void:
	var next: String = text.strip_edges()
	if next == "":
		_kill_present_tw()
		hide_speech()
		return
	## _place_speech re-calls present every frame for managed lines. Same text already
	## up: only re-anchor — do not restart the appear tween (that pinned alpha at 0).
	var same_line: bool = visible and _text == next
	_text = next
	_mouth = mouth_global
	_rim = look.get("metal", Color("c4a574"))
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var wrap := 260.0
	var plain: String = _plain_bb(_text)
	var tsz: Vector2 = font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, wrap, _font_sz)
	size = Vector2(maxf(tsz.x + 48.0, 200.0), maxf(tsz.y + 40.0, 72.0))
	global_position = _place_left() if prefer_left else _place_up_right()
	if keep_left_of > 0.0:
		global_position.x = minf(global_position.x, keep_left_of - size.x - 10.0)
		global_position.x = maxf(8.0, global_position.x)
	var has_kw: bool = _text.find("[url=kw:") >= 0
	if _body:
		_body.text = _text
		_body.position = Vector2(22.0, 16.0)
		_body.size = Vector2(size.x - 44.0, size.y - 28.0)
		## STOP only on the sentence so Flee / Swap can hover. The oval still passes clicks.
		_body.mouse_filter = Control.MOUSE_FILTER_STOP if has_kw else Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_PASS if has_kw else Control.MOUSE_FILTER_IGNORE
	# R2-B #92: pivot at the tail/mouth point. RM: alpha only.
	var local_mouth: Vector2 = _mouth - global_position
	pivot_offset = local_mouth
	visible = true
	queue_redraw()
	if same_line:
		return
	_kill_present_tw()
	modulate.a = 0.0
	scale = Vector2.ONE
	var reduce: bool = JUICE.reduce_motion_on(self)
	_present_tw = create_tween()
	_present_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if reduce:
		_present_tw.tween_property(self, "modulate:a", 1.0, 0.08)
	else:
		scale = Vector2(0.6, 0.6)
		_present_tw.tween_property(self, "scale", Vector2(1.05, 1.05), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_present_tw.tween_property(self, "scale", Vector2.ONE, 0.06)
		_present_tw.parallel().tween_property(self, "modulate:a", 1.0, 0.08)


func hide_speech() -> void:
	_kill_present_tw()
	if not visible:
		_clear_speech_state()
		return
	# R2-B #92: fade + slight shrink, then hide. Kill on re-present.
	var reduce: bool = JUICE.reduce_motion_on(self)
	_present_tw = create_tween()
	_present_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if reduce:
		_present_tw.tween_property(self, "modulate:a", 0.0, 0.08)
	else:
		_present_tw.tween_property(self, "modulate:a", 0.0, 0.1)
		_present_tw.parallel().tween_property(self, "scale", Vector2(0.97, 0.97), 0.1)
	_present_tw.tween_callback(_clear_speech_state)


func _clear_speech_state() -> void:
	visible = false
	_text = ""
	modulate.a = 1.0
	scale = Vector2.ONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _body:
		_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _kw_tip != null and is_instance_valid(_kw_tip) and _kw_tip.has_method("hide_def"):
		_kw_tip.set("_pinned", false)
		_kw_tip.hide_def()


func _kill_present_tw() -> void:
	if _present_tw != null and is_instance_valid(_present_tw):
		_present_tw.kill()
	_present_tw = null


func _plain_bb(raw: String) -> String:
	var rx := RegEx.new()
	if rx.compile("\\[[^\\]]+\\]") != OK:
		return raw
	return rx.sub(raw, "", true)


func _place_left() -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	var pos := Vector2(_mouth.x - size.x - 16.0, _mouth.y - size.y * 0.65)
	pos.x = clampf(pos.x, 8.0, maxf(8.0, vp.x - size.x - 8.0))
	pos.y = clampf(pos.y, 8.0, maxf(8.0, vp.y - size.y - 8.0))
	return pos


func _place_up_right() -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	var pos := Vector2(_mouth.x + 18.0, _mouth.y - size.y - 12.0)
	if pos.x + size.x > vp.x - 10.0:
		pos.x = _mouth.x - size.x - 14.0
	if pos.y < 8.0:
		pos.y = 8.0
	pos.x = clampf(pos.x, 8.0, maxf(8.0, vp.x - size.x - 8.0))
	pos.y = clampf(pos.y, 8.0, maxf(8.0, vp.y - size.y - 8.0))
	return pos


func _draw() -> void:
	if _text == "" or not visible:
		return
	var r := Rect2(Vector2.ZERO, size)
	var local_mouth: Vector2 = _mouth - global_position
	var shadow := Color(0.08, 0.05, 0.03, 0.32)
	_fill_round(Rect2(Vector2(3, 5), size), _rad, shadow)
	var tail: PackedVector2Array = _tail_pts(r, _rad, local_mouth)
	if tail.size() == 3:
		var sh := PackedVector2Array()
		for p in tail:
			sh.append(p + Vector2(3, 5))
		draw_colored_polygon(sh, shadow)
		draw_colored_polygon(tail, _paper)
	_fill_round(r, _rad, _paper)
	_stroke_round(r, _rad, _rim, 2.6)
	if tail.size() == 3:
		draw_line(tail[0], tail[2], _rim, 2.6, true)
		draw_line(tail[1], tail[2], _rim, 2.6, true)


func _tail_pts(r: Rect2, rad: float, mouth: Vector2) -> PackedVector2Array:
	if r.grow(-14.0).has_point(mouth):
		return PackedVector2Array()
	var c: Vector2 = r.get_center()
	var dir: Vector2 = mouth - c
	if dir.length() < 2.0:
		return PackedVector2Array()
	dir = dir.normalized()
	var attach: Vector2 = _ray_hit_round(c, dir, r, rad)
	var tan: Vector2 = Vector2(-dir.y, dir.x)
	var a: Vector2 = attach + tan * 17.0 - dir * 8.0
	var b: Vector2 = attach - tan * 17.0 - dir * 8.0
	var tip: Vector2 = mouth - dir * 4.0
	return PackedVector2Array([a, b, tip])


func _ray_hit_round(origin: Vector2, dir: Vector2, r: Rect2, rad: float) -> Vector2:
	var lo := 0.0
	var hi: float = r.size.length()
	for _i in 18:
		var mid: float = (lo + hi) * 0.5
		if _inside_round(origin + dir * mid, r, rad):
			lo = mid
		else:
			hi = mid
	return origin + dir * lo


func _inside_round(p: Vector2, r: Rect2, rad: float) -> bool:
	var rr: float = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var c: Vector2 = r.get_center()
	var h: Vector2 = r.size * 0.5
	var d := Vector2(absf(p.x - c.x), absf(p.y - c.y))
	var q: Vector2 = d - h + Vector2(rr, rr)
	if q.x <= 0.0 and d.y <= h.y:
		return true
	if q.y <= 0.0 and d.x <= h.x:
		return true
	var corner := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0))
	return corner.length_squared() <= rr * rr


func _fill_round(r: Rect2, rad: float, col: Color) -> void:
	var rr: float = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	draw_rect(Rect2(r.position + Vector2(rr, 0.0), Vector2(r.size.x - rr * 2.0, r.size.y)), col)
	draw_rect(Rect2(r.position + Vector2(0.0, rr), Vector2(r.size.x, r.size.y - rr * 2.0)), col)
	draw_circle(r.position + Vector2(rr, rr), rr, col)
	draw_circle(Vector2(r.end.x - rr, r.position.y + rr), rr, col)
	draw_circle(Vector2(r.position.x + rr, r.end.y - rr), rr, col)
	draw_circle(r.end - Vector2(rr, rr), rr, col)


func _stroke_round(r: Rect2, rad: float, col: Color, w: float) -> void:
	var rr: float = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	draw_line(Vector2(r.position.x + rr, r.position.y), Vector2(r.end.x - rr, r.position.y), col, w, true)
	draw_line(Vector2(r.position.x + rr, r.end.y), Vector2(r.end.x - rr, r.end.y), col, w, true)
	draw_line(Vector2(r.position.x, r.position.y + rr), Vector2(r.position.x, r.end.y - rr), col, w, true)
	draw_line(Vector2(r.end.x, r.position.y + rr), Vector2(r.end.x, r.end.y - rr), col, w, true)
	draw_arc(r.position + Vector2(rr, rr), rr, PI, PI * 1.5, 14, col, w, true)
	draw_arc(Vector2(r.end.x - rr, r.position.y + rr), rr, -PI * 0.5, 0.0, 14, col, w, true)
	draw_arc(r.end - Vector2(rr, rr), rr, 0.0, PI * 0.5, 14, col, w, true)
	draw_arc(Vector2(r.position.x + rr, r.end.y - rr), rr, PI * 0.5, PI, 14, col, w, true)
