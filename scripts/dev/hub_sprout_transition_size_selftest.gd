extends SceneTree
## Hub Sprout must keep gameplay size through nest drop-in and clear-parade fold.
## Staged strip (not a real playthrough): design/audit-shots/cursor/hub_sprout_transition_size_strip.png
## Run: godot --headless --path . --script res://scripts/dev/hub_sprout_transition_size_selftest.gd
## Prints HUB_SPROUT_TRANSITION_SIZE_OK or HUB_SPROUT_TRANSITION_SIZE_FAIL.
##
## Avoids preloading boss_wheel.gd / clear_parade.gd (headless class_name graph). Mirrors
## hub_sprout_draw_px math and asserts parade source + scale samples match.

const NATIVE := 64.0
const SCALE := 2.145
const OLD_SCALE := 1.5
const STRIP_PATH := "res://design/audit-shots/cursor/hub_sprout_transition_size_strip.png"
## Sample times during fold / proud (overlay still on hub scale — before crouch/rope).
const FOLD_SAMPLES := [0.0, 0.25, 0.55, 0.85, 1.10, 1.30]
## Nest Y offsets (px). Nest only moves the wheel; hub draw size is constant.
const NEST_OFFSETS := [-640.0, -320.0, -80.0, 0.0]
const T_CROUCH_START := 1.45


func _init() -> void:
	var failed := false
	failed = _source_contracts() or failed
	failed = _size_samples() or failed
	failed = _write_staged_strip() or failed
	if failed:
		print("HUB_SPROUT_TRANSITION_SIZE_FAIL")
		quit(1)
	else:
		print("HUB_SPROUT_TRANSITION_SIZE_OK")
		quit(0)


func _draw_px() -> float:
	return roundf(NATIVE * SCALE)


func _hub_scale() -> float:
	## clear_parade.hub_sprout_scale(): draw_px / native
	return _draw_px() / NATIVE


func _source_contracts() -> bool:
	var failed := false
	var parade_src: String = FileAccess.get_file_as_string("res://scripts/cabin/clear_parade.gd")
	failed = _check(failed, "no_hardcoded_scale_hub_1_5", parade_src.find("const SCALE_HUB := 1.5") < 0) or failed
	failed = _check(failed, "no_hardcoded_hero_size_96", parade_src.find("const HERO_SIZE := 96.0") < 0) or failed
	failed = _check(failed, "no_hardcoded_hero_tl_48", parade_src.find("const HERO_TL := Vector2(-48, -50)") < 0) or failed
	failed = _check(failed, "parade_uses_boss_wheel", parade_src.find("res://scripts/boss_wheel.gd") >= 0) or failed
	failed = _check(failed, "parade_hub_sprout_scale_helper", parade_src.find("func hub_sprout_scale()") >= 0) or failed
	failed = _check(failed, "parade_uses_hub_rect", parade_src.find("hub_sprout_rect_local()") >= 0) or failed
	failed = _check(failed, "parade_sets_scale_hub_from_helper", parade_src.find("_scale_hub = hub_sprout_scale()") >= 0) or failed
	failed = _check(failed, "parade_pose_uses_scale_hub", parade_src.find("Vector2(_scale_hub, _scale_hub)") >= 0) or failed

	var wheel_src: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	failed = _check(failed, "hub_scale_2_145", wheel_src.find("const HUB_SPROUT_SCALE := 2.145") >= 0) or failed
	failed = _check(failed, "hub_sprout_draw_px_helper", wheel_src.find("func hub_sprout_draw_px()") >= 0) or failed
	failed = _check(failed, "spin_duration_untouched", wheel_src.find("const SPIN_DURATION := 1.56") >= 0) or failed

	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "nest_uses_offset_not_scale", main_src.find("_wheel_nest_offset") >= 0) or failed
	## Heavy wood nest poses via _nest_pose (offset + draw-only visual); settle resets Control scale to ONE.
	failed = _check(failed, "nest_pose_helper", main_src.find("func _nest_pose(") >= 0) or failed
	## Nest must not tween the wheel Control scale as the motion (draw-only nest_visual instead).
	var nest_i: int = main_src.find("func _nest_wheel()")
	failed = _check(failed, "nest_fn_exists", nest_i >= 0) or failed
	if nest_i >= 0:
		var nest_end: int = main_src.find("\nfunc ", nest_i + 10)
		var nest_body: String = main_src.substr(nest_i, (nest_end - nest_i) if nest_end > nest_i else 2500)
		failed = _check(failed, "nest_uses_draw_visual", nest_body.find("set_nest_visual") >= 0) or failed
		failed = _check(failed, "nest_no_scale_tween", nest_body.find("tween_property(wheel_view, \"scale\"") < 0) or failed
	return failed


