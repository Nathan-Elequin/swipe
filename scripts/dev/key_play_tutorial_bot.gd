extends "res://scripts/dev/key_play_bot.gd"
## Plays the whole tutorial by key presses, doing only what the line on screen asks, and
## lists any line it cannot get past. Optional picture folder (needs a window):
##   godot --path . --script res://scripts/dev/key_play_tutorial_bot.gd -- <folder> [all]
## Prints KEY_TUTORIAL_OK when the tutorial is over.

## Second argument "all": a picture of every line, not only the ones that ask for an action.
var shoot_all: bool = false
## Second argument `early`: when Nib is still talking about an item he is about to ask
## for, use that item straight away instead of pressing Next (the "click it first" case).
var early_items: bool = false
## Second argument `burst`: after the Sai kills the Wizard, write every frame for a
## moment (picture + where the boxes on the right are), then stop. For hunting flicker.
var burst_sai: bool = false
## Second argument `boot`: at the Goblin choice, stomp with Boot (B27a) instead of Take.
var prefer_boot: bool = false
## Second argument `popin`: start the Slice 4 pop-in tutorial instead of guided.
var want_popin: bool = false
## Second argument `skip`: press tutorial Skip after the first continue line.
var want_skip: bool = false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0] if a.size() > 0 else ""
	var mode := str(a[1]) if a.size() > 1 else ""
	shoot_all = mode == "all"
	early_items = mode == "early"
	burst_sai = mode == "burst"
	prefer_boot = mode == "boot"
	want_popin = mode == "popin"
	want_skip = mode == "skip"
	seed(7)
	change_scene_to_file("res://scenes/main.tscn")
	for i in 600:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.key_play != null:
			break
	if main.playtest_telemetry != null:
		main.playtest_telemetry._enabled = false
	await _wait(60)
	## Past the welcome note first, by its own Skip button.
	for i in 20:
		var skip: Array = _labels().filter(func(t): return _name_of(t).to_lower().contains("skip"))
		if skip.is_empty():
			break
		await _press_label(skip[0])
		await _wait(60)
	for t in _labels():
		print("TITLE ", t.key, " ", _name_of(t))
	if want_popin and main.has_method("_start_tutorial_popin"):
		main._start_tutorial_popin()
	else:
		main._start_tutorial()
	await _wait(60)
	var last := ""
	var tries := 0
	var t0 := Time.get_ticks_msec()
	while main.in_tutorial and Time.get_ticks_msec() - t0 < 900000:
		Engine.max_fps = 0
		var tut = main.tut
		var now := "%s.%d %s" % [tut.beat_id, tut.line_n, tut.wait]
		if now != last:
			last = now
			tries = 0
			print("LINE ", now, " | ", main.tut._hint.text)
		## armed() is false while Cause 8 holds Nib for a combat/callout anim
		## (Impatient slash, item flight, SLAIN). Wait — do not shot mid-banner.
		if not tut.visible or not tut.armed():
			await _wait(5)
			continue
		tries += 1
		if want_skip and tries == 1 and str(tut.wait) in ["continue", ""]:
			## Skip chrome lives on TutorialTalkLayer; press it once then wait for finish.
			for t in _labels():
				if _name_of(t).to_lower().contains("skip"):
					print("KEY_TUTORIAL_SKIP_PRESS")
					await _press_label(t)
					await _wait(180)
					break
		if tries > 40:
			print("KEY_TUTORIAL_STUCK ", now, " phase=", main.phase, " q=", main.key_play.fight.question(), " reading=", main.key_play.reading())
			if str(tut.wait) == "move" and main.has_method("_can_move"):
				print("KEY_TUTORIAL_MOVE_DIAG facing=", main.facing_index, " moves_left=", main.moves_left, " moves_on=", main._tut_moves_on, " force=", tut.force_id, " can_l=", main._can_move(1), " can_r=", main._can_move(-1), " window=", main._moves_window_open() if main.has_method("_moves_window_open") else "?")
				for i in main.wheel.size():
					var s: Dictionary = main.wheel[i]
					if str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
						print("  seat ", i, " id=", s.get("card_id", ""), " tag=", s.get("tut_tag", ""), " hp=", s.get("hp", 0))
			_dump()
			await _shot("tut_stuck")
			quit(1)
			return
		await _do(str(tut.wait), tries)
		await _wait(12)
	print("KEY_TUTORIAL_OK" if not main.in_tutorial else "KEY_TUTORIAL_SLOW " + last)
	quit(1 if main.in_tutorial else 0)


