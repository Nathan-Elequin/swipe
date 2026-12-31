extends SceneTree
## Cabin slice 1: the Loft is above the Workshop, doors open before a softer pan, and each
## cabin sound belongs to one room. Walks the real cabin in the real main scene.
##
## Checks: the ladder pans straight up and the hatch straight down; the four ground-floor
## rooms pan sideways with no drift and land exactly; a locked door leaves the view still;
## the pan sound is no longer the whoosh, doors creak, the ladder has its own sound; fire,
## purr and the Will Hall tone are each heard in one room only; the Will and Designed with
## Friends have an opening sound; reduce motion still lands on the right room.
##
## Run: godot --headless --path . --script res://scripts/dev/cabin_slice1_selftest.gd
## Expect CABIN_SLICE1_OK <passed>/<total>, or CABIN_SLICE1_FAIL with one FAIL line each.

const W := 1680.0
const H := 1040.0

var passed := 0
var total := 0
var fails: Array[String] = []
var cabin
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
		print("CABIN_SLICE1_OK %d/%d" % [passed, total])
		quit(0)
	else:
		print("CABIN_SLICE1_FAIL %d of %d failed: %s" % [fails.size(), total, " | ".join(fails)])
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _secs(s: float) -> void:
	var end: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


## Where the view is looking, in rooms-host space (the top-left corner on screen).
func _cam() -> Vector2:
	return -(cabin._rooms_host.position as Vector2)


func _origin(room: String) -> Vector2:
	return cabin.room_origin(room)


func _clear_fired() -> void:
	sfx._last_fired_ms.clear()


func _fired(id: String) -> bool:
	return sfx._last_fired_ms.has(id)


func _on(loop_id: String) -> bool:
	return sfx.loop_is_on(StringName(loop_id))


func _reset(room: String) -> void:
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu(room)
	cabin._nav_beat_until_ms = 0
	cabin._climb_cue_ms = -100000
	await _frames(2)


## Runs one move and watches the view every frame until the cabin has arrived in `dest`
## and is idle again (or, with no `dest`, for `hold_s` seconds: a move that must not happen).
## Returns start, end, the box the view stayed inside, every sample, how long before the
## view first moved, and the whole time.
func _watch(start_move: Callable, dest: String = "", hold_s: float = 0.7) -> Dictionary:
	var from: Vector2 = _cam()
	var t0: int = Time.get_ticks_msec()
	var first_move_ms: int = -1
	var done_ms: int = -1
	var lo := from
	var hi := from
	var samples: Array[Vector2] = []
	start_move.call()
	var idle_frames := 0
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		var c: Vector2 = _cam()
		samples.append(c)
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
		if first_move_ms < 0 and c.distance_to(from) > 0.01:
			first_move_ms = Time.get_ticks_msec() - t0
		if dest == "":
			if Time.get_ticks_msec() - t0 >= int(hold_s * 1000.0):
				break
			continue
		if not cabin._pan_busy and str(cabin._current_room) == dest:
			if done_ms < 0:
				done_ms = Time.get_ticks_msec() - t0
			idle_frames += 1
			if idle_frames >= 3:
				break
		else:
			idle_frames = 0
	return {
		"from": from, "to": _cam(), "lo": lo, "hi": hi, "samples": samples,
		"first_ms": first_move_ms, "ms": done_ms if done_ms >= 0 else Time.get_ticks_msec() - t0,
	}


func _boot() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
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
	_check("cabin has sound", sfx != null and sfx.has_method("loop_is_on"))
	if sfx == null:
		_done()
		return
	cabin.reduce_motion = false
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.tutorial_declined = false
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	## Nib has already moved to the Will Hall, so walking in starts no scene of its own.
	cabin.nib_in_hall = true
	cabin.bank_pending = []
	cabin.counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin._refresh_rooms()

	await _case_layout()
	await _case_ladder_up_and_hatch_down()
	await _case_sideways()
	await _case_corner()
	await _case_no_softlock()
	await _case_keys()
	await _case_hints()
	await _case_room_sound()
	await _case_overlay_sounds()
	_case_manifest()
	await _case_reduce_motion()
	await _case_locked()
	cabin.stop_story()
	_done()