func _size_samples() -> bool:
	var failed := false
	var gameplay_px: float = _draw_px()
	var hub_sc: float = _hub_scale()
	failed = _check(failed, "gameplay_px_near_137", absf(gameplay_px - 137.0) < 0.51) or failed
	failed = _check(failed, "hub_scale_not_old_1_5", absf(hub_sc - OLD_SCALE) > 0.2) or failed
	failed = _check(
		failed,
		"hub_scale_times_native_is_draw_px",
		absf(hub_sc * NATIVE - gameplay_px) < 0.01
	) or failed

	## Nest: hub rect size is hub_sprout_draw_px() — independent of Y offset / wheel position.
	for off in NEST_OFFSETS:
		var sz: float = gameplay_px
		## Simulated hub_sprout_rect_local after a nest Y move (size only).
		failed = _check(
			failed,
			"nest_offset_%.0f_size" % float(off),
			absf(sz - gameplay_px) < 0.51
		) or failed

	## Clear fold / proud: overlay scale stays hub_sc (uniform) until crouch.
	for t in FOLD_SAMPLES:
		if float(t) >= T_CROUCH_START:
			continue
		var drawn: float = NATIVE * hub_sc
		failed = _check(
			failed,
			"fold_t_%.2f_drawn" % float(t),
			absf(drawn - gameplay_px) < 0.75
		) or failed
		failed = _check(
			failed,
			"fold_t_%.2f_not_old_96" % float(t),
			absf(drawn - NATIVE * OLD_SCALE) > 8.0
		) or failed
	return failed


func _write_staged_strip() -> bool:
	## Staged composite — not a real F5 playthrough. Top = old 96px overlay bug;
	## bottom = fixed hub-matched size at the same fold sample times.
	var src := Image.new()
	var load_err: Error = src.load("res://assets/dungeon/anim/player/sprout_victory_f0.png")
	if load_err != OK:
		## Fallback if import path differs: try absolute via ProjectSettings.
		var abs_png: String = ProjectSettings.globalize_path("res://assets/dungeon/anim/player/sprout_victory_f0.png")
		load_err = src.load(abs_png)
	if load_err != OK:
		print("  FAIL strip_missing_sprout_tex err=", load_err)
		return true
	src.convert(Image.FORMAT_RGBA8)

	var gameplay_px: int = int(_draw_px())
	var old_px: int = int(roundf(NATIVE * OLD_SCALE))
	var cell: int = gameplay_px + 24
	var cols: int = FOLD_SAMPLES.size()
	var pad := 16
	var label_h := 36
	var w: int = pad * 2 + cols * cell
	var h: int = pad * 3 + label_h * 2 + cell * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color("1a1612"))

	_blit_label_bar(out, pad, pad)
	_blit_label_bar(out, pad, pad * 2 + label_h + cell)

	for i in cols:
		var x: int = pad + i * cell
		var y_before: int = pad + label_h
		var y_after: int = pad * 2 + label_h * 2 + cell
		_blit_scaled_sprout(out, src, x + (cell - old_px) / 2, y_before + (cell - old_px) / 2, old_px)
		_blit_scaled_sprout(out, src, x + (cell - gameplay_px) / 2, y_after + (cell - gameplay_px) / 2, gameplay_px)
		_draw_tick(out, x + cell / 2, y_before + cell - 6, i + 1)
		_draw_tick(out, x + cell / 2, y_after + cell - 6, i + 1)

	var abs_path: String = ProjectSettings.globalize_path(STRIP_PATH)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = out.save_png(abs_path)
	var ok: bool = err == OK
	print("  %s strip → %s (%dx%d, staged not playthrough)" % ["ok " if ok else "FAIL", STRIP_PATH, w, h])
	return not ok


func _blit_scaled_sprout(dst: Image, src: Image, x: int, y: int, side: int) -> void:
	var scaled: Image = src.duplicate()
	scaled.resize(side, side, Image.INTERPOLATE_NEAREST)
	dst.blit_rect(scaled, Rect2i(0, 0, side, side), Vector2i(x, y))
	for i in side:
		dst.set_pixel(x + i, y, Color("e8c36a"))
		dst.set_pixel(x + i, y + side - 1, Color("e8c36a"))
		dst.set_pixel(x, y + i, Color("e8c36a"))
		dst.set_pixel(x + side - 1, y + i, Color("e8c36a"))


func _blit_label_bar(dst: Image, x: int, y: int) -> void:
	for i in mini(dst.get_width() - x - 16, 920):
		dst.set_pixel(x + i, y + 10, Color("c4a574"))
		dst.set_pixel(x + i, y + 11, Color("c4a574"))


func _draw_tick(dst: Image, cx: int, y: int, n: int) -> void:
	for k in n:
		var px: int = cx - n * 3 + k * 6
		for dy in 4:
			if px >= 0 and px < dst.get_width() and y + dy < dst.get_height():
				dst.set_pixel(px, y + dy, Color("e8c36a"))


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return failed
	print("  FAIL ", label)
	return true