func _press_label(t: Dictionary) -> void:
	await key(KEY_SEMICOLON)
	await _wait(22)
	await key((KEY_0 + int(t.key)) if str(t.key).is_valid_int() else str(t.key).unicode_at(0))


func _wait_typing_done(max_frames: int = 480) -> void:
	## Shots used to fire mid-typewriter, so Nib looked "cut off" with empty parchment below.
	## Long Move lines needed more than 240 frames when the typewriter counted BBCode tags.
	for i in max_frames:
		if main == null or main.tut == null:
			return
		if not main.tut.has_method("is_typing") or not bool(main.tut.is_typing()):
			return
		await process_frame
	## Still typing after the budget: snap to the finished line so the shot is readable.
	if main != null and main.tut != null and main.tut.has_method("_finish_type") and bool(main.tut.is_typing()):
		main.tut._finish_type()


func _layout_warn(tag: String) -> void:
	## Soft check for every beat: off-screen boxes, Nib overlap, finger on labels,
	## unfinished typewriter text. Uses the shared PointerPlacement constants.
	if main == null or main.tut == null:
		return
	var PointerPlacement = preload("res://scripts/ui/pointer_placement.gd")
	var talk: Control = main.tut.get("_talk") as Control
	var body: Control = main.tut.get("_body") as Control
	var view: Rect2 = main.get_viewport_rect() if main.has_method("get_viewport_rect") else Rect2(Vector2.ZERO, Vector2(1680, 1040))
	var margin: float = float(PointerPlacement.SCREEN_MARGIN)
	var spots: Array = main.tut.get("_spots") if main.tut.get("_spots") != null else []
	var arrows: Array = main.tut.get("_arrows") if main.tut.get("_arrows") != null else []
	var tr := Rect2()
	if talk != null and talk.visible:
		tr = talk.get_global_rect()
	## One line per picture: what is boxed, how many pointers and of which kind, and
	## where Nib's box sits. Enough to check a run without opening every picture.
	var kinds: Array = []
	for pair in arrows:
		if typeof(pair) == TYPE_ARRAY and pair.size() >= 3 and typeof(pair[2]) == TYPE_DICTIONARY:
			kinds.append(str(pair[2].get("style", "hand")))
	print("KEY_TUTORIAL_STATE ", tag, " boxes=", spots, " pointers=", kinds, " nib=", tr)
	for s in spots:
		if not (s is Rect2):
			continue
		var sr: Rect2 = s as Rect2
		if sr.size.x < 4.0 or sr.size.y < 4.0:
			continue
		if sr.position.x < view.position.x + margin - 0.5 or sr.position.y < view.position.y + margin - 0.5:
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " highlight off-screen (top/left)")
		if sr.end.x > view.end.x - margin + 0.5 or sr.end.y > view.end.y - margin + 0.5:
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " highlight off-screen (bottom/right)")
		if tr.size.x > 8.0 and sr.intersects(tr):
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " highlight overlaps Nib talk")
	for pair in arrows:
		if typeof(pair) != TYPE_ARRAY or pair.size() < 3:
			continue
		var meta = pair[2]
		if typeof(meta) != TYPE_DICTIONARY:
			continue
		var style: String = str(meta.get("style", "hand"))
		var from_talk: bool = bool(meta.get("from_talk", false))
		## Talk→target arrowheads have no glove; a fake AABB at the shaft start
		## was false-flagging card/monster overlaps.
		var is_hand: bool = style == "hand" and not from_talk
		var ptr = meta.get("pointer_rect", null)
		if not (ptr is Rect2):
			if not is_hand:
				## Long shaft check still runs below; skip glove chrome tests.
				ptr = Rect2()
			else:
				## Rebuild a rough glove AABB from the shaft start.
				var a: Vector2 = pair[0]
				ptr = Rect2(a - Vector2(40, 40), Vector2(80, 80))
		var pr: Rect2 = ptr as Rect2
		## Shrink the glove AABB so mere proximity to a neighbor card does not warn;
		## require real coverage of chrome (center or ≥35% of a small element).
		var core := Rect2()
		if pr.size.x >= 8.0:
			core = pr.grow(-10.0)
		if core.size.x < 8.0 or core.size.y < 8.0:
			core = pr
		if is_hand and core.size.x >= 8.0:
			if tr.size.x > 8.0 and _finger_covers_chrome(core, tr):
				print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " finger overlaps Nib talk")
			var tip_r: Rect2 = Rect2()
			if main.fly_tip != null and main.fly_tip.visible and main.has_method("_fly_tip_rect"):
				tip_r = main._fly_tip_rect()
			if tip_r.size.x > 8.0 and _finger_covers_chrome(core, tip_r):
				print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " finger overlaps label/plate")
			## Top-right Tab/Read + goal strip.
			var chip := Rect2(view.end.x - 300.0, view.position.y + 8.0, 292.0, 88.0)
			if _finger_covers_chrome(core, chip):
				print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " finger overlaps label/chip")
			## Individual hand cards — not the whole hotbar AABB (neighbor proximity).
			if main.hotbar_box != null and main.hotbar_box.visible:
				for child in main.hotbar_box.get_children():
					if not (child is Control):
						continue
					var card: Control = child as Control
					if not card.visible:
						continue
					var cr: Rect2 = card.get_global_rect()
					if cr.size.x < 8.0:
						continue
					## Skip the teach target the finger is allowed to aim at.
					var teach: Rect2 = Rect2()
					if typeof(meta.get("target", null)) == TYPE_RECT2:
						teach = meta.get("target")
					if teach.size.x > 4.0 and cr.grow(8.0).has_point(teach.get_center()):
						continue
					if _finger_covers_chrome(core, cr):
						print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " finger overlaps card")
						break
			## Wheel monsters + labels (B10 Goblin / B30 Shark).
			if main.wheel_view != null and main.wheel_view.visible and main.wheel_view.has_method("slice_teach_rect"):
				for i in main.wheel.size():
					var mon: Rect2 = main.wheel_view.slice_teach_rect(i)
					if mon.size.x >= 8.0 and _finger_covers_chrome(core, mon):
						print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " finger overlaps monster")
						break
		## Long shaft across the play area (hand or arrow).
		if pair.size() >= 2 and not from_talk:
			var a2: Vector2 = pair[0]
			var b2: Vector2 = pair[1]
			if a2.distance_to(b2) > float(PointerPlacement.LEADER_MAX_LEN) + 1.0:
				print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " leader too long across play area")
	if body != null and body.has_method("get_content_height"):
		## visible_characters still typing → incomplete line in the shot.
		if main.tut.has_method("is_typing") and bool(main.tut.is_typing()):
			print("KEY_TUTORIAL_LAYOUT_WARN ", tag, " Nib still typing")


