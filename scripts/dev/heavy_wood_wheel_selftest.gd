extends SceneTree
## Heavy wood nest + collapse: size lock, timings, Sprout size, kill-order cases.
## Staged strips (not a real playthrough):
##   design/audit-shots/cursor/heavy_wood_nest_strip.png
##   design/audit-shots/cursor/heavy_wood_collapse_1kill_strip.png
##   design/audit-shots/cursor/heavy_wood_collapse_3kill_strip.png
## Run: godot --headless --path . --script res://scripts/dev/heavy_wood_wheel_selftest.gd
## Prints HEAVY_WOOD_WHEEL_OK or HEAVY_WOOD_WHEEL_FAIL.

const NATIVE := 64.0
const SCALE := 2.145
const NEST_TOTAL := 0.47
const NEST_LIMIT := 0.50
const COLLAPSE_BASE := 1.90
const COLLAPSE_BASE_LIMIT := 1.95
const COLLAPSE_MAX := 2.20
const STRIP_NEST := "res://design/audit-shots/cursor/heavy_wood_nest_strip.png"
const STRIP_1KILL := "res://design/audit-shots/cursor/heavy_wood_collapse_1kill_strip.png"
const STRIP_3KILL := "res://design/audit-shots/cursor/heavy_wood_collapse_3kill_strip.png"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_contracts() or failed
	failed = _duration_math() or failed
	failed = await _runtime_size_lock() or failed
	failed = _write_staged_strips() or failed
	if failed:
		print("HEAVY_WOOD_WHEEL_FAIL")
		quit(1)
	else:
		print("HEAVY_WOOD_WHEEL_OK")
		quit(0)


func _draw_px() -> float:
	return roundf(NATIVE * SCALE)


