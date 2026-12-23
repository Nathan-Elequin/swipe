class_name NibPointer
extends Control
## Dialogue spotlight: dim cutout + gold ring + hand beside the target + line from Nib.
## Placement math lives in PointerPlacement — fingertip stays outside the target.
## The hand NEVER parks on the dialog panel. If the target cannot be resolved, we hide.


const PointerPlacement := preload("res://scripts/ui/pointer_placement.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const GLOVE_PATH := "res://assets/ui/tutorial/tut_glove_bob_f%d.png"
const ARROWHEAD_PATH := "res://assets/ui/tutorial/tut_arrowhead_f0.png"
const ARROW_ART_ANGLE := -PI / 4.0
const ARROWHEAD_RADIUS := 20.0

var _ink: Control = null
var _dimmer: ColorRect = null
var _ring: Panel = null
var _ring_style: StyleBoxFlat = null
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _hand_pos: Vector2 = Vector2.ZERO
var _hand_rot: float = 0.0
var _approach: Vector2 = Vector2.UP
var _bob_amp: float = 0.0
var _highlight: Rect2 = Rect2()
var _target: Rect2 = Rect2()
var _target_node: Control = null
var _dialog_rect: Rect2 = Rect2()
var _active: bool = false
var _pulse_tw: Tween = null
var _pointer_clock: float = 0.0
var _glove: AnimatedSprite2D = null
var _arrowhead: Sprite2D = null
var _sprite_pointer: bool = false
var _prefer_side: String = ""
var _resize_wired: bool = false
var _long_arrow: bool = false


func _ready() -> void:
	name = "NibPointer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Above cabin / run-lesson dialog (z ~200) so the hand is never under the panel.
	z_index = 220
	z_as_relative = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_dimmer()
	_ink = Control.new()
	_ink.name = "PointerInk"
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ink.z_index = 2
	_ink.draw.connect(_draw_pointer)
	add_child(_ink)
	_ensure_pointer_sprites()
	_ensure_gold_ring()
	visible = false
	set_process(true)


func _process(delta: float) -> void:
	if not _active:
		return
	## Re-resolve a live Control target each frame so page slides / layout stay honest.
	if _target_node != null:
		if not is_instance_valid(_target_node) or not _target_node.is_visible_in_tree():
			clear()
			return
		var live: Rect2 = _target_node.get_global_rect()
		if not PointerPlacement.target_resolvable(live, get_viewport_rect()):
			clear()
			return
		if live.position.distance_to(_target.position) > 0.5 or live.size != _target.size:
			_target = live
			_recompute()
	_pointer_clock += delta
	_place_sprites()
	if _ink != null:
		_ink.queue_redraw()


func _ensure_dimmer() -> void:
	if _dimmer != null and is_instance_valid(_dimmer):
		return
	_dimmer = ColorRect.new()
	_dimmer.name = "SpotlightDim"
	_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dimmer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dimmer.z_index = 0
	_dimmer.color = Color(0, 0, 0, 0)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 hole = vec4(0.0);
uniform vec4 dialog = vec4(0.0);
uniform float dim_a = 0.50;
uniform vec2 view_size = vec2(1680.0, 1040.0);
bool _in(vec2 p, vec4 h) {
	return h.z > 4.0 && h.w > 4.0 && p.x >= h.x && p.y >= h.y && p.x <= h.x + h.z && p.y <= h.y + h.w;
}
void fragment() {
	vec2 p = UV * view_size;
	float a = dim_a;
	if (_in(p, hole) || _in(p, dialog)) a = 0.0;
	COLOR = vec4(0.04, 0.03, 0.02, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_dimmer.material = mat
	add_child(_dimmer)
	_dimmer.visible = false


func _ensure_gold_ring() -> void:
	if _ring != null and is_instance_valid(_ring):
		return
	_ring = Panel.new()
	_ring.name = "HighlightRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.z_index = 1
	_ring_style = StyleBoxFlat.new()
	_ring_style.bg_color = Color(0, 0, 0, 0)
	_ring_style.border_color = PointerPlacement.GOLD
	_ring_style.set_border_width_all(int(PointerPlacement.RING_WIDTH))
	_ring_style.set_corner_radius_all(10)
	_ring.add_theme_stylebox_override("panel", _ring_style)
	add_child(_ring)
	_ring.visible = false


func _ensure_pointer_sprites() -> void:
	if _glove != null and is_instance_valid(_glove):
		return
	var sf := SpriteFrames.new()
	sf.add_animation("bob")
	sf.set_animation_speed("bob", 6.0)
	sf.set_animation_loop("bob", true)
	var glove_ok := false
	for i in 5:
		var path := GLOVE_PATH % i
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex:
			sf.add_frame("bob", tex)
			glove_ok = true
	var ah_tex: Texture2D = null
	if ResourceLoader.exists(ARROWHEAD_PATH):
		ah_tex = load(ARROWHEAD_PATH) as Texture2D
	if not glove_ok or ah_tex == null:
		_sprite_pointer = false
		return
	_sprite_pointer = true
	_glove = AnimatedSprite2D.new()
	_glove.name = "TutGlove"
	_glove.sprite_frames = sf
	_glove.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glove.centered = true
	_glove.scale = Vector2(PointerPlacement.GLOVE_DRAW_SCALE, PointerPlacement.GLOVE_DRAW_SCALE)
	_glove.z_index = 3
	_glove.visible = false
	add_child(_glove)
	_glove.play("bob")
	_arrowhead = Sprite2D.new()
	_arrowhead.name = "TutArrowhead"
	_arrowhead.texture = ah_tex
	_arrowhead.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arrowhead.centered = true
	_arrowhead.scale = Vector2(PointerPlacement.GLOVE_DRAW_SCALE, PointerPlacement.GLOVE_DRAW_SCALE)
	_arrowhead.z_index = 3
	_arrowhead.visible = false
	add_child(_arrowhead)


## Point at a target control. Shows dim + ring + hand beside target.
## Never invents a fake target near the dialog — hides instead.
func point_at(from_global: Vector2, target: Control, _ring_pad: Vector2 = Vector2(24, 24), _ring_size: float = -1.0) -> void:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		clear()
		return
	var g: Rect2 = target.get_global_rect()
	if not PointerPlacement.target_resolvable(g, get_viewport_rect() if is_inside_tree() else Rect2(Vector2.ZERO, PointerPlacement.DESIGN_VIEW)):
		clear()
		return
	_target_node = target
	point_at_rect(from_global, g, _ring_pad, _ring_size)


func point_at_rect(from_global: Vector2, target_global: Rect2, _ring_pad: Vector2 = Vector2(24, 24), _ring_size: float = -1.0) -> void:
	var view := get_viewport_rect() if is_inside_tree() else Rect2(Vector2.ZERO, PointerPlacement.DESIGN_VIEW)
	if not PointerPlacement.target_resolvable(target_global, view):
		## No stale / default parking above the dialog — hide until a real target exists.
		clear()
		return
	_ensure_dimmer()
	_ensure_gold_ring()
	_ensure_pointer_sprites()
	_active = true
	visible = true
	_from = from_global
	_target = target_global
	_wire_resize()
	_recompute()


## Draw one big arrow all the way from the talk box to the target, in place of the hand.
## For the few lines that say "go there"; clear() turns it off again.
func set_long_arrow(on: bool) -> void:
	_long_arrow = on
	if _ink != null:
		_ink.queue_redraw()


func long_arrow_showing() -> bool:
	return _active and _long_arrow and _dialog_rect.size.x > 8.0


## Start on the talk box edge nearest the target, end just short of the gold ring.
func long_arrow_points() -> PackedVector2Array:
	var goal: Vector2 = _highlight.get_center()
	var start := Vector2(
		clampf(goal.x, _dialog_rect.position.x + 120.0, _dialog_rect.end.x - 120.0),
		_dialog_rect.position.y - 6.0
	)
	var end := Vector2(goal.x, _highlight.end.y + 14.0)
	if _dialog_rect.position.y < _highlight.position.y:
		start.y = _dialog_rect.end.y + 6.0
		end.y = _highlight.position.y - 14.0
	var bend := Vector2(start.x + (90.0 if start.x <= goal.x else -90.0), (start.y + end.y) * 0.5)
	var out := PackedVector2Array()
	for i in 25:
		var t := float(i) / 24.0
		out.append(start.lerp(bend, t).lerp(bend.lerp(end, t), t))
	return out


func _draw_long_arrow(origin: Vector2) -> void:
	var pts := long_arrow_points()
	for i in pts.size():
		pts[i] -= origin
	var tip: Vector2 = pts[pts.size() - 1]
	var way: Vector2 = (tip - pts[pts.size() - 3]).normalized()
	var side := Vector2(-way.y, way.x)
	var shaft := pts.slice(0, pts.size() - 2)
	var head := PackedVector2Array([tip, tip - way * 46.0 + side * 30.0, tip - way * 46.0 - side * 30.0])
	var rim := PackedVector2Array([tip + way * 9.0, tip - way * 53.0 + side * 42.0, tip - way * 53.0 - side * 42.0])
	_ink.draw_polyline(shaft, PointerPlacement.OUTLINE, 24.0, true)
	_ink.draw_colored_polygon(rim, PointerPlacement.OUTLINE)
	_ink.draw_polyline(shaft, PointerPlacement.GOLD, 13.0, true)
	_ink.draw_colored_polygon(head, PointerPlacement.GOLD)
	## A bright bead runs along the shaft toward the target.
	if not JuiceUi.reduce_motion_enabled(self):
		var at: Vector2 = shaft[int(fposmod(_pointer_clock * 16.0, float(shaft.size())))]
		_ink.draw_circle(at, 6.0, Color("fff6dc"))


## Optional per-call side override (below_right / left / …).
func set_prefer_side(side: String) -> void:
	_prefer_side = side


## Keep the dialog undimmed and avoided by the hand. Call again after the bar lays out.
func set_dialog_rect(r: Rect2) -> void:
	_dialog_rect = r
	if _active:
		_recompute()


## Cabin / dialog calls this after the talk bar finishes layout.
func refresh_after_dialog_layout(dialog_r: Rect2) -> void:
	_dialog_rect = dialog_r
	if not _active:
		return
	if _target_node != null and is_instance_valid(_target_node):
		_target = _target_node.get_global_rect()
	_recompute()


func _wire_resize() -> void:
	if _resize_wired or not is_inside_tree():
		return
	_resize_wired = true
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	if _active:
		call_deferred("_recompute")


func _recompute() -> void:
	if not _active:
		return
	var view := get_viewport_rect()
	if view.size.x < 8.0:
		view = Rect2(Vector2.ZERO, PointerPlacement.DESIGN_VIEW)
	if not PointerPlacement.target_resolvable(_target, view):
		clear()
		return
	var reduce: bool = JuiceUi.reduce_motion_enabled(self)
	## Shared placement rule: hug the target, stay on-screen, clear of Nib.
	## No long leader across the wheel/hand unless the path is short and safe
	## (allow_leader stays false here — glove sits beside the target).
	var spot: Dictionary = PointerPlacement.place_spotlight(
		_target,
		view,
		_dialog_rect,
		[],
		_prefer_side,
		reduce,
		false
	)
	## If the helper could not keep the hand off the dialog, hide rather than park on it.
	var ptr_r: Rect2 = spot.get("pointer_rect", Rect2())
	if _dialog_rect.size.x > 8.0 and ptr_r.intersects(_dialog_rect):
		clear()
		return
	_highlight = spot.get("highlight", PointerPlacement.fit_highlight(_target, view, [_dialog_rect] if _dialog_rect.size.x > 8.0 else []))
	_hand_pos = spot.get("position", _highlight.get_center())
	_hand_rot = float(spot.get("rotation", 0.0))
	_approach = spot.get("approach", Vector2.UP)
	_bob_amp = float(spot.get("bob_amp", 0.0))
	_to = spot.get("tip", _highlight.get_center())
	## Leader lines only when place_spotlight approved a short clear path.
	var fl = spot.get("from_line", Vector2.INF)
	if typeof(fl) == TYPE_VECTOR2 and fl.x < 100000.0:
		_from = fl
	else:
		## No shaft — glove alone beside the target (bot_06 style lessons).
		_from = _hand_pos
	## Never leave the hand at the dialog edge — hand lives at _hand_pos only.
	_place_ring(_highlight, reduce)
	_push_dim(view, float(spot.get("dim_alpha", PointerPlacement.DIM_ALPHA)))
	_place_sprites()
	if _ink != null:
		_ink.queue_redraw()


func _place_ring(hi: Rect2, reduce_motion: bool) -> void:
	_ring.global_position = hi.position
	_ring.size = hi.size
	_ring.visible = true
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
		_pulse_tw = null
	_ring.modulate = Color(1, 1, 1, 1)
	if reduce_motion:
		return
	_pulse_tw = create_tween()
	_pulse_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pulse_tw.set_loops()
	_pulse_tw.tween_property(_ring, "modulate:a", 0.55, 0.55)
	_pulse_tw.tween_property(_ring, "modulate:a", 1.0, 0.55)


func _push_dim(view: Rect2, dim_a: float) -> void:
	if _dimmer == null or _dimmer.material == null:
		return
	_dimmer.visible = true
	_dimmer.position = Vector2.ZERO
	_dimmer.size = view.size
	var mat: ShaderMaterial = _dimmer.material as ShaderMaterial
	var origin: Vector2 = _dimmer.global_position
	var hole := Vector4(
		_highlight.position.x - origin.x,
		_highlight.position.y - origin.y,
		_highlight.size.x,
		_highlight.size.y
	)
	var dlg := Vector4.ZERO
	if _dialog_rect.size.x > 8.0:
		dlg = Vector4(
			_dialog_rect.position.x - origin.x,
			_dialog_rect.position.y - origin.y,
			_dialog_rect.size.x,
			_dialog_rect.size.y
		)
	mat.set_shader_parameter("hole", hole)
	mat.set_shader_parameter("dialog", dlg)
	mat.set_shader_parameter("dim_a", dim_a)
	mat.set_shader_parameter("view_size", _dimmer.size)


func clear() -> void:
	_active = false
	_long_arrow = false
	_target_node = null
	visible = false
	if _ring != null:
		_ring.visible = false
	if _dimmer != null:
		_dimmer.visible = false
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
		_pulse_tw = null
	if _glove != null:
		_glove.visible = false
		_glove.stop()
	if _arrowhead != null:
		_arrowhead.visible = false
	if _ink != null:
		_ink.queue_redraw()


func _place_sprites() -> void:
	_ensure_pointer_sprites()
	if not _sprite_pointer or _glove == null or _arrowhead == null or long_arrow_showing():
		if _glove != null:
			_glove.visible = false
		if _arrowhead != null:
			_arrowhead.visible = false
		return
	var travel: float = 0.0
	if _bob_amp > 0.0:
		travel = clampf(sin(_pointer_clock * 9.0) * _bob_amp, -_bob_amp, _bob_amp)
		var trial: Vector2 = _hand_pos + _approach * travel
		var tip_at: Vector2 = PointerPlacement.fingertip_world(trial, _hand_rot)
		var pref: Rect2 = PointerPlacement.pointer_rect_at(
			trial,
			PointerPlacement.default_glove_size(),
			_hand_rot,
			0.0,
			_approach
		)
		if pref.intersects(_highlight) or _highlight.has_point(tip_at):
			travel = minf(0.0, travel)
		if _dialog_rect.size.x > 8.0 and pref.intersects(_dialog_rect):
			travel = minf(0.0, travel)
	## Hand sits beside the target — never at the dialog `_from` anchor.
	_glove.global_position = _hand_pos + _approach * travel
	_glove.rotation = _hand_rot
	_glove.visible = true
	if JuiceUi.reduce_motion_enabled(self):
		_glove.stop()
		_glove.frame = 0
	elif not _glove.is_playing():
		_glove.play("bob")
	## Arrowhead tip on the ring edge from outside — sprite centre stays outside the art.
	_arrowhead.global_position = PointerPlacement.arrowhead_center(_to, _approach, ARROWHEAD_RADIUS)
	_arrowhead.rotation = _approach.angle() - ARROW_ART_ANGLE
	_arrowhead.visible = true


func _draw_pointer() -> void:
	if not _active or _ink == null:
		return
	var origin: Vector2 = _ink.global_position
	if long_arrow_showing():
		_draw_long_arrow(origin)
		return
	## Thin glowing line only for short clear shafts (never across the play area).
	if _from.distance_to(_to) >= 12.0 and PointerPlacement.leader_path_ok(_from, _to, get_viewport_rect()):
		var a: Vector2 = _from - origin
		var b: Vector2 = _to - origin
		_ink.draw_line(a, b, PointerPlacement.OUTLINE, 7.0, true)
		_ink.draw_line(a, b, PointerPlacement.GOLD, 3.5, true)
	if not _sprite_pointer:
		var tip_local: Vector2 = PointerPlacement.default_fingertip().rotated(_hand_rot)
		var center: Vector2 = _hand_pos - origin
		var tip: Vector2 = center + tip_local
		## 1px dark outline under the fallback hand.
		_ink.draw_circle(center, 11.0, PointerPlacement.OUTLINE)
		_ink.draw_circle(center, 8.0, PointerPlacement.GOLD)
		_ink.draw_line(center, tip, PointerPlacement.OUTLINE, 6.0, true)
		_ink.draw_line(center, tip, PointerPlacement.GOLD, 3.0, true)
