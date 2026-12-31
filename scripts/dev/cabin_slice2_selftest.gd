extends SceneTree
## Cabin slice 2: the standing Will ledger in the Front Room, a clearer Will Hall, and a
## cozy Designed with Friends hall you walk into through the Workshop door. Walks the
## real cabin in the real main scene.
##
## Checks: the ledger stands clear of Nib, the fire, both doors, the radio, the map and
## the Feedback button; it shows the Will's real numbers; a click opens the Will with the
## page turn; it lights up only for progress the player has not seen, and stops after
## opening the Will or after a while; Reduce Motion keeps the glow still; the corner
## scroll no longer rests in the Front Room. In the Will Hall: locked shapes carry a pale
## edge, the counter sits on a plate in big type, Nib stands clear of the board and its
## lower rail. Designed with Friends: the Workshop has a sign over a lit doorway; the door
## is a walk-in (not a cut) with the slice 1 entry sound; the hall has a rug, a bench,
## warm light, big name plaques, quiet empty plinths and a doorway back on the left wall;
## leaving walks back out; Reduce Motion, the back button, Esc and the title-screen hall
## all still work.
##
## Run: godot --headless --path . --script res://scripts/dev/cabin_slice2_selftest.gd
## Expect CABIN_SLICE2_OK <passed>/<total>, or CABIN_SLICE2_FAIL with one FAIL line each.

const W := 1680.0
const H := 1040.0
const SCREEN := Rect2(0, 0, W, H)

var passed := 0
var total := 0
var fails: Array[String] = []
var cabin
var main: Node
var sfx


func _init() -> void:
	_boot.call_deferred()


func _check(name: String, ok: bool, detail: String = "") -> void:
	total += 1
	if ok:
		passed += 1
	else:
		fails.append("%s %s" % [name, detail])
		print("  FAIL  %s  %s" % [name, detail])


func _done() -> void:
	if fails.is_empty():
		print("CABIN_SLICE2_OK %d/%d" % [passed, total])
		quit(0)
	else:
		print("CABIN_SLICE2_FAIL %d of %d failed: %s" % [fails.size(), total, " | ".join(fails)])
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _secs(s: float) -> void:
	var end: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _clear_fired() -> void:
	sfx._last_fired_ms.clear()


func _fired(id: String) -> bool:
	return sfx._last_fired_ms.has(id)


func _reset(room: String) -> void:
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu(room)
	cabin._nav_beat_until_ms = 0
	await _frames(3)


## Give the save Will points and opened unlocks, the way an outing would.
func _set_will(points: int, shown: int) -> void:
	var shell = cabin.get("_campaign_shell")
	if shell == null:
		return
	var will: Dictionary = shell.state.get("will", {})
	will["points"] = points
	will["notches"] = shown
	will["shown"] = shown
	shell.state["will"] = will
	main._will_seen = points


func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


## The ledger asks the cabin about twice a second; ask now.
func _poll(ledger) -> void:
	ledger._poll = 0.0
	await _frames(3)