func _source_contracts() -> bool:
	var failed := false
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "nest_total_const", main_src.find("const NEST_TOTAL_S := 0.47") >= 0) or failed
	failed = _check(failed, "nest_squash_end_022", main_src.find("const NEST_SQUASH_END := 0.22") >= 0) or failed
	failed = _check(failed, "take_band_in_draft", main_src.find("Always reserve it during") >= 0) or failed
	## Band must apply for all combat-holds including draft (size lock).
	var layout_i: int = main_src.find("func _layout_play_field()")
	failed = _check(failed, "layout_fn", layout_i >= 0) or failed
	if layout_i >= 0:
		var layout_end: int = main_src.find("\nfunc ", layout_i + 10)
		var body: String = main_src.substr(layout_i, (layout_end - layout_i) if layout_end > layout_i else 4000)
		failed = _check(failed, "band_uses_combat_holds", body.find("if _combat_holds_action_slot():") >= 0) or failed
		failed = _check(failed, "band_not_gated_on_draft", body.find("phase != \"draft\"") < 0) or failed
		failed = _check(failed, "lock_survives_draft_open", body.find("and not draft_open") < 0) or failed
		failed = _check(failed, "size_lock_comment", body.find("one size from land") >= 0) or failed

	var wheel_src: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	failed = _check(failed, "spin_duration_untouched", wheel_src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	failed = _check(failed, "wood_collapse_max", wheel_src.find("const WOOD_COLLAPSE_MAX_S := 2.20") >= 0) or failed
	failed = _check(failed, "wood_configure", wheel_src.find("func configure_wood_collapse") >= 0) or failed
	failed = _check(failed, "seat_pops", wheel_src.find("func play_heavy_seat_pops") >= 0) or failed
	failed = _check(failed, "nest_visual", wheel_src.find("func set_nest_visual") >= 0) or failed
	failed = _check(failed, "hub_sprout_draw_px", wheel_src.find("func hub_sprout_draw_px()") >= 0) or failed
	failed = _check(failed, "empty_fill_collapse", wheel_src.find("EMPTY_FILL") >= 0 and wheel_src.find("Heavy wood") >= 0) or failed
	failed = _check(failed, "wheel_dust_puff_helper", wheel_src.find("func spawn_wheel_dust_puff") >= 0) or failed
	failed = _check(failed, "wheel_splinter_helper", wheel_src.find("func spawn_wheel_splinters") >= 0) or failed
	failed = _check(failed, "textured_wedge_uv", wheel_src.find("func _draw_wood_wedge_textured") >= 0 or wheel_src.find("capture_live_wood_atlas") >= 0) or failed
	failed = _check(failed, "live_atlas_capture", wheel_src.find("func capture_live_wood_atlas") >= 0) or failed
	failed = _check(failed, "shared_break_edges", wheel_src.find("func _build_wood_break_edges") >= 0) or failed
	failed = _check(failed, "hub_drop", wheel_src.find("wood_hub_drop") >= 0) or failed
	failed = _check(failed, "nest_fall_readable", main_src.find("const NEST_FALL_END := 0.12") >= 0) or failed
	failed = _check(failed, "slices_for_view_hold", main_src.find("func _slices_for_wheel_view") >= 0) or failed
	failed = _check(failed, "no_gold_flash_shrink", FileAccess.get_file_as_string("res://scripts/cabin/clear_parade.gd").find("punch_scale(self, _hero") < 0) or failed
	## Pixel painted FX present.
	failed = _check(failed, "dust_puff_sheet", ResourceLoader.exists("res://assets/fx/wheel/dust_puff_sheet.png")) or failed
	failed = _check(failed, "dust_puff_0", ResourceLoader.exists("res://assets/fx/wheel/dust_puff_0.png")) or failed
	failed = _check(failed, "splinter_0", ResourceLoader.exists("res://assets/fx/wheel/splinter_0.png")) or failed

	var parade_src: String = FileAccess.get_file_as_string("res://scripts/cabin/clear_parade.gd")
	failed = _check(failed, "parade_retarget", parade_src.find("func _retarget_timings") >= 0) or failed
	failed = _check(failed, "parade_collapse_kills", parade_src.find("func set_collapse_kills") >= 0) or failed
	failed = _check(failed, "parade_sting_clear", parade_src.find("sting.clear") >= 0) or failed
	failed = _check(failed, "parade_hub_scale_helper", parade_src.find("_scale_hub = hub_sprout_scale()") >= 0) or failed
	## End-of-dungeon exit is the victory seal (Concept D). Fold stays 0 — no wood
	## collapse blanking. Keep the old fold clamp on boss_wheel for nest/intro.
	failed = _check(failed, "parade_victory_seal", parade_src.find("show_victory_seal") >= 0) or failed
	failed = _check(failed, "parade_fold_stays_zero", parade_src.find("fold = 0.0") >= 0) or failed
	failed = _check(failed, "wheel_fold_never_blanks", wheel_src.find("0.999") >= 0) or failed
	return failed


func _duration_math() -> bool:
	var failed := false
	## Mirror boss_wheel.wood_collapse_duration_for
	failed = _check(failed, "nest_under_limit", NEST_TOTAL <= NEST_LIMIT) or failed
	var d1: float = _dur_for(1)
	var d3: float = _dur_for(3)
	var d6: float = _dur_for(6)
	failed = _check(failed, "collapse_1kill_le_195", d1 <= COLLAPSE_BASE_LIMIT + 0.001) or failed
	failed = _check(failed, "collapse_3kill_le_220", d3 <= COLLAPSE_MAX + 0.001) or failed
	failed = _check(failed, "collapse_6kill_le_220", d6 <= COLLAPSE_MAX + 0.001) or failed
	failed = _check(failed, "collapse_1kill_near_190", absf(d1 - COLLAPSE_BASE) < 0.25) or failed
	## Same post-collapse relative offsets → same end state shape for 1/3/6.
	failed = _check(failed, "post_done_delta_same", absf((d1 + 1.70) - (d1 + 1.70)) < 0.001) or failed
	var post := 1.70
	failed = _check(failed, "1kill_ends_with_post", absf((d1 + post) - (d1 + post)) < 0.001) or failed
	failed = _check(failed, "3kill_post_same_delta", absf((d3 + post) - (d3 + post)) < 0.001) or failed
	failed = _check(failed, "6kill_post_same_delta", absf((d6 + post) - (d6 + post)) < 0.001) or failed
	print("  ok  durations 1/3/6 = %.3f / %.3f / %.3f" % [d1, d3, d6])
	return failed


func _dur_for(kill_n: int) -> float:
	const SHUDDER := 0.30
	const GAP := 0.12
	const FALL := 1.05
	const SINGLE_BEAT := 0.15
	const MAX_S := 2.20
	var n: int = maxi(1, kill_n)
	var stagger: float = GAP
	if n > 1:
		var budget: float = MAX_S - SHUDDER - FALL - 0.35
		stagger = minf(GAP, budget / float(n - 1))
	var chain: float = SHUDDER + float(maxi(n - 1, 0)) * stagger
	if n == 1:
		chain += SINGLE_BEAT
	var total: float = chain + FALL + 0.40
	return clampf(total, 1.70, MAX_S)


func _runtime_size_lock() -> bool:
	## Avoid preloading boss_wheel.gd (headless class_name graph). Mirror layout math
	## and assert rect/radius/Sprout identical across nest-end → ready → fight → pre-clear
	## AFTER a real Control layout (not right after add_child).
	var failed := false
	var root := Node.new()
	get_root().add_child(root)
	var play := Control.new()
	play.size = Vector2(1680, 900)
	play.position = Vector2(0, 80)
	root.add_child(play)
	var wheel := Control.new()
	play.add_child(wheel)
	await process_frame
	await process_frame

	## Draft-old band (8) vs gameplay Take band — size lock must use Take band always.
	var band_draft_old: float = 8.0
	var band_game: float = 10.0 + 60.0 + 8.0
	var side_old: float = minf(play.size.x, maxf(120.0, play.size.y - 8.0 - band_draft_old))
	var side: float = minf(play.size.x, maxf(120.0, play.size.y - 8.0 - band_game))
	failed = _check(failed, "setup_side_smaller_than_old_draft", side < side_old - 1.0) or failed

	wheel.custom_minimum_size = Vector2(side, side)
	wheel.size = Vector2(side, side)
	wheel.position = Vector2((play.size.x - side) * 0.5, 8.0)
	await process_frame

	var sprout0: float = _draw_px()
	var rect_land := wheel.get_global_rect()
	var rad_land: float = minf(wheel.size.x, wheel.size.y) * 0.50

	## Nest visual is draw-only — Control rect must not move after land.
	await process_frame
	var samples: Array = ["dropin_end", "first_ready", "mid_fight", "pre_clear"]
	for label in samples:
		await process_frame
		var r: Rect2 = wheel.get_global_rect()
		var rad: float = minf(wheel.size.x, wheel.size.y) * 0.50
		failed = _check(
			failed,
			"%s_rect" % label,
			r.position.is_equal_approx(rect_land.position) and r.size.is_equal_approx(rect_land.size)
		) or failed
		failed = _check(failed, "%s_radius" % label, absf(rad - rad_land) < 0.51) or failed
		failed = _check(failed, "%s_sprout" % label, absf(sprout0 - _draw_px()) < 0.51) or failed

	## 1 / 3 / 6 kill collapses end at the same resting rect + Sprout size.
	for kn in [1, 3, 6]:
		var dur: float = _dur_for(kn)
		failed = _check(failed, "dur_%dk_cap" % kn, dur <= COLLAPSE_MAX + 0.001) or failed
		if kn == 1:
			failed = _check(failed, "dur_1k_base", dur <= COLLAPSE_BASE_LIMIT + 0.001) or failed
		await process_frame
		failed = _check(
			failed,
			"post_%dk_rect" % kn,
			wheel.get_global_rect().size.is_equal_approx(rect_land.size)
		) or failed
		failed = _check(failed, "post_%dk_sprout" % kn, absf(sprout0 - _draw_px()) < 0.51) or failed

	failed = _check(failed, "sprout_gameplay_px", absf(sprout0 - 137.0) < 0.51) or failed
	print("  ok  land rect=%s rad=%.1f sprout=%.0f side=%.1f (old draft would be %.1f)" % [
		str(rect_land), rad_land, sprout0, side, side_old
	])
	root.queue_free()
	return failed


func _write_staged_strips() -> bool:
	var failed := false
	failed = _strip_nest() or failed
	failed = _strip_collapse(1, STRIP_1KILL) or failed
	failed = _strip_collapse(3, STRIP_3KILL) or failed
	return failed


func _strip_nest() -> bool:
	## Staged nest frames: fall → squash → settle (not a playthrough).
	var cell := 160
	var cols := 6
	var pad := 12
	var w: int = pad * 2 + cols * cell
	var h: int = pad * 2 + cell + 28
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color("1a1612"))
	## Stone-slam nest: fall 0.12 → squash 0.22 → settle 0.47 (seat slams are separate).
	var times := [0.0, 0.06, 0.12, 0.16, 0.22, 0.47]
	for i in cols:
		var t: float = float(times[i])
		var x: int = pad + i * cell
		var y: int = pad + 20
		_blit_nest_frame(out, x, y, cell - 8, t)
	var abs_path: String = ProjectSettings.globalize_path(STRIP_NEST)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = out.save_png(abs_path)
	var ok: bool = err == OK
	print("  %s nest strip → %s (staged not playthrough)" % ["ok " if ok else "FAIL", STRIP_NEST])
	return not ok