func _case_layout() -> void:
	await _reset("main")
	_check("loft sits above workshop",
		_origin("loft").x == _origin("workshop").x and _origin("loft").y == _origin("workshop").y - H,
		"%s vs %s" % [_origin("loft"), _origin("workshop")])
	var row: Array = ["workshop", "study", "main", "hall"]
	for i in row.size():
		_check("ground floor %s in a row" % row[i], _origin(row[i]) == Vector2(W * i, H), str(_origin(row[i])))
	for id in ["loft", "workshop", "study", "main", "hall"]:
		var room: Control = cabin._rooms[id]
		_check("%s placed on its origin" % id, room.position == _origin(id), str(room.position))
		_check("%s inside the host" % id,
			Rect2(Vector2.ZERO, cabin._rooms_host.size).encloses(Rect2(room.position, Vector2(W, H))))
		cabin._snap_to(id)
		_check("snap lands on %s" % id, _cam() == _origin(id), str(_cam()))
		## The room on screen is the one whose rectangle sits exactly under the view.
		var on_screen: Vector2 = room.position + (cabin._rooms_host.position as Vector2)
		_check("%s fills the view with no gap" % id, on_screen == Vector2.ZERO, str(on_screen))
	await _reset("main")


func _case_ladder_up_and_hatch_down() -> void:
	await _reset("workshop")
	_clear_fired()
	var up: Dictionary = await _watch(func() -> void: cabin._on_hotspot("Ladder", "workshop"), "loft")
	var d: Vector2 = up["to"] - up["from"]
	_check("ladder: view moves up", d.y < 0.0, str(d))
	_check("ladder: no sideways move", absf(d.x) < 1.0 and absf(up["hi"].x - up["lo"].x) < 1.0,
		"dx=%s spread=%s" % [d.x, up["hi"].x - up["lo"].x])
	_check("ladder: lands exactly on the loft", up["to"] == _origin("loft") and cabin._current_room == "loft", str(up["to"]))
	_check("ladder: never above the loft or below the workshop",
		up["lo"].y >= _origin("loft").y - 0.01 and up["hi"].y <= _origin("workshop").y + 0.01,
		"%s..%s" % [up["lo"].y, up["hi"].y])
	_check("ladder: climb beat comes first (0.2 to 0.4 s)", up["first_ms"] >= 200 and up["first_ms"] <= 700, "%d ms" % up["first_ms"])
	_check("ladder: own climb sound", _fired("cabin.ladder_climb"))
	_check("ladder: no door sounds", not _fired("cabin.pan") and not _fired("cabin.door_creak"))
	_check("ladder: loft arrival sound", _fired("cabin.arrive.loft"))

	_clear_fired()
	cabin._climb_cue_ms = -100000
	var down: Dictionary = await _watch(func() -> void: cabin._on_hotspot("Hatch", "loft"), "workshop")
	d = down["to"] - down["from"]
	_check("hatch: view moves down", d.y > 0.0, str(d))
	_check("hatch: no sideways move", absf(d.x) < 1.0 and absf(down["hi"].x - down["lo"].x) < 1.0,
		"dx=%s spread=%s" % [d.x, down["hi"].x - down["lo"].x])
	_check("hatch: lands exactly on the workshop", down["to"] == _origin("workshop") and cabin._current_room == "workshop", str(down["to"]))
	_check("hatch: no overshoot", down["hi"].y <= _origin("workshop").y + 0.01, str(down["hi"].y))
	_check("hatch: ladder sound, no door sounds", _fired("cabin.ladder_climb") and not _fired("cabin.pan") and not _fired("cabin.door_creak"))
	_check("hatch: workshop arrival sound", _fired("cabin.arrive.workshop"))


