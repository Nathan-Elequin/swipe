extends SceneTree
## Fight clip recorder (developer only, never shipped: tools/ is not exported).
## Replays ONE scripted fight in the real game at normal speed and saves every
## drawn frame as a PNG. make_clip.js runs it with a throwaway save folder and
## turns the frames into an mp4 when ffmpeg is on PATH.
##
## The fight script is the play-test bot's case format (see tools/playbot/referee.gd):
##   {"name", "hp", "items": [id], "monsters": [id], "faces": [int], "moves", "hurt",
##    "hot", "pool", "actions": [{"do": "use"|"choose"|"mark"|"done"|"move", ...}]}
##
## Frames need a real renderer. Under --headless Godot draws nothing, so this script
## refuses to run there. make_clip.js opens a normal window (it can sit off screen).
##
## Run through make_clip.js, not by hand (save safety):
##   node tools/clips/make_clip.js <fight.json> [--case NAME] [--out DIR]
## Direct form, for reference:
##   Godot --path <repo> --resolution 1280x720 --fixed-fps 30 \
##     --script res://tools/clips/clip_recorder.gd -- <case.json> <frames dir> [fps] [hold_s] [max_frames]

var main
var _faces: Array = []
var _face_k := 0
var _primed := false
var _out_dir := ""
var _frame := 0
var _max_frames := 1800
var _hold_frames := 18
var _full := false


func _initialize() -> void:
	call_deferred("_go")


## Same "next Spin lands here" note as the referee, so the clip shows the recorded Spins.
func _prime_spin() -> void:
	if _faces.is_empty():
		return
	if _primed and not main.has_meta("qa_spin_idx"):
		_face_k += 1
		_primed = false
	var live: Array = []
	for i in range(main.wheel.size()):
		var s: Dictionary = main.wheel[i]
		if str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
			live.append(i)
	if live.is_empty():
		if main.has_meta("qa_spin_idx"):
			main.remove_meta("qa_spin_idx")
		_primed = false
		return
	main.set_meta("qa_spin_idx", int(live[int(_faces[_face_k % _faces.size()]) % live.size()]))
	_primed = true


## One drawn frame: let the game step once, then save what is on screen.
func _tick(record: bool = true) -> void:
	_prime_spin()
	if paused:
		paused = false
	await RenderingServer.frame_post_draw
	if not record or _out_dir == "" or _full:
		return
	if _frame >= _max_frames:
		_full = true
		print("CLIP frame cap reached (%d); the rest of the fight is not recorded" % _max_frames)
		return
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_png("%s/frame_%05d.png" % [_out_dir, _frame])
		_frame += 1


func _hold(n: int) -> void:
	for i in n:
		await _tick()


func _busy() -> bool:
	return bool(main._walker_busy) or main._wheel_busy() or bool(main._slay_busy) \
		or str(main.phase) in ["spinning", "slaying"]


func _spin_due() -> bool:
	return str(main.phase) == "ready" and int(main.hp) > 0 and main._monsters_left() > 0


## Wait (recording) until the game is calm, then hold a moment so a viewer can read it.
func _settle() -> void:
	var calm := 0
	var k := 0
	var waited := 0
	var down_wait := 0
	while k < 1200 and calm < 4:
		var busy := _busy()
		if not busy and _spin_due() and waited < 240:
			waited += 1
			busy = true
		if not busy and int(main.hp) <= 0 and str(main.phase) == "fighting" and down_wait < 240:
			down_wait += 1
			busy = true
		calm = 0 if busy else calm + 1
		await _tick()
		k += 1
	await _hold(_hold_frames)