func _burst() -> void:
	Engine.max_fps = 60
	for i in 200:
		var bits: Array = []
		for pair in [["nib", main.tut.get("_talk")], ["plate", main.face_box], ["stage", main.combat_stage], ["tip", main.fly_tip], ["speech", main.speech_box]]:
			var c: Control = pair[1] as Control
			if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
				bits.append("%s=-" % pair[0])
			else:
				var r: Rect2 = c.get_global_rect()
				bits.append("%s=%d,%d,%dx%d a%.2f" % [pair[0], r.position.x, r.position.y, r.size.x, r.size.y, c.modulate.a])
		print("BURST %03d %s.%d %s boxes=%s | %s" % [i, main.tut.beat_id, main.tut.line_n, main.phase, str(main.tut.get("_spots")), " ".join(bits)])
		await _shot("burst_%03d" % i)
		await process_frame


func _shot_verify_beats() -> bool:
	## Continue-only beats Nathan still wants on disk (B11 deck draw, B23 hover ask).
	if shoot_all:
		return true
	var id: String = str(main.tut.beat_id)
	return id == "B11" or id == "B11a" or id == "B11aa" or id == "B23"


func _do(w: String, tries: int) -> void:
	if w != "continue" and w != "":
		await _wait(40)
		await _wait_typing_done()
		print("  HINT ", w, " -> ", main.tut._hint.text)
		if not w.begins_with("hover"):
			var shot_tag := "tut_%s_%d_%s" % [main.tut.beat_id, main.tut.line_n, w.replace(":", "_")]
			_layout_warn(shot_tag)
			await _shot(shot_tag)
	elif w == "continue" and _shot_verify_beats():
		## Default continue waits skip shots; B11 / B23 never landed in after2.
		await _wait(40)
		await _wait_typing_done()
		var cont_tag := "tut_%s_%d_continue" % [main.tut.beat_id, main.tut.line_n]
		_layout_warn(cont_tag)
		await _shot(cont_tag)
	if w.begins_with("hover"):
		await _wait(20)
		await _wait_typing_done()
		var ask_tag := "tut_%s_%d_ask" % [main.tut.beat_id, main.tut.line_n]
		_layout_warn(ask_tag)
		await _shot(ask_tag)
		var id: String = main.tut.beat_id
		await key(KEY_TAB)
		await _wait(40)
		await _wait_typing_done()
		var read_tag := "tut_%s_read" % id
		_layout_warn(read_tag)
		await _shot(read_tag)
		if main.key_play.reading() != "":
			await key(KEY_TAB)
		return
	if w.begins_with("item:"):
		## Soft-lock safety may re-grant Sai a frame late; wait for the card label.
		for _attempt in 12:
			for t in _labels():
				if str(t.tag) == "item" and _card_of(t.node) == w.substr(5):
					await item(t.key)
					if burst_sai and w == "item:sai":
						await _burst()
						quit(0)
					return
			await _wait(5)
		print("KEY_TUTORIAL_LAYOUT_WARN missing item card for ", w)
		return
	if w.begins_with("draft:"):
		for t in _labels():
			if str(t.tag) == "pick" and "card_id" in t.node and str(t.node.card_id) == w.substr(6):
				await key(KEY_0 + int(t.key))
				return
		await key(KEY_1 if tries % 2 == 1 else KEY_2)
		return
	if w == "move":
		## Space auto-picks the legal tutorial Move via `_tut_on_progress_key`.
		## A/D are intentionally ignored on the fight board; arrow keys only pad-step.
		await key(KEY_SPACE)
		return
	if w == "choice" and (prefer_boot or want_popin):
		## Pop-in Take can soft-lock if HP is already low; Boot is the safe compare path.
		for t in _labels():
			if str(t.tag) == "item" and _card_of(t.node) == "da_boot":
				print("KEY_TUTORIAL_CHOICE boot")
				await item(t.key)
				return
		## After Boot is spent the rail advances into B27a while wait can still read
		## "choice" for a frame — do not warn as if Boot was missing on the board.
		var beat_now: String = str(main.tut.beat_id) if main.tut != null else ""
		if beat_now.begins_with("B27a") or beat_now.begins_with("B27"):
			pass
		elif _boot_still_in_hand():
			print("KEY_TUTORIAL_LAYOUT_WARN missing Boot for Goblin choice")
		## else: Boot already spent / branch taken — fall through to Space.
	await _wait_typing_done()
	var early_id: String = str(main.tut.get("early_item"))
	if early_items and w == "continue" and early_id != "":
		for t in _labels():
			if str(t.tag) == "item" and _card_of(t.node) == early_id:
				print("KEY_TUTORIAL_EARLY ", early_id, " on ", main.tut.beat_id, ".", main.tut.line_n)
				await item(t.key)
				await _wait(30)
				print("KEY_TUTORIAL_EARLY_AFTER ", main.tut.beat_id, ".", main.tut.line_n, " ", main.tut.wait)
				return
		print("KEY_TUTORIAL_LAYOUT_WARN early item has no card ", early_id)
	await key(KEY_SPACE)