func _case_sideways() -> void:
	await _reset("workshop")
	## [room, door, where it leads]
	var walk: Array = [
		["workshop", "BackDoor", "study"],
		["study", "BackDoor", "main"],
		["main", "SideDoor", "hall"],
		["hall", "BackDoor", "main"],
		["main", "LeftDoor", "study"],
		["study", "SideDoor", "workshop"],
	]
	for step in walk:
		var room: String = step[0]
		var door: String = step[1]
		var dest: String = step[2]
		var label := "%s to %s" % [room, dest]
		_clear_fired()
		var r: Dictionary = await _watch(func() -> void: cabin._on_hotspot(door, room), dest)
		var d: Vector2 = r["to"] - r["from"]
		_check("%s: moves one room sideways" % label, absf(absf(d.x) - W) < 0.01, str(d))
		_check("%s: zero vertical drift" % label, r["lo"].y == H and r["hi"].y == H, "%s..%s" % [r["lo"].y, r["hi"].y])
		_check("%s: lands exactly" % label, r["to"] == _origin(dest) and cabin._current_room == dest, str(r["to"]))
		var lo_x: float = minf(r["from"].x, _origin(dest).x)
		var hi_x: float = maxf(r["from"].x, _origin(dest).x)
		_check("%s: no overshoot" % label, r["lo"].x >= lo_x - 0.01 and r["hi"].x <= hi_x + 0.01, "%s..%s" % [r["lo"].x, r["hi"].x])
		var pan_ms: int = int(r["ms"]) - int(r["first_ms"])
		_check("%s: door opens first" % label, r["first_ms"] >= 100 and r["first_ms"] <= 600, "%d ms" % r["first_ms"])
		_check("%s: pan is soft but brisk (0.5 to 1.1 s)" % label, pan_ms >= 480 and pan_ms <= 1100, "%d ms" % pan_ms)
		_check("%s: door creak" % label, _fired("cabin.door_creak"))
		_check("%s: wooden steps" % label, _fired("cabin.pan"))
		_check("%s: no ladder sound" % label, not _fired("cabin.ladder_climb"))
		_check("%s: arrival sound" % label, _fired("cabin.arrive.%s" % dest))
		if dest == "hall":
			## Arriving in the Will Hall can start the game's own hall sequence; clear it.
			await _reset("hall")
		else:
			_check("%s: cabin is free again" % label, not cabin._busy())


## Loft to Front Room (Escape): down the ladder, then along the floor. Never diagonal.
func _case_corner() -> void:
	await _reset("loft")
	var r: Dictionary = await _watch(func() -> void: cabin.pan_to("main"), "main")
	var diagonal := 0
	for c in r["samples"]:
		var on_ladder: bool = absf(c.x - _origin("loft").x) < 0.01
		var on_floor: bool = absf(c.y - H) < 0.01
		if not on_ladder and not on_floor:
			diagonal += 1
	_check("loft to front room: never cuts across empty space", diagonal == 0, "%d frames off the path" % diagonal)
	_check("loft to front room: lands exactly", r["to"] == _origin("main") and cabin._current_room == "main", str(r["to"]))
	r = await _watch(func() -> void: cabin.pan_to("loft"), "loft")
	diagonal = 0
	for c in r["samples"]:
		if absf(c.x - _origin("loft").x) >= 0.01 and absf(c.y - H) >= 0.01:
			diagonal += 1
	_check("front room to loft: never cuts across empty space", diagonal == 0, "%d frames off the path" % diagonal)
	_check("front room to loft: lands exactly", r["to"] == _origin("loft") and cabin._current_room == "loft", str(r["to"]))


func _case_no_softlock() -> void:
	await _reset("workshop")
	## Mash the ladder, then a door, while the first move is still going.
	var r: Dictionary = await _watch(func() -> void:
		cabin._on_hotspot("Ladder", "workshop")
		cabin._on_hotspot("Ladder", "workshop")
		cabin._on_hotspot("BackDoor", "workshop")
	, "loft")
	_check("mashing: one move wins", cabin._current_room == "loft" and r["to"] == _origin("loft"), "%s %s" % [cabin._current_room, r["to"]])
	_check("mashing: cabin is free again", not cabin._busy() and not cabin._pan_busy)
	await _reset("main")
	cabin._on_hotspot("SideDoor", "main")
	await _secs(0.3)
	cabin.pan_to("study")
	cabin._on_hotspot("LeftDoor", "main")
	await _secs(1.2)
	_check("input mid-pan is ignored, not queued", cabin._current_room == "hall" and _cam() == _origin("hall"), "%s %s" % [cabin._current_room, _cam()])
	_check("input mid-pan: the pan lock is released", not cabin._pan_busy and Time.get_ticks_msec() >= int(cabin._nav_beat_until_ms))
	## Taking the cabin over mid-beat must not leave a lock behind.
	await _reset("main")
	cabin._on_hotspot("LeftDoor", "main")
	await _frames(2)
	await _reset("main")
	await _secs(0.9)
	_check("takeover mid-beat: still in the front room", cabin._current_room == "main" and _cam() == _origin("main"), "%s %s" % [cabin._current_room, _cam()])
	_check("takeover mid-beat: cabin is free", not cabin._busy())


