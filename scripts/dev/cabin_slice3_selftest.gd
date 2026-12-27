extends SceneTree
## Cabin slice 3: cozy animations, room particles and readable plaques. Walks the real
## cabin in the real main scene.
##
## Checks, room by room: the hearth glow, dust, firefly glow and glints (Front Room);
## moonlight motes, candle smoke, the breathing cat and the hatch cue (Loft); the swaying
## lamp, sawdust and sparks (Workshop); candle smoke (Study); a name plaque on every way
## out, and swaying picture signs. Each one moves when motion is allowed and stands still
## (or is not drawn) with Reduce Motion; none of it takes the mouse; the counts are small.
## The Designed with Friends sign clears the pegboard even at the end of its sway, the
## pegboard box matches the room picture, and no door's hover label covers that door's
## own sign or plaque.
##
## Run: godot --headless --path . --script res://scripts/dev/cabin_slice3_selftest.gd
## Expect CABIN_SLICE3_OK <passed>/<total>, or CABIN_SLICE3_FAIL with one FAIL line each.

const W := 1680.0
const H := 1040.0
const SCREEN := Rect2(0, 0, W, H)
const COZY := preload("res://scripts/cabin/cabin_cozy.gd")
const COPY := preload("res://scripts/player_copy.gd")

## What each room must have: cozy node name -> kind.
const WANT := {
	"main": {"HearthGlow": "glow", "DustMotes": "motes", "FireflyGlow": "glow", "FireflyGlints": "motes",
		"PlaqueLeftDoor": "plaque", "PlaqueSideDoor": "plaque"},
	"study": {"CandleSmoke0": "burst", "PlaqueSideDoor": "plaque", "PlaqueBackDoor": "plaque"},
	"workshop": {"HangingLamp": "sway", "Sawdust": "motes", "BenchSparks": "burst",
		"PlaqueLadder": "plaque", "PlaqueBackDoor": "plaque"},
	"loft": {"MoonMotes": "motes", "CandleSmoke0": "burst", "HatchGlow": "glow", "HatchCue": "rim", "PlaqueHatch": "plaque"},
	"hall": {"PlaqueBackDoor": "plaque"},
}
## Picture signs that sway: room -> sign names.
const SWAY_SIGNS := {
	"main": ["SignStudy", "SignHall"],
	"study": ["SignWorkshop"],
	"workshop": ["SignLoft"],
}
## The words each plaque must carry: room -> hotspot -> copy key.
const PLAQUE_KEYS := {
	"main": {"LeftDoor": "cabin.hot.door_study", "SideDoor": "cabin.hot.door_hall"},
	"study": {"SideDoor": "cabin.hot.door_workshop", "BackDoor": "cabin.hot.back_main"},
	"workshop": {"Ladder": "cabin.hot.door_loft", "BackDoor": "cabin.hot.back_study"},
	"loft": {"Hatch": "cabin.hot.hatch"},
	"hall": {"BackDoor": "cabin.hot.back_main"},
}
## Doors to hover: the label must stay off the door's own signs.
const HOVER_DOORS := {
	"main": ["LeftDoor", "SideDoor"],
	"study": ["SideDoor", "BackDoor"],
	"workshop": ["CodesignerDoor", "Ladder", "BackDoor"],
	"loft": ["Hatch"],
	"hall": ["BackDoor"],
}
## Things that sit under or beside a particle effect and must still take the mouse.
const CLICKABLE := {
	"main": ["Fire", "Radio", "Map", "LeftDoor", "SideDoor"],
	"workshop": ["CodesignerDoor", "Dummy", "BragOMeter", "Ladder"],
	"loft": ["Hatch", "Cat", "Telescope", "Bed"],
	"study": ["Journal", "SideDoor"],
}

var passed := 0
var total := 0
var fails: Array[String] = []
var cabin
var main: Node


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
		print("CABIN_SLICE3_OK %d/%d" % [passed, total])
		quit(0)
	else:
		print("CABIN_SLICE3_FAIL %d of %d failed: %s" % [fails.size(), total, " | ".join(fails)])
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _secs(s: float) -> void:
	var end: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _reset(room: String) -> void:
	cabin.stop_story()
	cabin.visible = true
	cabin.show_menu(room)
	cabin._nav_beat_until_ms = 0
	await _secs(0.25)


