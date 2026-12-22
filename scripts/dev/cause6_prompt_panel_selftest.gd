extends SceneTree
## Cause 6 — footnotes/notices never overlap buttons or cards; prompts over busy
## scenes sit inside an opaque parchment panel.
## 1) Commitment picker play-data notice clears every Pick button + card at 1680×1040.
## 2) Road tutorial choice prompt sits inside a visible backing panel.
## Run: godot --headless --path . --script res://scripts/dev/cause6_prompt_panel_selftest.gd
## Expect: CAUSE6_PROMPT_PANEL_OK

const OK_MARK := "CAUSE6_PROMPT_PANEL_OK"
const FAIL_MARK := "CAUSE6_PROMPT_PANEL_FAIL"
const PICKER := preload("res://scripts/playtest_commitment_picker.gd")
const ROAD := preload("res://scripts/cabin/road_frame.gd")
const COPY := preload("res://scripts/player_copy.gd")
const VIEW := Vector2(1680.0, 1040.0)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = await _check_picker(rows, failed) or failed
	failed = await _check_road_prompt(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	rows.append("%s %s%s" % [
		"PASS" if ok else "FAIL",
		name,
		(": " + detail) if (not ok and detail != "") else "",
	])
	return failed or not ok


func _check_picker(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var picker: ColorRect = PICKER.new() as ColorRect
	host.add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.setup()
	picker.open_picker("choose", 0, {})
	await process_frame
	await process_frame

	var notice: Label = picker.find_child("PlayDataNotice", true, false) as Label
	failed = _check(rows, failed, "picker.notice_exists", notice != null) or failed
	if notice == null:
		picker.queue_free()
		return failed

	## Force the longer "sharing on" line so the layout is worst-case.
	var line := COPY.text("playtest.tier.notice.telemetry", "I collect anonymous play data to improve the game.")
	var how := COPY.text("playtest.tier.notice.telemetry_off", "You can turn it off in Settings.")
	notice.text = (line + " " + how).strip_edges()
	if picker.has_method("_layout_footer"):
		picker.call("_layout_footer")
	await process_frame

	var notice_r: Rect2 = picker.play_data_notice_rect()
	failed = _check(rows, failed, "picker.notice_inside_viewport",
		notice_r.position.x >= -0.5
		and notice_r.position.y >= -0.5
		and notice_r.end.x <= VIEW.x + 0.5
		and notice_r.end.y <= VIEW.y + 0.5,
		str(notice_r)) or failed
	failed = _check(rows, failed, "picker.notice_below_cards",
		notice_r.position.y >= PICKER.CARD_TOP + PICKER.CARD_SIZE.y + PICKER.FOOTER_GAP - 0.5,
		"y=%s want>=%s" % [notice_r.position.y, PICKER.CARD_TOP + PICKER.CARD_SIZE.y + PICKER.FOOTER_GAP]) or failed

	var picks: Array = picker.pick_button_rects()
	failed = _check(rows, failed, "picker.three_picks", picks.size() == 3, str(picks.size())) or failed
	for i in range(picks.size()):
		var pr: Rect2 = picks[i]
		failed = _check(rows, failed, "picker.notice_clears_pick_%d" % i,
			not notice_r.intersects(pr),
			"notice=%s pick=%s" % [notice_r, pr]) or failed

	var cards: Array = picker.card_rects()
	failed = _check(rows, failed, "picker.three_cards", cards.size() == 3, str(cards.size())) or failed
	for i in range(cards.size()):
		var cr: Rect2 = cards[i]
		failed = _check(rows, failed, "picker.notice_clears_card_%d" % i,
			not notice_r.intersects(cr),
			"notice=%s card=%s" % [notice_r, cr]) or failed

	## Old bug seat (y=834) overlapped the Pick row — keep the regression locked.
	var old_notice := Rect2(360.0, 834.0, 1196.0, 28.0)
	var old_hit := false
	for pr2 in picks:
		if old_notice.intersects(pr2):
			old_hit = true
			break
	failed = _check(rows, failed, "picker.old_seat_hit_picks", old_hit) or failed
	failed = _check(rows, failed, "picker.moved_from_old_seat",
		absf(notice_r.position.y - 834.0) > 8.0,
		str(notice_r.position.y)) or failed

	picker.queue_free()
	await process_frame
	return failed


func _check_road_prompt(rows: Array, failed: bool) -> bool:
	var host: Window = get_root()
	var road = ROAD.new()
	## setup before add_child so anchors cannot fire _layout on a half-built tree.
	road.setup(null)
	host.add_child(road)
	road.visible = true
	## Match live _ask_overlay: hide caption bar, show Yes/Skip + question.
	road._set_caption("")
	if road._bar:
		road._bar.visible = false
	road._title.text = COPY.text("road.overlay.title", "Go through the tutorial with Nib?")
	road._yes.text = COPY.text("road.overlay.yes", "Yes")
	road._no.text = COPY.text("road.overlay.no", "Skip")
	road._set_overlay_ui(true)
	road._layout()
	await process_frame
	await process_frame
	## Second layout pass after fonts/metrics settle.
	road._layout()
	await process_frame

	var panel: NinePatchRect = road.choice_prompt_panel()
	var label: Label = road.choice_prompt_label()
	failed = _check(rows, failed, "road.panel_exists", panel != null) or failed
	failed = _check(rows, failed, "road.label_exists", label != null) or failed
	if panel == null or label == null:
		road.queue_free()
		return failed

	failed = _check(rows, failed, "road.panel_visible", panel.visible and panel.is_visible_in_tree()) or failed
	failed = _check(rows, failed, "road.label_visible", label.visible and label.is_visible_in_tree()) or failed
	failed = _check(rows, failed, "road.panel_has_texture",
		panel.texture != null, "missing dialog_box_9") or failed
	failed = _check(rows, failed, "road.panel_opaque",
		panel.modulate.a >= 0.95, str(panel.modulate.a)) or failed
	failed = _check(rows, failed, "road.prompt_text",
		label.text.find("tutorial") >= 0 or label.text.find("Nib") >= 0,
		label.text) or failed
	failed = _check(rows, failed, "road.panel_encloses_label",
		road.choice_prompt_panel_covers_label(),
		"panel=%s label=%s" % [panel.get_global_rect(), label.get_global_rect()]) or failed

	var panel_r: Rect2 = panel.get_global_rect()
	failed = _check(rows, failed, "road.panel_inside_viewport",
		panel_r.position.x >= -0.5
		and panel_r.position.y >= -0.5
		and panel_r.end.x <= VIEW.x + 0.5
		and panel_r.end.y <= VIEW.y + 0.5,
		str(panel_r)) or failed
	## Label must be a child of the panel (not a floating sibling).
	failed = _check(rows, failed, "road.label_child_of_panel",
		label.get_parent() == panel) or failed

	road.queue_free()
	await process_frame
	return failed