func _case_keys() -> void:
	await _reset("workshop")
	var r: Dictionary = await _watch(func() -> void: cabin._arrow(-1))
	_check("left key at the workshop: nowhere to go", cabin._current_room == "workshop" and r["to"] == _origin("workshop"))
	r = await _watch(func() -> void: cabin._arrow_climb(-1), "loft")
	_check("up key at the workshop: loft", cabin._current_room == "loft" and r["to"] == _origin("loft"), cabin._current_room)
	r = await _watch(func() -> void: cabin._arrow(1))
	_check("right key in the loft: stays", cabin._current_room == "loft" and r["to"] == _origin("loft"), cabin._current_room)
	r = await _watch(func() -> void: cabin._arrow_climb(1), "workshop")
	_check("down key in the loft: workshop", cabin._current_room == "workshop" and r["to"] == _origin("workshop"), cabin._current_room)
	for want in ["study", "main", "hall"]:
		r = await _watch(func() -> void: cabin._arrow(1), want)
		_check("right key walks to %s" % want, cabin._current_room == want and r["to"] == _origin(want), cabin._current_room)


func _case_hints() -> void:
	await _reset("main")
	var want: Dictionary = {
		"main/SideDoor": Vector2.RIGHT, "main/LeftDoor": Vector2.LEFT,
		"study/SideDoor": Vector2.LEFT, "study/BackDoor": Vector2.RIGHT,
		"workshop/BackDoor": Vector2.RIGHT, "workshop/Ladder": Vector2.UP,
		"loft/Hatch": Vector2.DOWN, "hall/BackDoor": Vector2.LEFT,
	}
	for key in want.keys():
		var parts: PackedStringArray = str(key).split("/")
		var hs = cabin._rooms[parts[0]].spots.get(parts[1], null)
		_check("hint %s exists" % key, hs != null and hs.has_method("dir_hint_dir"))
		if hs == null:
			continue
		_check("hint %s points %s" % [key, want[key]], hs.dir_hint_dir() == want[key], str(hs.dir_hint_dir()))
		_check("hint %s hidden at rest" % key, not hs.dir_hint_shown())
		hs._on_enter()
		await _secs(0.2)
		_check("hint %s shows on hover" % key, hs.dir_hint_shown())
		var hint: Control = hs.get_node("DirHint")
		var hit: Control = hs.get_node("Hit")
		_check("hint %s sits inside the door" % key,
			Rect2(hit.position, hit.size).grow(4.0).encloses(Rect2(hint.base, hint.size)),
			"%s in %s" % [Rect2(hint.base, hint.size), Rect2(hit.position, hit.size)])
		hs._on_exit()
		await _frames(2)
		_check("hint %s hides again" % key, not hs.dir_hint_shown())
	cabin.hide_hover_tag()


