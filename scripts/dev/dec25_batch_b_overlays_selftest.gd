extends SceneTree
## Dec 25 Spinheritance Batch B — overlays / cabin rooms / pause title (1680×1040).
## Run: godot --headless --path . --script res://scripts/dev/dec25_batch_b_overlays_selftest.gd
## Expect: DEC25_BATCH_B_OK

const OK := "DEC25_BATCH_B_OK"
const FAIL := "DEC25_BATCH_B_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const COPY := preload("res://scripts/player_copy.gd")
const SETTINGS := preload("res://scripts/settings_menu.gd")
const RADIO := preload("res://scripts/cabin/radio_overlay.gd")
const Chrome := preload("res://scripts/ui/melodeon_chrome.gd")
const RULES := preload("res://scripts/ui/rules_card.gd")
const PICKER := preload("res://scripts/playtest_commitment_picker.gd")
const JOURNAL := preload("res://scripts/cabin/journal_overlay.gd")
const WILL := preload("res://scripts/cabin/will_overlay.gd")
const ROOM := preload("res://scripts/cabin/room_codesigner.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	COPY.reload()
	await process_frame
	await _check_pause_title()
	await _check_melodeon()
	await _check_help()
	await _check_picker()
	await _check_journal()
	await _check_will()
	await _check_codesigner()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _inside_view(r: Rect2, pad: float = 0.0) -> bool:
	return r.position.x >= -pad and r.position.y >= -pad \
		and r.end.x <= VIEW.x + pad and r.end.y <= VIEW.y + pad


func _check_pause_title() -> void:
	_check("copy.pause.settings is Paused", COPY.text("pause.settings", "") == "Paused")
	_check("copy.title.menu.settings is Settings", COPY.text("title.menu.settings", "") == "Settings")
	var menu = SETTINGS.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(menu)
	menu.setup(null)
	menu.size = VIEW
	menu.open_menu(true)
	await process_frame
	await process_frame
	await create_timer(0.2, true, false, true).timeout
	var title = menu.get("_title")
	var crest := ""
	if title != null:
		crest = str(title.text) if title.get("text") != null else ""
		if crest == "" and title.get("_label") != null:
			crest = str((title.get("_label") as Label).text)
	_check("crest reads Paused", crest.findn("Paused") >= 0, crest)
	var btn: Button = menu.get("_btn_settings")
	_check("Settings button reads Settings",
		btn != null and str(btn.text).findn("Settings") >= 0 and str(btn.text).findn("Paused") < 0,
		str(btn.text) if btn else "null")
	menu.queue_free()
	await process_frame


func _check_melodeon() -> void:
	_check("cab fits viewport",
		Chrome.CAB_POS.x + Chrome.CAB_SIZE.x <= VIEW.x
		and Chrome.CAB_POS.y + Chrome.CAB_SIZE.y <= VIEW.y)
	_check("dial row below track+title band",
		Chrome.DIAL_ROW_Y >= Chrome.TRACK_POS.y + Chrome.TRACK_SIZE.y + 80.0 - 0.5)
	var host := Node.new()
	root.add_child(host)
	var audio := _AudioStub.new()
	host.add_child(audio)
	var cabin := _CabinStub.new()
	cabin.sfx = _SfxStub.new()
	host.add_child(cabin.sfx)
	host.add_child(cabin)
	var radio = RADIO.new()
	host.add_child(radio)
	radio.setup(cabin, {
		"overlay_origins": {"overlays/radio_close.png": [60, 30]},
		"radio_knobs": [[40, 28], [120, 28], [200, 28], [280, 28], [360, 28]],
		"radio_tube": [138, 14, 24, 34],
		"station_dial": [66, 70, 168, 26],
		"station_knob": [262, 84],
	}, audio)
	radio.open_radio()
	await process_frame
	await process_frame
	var cab: Control = radio.get_node_or_null("MelodeonCabinet")
	_check("cabinet present", cab != null)
	if cab != null:
		var cr := Rect2(cab.global_position, cab.size)
		_check("cabinet inside 1680×1040", _inside_view(cr, 2.0), "rect=%s" % cr)
	var done: Button = radio.find_child("MelodeonDone", true, false) as Button
	_check("Done present", done != null)
	if done != null:
		var dr := done.get_global_rect()
		_check("Done has area", dr.size.x > 8.0 and dr.size.y > 8.0)
		_check("Done inside viewport", _inside_view(dr, 2.0), "rect=%s" % dr)
		if cab != null:
			var cab_r := Rect2(cab.global_position, cab.size)
			_check("Done inside cabinet",
				dr.position.x >= cab_r.position.x - 1.0
				and dr.end.x <= cab_r.end.x + 1.0
				and dr.end.y <= cab_r.end.y + 1.0,
				"done=%s cab=%s" % [dr, cab_r])
	var gloria: Node2D = radio.find_child("GloriaFirefly", true, false) as Node2D
	_check("Gloria present", gloria != null)
	if gloria != null:
		_check("Gloria not double-scaled",
			is_equal_approx(gloria.scale.x, 1.0) and is_equal_approx(gloria.scale.y, 1.0),
			"scale=%s" % gloria.scale)
	var now: Label = radio.find_child("NowPlayingTitle", true, false) as Label
	_check("now-playing present", now != null)
	if now != null and radio._knob_vals.size() > 0:
		var nr := now.get_global_rect()
		for v in radio._knob_vals:
			if v is Control:
				var vr: Rect2 = (v as Control).get_global_rect()
				if vr.size.x < 1.0 or vr.size.y < 1.0 or nr.size.x < 1.0:
					continue
				_check("now-playing clear of volume readout",
					not nr.intersects(vr),
					"now=%s vol=%s" % [nr, vr])
	host.queue_free()
	await process_frame


func _check_help() -> void:
	var card = RULES.new()
	root.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.size = VIEW
	card.setup()
	card.open_card("keywords")
	await process_frame
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	var close_btn: Button = card.get("_btn_close")
	var foot: Control = card.find_child("CloseFooter", true, false) as Control
	var scroll: ScrollContainer = card.get("_scroll") as ScrollContainer
	_check("Close in CloseFooter", foot != null and close_btn != null and close_btn.get_parent() == foot)
	_check("scroll shrinkable", scroll != null and is_equal_approx(scroll.custom_minimum_size.y, 0.0))
	if scroll != null and close_btn != null:
		var sr := scroll.get_global_rect()
		var cr := close_btn.get_global_rect()
		_check("scroll/Close have area", sr.size.y > 8.0 and cr.size.y > 8.0)
		_check("scroll does not cover Close",
			sr.end.y <= cr.position.y + 2.0 or not sr.intersects(cr),
			"scroll=%s close=%s" % [sr, cr])
		_check("Close inside viewport", _inside_view(cr, 2.0), "rect=%s" % cr)
	## Every keyword RichTextLabel must clear Close (incl. Spin).
	## Compare the visible (scroll-clipped) row rect — unclipped Control rects can
	## hang past the ScrollContainer bottom even when clip_contents hides the paint.
	var kw_box: Control = card.get("_kw_box")
	if kw_box != null and close_btn != null:
		var cr2 := close_btn.get_global_rect()
		for n in kw_box.find_children("*", "RichTextLabel", true, false):
			var rtl: RichTextLabel = n as RichTextLabel
			if rtl == null or not rtl.is_visible_in_tree():
				continue
			var rr := rtl.get_global_rect()
			if rr.size.x < 1.0 or rr.size.y < 1.0:
				continue
			## Rows scrolled out of the scroll viewport are clipped — skip those.
			if scroll != null:
				var sv := scroll.get_global_rect()
				if rr.end.y < sv.position.y or rr.position.y > sv.end.y:
					continue
				rr = rr.intersection(sv)
				if rr.size.x < 1.0 or rr.size.y < 1.0:
					continue
			_check("keyword row clear of Close (%s)" % rtl.get_parsed_text().left(24),
				not rr.intersects(cr2),
				"row=%s close=%s" % [rr, cr2])
	card.queue_free()
	await process_frame


func _check_picker() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var picker = PICKER.new()
	host.add_child(picker)
	picker.setup()
	picker.open_picker("choose", 0, {})
	await process_frame
	await process_frame
	_check("Abyss title/biome gap",
		PICKER.BIOME_Y >= PICKER.TITLE_Y + PICKER.TITLE_H + 16.0 - 0.5)
	_check("face below goal",
		PICKER.FACE_Y >= PICKER.GOAL_Y + PICKER.GOAL_H + 8.0 - 0.5)
	for c in picker.get_children():
		if not (c is PanelContainer):
			continue
		var card: PanelContainer = c as PanelContainer
		var id := str(card.get_meta("id", ""))
		var title_l: Label = card.find_child("Title", true, false) as Label
		var biome_l: Label = card.find_child("Biome", true, false) as Label
		var goal_l: Label = card.find_child("Goal", true, false) as Label
		var prize: Control = card.find_child("Prize", true, false) as Control
		if title_l and biome_l:
			var tr := title_l.get_global_rect()
			var br := biome_l.get_global_rect()
			_check("%s live title clear of biome" % id,
				tr.end.y <= br.position.y + 1.0,
				"title=%s biome=%s" % [tr, br])
		if goal_l and prize != null:
			var gr := goal_l.get_global_rect()
			var pr := prize.get_global_rect()
			_check("%s prize clear of goal" % id,
				pr.position.y >= gr.end.y - 1.0,
				"goal=%s prize=%s" % [gr, pr])
		var card_r := card.get_global_rect()
		_check("%s card inside viewport" % id, _inside_view(card_r, 4.0), "rect=%s" % card_r)
	picker.queue_free()
	host.queue_free()
	await process_frame


func _check_journal() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	_check("journal uses HFlowContainer for keywords", src.find("HFlowContainer") >= 0)
	_check("journal frees filter chips immediately", src.find("_clear_filter_children") >= 0)
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var journal = JOURNAL.new()
	host.add_child(journal)
	journal.setup(null, {}, {}, {}, null)
	journal.open_journal("bestiary")
	await process_frame
	await process_frame
	var kw: Node = journal.find_child("KeywordFilters", true, false)
	_check("KeywordFilters is flow", kw != null and (kw is HFlowContainer or str(kw.get_class()).find("Flow") >= 0),
		str(kw.get_class()) if kw else "null")
	var kw_scroll: ScrollContainer = journal.find_child("KeywordScroll", true, false) as ScrollContainer
	if kw_scroll != null:
		_check("KeywordScroll clips", kw_scroll.clip_contents)
		_check("KeywordScroll inside viewport", _inside_view(kw_scroll.get_global_rect(), 4.0))
	var idx: ScrollContainer = journal.find_child("IndexScroll", true, false) as ScrollContainer
	if idx != null:
		_check("IndexScroll clips", idx.clip_contents)
	journal.queue_free()
	host.queue_free()
	await process_frame


func _check_will() -> void:
	var overlay = WILL.new()
	root.add_child(overlay)
	overlay.setup(null, {
		"overlay_origins": {"overlays/will_close.png": [80, 20]},
		"will_text": [40, 34, 180, 150],
		"will_seal": [188, 198],
	})
	overlay.open_will()
	await process_frame
	overlay._on_cover_click()
	var end_ms: int = Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end_ms and not overlay.folio_visible():
		await process_frame
	await process_frame
	_check("folio visible", overlay.folio_visible())
	var art: TextureRect = overlay.find_child("FolioArt", true, false) as TextureRect
	_check("folio art texture present", art != null and art.texture != null)
	var summary: RichTextLabel = overlay.get("_summary")
	var primer_head: Label = overlay.find_child("PrimerHead", true, false) as Label
	var primer: RichTextLabel = overlay.get("_primer")
	_check("summary present", summary != null)
	_check("primer head present", primer_head != null)
	_check("primer present", primer != null)
	if summary != null and primer_head != null:
		var sr := summary.get_global_rect()
		var hr := primer_head.get_global_rect()
		_check("summary/How-it-works have area", sr.size.y > 4.0 and hr.size.y > 4.0)
		_check("0% line clear of How it works",
			sr.end.y <= hr.position.y + 1.0 or not sr.intersects(hr),
			"summary=%s head=%s" % [sr, hr])
		_check("summary contains points line",
			str(summary.text).find("%") >= 0 and str(summary.text).find("points") >= 0,
			str(summary.text).left(120))
	if primer != null:
		_check("primer beaten line clean",
			str(primer.text).find("Monsters beaten:") >= 0
			or str(primer.text).find("Grandpa") >= 0,
			str(primer.text).left(120))
		_check("primer has no Tier", str(primer.text).find("Tier") < 0)
	var frame_r: Rect2 = overlay.folio_frame_rect() if overlay.has_method("folio_frame_rect") else Rect2()
	if frame_r.size.x > 0.0:
		_check("folio frame inside viewport", _inside_view(frame_r, 4.0), "frame=%s" % frame_r)
	overlay.queue_free()
	await process_frame


func _check_codesigner() -> void:
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	_check("catalog parse", typeof(real) == TYPE_DICTIONARY)
	if typeof(real) != TYPE_DICTIONARY:
		return
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var room = ROOM.new()
	room.setup(null, real, null)
	host.add_child(room)
	room.open_room(real, null)
	await process_frame
	await process_frame
	_check("room open", room.is_open())
	## No single-letter glyph tokens on curios.
	var letter_hits := 0
	var portrait_hits := 0
	for n in room.find_children("*", "Label", true, false):
		var lab: Label = n as Label
		if lab == null or str(lab.name) != "FigureTitle" and str(lab.get_parent().name if lab.get_parent() else "") != "CurioFrame":
			## Old letter glyph was a lone A–Z inside CurioFrame; FigureTitle is full title.
			if lab != null and lab.get_parent() != null and str(lab.get_parent().name).begins_with("Panel"):
				var t := lab.text.strip_edges()
				if t.length() == 1 and t.to_upper() == t:
					letter_hits += 1
	for n in room.find_children("Figure", "TextureRect", true, false):
		var tr: TextureRect = n as TextureRect
		if tr != null and tr.texture != null:
			portrait_hits += 1
	_check("no single-letter curio glyphs", letter_hits == 0, "hits=%d" % letter_hits)
	## Godhome hall: populated plinths show real card art (Fungal Colony); empties have no Figure.
	_check("populated figure art wired", portrait_hits >= 1, "portraits=%d" % portrait_hits)
	var future_n := 0
	for n in room.find_children("PlaqueName", "Label", true, false):
		if n is Label and str((n as Label).text) == "Future Co-Designer":
			future_n += 1
	_check("future co-designer placards", future_n >= 14, "n=%d" % future_n)
	## Plinth displays stay inside the viewport.
	for n in room.find_children("Display_*", "", true, false):
		if n is Control:
			var r: Rect2 = (n as Control).get_global_rect()
			_check("display inside viewport (%s)" % n.name, _inside_view(r, 8.0), "rect=%s" % r)
	room.queue_free()
	host.queue_free()
	await process_frame


class _AudioStub extends Node:
	var master_lin: float = 1.0
	var music_lin: float = 1.0
	var sfx_lin: float = 1.0
	var ui_lin: float = 1.0

	func set_master(v: float) -> void:
		master_lin = clampf(v, 0.0, 1.0)

	func set_music(v: float) -> void:
		music_lin = clampf(v, 0.0, 1.0)

	func set_sfx(v: float) -> void:
		sfx_lin = clampf(v, 0.0, 1.0)

	func set_ui(v: float) -> void:
		ui_lin = clampf(v, 0.0, 1.0)


class _SfxStub extends Node:
	func loop_start(_id: StringName, _fade: float = 0.0, _db: float = 0.0) -> void:
		pass

	func loop_stop(_id: StringName, _fade: float = 0.0) -> void:
		pass

	func play(_id: StringName, _db: float = 0.0) -> void:
		pass


class _CabinStub extends Node:
	var sfx
	var radio_station: int = 0
	var art = null

	func show_hover_tag(_key: String, _anchor: Control, _vars: Dictionary = {}, _fallback: String = "") -> void:
		pass

	func hide_hover_tag() -> void:
		pass

	func set_radio_station(v: int) -> void:
		radio_station = v