func _click(c: Control, method: String = "") -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	if method != "":
		c.call(method, down)
		c.call(method, up)
	else:
		c.gui_input.emit(down)
		c.gui_input.emit(up)


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("home_cabin" in m) and m.home_cabin != null:
			main = m
			break
	_check("main boots", main != null)
	if main == null:
		_done()
		return
	await _frames(30)
	paused = false
	cabin = main.home_cabin
	sfx = cabin.sfx
	_check("cabin has sound", sfx != null)
	if sfx == null:
		_done()
		return
	cabin._save_path_override = "user://cabin_slice2_selftest.json"
	## The playtest front pages sit over the cabin on a fresh save; put them away.
	for key in ["playtest_hub", "playtest_intro", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	cabin.reduce_motion = false
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.tutorial_declined = false
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.nib_in_hall = false
	cabin.bank_pending = []
	cabin.counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()

	await _case_ledger_stands_clear()
	await _case_ledger_news()
	await _case_ledger_opens_will()
	await _case_corner_scroll()
	await _case_will_hall()
	await _case_workshop_entry()
	await _case_walk_in_and_out()
	await _case_hall_furnished()
	await _case_other_ways_out()
	await _case_reduce_motion_walk()
	await _case_title_hall()
	cabin.stop_story()
	_done()


func _case_ledger_stands_clear() -> void:
	_set_will(14, 1)
	cabin.will_ledger_seen = 14
	await _reset("main")
	var room = cabin._rooms["main"]
	var ledger = room.get("will_ledger")
	_check("front room has the standing ledger", ledger != null and (ledger as Control).visible)
	if ledger == null:
		return
	await _poll(ledger)
	var body: Rect2 = ledger.body_rect()
	_check("ledger is tall floor furniture", body.size.y >= 360.0 and body.size.x >= 180.0 and body.end.y > 780.0, str(body))
	_check("ledger inside the room", SCREEN.encloses(body), str(body))
	for id in ["Nib", "Fire", "LeftDoor", "SideDoor", "SignStudy", "SignHall", "Radio", "Map", "PortraitSmall", "GearRack"]:
		var spot = room.spots.get(id, null)
		_check("room has %s" % id, spot is Control)
		if spot is Control:
			_check("ledger clear of %s" % id, not body.intersects(_rect(spot)), "%s vs %s" % [body, _rect(spot)])
	var radio = room.spots.get("Radio", null)
	if radio is Control:
		var hit: Control = (radio as Control).get_node_or_null("Hit") as Control
		_check("radio still in reach", (radio as Control).visible and SCREEN.encloses(_rect(radio)) and hit != null
			and hit.mouse_filter == Control.MOUSE_FILTER_STOP
			and not body.intersects(Rect2((radio as Control).position + hit.position, hit.size)), str(_rect(radio)))
		for id in ["Nib", "SideDoor", "LeftDoor", "Fire"]:
			var other = room.spots.get(id, null)
			if other is Control:
				_check("radio clear of %s" % id, not _rect(radio).intersects(_rect(other)))
	var fab = main.get("playtest_fab")
	_check("feedback button exists", fab is Control)
	if fab is Control:
		_check("ledger clear of feedback button", not body.intersects((fab as Control).get_global_rect()),
			str((fab as Control).get_global_rect()))
	## What the page says comes from the Will itself.
	var f: Dictionary = ledger.facts()
	_check("ledger reads the real Will", int(f.get("points", -1)) == 14 and int(f.get("total", 0)) > 0, str(f))
	var rows: Array = ledger.row_texts()
	_check("ledger shows three lines", rows.size() == 3 and str(rows[0]) != "" and str(rows[1]) != "" and str(rows[2]) != "", str(rows))
	var row2 := str(rows[2])
	var next_reward := str(f.get("next_reward", "")).strip_edges()
	var collection_ok: bool = (next_reward != "" and row2.contains(next_reward)) 		or (row2.contains(str(int(f.get("shown", 0)))) and row2.contains(str(int(f.get("total", 0))))) 		or row2.to_lower().begins_with("next:")
	_check("ledger shows collection count", collection_ok, row2)
	_check("ledger shows next seal", str(rows[1]) != "" and (int(f.get("left", -1)) < 0 or str(rows[1]).contains(str(int(f.get("left", 0))))), str(rows[1]))
	_check("ledger titled Grandpa's Will", str(ledger.title_text()).to_lower().contains("will"), ledger.title_text())
	for t in rows + [ledger.title_text(), ledger.tag_text()]:
		_check("no ATK in ledger words", not str(t).contains("ATK"), str(t))
	_check("ledger is a hotspot", room.spots.get("WillLedger", null) == ledger)
	ledger._on_enter()
	await _frames(2)
	_check("ledger shows hover", ledger.is_hovering())
	ledger._on_exit()
	cabin.hide_hover_tag()
	await _frames(2)
	_check("ledger hover ends", not ledger.is_hovering())


func _case_ledger_news() -> void:
	var ledger = cabin._rooms["main"].will_ledger
	if ledger == null:
		return
	_set_will(14, 1)
	cabin.will_ledger_seen = 14
	cabin._ledger_news = false
	await _reset("main")
	await _poll(ledger)
	_check("no glow with nothing new", not ledger.news_on())
	_check("quiet line with nothing new", not str(ledger.row_texts()[0]).contains("+"), str(ledger.row_texts()[0]))
	## Home from an outing with more points.
	_set_will(22, 1)
	await _poll(ledger)
	_check("glow on with new progress", ledger.news_on())
	_check("tag reads New progress", str(ledger.tag_text()).to_lower().contains("new"), ledger.tag_text())
	_check("line names the gain", str(ledger.row_texts()[0]).contains("8"), str(ledger.row_texts()[0]))
	_check("glow breathes", ledger.news_moves())
	cabin.reduce_motion = true
	await _frames(2)
	_check("reduce motion: glow stays on", ledger.news_on())
	_check("reduce motion: glow holds still", not ledger.news_moves())
	cabin.reduce_motion = false
	## Left alone it goes quiet by itself.
	cabin._ledger_news_left = 0.2
	await _poll(ledger)
	await _poll(ledger)
	_check("glow ends after a while", not ledger.news_on() and int(cabin.will_ledger_seen) == 22, "seen %s" % cabin.will_ledger_seen)
	await _poll(ledger)
	_check("glow stays off after", not ledger.news_on())
	## A brand new save has nothing to compare with: no glow.
	cabin.will_ledger_seen = -1
	await _poll(ledger)
	_check("no glow on first ever look", not ledger.news_on() and int(cabin.will_ledger_seen) == 22)


func _case_ledger_opens_will() -> void:
	var ledger = cabin._rooms["main"].will_ledger
	if ledger == null:
		return
	await _reset("main")
	_set_will(30, 1)
	await _poll(ledger)
	_check("glow on again for the next outing", ledger.news_on())
	_clear_fired()
	_click(ledger, "_on_gui")
	await _frames(4)
	_check("click opens the Will", cabin._will != null and (cabin._will as CanvasItem).visible)
	_check("Will opens with the page turn", _fired("cabin.page_flip"))
	_check("opening the Will ends the glow", not ledger.news_on() and int(cabin.will_ledger_seen) == 30)
	cabin._close_top_overlay()
	await _secs(0.5)
	_check("Will closes again", cabin._will == null or not (cabin._will as CanvasItem).visible)
	await _poll(ledger)
	_check("glow stays off after reading", not ledger.news_on())


func _case_corner_scroll() -> void:
	await _reset("main")
	await _secs(1.2)
	var strip = main.get("will_strip")
	_check("corner scroll put away in the front room", strip == null or str(strip.dock()) == "off",
		"dock '%s'" % (strip.dock() if strip != null else ""))
	_check("ledger is the Will's home there", cabin.will_ledger_showing())
	await _reset("study")
	await _secs(1.2)
	strip = main.get("will_strip")
	_check("ledger not claimed outside the front room", not cabin.will_ledger_showing())
	_check("corner scroll still works in other rooms", strip != null and str(strip.dock()) == "cabin",
		"dock '%s'" % (strip.dock() if strip != null else "none"))
	await _reset("main")
	await _secs(1.2)
	strip = main.get("will_strip")
	_check("corner scroll leaves again in the front room", strip == null or str(strip.dock()) == "off")


func _case_will_hall() -> void:
	cabin.nib_in_hall = true
	NibHost.apply_visibility(cabin)
	cabin._refresh_rooms()
	await _reset("hall")
	await _secs(0.4)
	var board = cabin._trophy_board
	_check("will hall has its board", board != null)
	if board == null:
		return
	var face = null
	for i in 8:
		var f = board.face_node_at(i)
		if f != null and bool(f.face.get("by_rank", false)):
			board.slide_to(i, true)
			face = f
			break
	_check("board has a collection face", face != null)
	if face == null:
		return
	await _secs(0.4)
	var plate: Rect2 = face.count_plate_rect()
	_check("counter has a backing plate", face.get("_count_plate") != null and plate.size.x >= 150.0 and plate.size.y >= 56.0, str(plate))
	var home: Label = face.find_child("CountHome", true, false) as Label
	var all: Label = face.find_child("CountTotal", true, false) as Label
	_check("counter numbers exist", home != null and all != null)
	if home != null and all != null:
		_check("counter is large type", home.get_theme_font_size("font_size") >= 40 and all.get_theme_font_size("font_size") >= 40,
			"%d / %d" % [home.get_theme_font_size("font_size"), all.get_theme_font_size("font_size")])
		_check("counter shows real numbers", home.text.is_valid_int() and all.text.is_valid_int() and int(all.text) > 0, "%s / %s" % [home.text, all.text])
		_check("counter reads bright on dark", home.get_theme_color("font_color").get_luminance() > 0.6)
	var rims := 0
	var dark := 0
	for id in face._slots:
		var slot = face._slots[id]
		if slot.silhouette_rim_on():
			dark += 1
			var rim = slot.get("_rim")
			if rim != null and (rim as CanvasItem).visible and (rim as TextureRect).texture != null and (rim as CanvasItem).material != null:
				rims += 1
	_check("locked shapes on the board", dark > 0, str(dark))
	_check("every locked shape has a pale edge", rims == dark, "%d of %d" % [rims, dark])
	## Nib stands beside the board, never over it or its lower rail.
	var hall = cabin._rooms["hall"]
	var nib = hall.spots.get("Nib", null)
	_check("hall has Nib", nib is Control)
	if nib is Control:
		var nr: Rect2 = _rect(nib)
		_check("Nib at the resting spot", nr.position.x == NibHost.IDLE_PX.x, str(nr))
		_check("Nib fully on screen", SCREEN.encloses(nr), str(nr))
		for child_name in ["BoardDais", "TrophyBoard"]:
			var c: Control = hall.get_node_or_null(child_name) as Control
			_check("hall has %s" % child_name, c != null)
			if c != null:
				_check("Nib clear of %s" % child_name, not nr.intersects(_rect(c)), "%s vs %s" % [nr, _rect(c)])
		for i in 5:
			var dot: Control = board.get_node_or_null("Dot%d" % i) as Control
			if dot != null:
				_check("Nib clear of page dot %d" % i, not nr.intersects(Rect2(board.position + dot.position, dot.size)))


func _case_workshop_entry() -> void:
	await _reset("workshop")
	var ws = cabin._rooms["workshop"]
	var sign: Control = ws.get("dw_sign") as Control
	var frame: Control = ws.get("dw_frame") as Control
	var door = ws.spots.get("CodesignerDoor", null)
	_check("workshop has the door", door is Control)
	_check("door has a lit frame", frame != null and frame.visible)
	_check("door has a hanging sign", sign != null and sign.visible)
	if sign == null or not (door is Control):
		return
	_check("sign reads Designed with Friends", ws.designed_with_sign_text() == "Designed with Friends", ws.designed_with_sign_text())
	var words: Label = sign.get_node_or_null("Words") as Label
	_check("sign type is readable", words != null and words.get_theme_font_size("font_size") >= 18 and sign.size.x >= 200.0)
	var sr: Rect2 = _rect(sign)
	_check("sign on screen", SCREEN.encloses(sr), str(sr))
	_check("sign sits over the door", sr.end.y <= (door as Control).position.y + 8.0
		and absf(sr.get_center().x - _rect(door).get_center().x) < 12.0, "%s vs %s" % [sr, _rect(door)])
	for id in ws.spots:
		var s = ws.spots[id]
		if s is Control and s != door and (s as Control).visible and (s as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			_check("sign clear of %s" % id, not sr.intersects(_rect(s)), "%s vs %s" % [sr, _rect(s)])


func _case_walk_in_and_out() -> void:
	await _reset("workshop")
	var hall = cabin._codesigner
	_check("hall exists", hall != null)
	if hall == null:
		return
	_clear_fired()
	var t0: int = Time.get_ticks_msec()
	cabin._on_hotspot("CodesignerDoor", "workshop")
	await process_frame
	_check("walk-in starts", cabin._dw_walking())
	_check("not a hard cut: hall not up on the first frame", not hall.visible)
	_check("nothing else can be clicked meanwhile", cabin._busy())
	var zoom := 1.0
	var veil_a := 0.0
	var hall_scale := 1.0
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 4000:
		zoom = maxf(zoom, (cabin._rooms_clip.scale as Vector2).x)
		if cabin._dw_veil != null:
			veil_a = maxf(veil_a, cabin._dw_veil.modulate.a)
		if hall.visible:
			hall_scale = maxf(hall_scale, (hall.scale as Vector2).x)
		await process_frame
	var took: float = float(Time.get_ticks_msec() - t0) / 1000.0
	_check("walk-in takes a moment", took >= 0.6 and took < 2.5, "%.2fs" % took)
	## Few frames are drawn without a window, so the peaks are sampled loosely.
	_check("view steps toward the door", zoom > 1.08, "%.2f" % zoom)
	_check("doorway dark passes over the swap", veil_a > 0.2, "%.2f" % veil_a)
	_check("hall settles from its doorway", hall_scale > 1.02, "%.3f" % hall_scale)
	_check("hall is open", hall.visible and hall.is_open() and str(cabin._overlay_name) == "codesigner",
		"visible %s open %s overlay '%s'" % [hall.visible, hall.is_open(), cabin._overlay_name])
	_check("view back to rest", (cabin._rooms_clip.scale as Vector2) == Vector2.ONE and (hall.scale as Vector2) == Vector2.ONE)
	_check("doorway dark gone", cabin._dw_veil == null or not cabin._dw_veil.visible)
	_check("slice 1 entry sound plays", _fired("cabin.designed_with_enter"))
	_check("door creaks open", _fired("cabin.door_creak"))
	## A second click while walking does nothing odd.
	cabin._open_designed_with()
	await _frames(2)
	_check("hall still open after a repeat", hall.visible and not cabin._dw_walking())

	## Out through the doorway on the hall's left wall.
	var back: Control = hall.return_door()
	_check("hall has a doorway back", back != null and back.visible and back.mouse_filter == Control.MOUSE_FILTER_STOP)
	if back == null:
		return
	var dr: Rect2 = hall.return_door_rect()
	_check("doorway is on the left wall", dr.end.x < W * 0.2 and dr.size.y >= 240.0 and SCREEN.encloses(dr), str(dr))
	back.mouse_entered.emit()
	await _frames(2)
	_check("doorway says where it leads", str(hall.door_hint()).contains("Workshop"), hall.door_hint())
	back.mouse_exited.emit()
	t0 = Time.get_ticks_msec()
	_click(back)
	await process_frame
	_check("walk-out starts", cabin._dw_walking())
	_check("not a hard cut: hall still up on the first frame", hall.visible)
	zoom = 1.0
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 4000:
		zoom = maxf(zoom, (cabin._rooms_clip.scale as Vector2).x)
		await process_frame
	took = float(Time.get_ticks_msec() - t0) / 1000.0
	_check("walk-out takes a moment", took >= 0.4 and took < 2.5, "%.2fs" % took)
	_check("view steps back from the door", zoom > 1.08, "%.2f" % zoom)
	_check("hall closed", not hall.visible and str(cabin._overlay_name) == "")
	_check("back in the workshop", str(cabin._current_room) == "workshop" and (cabin._rooms_clip.scale as Vector2) == Vector2.ONE)
	await _secs(0.4)
	_check("cabin is free again", not cabin._busy())


func _case_hall_furnished() -> void:
	await _reset("workshop")
	var hall = cabin._codesigner
	if hall == null:
		return
	hall.open_room(cabin.catalog, cabin.art)
	cabin._overlay_name = "codesigner"
	await _frames(4)
	var rug: Rect2 = hall.rug_rect()
	var bench: Rect2 = hall.bench_rect()
	var door: Rect2 = hall.return_door_rect()
	_check("hall has a rug", hall.get_node_or_null("Rug") != null and rug.size.x >= 400.0, str(rug))
	_check("hall has a bench", hall.get_node_or_null("Bench") != null and bench.size.x >= 200.0, str(bench))
	_check("rug and bench on screen", SCREEN.encloses(rug) and SCREEN.encloses(bench))
	_check("rug, bench and doorway do not collide", not rug.intersects(bench) and not rug.intersects(door) and not bench.intersects(door))
	_check("hall light is warm", hall.warmth() > 0.2 and hall.get_node_or_null("WarmWash") != null, "%.2f" % hall.warmth())
	var halos := 0
	for c in hall.get_children():
		if str(c.name).begins_with("Torch_") and c.get_node_or_null("Halo") != null:
			halos += 1
	_check("candles throw a warm halo", halos >= 4, str(halos))
	var full := 0
	var empty := 0
	var big_ok := 0
	var quiet_ok := 0
	var names: Array = []
	for e in hall.shelf_entries():
		var d = e.get("slot_node")
		if d == null or not is_instance_valid(d):
			continue
		var plaque: Control = d.get_node_or_null("Plaque") as Control
		var lab: Label = d.find_child("PlaqueName", true, false) as Label
		if plaque == null or lab == null:
			continue
		var pr: Rect2 = Rect2((d as Control).position + plaque.position, plaque.size)
		if not bool(d.get_meta("empty", false)):
			full += 1
			names.append(lab.text)
			if (d as CanvasItem).modulate.a >= 0.99 and plaque.size.x >= 140.0 and plaque.size.y >= 44.0 and lab.get_theme_font_size("font_size") >= 20 \
					and lab.text.begins_with("by ") and not pr.intersects(door):
				big_ok += 1
		else:
			empty += 1
			if (d as CanvasItem).modulate.a <= 0.6 and plaque.size.y <= 32.0 and lab.get_theme_font_size("font_size") <= 13 \
					and not pr.intersects(door):
				quiet_ok += 1
	_check("hall shows a creator", full >= 1, str(full))
	_check("creator plaques are large and readable", big_ok == full, "%d of %d %s" % [big_ok, full, names])
	_check("Logan is credited", names.has("by Logan"), str(names))
	_check("empty plinths are there", empty >= 1, str(empty))
	_check("empty plinths are quiet", quiet_ok == empty, "%d of %d" % [quiet_ok, empty])
	_check("back button names the Workshop", hall.back_button() != null and str(hall.back_button().text).contains("Workshop"),
		hall.back_button().text if hall.back_button() != null else "")
	hall.close()
	cabin._overlay_name = ""
	await _frames(2)


func _open_hall_and_wait() -> void:
	cabin._on_hotspot("CodesignerDoor", "workshop")
	var t0: int = Time.get_ticks_msec()
	await process_frame
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 4000:
		await process_frame


func _wait_walk() -> void:
	var t0: int = Time.get_ticks_msec()
	await process_frame
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 4000:
		await process_frame


func _case_other_ways_out() -> void:
	var hall = cabin._codesigner
	if hall == null:
		return
	## The back button walks out too.
	await _reset("workshop")
	await _open_hall_and_wait()
	_check("hall open for the back button", hall.visible)
	hall.back_button().pressed.emit()
	await process_frame
	_check("back button walks out", cabin._dw_walking())
	await _wait_walk()
	_check("back button closes the hall", not hall.visible and str(cabin._overlay_name) == "")
	## Esc.
	await _reset("workshop")
	await _open_hall_and_wait()
	_check("Esc is handled", cabin._close_top_overlay() == true)
	await _wait_walk()
	_check("Esc closes the hall", not hall.visible and str(cabin._overlay_name) == "")
	## Esc half way through the walk-in: straight back, nothing stuck.
	await _reset("workshop")
	cabin._on_hotspot("CodesignerDoor", "workshop")
	await _secs(0.3)
	_check("still walking in", cabin._dw_walking())
	cabin._close_top_overlay()
	await _frames(3)
	_check("Esc mid-walk leaves nothing stuck", not cabin._dw_walking() and not hall.visible
		and (cabin._rooms_clip.scale as Vector2) == Vector2.ONE and str(cabin._overlay_name) == ""
		and (cabin._dw_veil == null or not cabin._dw_veil.visible))
	await _secs(0.8)
	_check("hall did not pop up afterwards", not hall.visible and not cabin._busy())
	## Leaving the cabin mid-walk.
	await _reset("workshop")
	cabin._on_hotspot("CodesignerDoor", "workshop")
	await _secs(0.3)
	await _reset("main")
	await _secs(0.8)
	_check("changing room mid-walk leaves nothing stuck", not cabin._dw_walking() and not hall.visible
		and (cabin._rooms_clip.scale as Vector2) == Vector2.ONE and str(cabin._current_room) == "main")
	## Navigation still works after all that (slice 1 pan).
	cabin._on_hotspot("LeftDoor", "main")
	await _secs(1.6)
	_check("rooms still pan afterwards", str(cabin._current_room) == "study" and not cabin._busy(), str(cabin._current_room))


func _case_reduce_motion_walk() -> void:
	var hall = cabin._codesigner
	if hall == null:
		return
	cabin.reduce_motion = true
	await _reset("workshop")
	_clear_fired()
	var t0: int = Time.get_ticks_msec()
	cabin._on_hotspot("CodesignerDoor", "workshop")
	var zoom := 1.0
	await process_frame
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 4000:
		zoom = maxf(zoom, (cabin._rooms_clip.scale as Vector2).x)
		zoom = maxf(zoom, (hall.scale as Vector2).x)
		await process_frame
	var took: float = float(Time.get_ticks_msec() - t0) / 1000.0
	_check("reduce motion: hall opens", hall.visible and str(cabin._overlay_name) == "codesigner")
	_check("reduce motion: no zoom", zoom <= 1.001, "%.3f" % zoom)
	_check("reduce motion: a short fade", took < 0.7, "%.2fs" % took)
	_check("reduce motion: entry sound still plays", _fired("cabin.designed_with_enter"))
	hall.request_leave()
	zoom = 1.0
	await process_frame
	while cabin._dw_walking() and Time.get_ticks_msec() - t0 < 6000:
		zoom = maxf(zoom, (cabin._rooms_clip.scale as Vector2).x)
		await process_frame
	_check("reduce motion: hall closes", not hall.visible and str(cabin._overlay_name) == "")
	_check("reduce motion: no zoom on the way out", zoom <= 1.001, "%.3f" % zoom)
	cabin.reduce_motion = false


## Title > Credits > Designed with Friends has no cabin behind it: same room, plain Back.
func _case_title_hall() -> void:
	var script: GDScript = load("res://scripts/cabin/room_codesigner.gd")
	var hall = script.new()
	hall.setup(null, cabin.catalog, cabin.art)
	root.add_child(hall)
	hall.open_room()
	await _frames(3)
	_check("title hall opens", hall.visible and hall.is_open())
	_check("title hall says Back, not Workshop", hall.back_label() == "Back" and str(hall.back_button().text).contains("Back"), hall.back_label())
	_check("title hall has the doorway too", hall.return_door() != null and hall.return_door().visible)
	_click(hall.return_door())
	await _frames(3)
	_check("title hall doorway goes back", not hall.visible)
	hall.open_room()
	await _frames(2)
	hall.back_button().pressed.emit()
	await _frames(3)
	_check("title hall back button goes back", not hall.visible)
	hall.queue_free()
	await _frames(2)
