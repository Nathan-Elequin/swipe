extends SceneTree
## Headless Ctrl+F9 Will-unlock reel walk: attach, enter playlist, wait for each stop to settle.
## Run: godot --headless --path . --script res://scripts/dev/will_unlock_reel_walk_selftest.gd
## Expect WILL_UNLOCK_REEL_WALK_OK.

const REEL_PATH := "res://scripts/dev/review_reel.gd"
const MAIN_SCENE := "res://scenes/main.tscn"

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
	for _i in 90:
		await process_frame
	var main: Node = _find_main()
	if main == null:
		_fail("main scene node missing")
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
	if reel == null or not reel.has_method("enter_will_unlock"):
		_fail("ReviewReel did not attach")
		_done()
		return
	if not reel.stop_settled.is_connected(_on_settled):
		reel.stop_settled.connect(_on_settled)
	_settled_i = -999
	reel.call("enter_will_unlock")
	## Wait for stop 0 to settle.
	if not await _wait_settled(reel, 0, 600):
		_fail("will-unlock reel never settled stop 0")
		_done()
		return
	var stops: Array = reel.get("stops")
	if stops.is_empty():
		_fail("will-unlock playlist is empty")
		_done()
		return
	print("WALK stops=", stops.size())
	for i in stops.size():
		if int(reel.get("index")) != i:
			_settled_i = -999
			reel.call("_go", i)
			if not await _wait_settled(reel, i, 600):
				_fail("stop %d never settled" % i)
				continue
		## Extra frames so deferred tip re-pin and talk bar paint settle.
		for _k in 30:
			await process_frame
		var sid: String = str(stops[i].get("id", "?"))
		print(
			"WALK stop ", i, " id=", sid,
			" ok=", _settled_ok, " err=", _settled_err
		)
		if not _settled_ok:
			_fail("%s staging failed: %s" % [sid, _settled_err])
			continue
		if sid == "will_return_mission":
			var cabin = main.get("home_cabin")
			var dialog = cabin.get("_dialog") if cabin != null else null
			var open_ok: bool = dialog != null and bool(dialog.visible)
			if dialog != null and dialog.has_method("is_open"):
				open_ok = bool(dialog.is_open())
			if not open_ok:
				_fail("return-mission stop: talk bar not open")
			else:
				var body: String = str(dialog.get("_full")) if dialog.get("_full") != null else ""
				if body.find("Grandpa's Will") < 0:
					_fail("return-mission stop: talk bar missing Grandpa's Will")
				else:
					print("WALK return-mission talk OK: ", body.substr(0, 100))
		elif sid == "will_doc_cabin":
			var cabin2 = main.get("home_cabin")
			var will_n = cabin2.get("_will") if cabin2 != null else null
			if will_n == null or not bool(will_n.visible):
				_fail("will cover stop: Will overlay not visible")
			elif will_n.has_method("cover_visible") and not bool(will_n.cover_visible()):
				_fail("will cover stop: ledger showing instead of cover")
			else:
				print("WALK will cover OK")
		elif sid == "will_locked_arch":
			var rx = main.get("rope_exit")
			if rx == null:
				_fail("locked-arch stop: rope exit missing")
			elif bool(rx.get("_portal_alive")):
				_fail("locked-arch stop: portal still alive")
			else:
				var tip = rx.get("_hover_tip")
				var tip_on: bool = tip != null and bool(tip.visible)
				if not tip_on:
					_fail("locked-arch stop: tip not visible after settle")
				else:
					print("WALK locked arch OK tip_visible=true")

	if reel.has_method("leave"):
		reel.call("leave")
	_done()


func _on_settled(i: int, ok: bool, error: String) -> void:
	_settled_i = i
	_settled_ok = ok
	_settled_err = error


func _wait_settled(reel: Node, want: int, max_frames: int) -> bool:
	for _i in max_frames:
		await process_frame
		if _settled_i == want:
			return true
		## Also accept if the reel already painted this stop and is idle.
		if int(reel.get("index")) == want and not bool(reel.get("_running")) and bool(reel.get("active")):
			## Give stop_settled a couple more frames to fire.
			for _j in 30:
				await process_frame
				if _settled_i == want:
					return true
			## Fallback: read stop_ok from the reel itself.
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
	print("WILL_UNLOCK_REEL_WALK_FAIL" if failed else "WILL_UNLOCK_REEL_WALK_OK")
	quit(1 if failed else 0)
