extends SceneTree
## Headless Ctrl+Shift+F9 tutorial reel walk: stage every stop back-to-back and wait
## long enough that a delayed close juice (0.14s) would hide a restarted guide.
## Fails if a stop stages with errors, the guide is hidden, the beat is wrong, or
## the spoken line is still truncated mid-type.
## Run: godot --headless --path . --script res://scripts/dev/tutorial_reel_walk_selftest.gd
## Expect TUTORIAL_REEL_WALK_OK.

const REEL_PATH := "res://scripts/dev/review_reel.gd"
const MAIN_SCENE := "res://scenes/main.tscn"
## ~0.4s at 60fps — well past DIM_FADE_CLOSE_S (0.14s).
const POST_SETTLE_FRAMES := 36

var failed := false
var _settled_i: int = -999
var _settled_ok: bool = false
var _settled_err: String = ""


func _initialize() -> void:
	await process_frame
	var err: Error = change_scene_to_file(MAIN_SCENE)
	if err != OK:
		_fail("could not load main scene (%s)" % err)
		_done()
		return
	for _i in 120:
		await process_frame
	var main: Node = _find_main()
	if main == null:
		_fail("main scene node missing")
		_done()
		return
	## Guard: runtime must never preload scripts/dev/*.
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if main_src.find('preload("res://scripts/dev/') >= 0:
		_fail("main.gd preloads scripts/dev/*")
		_done()
		return
	var reel_script: Script = load(REEL_PATH) as Script
	if reel_script == null or not reel_script.can_instantiate():
		_fail("review_reel.gd failed to load/instantiate")
		_done()
		return
	reel_script.call("attach", main)
	await process_frame
	await process_frame
	var reel: Node = root.get_node_or_null("ReviewReel")
	if reel == null or not reel.has_method("enter_tutorial"):
		_fail("ReviewReel did not attach / missing enter_tutorial")
		_done()
		return
	if not reel.stop_settled.is_connected(_on_settled):
		reel.stop_settled.connect(_on_settled)
	_settled_i = -999
	reel.call("enter_tutorial")
	if not await _wait_settled(reel, 0, 900):
		_fail("tutorial reel never settled stop 0")
		_done()
		return
	var stops: Array = reel.get("stops")
	if stops.is_empty():
		_fail("tutorial playlist is empty")
		_done()
		return
	print("WALK stops=", stops.size())
	for i in stops.size():
		if int(reel.get("index")) != i:
			_settled_i = -999
			reel.call("_go", i)
			if not await _wait_settled(reel, i, 900):
				_fail("stop %d never settled" % i)
				continue
		## Wait past any delayed close juice from the previous restage.
		for _k in POST_SETTLE_FRAMES:
			await process_frame
		var sid: String = str(stops[i].get("id", "?"))
		var want_beat: String = str(stops[i].get("beat", ""))
		var want_mode: String = str(stops[i].get("mode", "guided")).to_lower()
		print(
			"WALK stop ", i, " id=", sid,
			" want_beat=", want_beat, " mode=", want_mode,
			" ok=", _settled_ok, " err=", _settled_err
		)
		if not _settled_ok:
			_fail("%s staging failed: %s" % [sid, _settled_err])
			continue
		_assert_guide_visible(main, sid, want_beat, want_mode)
		_assert_caption(reel, i, sid)
	if reel.has_method("leave"):
		reel.call("leave")
	_done()


