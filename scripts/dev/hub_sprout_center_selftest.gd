extends SceneTree
## Hub Sprout size + centering (Nathan Dec 24, 2026).
## Wheel lock: does not change HUB_FRAC / wheel size / spin feel (SPIN_DURATION 1.56).
## Run: godot --headless --path . --script res://scripts/dev/hub_sprout_center_selftest.gd
## Prints HUB_SPROUT_CENTER_OK or HUB_SPROUT_CENTER_FAIL.

const HUB_FRAC := 0.34
const HUB_HERO_EDGE := 56.0
const NATIVE := 64.0
const SCALE := 2.145
const WHEEL_SIDE := 640.0


func _init() -> void:
	var failed := false
	failed = _source_contracts() or failed
	failed = _geometry_math() or failed
	if failed:
		print("HUB_SPROUT_CENTER_FAIL")
		quit(1)
	else:
		print("HUB_SPROUT_CENTER_OK")
		quit(0)


func _draw_px() -> float:
	return roundf(NATIVE * SCALE)


func _source_contracts() -> bool:
	var failed := false
	var src: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	failed = _check(failed, "native_const", src.find("const HUB_SPROUT_NATIVE := 64.0") >= 0) or failed
	failed = _check(failed, "scale_2_145", src.find("const HUB_SPROUT_SCALE := 2.145") >= 0) or failed
	failed = _check(failed, "hub_frac_lock", src.find("const HUB_FRAC := 0.34") >= 0) or failed
	failed = _check(failed, "hub_hero_edge_lock", src.find("const HUB_HERO_EDGE := 56.0") >= 0) or failed
	## Spin feel lock — cubic in-out length stays 1.56s.
	failed = _check(failed, "spin_duration_1_56", src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	failed = _check(failed, "hub_sprout_draw_px_helper", src.find("func hub_sprout_draw_px()") >= 0) or failed
	failed = _check(failed, "hub_hero_rect_helper", src.find("func _hub_hero_rect(c: Vector2)") >= 0) or failed
	failed = _check(failed, "draw_uses_helper", src.find("_hub_hero_rect(c)") >= 0) or failed
	failed = _check(failed, "overlay_uses_helper", src.find("hub_sprout_rect_local()") >= 0) or failed
	## No Wave-2 hard-coded low/off-center fallback or 125 box.
	failed = _check(failed, "no_wave2_low_fallback", src.find("Vector2(-62, -38)") < 0) or failed
	failed = _check(failed, "no_hardcoded_125_box", src.find("Vector2(125, 125)") < 0) or failed
	## Draw path must not keep reading the stale 96px layout top-left for the hub hero.
	var draw_i: int = src.find("func _draw_hub_block(")
	failed = _check(failed, "draw_hub_block_exists", draw_i >= 0) or failed
	if draw_i >= 0:
		var nxt: int = src.find("\nfunc ", draw_i + 10)
		var body: String = src.substr(draw_i, (nxt - draw_i) if nxt > draw_i else 1200)
		failed = _check(
			failed,
			"draw_ignores_layout_top_left",
			body.find("texture_top_left_from_c") < 0
		) or failed
	return failed


func _geometry_math() -> bool:
	## Mirror boss_wheel._hub_hero_rect + _heart_arc_layout for a 640 wheel.
	var failed := false
	var c := Vector2(WHEEL_SIDE * 0.5, WHEEL_SIDE * 0.5)
	var sz: float = _draw_px()
	failed = _check(failed, "draw_px_near_137", absf(sz - 137.0) < 0.51) or failed
	var top := Vector2(-sz * 0.5, -sz * 0.5)
	var rect := Rect2(c + top, Vector2(sz, sz))
	rect.position = rect.position.round()
	var center: Vector2 = rect.get_center()
	failed = _check(failed, "rect_square", is_equal_approx(rect.size.x, rect.size.y)) or failed
	failed = _check(
		failed,
		"center_matches_hub",
		absf(center.x - c.x) <= 1.0 and absf(center.y - c.y) <= 1.0
	) or failed

	var radius: float = WHEEL_SIDE * 0.5
	var hub_r: float = radius * HUB_FRAC
	var half: float = sz * 0.5
	var corner_dist: float = sqrt(half * half + half * half)
	failed = _check(failed, "corners_inside_hub", corner_dist <= hub_r + 0.5) or failed

	## Heart arc (same formula as boss_wheel._heart_arc_layout).
	var hub_hp_max := 6
	var hs: float = clampf(hub_r * 0.25, 20.0, 32.0)
	var r_arc_inner: float = hub_r - 1.3
	var r: float = maxf((r_arc_inner + HUB_HERO_EDGE) * 0.5, HUB_HERO_EDGE + hs * 0.5)
	var span: float = deg_to_rad(112.0)
	if hub_hp_max > 1:
		hs = minf(hs, 2.0 * r * sin(span / float(hub_hp_max - 1) * 0.5) * 0.9)
	var a0: float = -PI * 0.5 - span * 0.5
	var top_heart_y: float = INF
	for i in hub_hp_max:
		var t: float = 0.5 if hub_hp_max <= 1 else float(i) / float(hub_hp_max - 1)
		var a: float = a0 + span * t
		var p: Vector2 = c + Vector2.from_angle(a) * r
		top_heart_y = minf(top_heart_y, p.y)
	var heart_bottom: float = top_heart_y + hs * 0.5
	## Opaque content starts ~2px into the 64 canvas (~4px at draw scale).
	var opaque_pad: float = sz * (2.0 / 64.0)
	var sprout_visual_top: float = rect.position.y + opaque_pad
	failed = _check(
		failed,
		"sprout_below_hearts",
		sprout_visual_top >= heart_bottom - 1.0
	) or failed
	## Feet stay inside hub (not hanging on the ring).
	failed = _check(failed, "feet_inside_hub", rect.end.y <= c.y + hub_r + 0.5) or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return failed
	print("  FAIL ", label)
	return true