func _item_of(item_id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == item_id and not bool(it.get("spent", false)):
			return it
	return {}


func _setup_case(c: Dictionary) -> void:
	main._open_dev_test()
	for i in 2:
		await _tick(false)
	for iid in c.get("items", []):
		main._dev_add_item(str(iid), false)
	for mid in c.get("monsters", []):
		await main._dev_add_monster(str(mid), false)
	main._dev_enter()
	var w := 0
	while str(main.phase) != "ready" and w < 600:
		await _tick(false)
		w += 1
	if c.has("hp"):
		main.hp = int(c["hp"])
	var hurt: Array = c.get("hurt", [])
	for hi in range(mini(hurt.size(), main.wheel.size())):
		var d: int = int(hurt[hi])
		if d <= 0 or str(main.wheel[hi].get("kind", "")) != "monster":
			continue
		var h0: int = int(main.wheel[hi].get("hp", 0))
		if h0 > 1:
			main.wheel[hi]["hp"] = maxi(1, h0 - d)
			main.wheel[hi]["hp_locked"] = true
	if not hurt.is_empty():
		main._sync_wheel_stats()
	if c.has("moves"):
		main.moves_left = int(c["moves"])
	if c.has("pool"):
		var pool: Array = []
		for pid in c["pool"]:
			pool.append(str(pid))
		main.item_pool = pool
	if c.has("hot"):
		main.set_meta("qa_berserker_hot", bool(c["hot"]))
	## Let the room finish drawing before the first recorded frame.
	for i in 20:
		await _tick(false)


func _play(c: Dictionary) -> void:
	_faces = c.get("faces", [int(c.get("face", 0))])
	_face_k = 0
	_primed = false
	await _hold(_hold_frames * 2)
	_prime_spin()
	main._on_spin()
	await _settle()
	for a in c.get("actions", []):
		if _full:
			break
		var what: String = str(a.get("do", ""))
		match what:
			"use":
				var it := _item_of(str(a.get("item", "")))
				if it.is_empty():
					print("CLIP skip: %s is not in hand" % str(a.get("item", "")))
					continue
				if a.has("coin"):
					it["_force_coin"] = int(a["coin"])
				main._use_item(int(it.get("uid", -1)))
			"choose":
				var picked := {}
				for o in main.pending_choice.get("options", []):
					if typeof(o) == TYPE_DICTIONARY and str(o.get("id", "")) == str(a.get("opt", "")):
						picked = o
				if picked.is_empty():
					print("CLIP skip: option %s not offered" % str(a.get("opt", "")))
					continue
				main._choose_option(picked)
			"mark":
				var n: int = main.wheel.size()
				if main.pending_mark.is_empty() or main.facing_index < 0 or n < 1:
					print("CLIP skip: no target prompt")
					continue
				if a.has("pick"):
					var targets: Array = main._mark_targets(str(main.pending_mark.get("kind", "")))
					if targets.is_empty():
						continue
					main._apply_mark(int(targets[int(a["pick"]) % targets.size()]))
				elif a.has("seat"):
					main._apply_mark(int(a["seat"]) % n)
				else:
					main._apply_mark((main.facing_index + int(a.get("side", 1)) + n) % n)
			"done":
				main._on_done()
			"move":
				main._try_move(int(a.get("dir", 1)))
			_:
				print("CLIP skip: unknown action %s" % what)
				continue
		await _settle()
		if str(main.phase) in ["defeat", "dead", "title"]:
			break
	## The last moment stays up a little longer.
	await _hold(_hold_frames * 3)


func _go() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("CLIP needs a window: Godot draws no frames under --headless.")
		quit(3)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- case.json frames_dir [fps] [hold_seconds] [max_frames]")
		quit(2)
		return
	var f := FileAccess.open(args[0], FileAccess.READ)
	if f == null:
		push_error("CLIP cannot read %s" % args[0])
		quit(2)
		return
	var spec = JSON.parse_string(f.get_as_text())
	var c: Dictionary = {}
	if typeof(spec) == TYPE_DICTIONARY:
		if spec.has("cases") and typeof(spec["cases"]) == TYPE_ARRAY and not spec["cases"].is_empty():
			c = spec["cases"][0]
		else:
			c = spec
	if c.is_empty():
		push_error("CLIP: no fight in %s" % args[0])
		quit(2)
		return
	_out_dir = args[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var fps: int = 30
	if args.size() >= 3:
		fps = maxi(1, int(args[2]))
	_hold_frames = maxi(1, int(0.6 * fps))
	if args.size() >= 4:
		_hold_frames = maxi(1, int(float(args[3]) * fps))
	if args.size() >= 5:
		_max_frames = maxi(1, int(args[4]))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await _tick(false)
	await _setup_case(c)
	await _play(c)
	print("CLIP wrote %d frames to %s" % [_frame, _out_dir])
	quit(0)