func _assert_guide_visible(main: Node, sid: String, want_beat: String, want_mode: String) -> void:
	if not bool(main.in_tutorial):
		_fail("%s: in_tutorial is false after settle" % sid)
		return
	var tut = main.tut
	if tut == null or not is_instance_valid(tut):
		_fail("%s: tutorial guide missing" % sid)
		return
	if not bool(tut.visible):
		_fail("%s: tutorial guide hidden (close race?)" % sid)
		return
	if want_mode == "popin" and not bool(tut.popin_mode):
		_fail("%s: expected pop-in mode" % sid)
	elif want_mode != "popin" and bool(tut.popin_mode):
		_fail("%s: expected guided mode, got pop-in" % sid)
	var landed: String = str(tut.beat_id)
	if want_beat != "" and landed != want_beat and not landed.begins_with(want_beat):
		_fail("%s: beat %s, wanted %s" % [sid, landed, want_beat])
		return
	## Spoken line must be complete (not mid-type "Perfec").
	if tut.has_method("is_typing") and bool(tut.is_typing()):
		_fail("%s: Nib still typing after settle" % sid)
		return
	var body = tut.get("_body")
	if body != null and "visible_characters" in body:
		var vc: int = int(body.visible_characters)
		if vc >= 0 and vc < 8:
			## Empty auto_spin lines are fine; spoken stops need real text.
			var full: String = str(tut.get("_type_full")).strip_edges()
			if full.length() >= 8:
				_fail("%s: spoken line truncated (visible_characters=%d)" % [sid, vc])
				return
	## Pop-in: toast visible, full dialogue panel (face + Next) hidden.
	if want_mode == "popin":
		if tut.has_method("is_blocking_dialogue_panel") and bool(tut.is_blocking_dialogue_panel()):
			_fail("%s: pop-in still showing blocking dialogue panel" % sid)
			return
		if tut.has_method("is_popin_toast_visible") and not bool(tut.is_popin_toast_visible()):
			_fail("%s: pop-in toast not visible" % sid)
			return
		var go = tut.get("_go")
		if go != null and bool(go.visible):
			_fail("%s: pop-in Next button still visible" % sid)
			return
		var face = tut.get("_face")
		if face != null and bool(face.visible):
			_fail("%s: pop-in still showing Nib face panel" % sid)
			return
	print("WALK ", sid, " guide OK beat=", landed, " mode=", want_mode)


func _assert_caption(reel: Node, i: int, sid: String) -> void:
	var stops: Array = reel.get("stops")
	if i < 0 or i >= stops.size():
		return
	var want_title: String = str(stops[i].get("title", ""))
	var want_look: String = str(stops[i].get("look", "")).strip_edges()
	var title_lab = reel.get("_title")
	var look_lab = reel.get("_look")
	if title_lab != null and "text" in title_lab:
		var shown_t: String = str(title_lab.text)
		if want_title != "" and shown_t.find(want_title) < 0:
			_fail("%s: caption title missing '%s' (got '%s')" % [sid, want_title, shown_t])
	if look_lab != null and "text" in look_lab and want_look != "":
		var shown_l: String = str(look_lab.text)
		## Caption may truncate long looks; match the first 40 chars.
		var needle: String = want_look.substr(0, mini(40, want_look.length()))
		if shown_l.find(needle) < 0:
			_fail("%s: caption look stale/wrong (got '%s')" % [sid, shown_l.substr(0, 80)])


func _on_settled(i: int, ok: bool, error: String) -> void:
	_settled_i = i
	_settled_ok = ok
	_settled_err = error


func _wait_settled(reel: Node, want: int, max_frames: int) -> bool:
	for _i in max_frames:
		await process_frame
		if _settled_i == want:
			return true
		if int(reel.get("index")) == want and not bool(reel.get("_running")) and bool(reel.get("active")):
			for _j in 30:
				await process_frame
				if _settled_i == want:
					return true
			_settled_i = want
			_settled_ok = bool(reel.get("stop_ok"))
			_settled_err = str(reel.get("stop_error"))
			return true
	return false


func _find_main() -> Node:
	for n in root.get_children():
		if n != null and n.has_method("_attach_review_reel"):
			return n
		if n != null:
			for c in n.get_children():
				if c != null and c.has_method("_attach_review_reel"):
					return c
	return null


func _fail(msg: String) -> void:
	failed = true
	print("FAIL ", msg)


func _done() -> void:
	print("TUTORIAL_REEL_WALK_FAIL" if failed else "TUTORIAL_REEL_WALK_OK")
	quit(1 if failed else 0)