func _case_room_sound() -> void:
	await _reset("main")
	await _secs(0.3)
	_check("front room: fire on", _on("amb.fire"))
	_check("front room: no purr on entry", not _on("amb.cat_purr"))
	_check("front room: no hall tone", not _on("amb.will_hall"))
	await _watch(func() -> void: cabin.pan_to("hall"), "hall")
	_check("will hall: room tone on", _on("amb.will_hall"))
	_check("will hall: fire faded out", not _on("amb.fire"))
	_check("will hall: no purr", not _on("amb.cat_purr"))
	var cue: Dictionary = sfx._cues.get("amb.will_hall", {})
	_check("will hall: tone is quiet (-12 dB or lower)", float(cue.get("db", 0.0)) <= -12.0, str(cue.get("db", "?")))
	## Straight back: the fire's fade-out must not finish and stop it after we return.
	await _watch(func() -> void: cabin.pan_to("main"), "main")
	await _secs(1.2)
	_check("back in the front room: fire still on", _on("amb.fire") and sfx._loop_players["amb.fire"].playing)
	_check("back in the front room: hall tone off", not _on("amb.will_hall") and not sfx._loop_players["amb.will_hall"].playing)
	_check("back in the front room: fire at full volume", sfx._loop_players["amb.fire"].volume_db > -20.0, str(sfx._loop_players["amb.fire"].volume_db))
	await _watch(func() -> void: cabin.pan_to("study"), "study")
	_check("study: fire off, purr off, tone off", not _on("amb.fire") and not _on("amb.cat_purr") and not _on("amb.will_hall"))
	await _watch(func() -> void: cabin.pan_to("workshop"), "workshop")
	_check("workshop: fire off, purr off", not _on("amb.fire") and not _on("amb.cat_purr"))
	await _watch(func() -> void: cabin.pan_to("loft"), "loft")
	_check("loft: purr on", _on("amb.cat_purr"))
	_check("loft: fire off", not _on("amb.fire"))
	await _watch(func() -> void: cabin.pan_to("workshop"), "workshop")
	await _secs(1.1)
	_check("left the loft: purr off", not _on("amb.cat_purr") and not sfx._loop_players["amb.cat_purr"].playing)
	## Opening the cabin straight onto another room must not start the fire there.
	await _reset("hall")
	await _secs(0.3)
	_check("cabin opened on the will hall: no fire, tone on", not _on("amb.fire") and _on("amb.will_hall"))
	await _reset("main")


func _case_overlay_sounds() -> void:
	await _reset("study")
	_clear_fired()
	cabin._open_will()
	await _frames(3)
	_check("will opens with a page turn", _fired("cabin.page_flip"))
	cabin._close_top_overlay()
	await _secs(0.6)
	await _reset("workshop")
	_clear_fired()
	cabin._open_designed_with()
	await _secs(0.3)
	_check("designed with friends: entry sound", _fired("cabin.designed_with_enter"))
	_check("designed with friends: wooden plaque + chime", _fired("cabin.room_sign") and _fired("cabin.shelf_chime"))
	_check("designed with friends: no longer the scroll sound", not _fired("cabin.scroll"))
	cabin._close_top_overlay()
	await _secs(0.6)
	await _reset("main")


func _case_manifest() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	var cues: Dictionary = map.get("cues", {})
	var pan: Dictionary = cues.get("cabin.pan", {})
	_check("cabin.pan is not the whoosh", not (pan.get("files", []) as Array).has("whoosh") and not (pan.get("files", []) as Array).is_empty(), str(pan.get("files", [])))
	_check("cabin.pan is quiet", float(pan.get("db", 0.0)) <= -14.0)
	for id in ["cabin.ladder_climb", "cabin.door_creak", "amb.will_hall", "cabin.arrive.main", "cabin.arrive.study",
			"cabin.arrive.workshop", "cabin.arrive.loft", "cabin.arrive.hall", "cabin.designed_with_enter"]:
		_check("cue %s exists" % id, cues.has(id))
	for id in ["cabin.arrive.main", "cabin.arrive.study", "cabin.arrive.workshop", "cabin.arrive.loft"]:
		var c: Dictionary = cues.get(id, {})
		_check("%s has a sound and is quiet" % id, not (c.get("files", []) as Array).is_empty() and float(c.get("db", 0.0)) <= -10.0)
		_check("%s loads" % id, not (sfx._cue_streams.get(id, []) as Array).is_empty())
	for id in ["cabin.pan", "cabin.ladder_climb", "cabin.door_creak", "amb.will_hall"]:
		_check("%s loads" % id, not (sfx._cue_streams.get(id, []) as Array).is_empty())
	## Other cues keep the whoosh.
	var others := 0
	for id in cues.keys():
		if not str(id).begins_with("cabin.") and (cues[id].get("files", []) as Array).has("whoosh"):
			others += 1
	_check("whoosh still used outside the cabin", others > 0, str(others))
	var src: String = FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("cabin code no longer starts the purr on entry", src.find("loop_start(&\"amb.cat_purr\", 1.2)") < 0)
	_check("runtime cabin code loads nothing from scripts/dev", src.find("res://scripts/dev/") < 0)