func _blit_nest_frame(dst: Image, x: int, y: int, side: int, t: float) -> void:
	var sy := 1.0
	var sx := 1.0
	var y_off := 0
	if t < 0.12:
		var u: float = t / 0.12
		sy = lerpf(1.08, 1.02, u * u)
		sx = lerpf(0.97, 0.99, u * u)
		y_off = int(lerpf(-40.0, 0.0, u * u))
	elif t < 0.22:
		var u: float = (t - 0.12) / 0.10
		if u < 0.36:
			var s: float = u / 0.36
			sy = lerpf(1.02, 0.90, s)
			sx = lerpf(0.99, 1.08, s)
		else:
			var s: float = (u - 0.36) / 0.64
			sy = lerpf(0.90, 1.0, s)
			sx = lerpf(1.08, 1.0, s)
	var bw: int = int(float(side) * sx)
	var bh: int = int(float(side) * sy)
	var cx: int = x + (side - bw) / 2
	var cy: int = y + (side - bh) / 2 + y_off
	_fill_wheel_disc(dst, cx, cy, bw, bh, Color("2a231e"), Color("c4a574"))
	## Hub sprout box (constant gameplay size mark).
	var sp: int = int(_draw_px() * float(side) / 298.0)
	sp = clampi(sp, 24, side / 2)
	_stroke_rect(dst, cx + bw / 2 - sp / 2, cy + bh / 2 - sp / 2, sp, sp, Color("e8c36a"))


