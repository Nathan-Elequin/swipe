extends SceneTree
## Bounty Hunter action strips hide the idle body while playing, then restore (handoff)
## or stay hidden (exit). Also captures staged frame strips under design/audit-shots/cursor/.
## Run (windowed xvfb): xvfb-run -a godot --path . --resolution 1680x1040 \
##   --script res://scripts/dev/bounty_hunter_action_fx_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OUT_DIR := "res://design/audit-shots/cursor"
const VIEW := Vector2i(1680, 1040)
const HAND_FRAMES := 8
const EXIT_FRAMES := 8

var lib
var main
var code: int = 0


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BOUNTY_HUNTER_ACTION_FX_FAIL")
		quit(1)
		return
	main = lib.main
	main.rng.seed = 20261231
	seed(20261231)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	code = maxi(code, await _assert_helpers_and_source())
	code = maxi(code, await _assert_handoff_hides_then_restores())
	code = maxi(code, await _assert_exit_stays_hidden())
	## Headless dummy renderer has no viewport texture, so strip PNGs cannot be saved.
	## Hide/restore asserts above still run. Windowed / xvfb still captures.
	if DisplayServer.get_name() == "headless":
		print("  ok  staged_strips skipped on headless")
	else:
		code = maxi(code, await _capture_staged_strips())
	if code != 0:
		print("BOUNTY_HUNTER_ACTION_FX_FAIL")
		quit(code)
		return
	print("BOUNTY_HUNTER_ACTION_FX_OK")
	quit(0)


func _assert_helpers_and_source() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var fx_i: int = src.find("func _play_bounty_hunter_action_fx")
	if fx_i < 0:
		return _fail("source: missing _play_bounty_hunter_action_fx")
	var chunk: String = src.substr(fx_i, 2200)
	if chunk.find("_bounty_hunter_hide_idle_for_action") < 0:
		return _fail("source: action fx must hide idle body")
	if chunk.find("_bounty_hunter_restore_idle_after_action") < 0:
		return _fail("source: action fx must restore idle body")
	if chunk.find("stem.find(\"exit\")") < 0 and chunk.find('stem.find("exit")') < 0:
		return _fail("source: exit must keep idle hidden")
	var stage_src := FileAccess.get_file_as_string("res://scripts/combat_stage.gd")
	if stage_src.find("func set_idle_body_hidden") < 0:
		return _fail("source: combat_stage missing set_idle_body_hidden")
	if stage_src.find("func idle_body_draw_scale") < 0:
		return _fail("source: combat_stage missing idle_body_draw_scale")
	print("  ok  helpers_and_source")
	return 0


func _stage_hunter() -> bool:
	if not lib.stage(
		["bounty_hunter", "golem", "wizard", "golem", "wizard", "golem"],
		"bounty_hunter",
		[]
	):
		return false
	main = lib.main
	main.in_delve = true
	## Live FX path — every_card_lib boots with qa_instant.
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)
	main._refresh()
	for _i in 12:
		await process_frame
	return main.combat_stage != null and main.combat_stage.visible


func _assert_handoff_hides_then_restores() -> int:
	if not await _stage_hunter():
		return _fail("handoff: could not stage hunter")
	var stage: Node = main.combat_stage
	if stage.has_method("is_idle_body_hidden") and bool(stage.is_idle_body_hidden()):
		return _fail("handoff: idle should start visible")
	var probe := _IdleProbe.new()
	probe.stage = stage
	probe.main_ref = main
	main.add_child(probe)
	await main._play_bounty_hunter_action_fx("bounty_hunter_handoff", 0.95)
	await process_frame
	if not probe.saw_hidden:
		probe.queue_free()
		return _fail("handoff: idle body never hid while strip played")
	if stage.has_method("is_idle_body_hidden") and bool(stage.is_idle_body_hidden()):
		probe.queue_free()
		return _fail("handoff: idle body should be visible again after strip")
	if not stage.visible:
		probe.queue_free()
		return _fail("handoff: combat stage should be visible again after strip")
	if bool(main.get("_bounty_action_fx_busy")):
		probe.queue_free()
		return _fail("handoff: action fx lock should clear after strip")
	if main.wheel_view != null and int(main.wheel_view.portrait_away) == main.facing_index:
		probe.queue_free()
		return _fail("handoff: wheel seat should be restored after strip")
	probe.queue_free()
	print("  ok  handoff_hides_then_restores")
	return 0


func _assert_exit_stays_hidden() -> int:
	if not await _stage_hunter():
		return _fail("exit: could not stage hunter")
	var stage: Node = main.combat_stage
	var probe := _IdleProbe.new()
	probe.stage = stage
	probe.main_ref = main
	main.add_child(probe)
	await main._play_bounty_hunter_action_fx("bounty_hunter_exit", 1.05)
	await process_frame
	if not probe.saw_hidden:
		probe.queue_free()
		return _fail("exit: idle body never hid while strip played")
	if stage.visible:
		probe.queue_free()
		return _fail("exit: combat stage should stay hidden after exit strip")
	if stage.has_method("is_idle_body_hidden") and not bool(stage.is_idle_body_hidden()):
		probe.queue_free()
		return _fail("exit: idle body flag should stay hidden after exit strip")
	probe.queue_free()
	## Defensive restore so later shots / stages are not stuck invisible.
	if stage.has_method("set_idle_body_hidden"):
		stage.set_idle_body_hidden(false)
	stage.visible = true
	if main.wheel_view != null:
		main.wheel_view.portrait_away = -1
	print("  ok  exit_stays_hidden")
	return 0


