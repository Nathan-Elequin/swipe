extends SceneTree
## Grandpa's Will Lawyer's Ledger Folio layout (Visual Picker 2026-12-24).
## Cover → folio turn, clickable sections, primer strip, no Tier, fonts.
## Run: godot --headless --path . --script res://scripts/dev/will_folio_selftest.gd
## Expect WILL_FOLIO_OK.

const WILL := preload("res://scripts/cabin/will_overlay.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const VIEW := Vector2(1680.0, 1040.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await process_frame

	var overlay = WILL.new()
	root.add_child(overlay)
	overlay.setup(null, {
		"overlay_origins": {"overlays/will_close.png": [80, 20]},
		"will_text": [40, 34, 180, 150],
		"will_seal": [188, 198],
	})
	overlay.open_will()
	await process_frame
	await process_frame

	_check("cover on first open", overlay.cover_visible())
	_check("folio hidden on first open", not overlay.folio_visible())
	var seal: Control = overlay.get("_seal")
	_check("seal present", seal != null)

	## Resize pass: layout must survive a viewport change.
	DisplayServer.window_set_size(Vector2i(1280, 800))
	await process_frame
	await process_frame
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await process_frame

	overlay._on_cover_click()
	var end_ms: int = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < end_ms and not overlay.folio_visible():
		await process_frame
	await process_frame
	_check("folio after cover click", overlay.folio_visible())
	_check("cover tucked after turn", not overlay.cover_visible())

	var frame: Rect2 = overlay.folio_frame_rect()
	_check("folio frame sized", frame.size.x >= 800.0 and frame.size.y >= 600.0, "frame=%s" % frame)
	_check("folio frame on screen", frame.position.x >= 0.0 and frame.end.x <= VIEW.x + 2.0 and frame.end.y <= VIEW.y + 2.0,
		"frame=%s" % frame)

	for sid in ["unlocks", "biomes", "milestones", "rules"]:
		var b: Button = overlay.section_button(sid)
		_check("btn %s" % sid, b != null)
		if b == null:
			continue
		_check("btn %s on screen" % sid, b.global_position.x >= 0.0 and b.global_position.x + b.size.x <= VIEW.x + 2.0)
		overlay._select_section(sid)
		await process_frame
		_check("section %s active" % sid, overlay.active_section() == sid)
		var detail: RichTextLabel = overlay.get("_detail")
		_check("section %s has detail" % sid, detail != null and str(detail.text).strip_edges() != "")

	var primer: RichTextLabel = overlay.get("_primer")
	_check("primer filled", primer != null and str(primer.text).find("Grandpa") >= 0)

	var title: Label = overlay.get("_folio_title")
	_check("folio title Crimson Pro", title != null and title.get_theme_font("font") == GAME_FONTS.card_title())

	var folio_art: TextureRect = overlay.find_child("FolioArt", true, false) as TextureRect
	_check("folio art texture (lawyer sheet)", folio_art != null and folio_art.texture != null)

	var summary: RichTextLabel = overlay.get("_summary")
	var primer_head: Label = overlay.find_child("PrimerHead", true, false) as Label
	if summary != null and primer_head != null:
		var sr: Rect2 = summary.get_global_rect()
		var hr: Rect2 = primer_head.get_global_rect()
		_check("summary clear of How it works",
			sr.end.y <= hr.position.y + 1.0 or not sr.intersects(hr),
			"summary=%s head=%s" % [sr, hr])
	var blob := "%s\n%s\n%s" % [
		str(summary.text) if summary else "",
		str(primer.text) if primer else "",
		str(overlay.get("_detail").text) if overlay.get("_detail") else "",
	]
	_check("no Tier in folio", blob.find("Tier") < 0)
	_check("points line present", blob.find("points") >= 0)

	## Toggle back to Read Will cover (wait until page-turn flag clears).
	end_ms = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < end_ms and bool(overlay.get("_turning")):
		await process_frame
	overlay._toggle_mode()
	await process_frame
	await process_frame
	_check("Read Will shows cover", overlay.cover_visible())
	overlay._toggle_mode()
	end_ms = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < end_ms and not overlay.folio_visible():
		await process_frame
	await process_frame
	_check("Ledger toggle returns folio", overlay.folio_visible())

	overlay.close()
	end_ms = Time.get_ticks_msec() + 4000
	while overlay.visible and Time.get_ticks_msec() < end_ms:
		await process_frame
	_check("closed", not overlay.visible)
	overlay.queue_free()

	print("WILL_FOLIO_FAIL" if failed else "WILL_FOLIO_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))
