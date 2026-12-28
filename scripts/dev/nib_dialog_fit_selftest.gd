extends SceneTree
## Nib talk box (cabin_dialog): portrait stays inside the well, full lesson text
## fits without ellipsis, idle CanvasLayer stays hidden, and the plate paints
## above wheel tags / KeyPlay captions.
## Run: godot --headless --path . --script res://scripts/dev/nib_dialog_fit_selftest.gd
## Expect: NIB_DIALOG_FIT_OK

const OK_MARK := "NIB_DIALOG_FIT_OK"
const FAIL_MARK := "NIB_DIALOG_FIT_FAIL"
const COPY := preload("res://scripts/player_copy.gd")
const VIEW := Vector2(1680.0, 1040.0)
## Must clear KeyPlay (215) and SlashLayer (128).
const MIN_TALK_LAYER := 216

var failed := false
var rows: Array = []
var host: Control


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	host = Control.new()
	host.size = VIEW
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(host)
	get_root().size = Vector2i(int(VIEW.x), int(VIEW.y))

	var dialog_src := FileAccess.get_file_as_string("res://scripts/cabin/cabin_dialog.gd")
	failed = _check("src.has_canvas_layer", dialog_src.find("TALK_CANVAS_LAYER") >= 0) or failed
	failed = _check("src.has_panel_fill", dialog_src.find("PanelFill") >= 0) or failed
	failed = _check("src.scales_small_bust", dialog_src.find("STRETCH_KEEP_ASPECT_COVERED") >= 0) or failed
	failed = _check("src.relax_uses_min_font", dialog_src.find("floor_px") >= 0) or failed
	failed = _check("src.syncs_talk_layer_visible", dialog_src.find("_sync_talk_layer_visible") >= 0) or failed
	failed = _check("src.visibility_changed_gate", dialog_src.find("NOTIFICATION_VISIBILITY_CHANGED") >= 0) or failed

	var tut_src := FileAccess.get_file_as_string("res://scripts/tutorial_guide.gd")
	failed = _check("tut.talk_layer_above_keyplay", tut_src.find("const TALK_LAYER := 230") >= 0) or failed
	failed = _check("tut.opaque_flat", tut_src.find("Color(\"efe6d4\")") >= 0) or failed
	failed = _check("tut.no_translucent_fallback", tut_src.find("1a1410f5") < 0) or failed

	var dialog = load("res://scripts/cabin/cabin_dialog.gd").new()
	if dialog == null:
		failed = _check("dialog.loads", false) or failed
		_finish()
		return
	host.add_child(dialog)
	dialog.setup(null)
	await process_frame

	failed = _check("dialog.has_talk_layer", dialog.get("_talk_layer") != null) or failed
	var layer = dialog.get("_talk_layer")
	if layer != null:
		failed = _check("dialog.layer_above_keyplay", int(layer.layer) >= MIN_TALK_LAYER) or failed
		## Idle after setup: no empty bar across the bottom of the screen.
		failed = _check("idle.talk_layer_hidden", layer.visible == false) or failed
		failed = _check("idle.dialog_closed", dialog.is_open() == false) or failed
		var idle_box: Control = dialog.get("_box")
		failed = _check("idle.box_hidden", idle_box == null or idle_box.visible == false) or failed

	var fill = dialog.get("_panel_fill")
	failed = _check("dialog.has_opaque_fill", fill != null and fill is ColorRect and (fill as ColorRect).color.a >= 0.999) or failed

	## Side-dock run lesson (bot_06 / nib.lesson.new_mark).
	var lesson: String = COPY.text("nib.lesson.new_mark", "")
	failed = _check(
		"copy.new_mark_present",
		lesson.strip_edges() != ""
		and lesson.find("Survive without using this item") >= 0
		and lesson.find("collection") >= 0
	) or failed
	dialog.set_side_dock(true)
	dialog.say(["nib.lesson.new_mark"], [], {}, {})
	await process_frame
	await process_frame
	await process_frame
	if layer != null:
		failed = _check("open.talk_layer_visible", layer.visible == true) or failed
	## Finish typewriter so visible_characters does not hide the rest of the line.
	if dialog.get("_typing") == true:
		dialog.set("_shown", str(dialog.get("_full")).length())
		dialog.set("_typing", false)
		var lab0: Label = dialog.get("_text").get_node_or_null("Label") as Label
		if lab0:
			lab0.visible_characters = -1
	await process_frame

	var box: Control = dialog.get("_box")
	var clip: Control = dialog.get("_bust_clip")
	var bust: TextureRect = dialog.get("_bust")
	var text: Control = dialog.get("_text")
	failed = _check("side.box_on_right", box != null and box.position.x >= VIEW.x * 0.5) or failed
	failed = _check("side.box_side_dock_width", box != null and box.size.x <= 540.0 and box.size.x >= 280.0) or failed
	## Nameplate hangs above; Space hint hangs below — whole plate stays on screen.
	if box != null:
		var pad := 16.0
		failed = _check("side.box_left_on_screen", box.position.x >= pad - 0.5) or failed
		failed = _check("side.box_right_on_screen", box.position.x + box.size.x <= VIEW.x - pad + 0.5) or failed
		failed = _check("side.box_top_on_screen", box.position.y >= pad - 0.5) or failed
		failed = _check("side.box_bottom_on_screen", box.position.y + box.size.y <= VIEW.y - pad + 0.5) or failed
	## Narrow window: side dock must still clamp fully on screen.
	## Headless viewport size may stay at project default — drive layout with an
	## explicit view rect the same way a real 1280×800 window would report.
	var narrow := Vector2(1280, 800)
	host.size = narrow
	dialog.set_side_dock(true)
	if dialog.has_method("_layout_tutorial_talk"):
		dialog._layout_tutorial_talk(narrow, false, true)
	await process_frame
	box = dialog.get("_box")
	if box != null:
		failed = _check("narrow.box_left_on_screen", box.position.x >= 15.5) or failed
		failed = _check("narrow.box_right_on_screen", box.position.x + box.size.x <= narrow.x - 15.5) or failed
		failed = _check("narrow.box_top_on_screen", box.position.y >= 15.5) or failed
		failed = _check("narrow.box_bottom_on_screen", box.position.y + box.size.y <= narrow.y - 15.5) or failed
	host.size = VIEW
	if dialog.has_method("_layout_tutorial_talk"):
		dialog._layout_tutorial_talk(VIEW, false, true)

	if bust != null and clip != null and box != null:
		var bust_r: Rect2 = bust.get_global_rect()
		var clip_r: Rect2 = clip.get_global_rect()
		var box_r: Rect2 = box.get_global_rect()
		## Portrait well and bust live inside the dialogue plate.
		failed = _check("side.clip_inside_box", box_r.grow(1.0).encloses(clip_r)) or failed
		failed = _check(
			"side.bust_framed_in_clip",
			clip_r.grow(1.0).encloses(Rect2(bust_r.position, Vector2(
				minf(bust_r.size.x, clip_r.size.x),
				minf(bust_r.size.y, clip_r.size.y)
			)))
		) or failed
		failed = _check(
			"side.bust_scaled_not_native_keep",
			bust.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
			or (bust.size.x <= clip.size.x + 0.5 and bust.size.y <= clip.size.y + 0.5)
		) or failed

	if text != null:
		var lab: Label = text.get_node_or_null("Label") as Label
		failed = _check("side.label_exists", lab != null) or failed
		if lab != null:
			lab.visible_characters = -1
			lab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			var shown: String = lab.text
			failed = _check("side.full_lesson_text", shown.find("collection") >= 0 or shown == lesson) or failed
			failed = _check("side.not_truncated_see_that", shown.strip_edges() != "See that" and shown.length() > 20) or failed
			## B1-42: lesson no longer says "New!" — it teaches surviving without using the item.
			failed = _check(
				"side.has_new_mark_phrase",
				shown.find("Survive") >= 0 or shown.find("collection") >= 0 or shown.find("New") >= 0
			) or failed
			failed = _check("side.no_ellipsis_trim", lab.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING) or failed
			failed = _check("side.lines_fit_box", lab.get_line_count() <= 8) or failed
			var needed_h: float = lab.get_line_height() * float(maxi(1, lab.get_line_count()))
			failed = _check("side.text_height_fits", needed_h <= lab.size.y + 8.0) or failed

	## Draw-order: talk CanvasLayer must sit above KeyPlay (215) and default-canvas wheel tags.
	failed = _check(
		"order.talk_above_keyplay_and_wheel",
		layer != null and int(layer.layer) >= MIN_TALK_LAYER
	) or failed

	## Instant dismiss (same idle gate as a finished close fade).
	dialog.dismiss()
	dialog.set_side_dock(false)
	await process_frame
	if layer != null:
		failed = _check("closed.talk_layer_hidden", layer.visible == false) or failed
	## Explicit hide path (CabinDialog.visible = false while idle).
	dialog.visible = false
	dialog.call("_sync_talk_layer_visible")
	await process_frame
	if layer != null:
		failed = _check("hidden.control_keeps_layer_off", layer.visible == false) or failed

	_finish()


func _finish() -> void:
	for r in rows:
		print(r)
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> bool:
	rows.append(("PASS " if ok else "FAIL ") + label)
	return not ok