func _grect(c: Control) -> Rect2:
	return c.get_global_rect()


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
	cabin._save_path_override = "user://cabin_slice3_selftest.json"
	for key in ["playtest_hub", "playtest_intro", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.get("settings_ui") != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = false
	cabin.reduce_motion = false
	cabin.intro_seen = true
	cabin.tutorial_done = true
	cabin.tutorial_declined = false
	cabin.nib_first_done = true
	cabin.key_ring_seen = true
	cabin.nib_in_hall = true
	cabin.bank_pending = []
	cabin.counters = {"delves": 1, "homecomings": 1, "hauls": 1, "losses": 0}
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin.items_by_id = main.items_by_id
	cabin.tex_by_item = main.tex_by_item
	cabin.buckets_open = main._buckets_revealed
	cabin._refresh_rooms()

	_case_present()
	_case_small_and_out_of_the_way()
	_case_plaques()
	_case_sign_clear_of_pegboard()
	_case_hatch_cue()
	for room in ["main", "study", "workshop", "loft"]:
		await _case_moves(room)
	for room in ["main", "study", "workshop", "loft"]:
		await _case_still(room)
	await _case_clicks_reach_hotspots()
	await _case_hover_labels()
	await _case_hall_door_label()
	await _case_locked_door_has_no_plaque()
	cabin.stop_story()
	_done()


## --- every slice 3 item is in the right room ---

func _case_present() -> void:
	for room_id in WANT.keys():
		var room = cabin._rooms.get(room_id, null)
		_check("room %s exists" % room_id, room != null)
		if room == null:
			continue
		for node_name in (WANT[room_id] as Dictionary).keys():
			var n = room.cozy.get(node_name, null)
			_check("%s has %s" % [room_id, node_name], n is Control and (n as Control).get_parent() == room, str(room.cozy.keys()))
			if not (n is Control):
				continue
			match str(WANT[room_id][node_name]):
				"motes", "burst":
					_check("%s %s is a mote field" % [room_id, node_name], n is COZY.Motes)
				"glow":
					_check("%s %s is a glow" % [room_id, node_name], n is COZY.Glow)
				"plaque":
					_check("%s %s is a plaque" % [room_id, node_name], n is COZY.Plaque)
				"sway":
					_check("%s %s sways" % [room_id, node_name], (n as Control).get_node_or_null("Sway") is COZY.Sway)
	for room_id in SWAY_SIGNS.keys():
		for sign_name in SWAY_SIGNS[room_id]:
			var sign = cabin._rooms[room_id].spots.get(sign_name, null)
			_check("%s %s sways" % [room_id, sign_name], sign is Control and (sign as Control).get_node_or_null("Sway") is COZY.Sway)
			if sign is Control:
				_check("%s %s hangs from its top" % [room_id, sign_name], is_zero_approx((sign as Control).pivot_offset.y)
					and absf((sign as Control).pivot_offset.x - (sign as Control).size.x * 0.5) < 1.0, str((sign as Control).pivot_offset))
	var ws = cabin._rooms["workshop"]
	_check("workshop sign sways", ws.dw_sign != null and ws.dw_sign.get_node_or_null("Sway") is COZY.Sway)
	_check("workshop lamp is its own picture", ws.lamp != null and ws.lamp.texture != null and ws.get_node_or_null("LampWall") != null)
	if ws.lamp != null:
		var wall: Control = ws.get_node_or_null("LampWall") as Control
		_check("lamp sits over the painted lamp", wall != null and wall.position == ws.lamp.position and wall.size == ws.lamp.size)
		_check("lamp wall is under the light overlay", wall != null and wall.get_index() == ws.bg.get_index() + 1 and wall.z_index == 0)
		_check("lamp hangs from the top of its rod", is_zero_approx(ws.lamp.pivot_offset.y))
	var loft = cabin._rooms["loft"]
	_check("loft cat is there", loft.cat_sleep != null and loft.has_method("cat_breath"))
	var main_room = cabin._rooms["main"]
	_check("slice 2 ledger still stands", main_room.will_ledger != null and main_room.will_ledger.visible)
	_check("slice 2 rug still there", main_room.get_node_or_null("HearthRug") != null)
	_check("firefly jar still plays", main_room.firefly != null and main_room.firefly.is_playing())
	var glow: Control = main_room.cozy.get("FireflyGlow", null) as Control
	if glow != null and main_room.firefly != null:
		var jar := Rect2(main_room.firefly.position, Vector2(48, 64))
		_check("firefly glow is centred on the jar", (_rect_of(glow).get_center() - jar.get_center()).length() < 6.0)
		_check("firefly glow is drawn behind the jar", glow.get_index() < main_room.firefly.get_index())
	var hearth: Control = main_room.cozy.get("HearthGlow", null) as Control
	var fire = main_room.spots.get("Fire", null)
	if hearth != null and fire is Control:
		_check("hearth glow is around the fire", _rect_of(hearth).encloses(Rect2((fire as Control).position, (fire as Control).size)), str(_rect_of(hearth)))


func _rect_of(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


## --- nothing takes the mouse; counts are small ---

func _case_small_and_out_of_the_way() -> void:
	var motes_total := 0
	for room_id in cabin._rooms.keys():
		var room = cabin._rooms[room_id]
		for node_name in room.cozy.keys():
			var n: Control = room.cozy[node_name] as Control
			if n == null:
				continue
			_check("%s %s ignores the mouse" % [room_id, node_name], _all_ignore(n))
			if n is COZY.Motes:
				motes_total += int(n.count)
				_check("%s %s is a small count" % [room_id, node_name], int(n.count) <= 16, str(n.count))
				_check("%s %s draws whole art pixels" % [room_id, node_name], is_equal_approx(float(n.dot), 4.0))
		for sign_name in SWAY_SIGNS.get(room_id, []):
			var sign = room.spots.get(sign_name, null)
			if sign is Control:
				_check("%s %s ignores the mouse" % [room_id, sign_name], _all_ignore(sign))
	var ws = cabin._rooms["workshop"]
	for c in [ws.lamp, ws.get_node_or_null("LampWall"), ws.dw_sign]:
		_check("workshop decoration ignores the mouse", c is Control and _all_ignore(c))
	_check("all rooms together keep under 80 specks", motes_total <= 80, str(motes_total))


func _all_ignore(n: Node) -> bool:
	if n is Control and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for c in n.get_children():
		if not _all_ignore(c):
			return false
	return true


## --- plaques: the right words, big enough, on screen, clear of the picture sign ---

func _case_plaques() -> void:
	for room_id in PLAQUE_KEYS.keys():
		var room = cabin._rooms[room_id]
		for spot_name in (PLAQUE_KEYS[room_id] as Dictionary).keys():
			var p = room.cozy.get("Plaque" + str(spot_name), null)
			if not (p is COZY.Plaque):
				continue
			var want: String = COPY.text(str(PLAQUE_KEYS[room_id][spot_name]), "")
			var tag := "%s plaque for %s" % [room_id, spot_name]
			_check(tag + " reads its room's name", want != "" and p.words() == want, "'%s' vs '%s'" % [p.words(), want])
			_check(tag + " type is readable", p.font_px() >= 18, str(p.font_px()))
			_check(tag + " has no ATK", not p.words().contains("ATK"))
			_check(tag + " is on screen", SCREEN.encloses(_rect_of(p)), str(_rect_of(p)))
			_check(tag + " is shown", (p as Control).visible)
			var words: Label = (p as Control).get_node_or_null("Words") as Label
			if words != null:
				var font: Font = words.get_theme_font("font")
				var need: float = font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.font_px()).x
				_check(tag + " words fit the plate", need <= words.size.x + 0.5 and not words.clip_text, "%s in %s" % [need, words.size.x])
			_check(tag + " belongs to its door", (room.door_signs.get(str(spot_name), []) as Array).has(p))
			## Clear of every picture sign and every other plaque in the room.
			for other_name in room.cozy.keys():
				var other = room.cozy[other_name]
				if other is COZY.Plaque and other != p:
					_check(tag + " clear of " + str(other_name), not _rect_of(p).intersects(_rect_of(other)))
			for sign_name in SWAY_SIGNS.get(room_id, []):
				var sign = room.spots.get(sign_name, null)
				if sign is Control:
					_check(tag + " clear of " + str(sign_name), not _rect_of(p).intersects(_rect_of(sign)), "%s vs %s" % [_rect_of(p), _rect_of(sign)])
	## The plaque sits by its door: above it, centred on it.
	for pair in [["main", "LeftDoor"], ["main", "SideDoor"], ["study", "SideDoor"]]:
		var room = cabin._rooms[pair[0]]
		var door = room.spots.get(pair[1], null)
		var p = room.cozy.get("Plaque" + str(pair[1]), null)
		if door is Control and p is Control:
			var dr := Rect2((door as CabinHotspot).origin_native * 4.0, (door as CabinHotspot).size_native * 4.0)
			_check("%s %s plaque is over its door" % pair, absf(_rect_of(p).get_center().x - dr.get_center().x) <= 6.0
				and _rect_of(p).end.y <= dr.position.y + 8.0, "%s vs %s" % [_rect_of(p), dr])


## --- the Designed with Friends sign and the pegboard ---

func _case_sign_clear_of_pegboard() -> void:
	var ws = cabin._rooms["workshop"]
	var sign: Control = ws.dw_sign
	var door = ws.spots.get("CodesignerDoor", null)
	if sign == null or not (door is Control):
		_check("workshop has its sign and door", false)
		return
	var peg: Rect2 = ws.PEGBOARD
	## The box in the script is the board in the picture: its dark bottom edge ends at
	## peg.end.y, and the row under it is plain wall.
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/dungeon/home/rooms/room_workshop.png"))
	_check("room picture loads", img != null and img.get_width() == 1680)
	if img != null and img.get_width() == 1680:
		var board := Color8(138, 106, 64)
		var edge := Color8(16, 14, 12)
		## The room is mirrored on screen: screen x -> picture x.
		for sx in [600, 840, 1100]:
			var px: int = 1679 - sx
			_check("pegboard face above the edge at x=%d" % sx, img.get_pixel(px, int(peg.end.y) - 12).is_equal_approx(board), str(img.get_pixel(px, int(peg.end.y) - 12)))
			_check("pegboard edge is its last row at x=%d" % sx, img.get_pixel(px, int(peg.end.y) - 1).is_equal_approx(edge))
			var under: Color = img.get_pixel(px, int(peg.end.y))
			_check("plain wall under the pegboard at x=%d" % sx, not under.is_equal_approx(edge) and not under.is_equal_approx(board), str(under))
		_check("pegboard left edge", img.get_pixel(1679 - int(peg.position.x), 440).is_equal_approx(edge) and not img.get_pixel(1679 - int(peg.position.x) + 4, 440).is_equal_approx(edge))
		_check("pegboard right edge", img.get_pixel(1679 - (int(peg.end.x) - 1), 440).is_equal_approx(edge) and not img.get_pixel(1679 - int(peg.end.x) - 4, 440).is_equal_approx(edge))
		_check("pegboard top edge", img.get_pixel(1679 - 840, int(peg.position.y)).is_equal_approx(edge) and not img.get_pixel(1679 - 840, int(peg.position.y) - 4).is_equal_approx(edge))
	## At rest, with its chain links (4 px above the plate).
	var sr: Rect2 = _rect_of(sign)
	var with_links := Rect2(sr.position - Vector2(0, 4), sr.size + Vector2(0, 4))
	_check("sign does not touch the pegboard", not with_links.intersects(peg), "%s vs %s" % [with_links, peg])
	_check("sign hangs right under the pegboard", with_links.position.y >= peg.end.y and with_links.position.y - peg.end.y <= 8.0, str(with_links))
	## At both ends of its sway.
	var sway = sign.get_node_or_null("Sway")
	if sway != null:
		for deg in [float(sway.degrees), -float(sway.degrees)]:
			var top: float = INF
			for corner in [Vector2(0, 0), Vector2(sr.size.x, 0), Vector2(0, sr.size.y), Vector2(sr.size.x, sr.size.y)]:
				var v: Vector2 = (corner - sign.pivot_offset).rotated(deg_to_rad(deg)) + sign.pivot_offset + sr.position
				top = minf(top, v.y)
			_check("sign clears the pegboard at %.1f degrees" % deg, top >= peg.end.y, "top %s vs %s" % [top, peg.end.y])
	## Still the slice 2 sign: readable, over the door, on screen.
	_check("sign reads Designed with Friends", ws.designed_with_sign_text() == "Designed with Friends", ws.designed_with_sign_text())
	var words: Label = sign.get_node_or_null("Words") as Label
	_check("sign type is readable", words != null and words.get_theme_font_size("font_size") >= 18 and sign.size.x >= 200.0)
	_check("sign on screen", SCREEN.encloses(sr), str(sr))
	_check("sign sits over the door", sr.end.y <= (door as Control).position.y + 8.0
		and absf(sr.get_center().x - _rect_of(door).get_center().x) < 12.0, "%s vs %s" % [sr, _rect_of(door)])
	_check("sign belongs to the door", (ws.door_signs.get("CodesignerDoor", []) as Array).has(sign))


## --- the Loft hatch reads as the way down ---

func _case_hatch_cue() -> void:
	var loft = cabin._rooms["loft"]
	var hatch = loft.spots.get("Hatch", null)
	var cue: Control = loft.hatch_cue
	_check("loft has a hatch and a cue", hatch is CabinHotspot and cue != null)
	if not (hatch is CabinHotspot) or cue == null:
		return
	var hit: Control = (hatch as CabinHotspot)._hit
	var hit_rect := Rect2((hatch as Control).position + hit.position, hit.size)
	_check("cue sits on the hatch", hit_rect.grow(12.0).encloses(_rect_of(cue)), "%s vs %s" % [_rect_of(cue), hit_rect])
	var glow = loft.cozy.get("HatchGlow", null)
	_check("hatch glows from below", glow is COZY.Glow and str(glow.shape) == "rise" and _rect_of(glow) == _rect_of(cue))
	var p = loft.cozy.get("PlaqueHatch", null)
	_check("hatch has a plaque", p is COZY.Plaque)
	if p is COZY.Plaque:
		var arrow = (p as Control).get_node_or_null("Arrow")
		_check("hatch plaque points down", arrow is COZY.Chevron and arrow.dir == Vector2.DOWN)
		_check("hatch plaque names the Workshop", p.words() == COPY.text("cabin.hot.hatch", ""), p.words())
		_check("hatch plaque is just above the opening", _rect_of(p).end.y <= _rect_of(cue).position.y and _rect_of(cue).position.y - _rect_of(p).end.y <= 48.0
			and absf(_rect_of(p).get_center().x - _rect_of(cue).get_center().x) <= 8.0, "%s vs %s" % [_rect_of(p), _rect_of(cue)])
		if arrow is Control:
			var a := Rect2((arrow as Control).position, (arrow as Control).size)
			_check("arrow sits inside the plaque", Rect2(Vector2.ZERO, (p as Control).size).grow(1.0).encloses(a.grow(-4.0)), str(a))
			var words: Label = (p as Control).get_node_or_null("Words") as Label
			_check("arrow does not cover the words", words != null and a.grow(-4.0).position.x >= words.position.x + words.size.x - 1.0, "%s vs %s" % [a, words.size])
	_check("hatch still shows its way-down chevron on hover", (hatch as CabinHotspot).dir_hint_dir() == Vector2.DOWN)


## --- with motion allowed, everything moves ---

func _case_moves(room_id: String) -> void:
	cabin.reduce_motion = false
	await _reset(room_id)
	var room = cabin._rooms[room_id]
	var before := {}
	var lo := {}
	var hi := {}
	for node_name in room.cozy.keys():
		var n = room.cozy[node_name]
		if n is COZY.Motes:
			before[node_name] = float(n.moved_px())
			if int(n.burst.x) > 0:
				n.burst_now()
	var sways: Array = _sways(room)
	var samples := 0
	var end: int = Time.get_ticks_msec() + 1700
	var burst_seen := {}
	while Time.get_ticks_msec() < end:
		await process_frame
		samples += 1
		for node_name in room.cozy.keys():
			var n = room.cozy[node_name]
			if n is COZY.Glow:
				_span(lo, hi, node_name, float(n.level()))
			elif n is COZY.Motes and int(n.burst.x) > 0 and int(n.live_count()) > 0:
				burst_seen[node_name] = true
			elif n is COZY.Plaque and (n as Control).get_node_or_null("Arrow") != null:
				_span(lo, hi, node_name, float(((n as Control).get_node("Arrow") as Control).position.y))
		for s in sways:
			_span(lo, hi, "sway:" + str(s.target.name), float(s.target.rotation))
		if room_id == "loft":
			_span(lo, hi, "cat", float(room.cat_breath()))
			_span(lo, hi, "cat_feet", room.cat_sleep.position.y + 48.0 * room.cat_sleep.scale.y)
	for node_name in room.cozy.keys():
		var n = room.cozy[node_name]
		var tag := "%s %s" % [room_id, node_name]
		if n is COZY.Motes:
			_check(tag + " is animating", bool(n.is_animating()))
			if int(n.burst.x) > 0:
				_check(tag + " throws specks", burst_seen.has(node_name))
			else:
				_check(tag + " keeps its specks alive", int(n.live_count()) == int(n.count), "%d of %d" % [n.live_count(), n.count])
			_check(tag + " drifts", float(n.moved_px()) > float(before[node_name]) + 2.0, "%s -> %s" % [before[node_name], n.moved_px()])
		elif n is COZY.Glow:
			_check(tag + " breathes", bool(n.is_animating()) and float(hi[node_name]) - float(lo[node_name]) > 0.05, "%s..%s" % [lo.get(node_name), hi.get(node_name)])
			_check(tag + " stays gentle", float(lo[node_name]) > 0.2 and float(hi[node_name]) < 1.8, "%s..%s" % [lo.get(node_name), hi.get(node_name)])
		elif n is COZY.Plaque and lo.has(node_name):
			_check(tag + " arrow bobs", float(hi[node_name]) - float(lo[node_name]) >= 2.0 and float(hi[node_name]) - float(lo[node_name]) <= 6.0, "%s..%s" % [lo[node_name], hi[node_name]])
	for s in sways:
		var key: String = "sway:" + str(s.target.name)
		var swing: float = rad_to_deg(float(hi[key]) - float(lo[key]))
		_check("%s %s sways gently" % [room_id, s.target.name], bool(s.is_animating()) and swing > 0.3 and swing <= 6.0, "%.2f degrees" % swing)
	if room_id == "loft":
		_check("cat breathes", float(hi["cat"]) - float(lo["cat"]) > 0.15, "%s..%s" % [lo["cat"], hi["cat"]])
		_check("cat's feet stay put while it breathes", float(hi["cat_feet"]) - float(lo["cat_feet"]) < 0.5, "%s..%s" % [lo["cat_feet"], hi["cat_feet"]])
		_check("cat rises about one art pixel", room.CAT_BREATH_RISE * 48.0 >= 3.0 and room.CAT_BREATH_RISE * 48.0 <= 8.0)
	_check("%s was sampled" % room_id, samples > 10, str(samples))


func _span(lo: Dictionary, hi: Dictionary, key: String, v: float) -> void:
	lo[key] = minf(float(lo.get(key, v)), v)
	hi[key] = maxf(float(hi.get(key, v)), v)


func _sways(room) -> Array:
	var out: Array = []
	for n in room.find_children("Sway", "Node", true, false):
		if n is COZY.Sway and n.target != null and n.target.is_visible_in_tree():
			out.append(n)
	return out


## --- with Reduce Motion, nothing moves ---

func _case_still(room_id: String) -> void:
	cabin.reduce_motion = true
	await _reset(room_id)
	await _secs(0.2)
	var room = cabin._rooms[room_id]
	var before := {}
	for node_name in room.cozy.keys():
		var n = room.cozy[node_name]
		if n is COZY.Motes:
			before[node_name] = float(n.moved_px())
			if int(n.burst.x) > 0:
				n.burst_now()
	var lo := {}
	var hi := {}
	var sways: Array = _sways(room)
	var end: int = Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < end:
		await process_frame
		for node_name in room.cozy.keys():
			var n = room.cozy[node_name]
			if n is COZY.Glow:
				_span(lo, hi, node_name, float(n.level()))
			elif n is COZY.Plaque and (n as Control).get_node_or_null("Arrow") != null:
				_span(lo, hi, node_name, float(((n as Control).get_node("Arrow") as Control).position.y))
		for s in sways:
			_span(lo, hi, "sway:" + str(s.target.name), float(s.target.rotation))
		if room_id == "loft":
			_span(lo, hi, "cat", float(room.cat_breath()))
	for node_name in room.cozy.keys():
		var n = room.cozy[node_name]
		var tag := "%s %s with Reduce Motion" % [room_id, node_name]
		if n is COZY.Motes:
			_check(tag + " stands still", not bool(n.is_animating()) and is_equal_approx(float(n.moved_px()), float(before[node_name])), "%s -> %s" % [before[node_name], n.moved_px()])
			if int(n.burst.x) > 0:
				_check(tag + " is not drawn", not bool(n.still_show))
		elif n is COZY.Glow:
			_check(tag + " holds steady", not bool(n.is_animating()) and is_equal_approx(float(lo[node_name]), 1.0) and is_equal_approx(float(hi[node_name]), 1.0)
				and is_equal_approx((n as Control).modulate.a, 1.0), "%s..%s" % [lo.get(node_name), hi.get(node_name)])
		elif n is COZY.Plaque and lo.has(node_name):
			_check(tag + " arrow stands still", is_equal_approx(float(lo[node_name]), float(hi[node_name])))
	for s in sways:
		var key: String = "sway:" + str(s.target.name)
		_check("%s %s hangs straight with Reduce Motion" % [room_id, s.target.name], not bool(s.is_animating())
			and is_zero_approx(float(lo[key])) and is_zero_approx(float(hi[key])), "%s..%s" % [lo[key], hi[key]])
	if room_id == "loft":
		_check("cat lies still with Reduce Motion", is_zero_approx(float(hi["cat"])) and room.cat_sleep.scale == Vector2.ONE
			and room.cat_sleep.position == room.CAT_SLEEP * 4.0, "%s %s" % [hi["cat"], room.cat_sleep.position])
	cabin.reduce_motion = false


## --- a real mouse still reaches the things under the particles ---

func _case_clicks_reach_hotspots() -> void:
	cabin.reduce_motion = false
	for room_id in CLICKABLE.keys():
		await _reset(room_id)
		await _secs(0.9)
		var room = cabin._rooms[room_id]
		for spot_name in CLICKABLE[room_id]:
			var hs = room.spots.get(spot_name, null)
			if not (hs is CabinHotspot) or not (hs as Control).is_visible_in_tree():
				continue
			var hit: Control = (hs as CabinHotspot)._hit
			var at: Vector2 = hit.get_global_rect().get_center()
			## A right-button press does nothing in the cabin, but the engine still hands it
			## to whatever control is on top at that point: that must be the hotspot.
			var got: Array = []
			var on_input := func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
					got.append(ev)
			hit.gui_input.connect(on_input)
			for pressed in [true, false]:
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_RIGHT
				mb.pressed = pressed
				mb.position = at
				mb.global_position = at
				root.push_input(mb, true)
				await _frames(1)
			hit.gui_input.disconnect(on_input)
			_check("%s %s takes the mouse at its middle" % [room_id, spot_name], got.size() >= 1, "at %s over %s" % [str(at), str(_stoppers(root, at))])
		## Move off, so no hover label is left up.
		var away := InputEventMouseMotion.new()
		away.position = Vector2(840, 1000)
		away.global_position = Vector2(840, 1000)
		root.push_input(away, true)
		await _frames(2)
		cabin.hide_hover_tag()


## --- a door's hover label never covers that door's sign or plaque ---

func _case_hover_labels() -> void:
	for room_id in HOVER_DOORS.keys():
		await _reset(room_id)
		await _secs(0.7)
		var room = cabin._rooms[room_id]
		for spot_name in HOVER_DOORS[room_id]:
			var hs = room.spots.get(spot_name, null)
			if not (hs is CabinHotspot):
				_check("%s has %s" % [room_id, spot_name], false)
				continue
			var signs: Array = room.signs_for(str(spot_name))
			_check("%s %s has a sign or plaque" % [room_id, spot_name], not signs.is_empty())
			(hs as CabinHotspot)._on_enter()
			await _frames(4)
			var tag: Rect2 = cabin.hover_tag_rect()
			_check("%s %s shows a hover label" % [room_id, spot_name], tag.size.x > 8.0 and tag.size.y > 8.0, str(tag))
			_check("%s %s label is on screen" % [room_id, spot_name], SCREEN.encloses(tag), str(tag))
			for s in signs:
				var sr: Rect2 = (s as Control).get_global_rect()
				_check("%s %s label clear of %s" % [room_id, spot_name, (s as Control).name], not tag.intersects(sr), "%s vs %s" % [tag, sr])
				if s is COZY.Plaque:
					_check("%s %s label clear of the plaque's words" % [room_id, spot_name], not tag.intersects(s.words_rect()))
			(hs as CabinHotspot)._on_exit()
			cabin.hide_hover_tag()
			await _frames(2)
	## A thing with no sign keeps its label exactly where it always was: just above it.
	await _reset("main")
	var radio = cabin._rooms["main"].spots.get("Radio", null)
	if radio is CabinHotspot:
		(radio as CabinHotspot)._on_enter()
		await _frames(4)
		var tag: Rect2 = cabin.hover_tag_rect()
		var hit_rect: Rect2 = (radio as CabinHotspot)._hit.get_global_rect()
		_check("a thing with no sign keeps its label just above it", tag.size.x > 8.0 and tag.end.y <= hit_rect.position.y and hit_rect.position.y - tag.end.y <= 24.0
			and absf(tag.get_center().x - hit_rect.get_center().x) <= 24.0, "%s vs %s" % [tag, hit_rect])
		(radio as CabinHotspot)._on_exit()
		cabin.hide_hover_tag()


func _case_hall_door_label() -> void:
	await _reset("workshop")
	cabin._open_designed_with()
	for i in 900:
		await process_frame
		if not cabin._dw_walking():
			break
	await _frames(6)
	var hall = cabin._codesigner
	_check("Designed with Friends opens", hall != null and hall.visible)
	if hall == null or not hall.visible:
		return
	var back: Control = hall.return_door()
	var sign: Control = back.get_node_or_null("DoorSign") as Control if back != null else null
	_check("hall doorway has its sign", sign != null and sign.visible)
	if sign == null:
		return
	back.mouse_entered.emit()
	await _frames(4)
	var tag: Rect2 = cabin.hover_tag_rect()
	_check("hall doorway shows a hover label", tag.size.x > 8.0, str(tag))
	_check("hall doorway label is on screen", SCREEN.encloses(tag), str(tag))
	_check("hall doorway label clear of its sign", not tag.intersects(sign.get_global_rect()), "%s vs %s" % [tag, sign.get_global_rect()])
	_check("hall doorway still says where it leads", str(hall.door_hint()).contains("Workshop"), hall.door_hint())
	back.mouse_exited.emit()
	await _frames(2)
	_check("label goes away", cabin.hover_tag_rect().size == Vector2.ZERO)
	hall.close()
	await _frames(4)


## --- a locked door shows no name ---

func _case_locked_door_has_no_plaque() -> void:
	cabin.rooms_unlocked = ["main", "hall"]
	cabin._refresh_rooms()
	var room = cabin._rooms["main"]
	var p = room.cozy.get("PlaqueLeftDoor", null)
	_check("a locked door hides its name plaque", p is Control and not (p as Control).visible)
	var hall_p = room.cozy.get("PlaqueSideDoor", null)
	_check("an open door keeps its name plaque", hall_p is Control and (hall_p as Control).visible)
	cabin.rooms_unlocked = ["main", "hall", "study", "workshop", "loft"]
	cabin._refresh_rooms()
	await _frames(2)
	_check("the plaque comes back when the door opens", p is Control and (p as Control).visible)


func _stoppers(n: Node, at: Vector2) -> Array:
	var out: Array = []
	if n is Control and (n as Control).is_visible_in_tree() and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and (n as Control).get_global_rect().has_point(at):
		out.append(str(n.get_path()))
	for c in n.get_children():
		out.append_array(_stoppers(c, at))
	return out