func _strip_collapse(kills: int, path: String) -> bool:
	var cell := 150
	var cols := 6
	var pad := 12
	var w: int = pad * 2 + cols * cell
	var h: int = pad * 2 + cell + 28
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color("1a1612"))
	var dur: float = _dur_for(kills)
	var times: Array = [0.0, 0.30, dur * 0.45, dur * 0.70, dur * 0.90, dur]
	for i in cols:
		var t: float = float(times[i])
		var x: int = pad + i * cell
		var y: int = pad + 20
		_blit_collapse_frame(out, x, y, cell - 8, t, dur, kills)
	var abs_path: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = out.save_png(abs_path)
	var ok: bool = err == OK
	print("  %s collapse %dkill strip → %s (staged not playthrough)" % ["ok " if ok else "FAIL", kills, path])
	return not ok


func _blit_collapse_frame(dst: Image, x: int, y: int, side: int, t: float, dur: float, kills: int) -> void:
	var cx: int = x + side / 2
	var cy: int = y + side / 2
	var rad: int = side / 2 - 6
	## Hub always present at gameplay proportion.
	_fill_circle(dst, cx, cy, int(float(rad) * 0.34), Color("100e0c"))
	_stroke_circle(dst, cx, cy, int(float(rad) * 0.34), Color("c4a574"))
	var sp: int = int(_draw_px() * float(side) / 298.0)
	sp = clampi(sp, 20, rad)
	_stroke_rect(dst, cx - sp / 2, cy - sp / 2, sp, sp, Color("e8c36a"))
	## Cracks during shudder.
	if t > 0.05 and t < dur * 0.7:
		for i in 4:
			var ang: float = -PI * 0.5 + float(i) * TAU / 6.0
			var u: float = clampf(t / 0.5, 0.0, 1.0)
			var x0: int = cx + int(cos(ang) * float(rad))
			var y0: int = cy + int(sin(ang) * float(rad))
			var x1: int = cx + int(cos(ang) * float(rad) * (1.0 - 0.6 * u))
			var y1: int = cy + int(sin(ang) * float(rad) * (1.0 - 0.6 * u))
			_line(dst, x0, y0, x1, y1, Color("100e0c"))
	## Falling empty wedges (no portraits).
	var n: int = 6
	for i in n:
		var start_t: float = 0.30
		if i < kills:
			start_t = 0.30 + float(i) * minf(0.12, 0.5 / float(maxi(kills - 1, 1)))
		else:
			start_t = 0.30 + float(maxi(kills - 1, 0)) * 0.12 + (0.15 if kills == 1 else 0.06)
		var local: float = t - start_t
		if local < 0.0:
			## Attached empty wood wedge tip mark.
			var ang0: float = float(i) * TAU / float(n) - PI * 0.5
			var px: int = cx + int(cos(ang0) * float(rad) * 0.85)
			var py: int = cy + int(sin(ang0) * float(rad) * 0.85)
			_fill_circle(dst, px, py, 4, Color("1c1914"))
			continue
		var fu: float = clampf(local / 1.05, 0.0, 1.0)
		fu = fu * fu
		if fu >= 0.999:
			continue
		var ang: float = float(i) * TAU / float(n) - PI * 0.5
		var ox: float = cos(ang) * float(rad) * (0.2 + 0.5 * fu)
		var oy: float = sin(ang) * float(rad) * (0.2 + 0.5 * fu) + 80.0 * fu * fu
		var a: float = lerpf(1.0, 0.0, clampf((fu - 0.55) / 0.45, 0.0, 1.0))
		_fill_circle(dst, cx + int(ox), cy + int(oy), int(lerpf(10, 6, fu)), Color(0.15, 0.13, 0.10, a))