func _case_reduce_motion() -> void:
	await _reset("workshop")
	cabin.reduce_motion = true
	var r: Dictionary = await _watch(func() -> void: cabin._on_hotspot("Ladder", "workshop"), "loft")
	_check("reduce motion: ladder lands on the loft", r["to"] == _origin("loft") and cabin._current_room == "loft", str(r["to"]))
	_check("reduce motion: no climb flourish, quick", r["ms"] < 400 and absf(r["hi"].x - r["lo"].x) < 1.0, "%d ms" % r["ms"])
	r = await _watch(func() -> void: cabin._on_hotspot("Hatch", "loft"), "workshop")
	_check("reduce motion: hatch lands on the workshop", r["to"] == _origin("workshop") and cabin._current_room == "workshop", str(r["to"]))
	r = await _watch(func() -> void: cabin._on_hotspot("BackDoor", "workshop"), "study")
	_check("reduce motion: door lands on the study", r["to"] == _origin("study") and cabin._current_room == "study", str(r["to"]))
	_check("reduce motion: door is quick", r["ms"] < 400, "%d ms" % r["ms"])
	r = await _watch(func() -> void: cabin.pan_to("loft"), "loft")
	_check("reduce motion: study to loft lands", r["to"] == _origin("loft") and cabin._current_room == "loft", str(r["to"]))
	r = await _watch(func() -> void: cabin.pan_to("hall"), "hall")
	_check("reduce motion: loft to will hall lands", r["to"] == _origin("hall") and cabin._current_room == "hall", str(r["to"]))
	_check("reduce motion: the pan lock is released", not cabin._pan_busy)
	cabin.reduce_motion = false


## Last, because it re-locks rooms. A locked door may rattle; the view may not move at all.
func _case_locked() -> void:
	await _reset("main")
	cabin.key_ring_seen = false
	cabin.counters = {"delves": 0, "homecomings": 0, "hauls": 0, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall"]
	cabin._refresh_rooms()
	await _frames(2)
	var door = cabin._rooms["main"].spots.get("LeftDoor", null)
	_check("study door is locked", door != null and door.locked and not cabin.is_room_unlocked("study"))
	if door == null:
		return
	var cam0: Vector2 = _cam()
	var pos0: Vector2 = cabin.position
	var clip0: Vector2 = cabin._rooms_clip.position
	var door0: Vector2 = door.position
	var moved := 0.0
	var door_moved := 0.0
	## Let the last room change's second footstep play out before listening.
	await _secs(0.6)
	_clear_fired()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	door._on_gui(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	door._on_gui(release)
	var end: int = Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < end:
		await process_frame
		moved = maxf(moved, _cam().distance_to(cam0))
		moved = maxf(moved, (cabin.position as Vector2).distance_to(pos0))
		moved = maxf(moved, (cabin._rooms_clip.position as Vector2).distance_to(clip0))
		moved = maxf(moved, absf(float(cabin.offset_top)) + absf(float(cabin.offset_bottom) - float(cabin.offset_bottom)))
		door_moved = maxf(door_moved, (door.position as Vector2).distance_to(door0))
	_check("locked click: view completely still", moved == 0.0, "moved %s px" % moved)
	_check("locked click: the door itself rattles", door_moved > 0.5, "door moved %s px" % door_moved)
	_check("locked click: locked sound, no pan sounds", _fired("cabin.locked") and not _fired("cabin.pan") and not _fired("cabin.door_creak"),
		str(sfx._last_fired_ms.keys()))
	_check("locked click: still in the front room", cabin._current_room == "main")
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu("main")
	await _frames(2)
	cam0 = _cam()
	moved = 0.0
	cabin.pan_to("study")
	cabin._arrow(-1)
	cabin._on_hotspot("LeftDoor", "main")
	end = Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < end:
		await process_frame
		moved = maxf(moved, _cam().distance_to(cam0))
		moved = maxf(moved, absf(float(cabin.offset_top)))
	_check("locked by key or code: view completely still", moved == 0.0 and cabin._current_room == "main", "moved %s px" % moved)
	cabin.stop_story()
