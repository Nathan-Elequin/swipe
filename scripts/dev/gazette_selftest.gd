extends SceneTree
## Workbench Gazette: data fields, unread ribbon, open/page/close, What's New unchanged.
## Run: godot --headless --path . --script res://scripts/dev/gazette_selftest.gd
## Expect GAZETTE_OK.

const WHATS_NEW := preload("res://scripts/ui/whats_new_card.gd")
const GAZETTE := preload("res://scripts/ui/gazette_card.gd")
const COPY := preload("res://scripts/player_copy.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib
var main
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	## --- Pure data: optional fields, What's New shape unchanged. ---
	var notes: Array = WHATS_NEW.notes()
	var full: Array = WHATS_NEW.notes_for_gazette()
	_check("notes exist", notes.size() >= 4 and full.size() == notes.size())
	_check("latest id stable", WHATS_NEW.latest_id() == GAZETTE.latest_id() and GAZETTE.latest_id() != "")
	for i in notes.size():
		var n: Dictionary = notes[i]
		var g: Dictionary = full[i]
		_check("id match %s" % str(n.get("id")), str(n.get("id")) == str(g.get("id")))
		_check("title match %s" % str(n.get("id")), str(n.get("title")) == str(g.get("title")))
		_check("lines match %s" % str(n.get("id")), (n.get("lines") as Array).size() == (g.get("lines") as Array).size())
		## What's New cache strip: no gazette-only keys required on notes().
		_check("whats-new note has no bartleby key leak", not n.has("bartleby_letter") or str(n.get("bartleby_letter", "")) == "")
		_check("gazette has nib_intro key %s" % str(g.get("id")), g.has("nib_intro"))
		_check("draft nib_intro present %s" % str(g.get("id")), str(g.get("nib_intro", "")).strip_edges() != "")
		_check("draft flag on existing issues %s" % str(g.get("id")), bool(g.get("draft", false)))
		_check("no invented bartleby on old issues %s" % str(g.get("id")), str(g.get("bartleby_letter", "")).strip_edges() == "")
	_check("copy cabin.hot.gazette", COPY.text("cabin.hot.gazette", "") == "Workbench Gazette")
	_check("copy gazette.masthead", COPY.text("gazette.masthead", "") == "The Workbench Gazette")

	lib = LIB.new()
	if not await lib.boot(self):
		_fail("main boot failed")
		_done()
		return
	main = lib.main
	paused = false
	Engine.time_scale = 1.0

	var cabin = main.home_cabin
	_check("cabin present", cabin != null)
	if cabin == null:
		_done()
		return
	cabin._save_path_override = "user://gazette_selftest_cabin.json"
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.bank_pending = []
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.gazette_last_read = ""
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu("workshop")
	cabin._nav_beat_until_ms = 0
	await _frames(16)
	_check("in workshop", str(cabin.get("_current_room")) == "workshop")
	_check("unread before open", cabin.gazette_has_unread())

	var shop = cabin._rooms.get("workshop", null)
	_check("workshop room", shop != null)
	var paper = null
	if shop != null:
		paper = shop.spots.get("Gazette", null)
	_check("Gazette hotspot", paper != null)
	if paper != null:
		_check("Gazette tag", str(paper.tag_key) == "cabin.hot.gazette")
		_check("Gazette newspaper art", paper.find_child("Newspaper", true, false) != null)
		_check("Gazette ribbon node", paper.find_child("UnreadRibbon", true, false) != null)
		if shop.gazette_ribbon != null:
			_check("ribbon visible when unread", shop.gazette_ribbon.visible)
		## Clear of MatchupTable.
		var table = shop.spots.get("MatchupTable", null)
		if table != null and paper != null:
			var a: Rect2 = Rect2(paper.position, paper.size)
			var b: Rect2 = Rect2(table.position, table.size)
			_check("gazette does not overlap matchup table", not a.intersects(b))
		var hit: Control = paper._hit as Control
		if hit == null:
			hit = paper.find_child("Hit", true, false) as Control
		_check("Gazette hit", hit != null)
		if hit != null:
			## Hover scale path (same as other hotspots without hover PNG).
			hit.mouse_entered.emit()
			await _frames(4)
			_check("hover scales gazette", paper.scale.x >= 1.0)
			hit.mouse_exited.emit()
			await _frames(4)

	cabin._on_hotspot("Gazette", "workshop")
	await _frames(12)
	_check("gazette opens", cabin._gazette != null and cabin._gazette.is_open())
	if cabin._gazette != null and cabin._gazette.is_open():
		var body: String = cabin._gazette.body_text()
		_check("masthead present", cabin._gazette._masthead != null and cabin._gazette._masthead.text.find("Gazette") >= 0)
		_check("nib intro in body", body.strip_edges() != "")
		_check("bullets in newest", body.count("•") >= (full[0].get("lines", []) as Array).size())
		_check("marked latest read on open", cabin.gazette_last_read == GAZETTE.latest_id())
		## Prev → older issue.
		cabin._gazette._on_prev()
		await _frames(6)
		_check("prev pages to older", cabin._gazette.current_id() == str(full[1].get("id", "")))
		cabin._gazette._on_next()
		await _frames(4)
		_check("next returns to newest", cabin._gazette.current_id() == str(full[0].get("id", "")))
		## Esc closes.
		var kev := InputEventKey.new()
		kev.keycode = KEY_ESCAPE
		kev.pressed = true
		Input.parse_input_event(kev)
		await _frames(8)
		_check("esc closes gazette", not cabin._gazette.is_open())
	if shop != null and shop.has_method("refresh_gazette_ribbon"):
		shop.refresh_gazette_ribbon()
	await _frames(4)
	_check("no unread after close", not cabin.gazette_has_unread())
	if shop != null and shop.gazette_ribbon != null:
		_check("ribbon gone after read", not shop.gazette_ribbon.visible)

	## What's New still opens newest-only without gazette extras required.
	main._whats_new_fresh = false
	cabin.coach_seen.erase(WHATS_NEW.seen_key(WHATS_NEW.latest_id()))
	_check("whats new still due", main.whats_new_due())
	main._open_whats_new()
	await _frames(6)
	_check("whats new opens", main.whats_new_card != null and main.whats_new_card.is_open())
	if main.whats_new_card != null:
		main.whats_new_card.close_card()
		await _frames(4)

	## Export-safe: gazette card must not preload scripts/dev/*.
	var src := FileAccess.get_file_as_string("res://scripts/ui/gazette_card.gd")
	_check("gazette does not preload scripts/dev", src.find("scripts/dev/") < 0)
	var room_src := FileAccess.get_file_as_string("res://scripts/cabin/room_workshop.gd")
	_check("workshop does not preload scripts/dev", room_src.find("scripts/dev/") < 0)

	_done()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fail(label: String) -> void:
	failed = true
	print("FAIL ", label)


func _check(label: String, ok: bool) -> void:
	if not ok:
		_fail(label)


func _done() -> void:
	print("GAZETTE_FAIL" if failed else "GAZETTE_OK")
	quit(1 if failed else 0)