func _capture_staged_strips() -> int:
	## Handoff strip: one copy of her across frames.
	if not await _stage_hunter():
		return _fail("strip: could not stage handoff")
	var hand_paths: Array = await _record_action_strip(
		"bounty_hunter_handoff",
		0.95,
		HAND_FRAMES,
		"bounty_hunter_handoff_strip_staged"
	)
	if hand_paths.is_empty():
		return _fail("strip: handoff frames missing")
	## Exit strip.
	if not await _stage_hunter():
		return _fail("strip: could not stage exit")
	var exit_paths: Array = await _record_action_strip(
		"bounty_hunter_exit",
		1.05,
		EXIT_FRAMES,
		"bounty_hunter_exit_strip_staged"
	)
	if exit_paths.is_empty():
		return _fail("strip: exit frames missing")
	## Contact sheets for quick review.
	_write_contact_sheet(hand_paths, "bounty_hunter_handoff_strip_staged.png")
	_write_contact_sheet(exit_paths, "bounty_hunter_exit_strip_staged.png")
	print("  ok  staged_strips handoff=", hand_paths.size(), " exit=", exit_paths.size())
	return 0


func _record_action_strip(stem: String, hold: float, frame_n: int, stem_out: String) -> Array:
	var paths: Array = []
	var stage: Node = main.combat_stage
	var runner := _FxRunner.new()
	runner.main = main
	runner.stem = stem
	runner.hold = hold
	main.add_child(runner)
	## Let the action strip start, then sample evenly across hold_sec.
	await process_frame
	await process_frame
	var spacing: float = hold / float(maxi(1, frame_n))
	for fi in range(frame_n):
		var t0: float = Time.get_ticks_msec() / 1000.0
		while (Time.get_ticks_msec() / 1000.0) - t0 < spacing:
			await process_frame
			if runner.finished:
				break
		var fname: String = "%s_f%d_staged.png" % [stem_out, fi]
		var path: String = await _shot(fname)
		if path != "":
			paths.append(path)
	while not runner.finished:
		await process_frame
	runner.queue_free()
	## Exit leaves her hidden — restore for contact sheet cleanliness of later runs.
	if stem.find("exit") >= 0 and stage != null:
		if stage.has_method("set_idle_body_hidden"):
			stage.set_idle_body_hidden(false)
		stage.visible = true
		if main.wheel_view != null:
			main.wheel_view.portrait_away = -1
	return paths


func _shot(fname: String) -> String:
	## Headless DisplayServer never emits frame_post_draw.
	if DisplayServer.get_name() == "headless":
		await process_frame
		await process_frame
	else:
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		return ""
	var path: String = OUT_DIR.path_join(fname)
	var err: Error = img.save_png(path)
	print("shot ", path, " err=", err)
	if err != OK:
		return ""
	return path


func _write_contact_sheet(frame_paths: Array, out_name: String) -> void:
	if frame_paths.is_empty():
		return
	var frames: Array = []
	var fw := 0
	var fh := 0
	for p in frame_paths:
		var abs_p: String = ProjectSettings.globalize_path(str(p))
		var img: Image = Image.load_from_file(abs_p)
		if img == null:
			continue
		## Crop to combat portrait region (right-ish fight stage) for readability.
		var w: int = img.get_width()
		var h: int = img.get_height()
		var crop := Rect2i(int(w * 0.55), int(h * 0.18), int(w * 0.38), int(h * 0.55))
		crop = crop.intersection(Rect2i(0, 0, w, h))
		if crop.size.x < 8 or crop.size.y < 8:
			frames.append(img)
			fw = maxi(fw, img.get_width())
			fh = maxi(fh, img.get_height())
		else:
			var piece: Image = img.get_region(crop)
			frames.append(piece)
			fw = maxi(fw, piece.get_width())
			fh = maxi(fh, piece.get_height())
	if frames.is_empty() or fw <= 0 or fh <= 0:
		return
	var sheet := Image.create(fw * frames.size(), fh, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.06, 0.05, 1))
	for i in range(frames.size()):
		var fr: Image = frames[i]
		sheet.blit_rect(fr, Rect2i(0, 0, fr.get_width(), fr.get_height()), Vector2i(i * fw, 0))
	var out_path: String = ProjectSettings.globalize_path(OUT_DIR.path_join(out_name))
	sheet.save_png(out_path)
	print("contact ", out_path)


func _fail(msg: String) -> int:
	print("FAIL ", msg)
	return 1


class _IdleProbe extends Node:
	var stage: Node
	var main_ref: Node
	var saw_hidden: bool = false

	func _process(_dt: float) -> void:
		if saw_hidden or stage == null or not is_instance_valid(stage):
			return
		if stage.has_method("is_idle_body_hidden") and bool(stage.is_idle_body_hidden()):
			saw_hidden = true
			return
		if not stage.visible:
			saw_hidden = true
			return
		if main_ref != null and bool(main_ref.get("_bounty_action_fx_busy")):
			saw_hidden = true


class _FxRunner extends Node:
	var main: Node
	var stem: String = ""
	var hold: float = 0.9
	var finished: bool = false

	func _ready() -> void:
		if main != null and main.has_method("_play_bounty_hunter_action_fx"):
			await main._play_bounty_hunter_action_fx(stem, hold)
		finished = true