## True when an unspent Boot card is still on the hotbar (label may lag one frame).
func _boot_still_in_hand() -> bool:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != "da_boot":
			continue
		if bool(it.get("spent", false)):
			continue
		return true
	return false


## True when the finger core covers a chrome rect (center inside, or ≥35% of a
## small label/card). Mere edge proximity to a neighbor does not count.
func _finger_covers_chrome(finger: Rect2, chrome: Rect2) -> bool:
	if finger.size.x < 4.0 or chrome.size.x < 4.0:
		return false
	if chrome.has_point(finger.get_center()):
		return true
	if finger.has_point(chrome.get_center()):
		return true
	var overlap: Rect2 = finger.intersection(chrome)
	if overlap.size.x <= 0.0 or overlap.size.y <= 0.0:
		return false
	var chrome_area: float = maxf(1.0, chrome.size.x * chrome.size.y)
	var finger_area: float = maxf(1.0, finger.size.x * finger.size.y)
	var ov: float = overlap.size.x * overlap.size.y
	## Small chrome (chip / label / card): need meaningful cover of that element.
	if chrome_area < 40000.0:
		return ov / chrome_area >= 0.35
	## Large chrome (Nib / face plate): need a real bite of the finger.
	return ov / finger_area >= 0.45


func _card_of(n: Control) -> String:
	var uid: int = main._control_uid(n)
	for it in main.hotbar:
		if int(it.get("uid", -1)) == uid:
			return str(it.get("card_id", ""))
	return ""