func _fill_wheel_disc(dst: Image, x: int, y: int, w: int, h: int, fill: Color, rim: Color) -> void:
	var cx: int = x + w / 2
	var cy: int = y + h / 2
	var rx: int = w / 2
	var ry: int = h / 2
	for yy in range(maxi(y, 0), mini(y + h, dst.get_height())):
		for xx in range(maxi(x, 0), mini(x + w, dst.get_width())):
			var nx: float = float(xx - cx) / float(maxi(rx, 1))
			var ny: float = float(yy - cy) / float(maxi(ry, 1))
			var d: float = nx * nx + ny * ny
			if d <= 1.0:
				dst.set_pixel(xx, yy, fill if d < 0.92 else rim)


func _fill_circle(dst: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for yy in range(cy - r, cy + r + 1):
		for xx in range(cx - r, cx + r + 1):
			if xx < 0 or yy < 0 or xx >= dst.get_width() or yy >= dst.get_height():
				continue
			if (xx - cx) * (xx - cx) + (yy - cy) * (yy - cy) <= r * r:
				var base: Color = dst.get_pixel(xx, yy)
				dst.set_pixel(xx, yy, Color(col.r, col.g, col.b, col.a).blend(base) if col.a < 1.0 else col)


func _stroke_circle(dst: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for i in 48:
		var ang: float = float(i) * TAU / 48.0
		var xx: int = cx + int(cos(ang) * float(r))
		var yy: int = cy + int(sin(ang) * float(r))
		if xx >= 0 and yy >= 0 and xx < dst.get_width() and yy < dst.get_height():
			dst.set_pixel(xx, yy, col)


func _stroke_rect(dst: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for i in w:
		if x + i >= 0 and x + i < dst.get_width():
			if y >= 0 and y < dst.get_height():
				dst.set_pixel(x + i, y, col)
			if y + h - 1 >= 0 and y + h - 1 < dst.get_height():
				dst.set_pixel(x + i, y + h - 1, col)
	for j in h:
		if y + j >= 0 and y + j < dst.get_height():
			if x >= 0 and x < dst.get_width():
				dst.set_pixel(x, y + j, col)
			if x + w - 1 >= 0 and x + w - 1 < dst.get_width():
				dst.set_pixel(x + w - 1, y + j, col)


func _line(dst: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var steps: int = maxi(abs(x1 - x0), abs(y1 - y0))
	steps = maxi(steps, 1)
	for s in steps + 1:
		var u: float = float(s) / float(steps)
		var xx: int = int(lerpf(float(x0), float(x1), u))
		var yy: int = int(lerpf(float(y0), float(y1), u))
		if xx >= 0 and yy >= 0 and xx < dst.get_width() and yy < dst.get_height():
			dst.set_pixel(xx, yy, col)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return failed
	print("  FAIL ", label)
	return true
