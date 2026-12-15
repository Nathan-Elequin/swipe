extends SceneTree
## Play-test bot referee.
## Plays scripted fights in the REAL game (no screen) and records the full
## state after every action, so the fast rules copy can be checked against it.
##
## Run (always with a throwaway save folder, see run_referee.js):
##   Godot --headless --path <repo> --script res://tools/playbot/referee.gd -- <in.json> <out.json>
##
## in.json: {"cases": [{"name": str, "hp": int, "items": [id], "monsters": [id x<=6],
##            "faces": [int], "hot": bool, "pool": [item id], "moves": int,
##            "actions": [{"do": "use", "item": id, "coin": 0|1} | {"do": "choose", "opt": id}
##            | {"do": "mark", "side": 1|-1} | {"do": "mark", "seat": n} | {"do": "mark", "pick": k}
##            | {"do": "done"}
##            | {"do": "move", "dir": 1|-1}]}]}
##
## faces: where each Spin lands, in order. Entry f means "the f-th living monster,
##   counting round the wheel" (wrapping). Every Spin of the fight uses the next
##   entry: the first one, the automatic Spin after a fight, and a Spin after a Flee.
##   The seats that were actually used are written to each step as "lands".
## pool: the items a "Draw an Item" effect can give (so the copy knows them all).
## hurt: optional list, one number per monster: HP it starts short of full (never below 1).
## hot: Berserker's coin for the whole case.

var main
var _settle_cap := 4000
var _faces: Array = []
var _face_k := 0
var _primed := false
var _primed_seat := -1
var _lands: Array = []
var _picked := -1


func _initialize() -> void:
	call_deferred("_go")


## Keep the "next Spin lands here" note ready on every frame. When the game has
## used it, write down the seat and put the next one up.
func _prime_spin() -> void:
	if _faces.is_empty():
		return
	if _primed and not main.has_meta("qa_spin_idx"):
		_lands.append(_primed_seat)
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
	_primed_seat = int(live[int(_faces[_face_k % _faces.size()]) % live.size()])
	main.set_meta("qa_spin_idx", _primed_seat)
	_primed = true


func _frames(n: int) -> void:
	for i in n:
		Engine.time_scale = 100.0
		_prime_spin()
		await process_frame


func _busy() -> bool:
	return bool(main._walker_busy) or main._wheel_busy() or bool(main._slay_busy) \
		or str(main.phase) in ["spinning", "slaying"]


## Between fights the wheel Spins again on its own a frame or two later.
func _spin_due() -> bool:
	return str(main.phase) == "ready" and int(main.hp) > 0 and main._monsters_left() > 0


func _settle() -> void:
	var calm := 0
	var k := 0
	var waited := 0
	var down_wait := 0
	while k < _settle_cap and calm < 4:
		Engine.time_scale = 100.0
		if paused:
			paused = false
		_prime_spin()
		var busy := _busy()
		if not busy and _spin_due() and waited < 240:
			waited += 1
			busy = true
		# You are at 0 HP but the game has not finished the fall yet: wait for it.
		if not busy and int(main.hp) <= 0 and str(main.phase) == "fighting" and down_wait < 240:
			down_wait += 1
			busy = true
		calm = 0 if busy else calm + 1
		await process_frame
		k += 1
	_prime_spin()


func _state(label: String) -> Dictionary:
	var wheel_out: Array = []
	for i in range(main.wheel.size()):
		var s: Dictionary = main.wheel[i]
		if str(s.get("kind", "")) != "monster":
			wheel_out.append({"seat": i, "kind": str(s.get("kind", ""))})
			continue
		wheel_out.append({
			"seat": i, "kind": "monster", "id": str(s.get("card_id", "")),
			"hp": int(s.get("hp", 0)), "atk": int(s.get("atk", 0)),
			"poison": int(s.get("poison", 0)), "fled_once": bool(s.get("fled_once", false)),
			"quiet": bool(main._is_silenced(s)),
		})
	var fighting: bool = str(main.phase) == "fighting" and int(main.facing_index) >= 0
	var hand: Array = []
	for it in main.hotbar:
		var row := {"id": str(it.get("card_id", "")), "spent": bool(it.get("spent", false)),
			"keep_after": bool(it.get("keep_after", false))}
		if fighting and not bool(it.get("spent", false)):
			# The number printed on the card, as the player sees it.
			var view: Dictionary = main._item_view(it)
			row["n"] = int(view.get("n", 0))
			row["can"] = bool(view.get("can_use", false))
			if str(it.get("shield_face", "")) != "":
				row["tag"] = str(it.get("shield_face", ""))
			elif str(it.get("card_id", "")) == "shuriken":
				row["tag"] = "left" if int(it.get("move_dir", -1)) == 1 else "right"
		hand.append(row)
	var choice: Array = []
	for o in main.pending_choice.get("options", []):
		if typeof(o) == TYPE_DICTIONARY:
			choice.append(str(o.get("id", "")))
	var lands := _lands.duplicate()
	_lands.clear()
	var picked := _picked
	_picked = -1
	var out := {
		"after": label, "phase": str(main.phase), "hp": int(main.hp), "blk": int(main.blk),
		"poison": int(main.player_poison), "facing": int(main.facing_index),
		"moves_left": int(main.moves_left), "wheel": wheel_out, "hand": hand,
		"choice": choice, "mobs_defeated": int(main.mobs_defeated),
		"hp_loss_events": int(main.hp_loss_events),
		"mark": not main.pending_mark.is_empty(),
		"lands": lands,
	}
	if picked >= 0:
		out["picked"] = picked
	return out


func _item_of(item_id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == item_id and not bool(it.get("spent", false)):
			return it
	return {}


func _run_case(c: Dictionary) -> Dictionary:
	_faces = []
	_face_k = 0
	_primed = false
	_lands = []
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	main._open_dev_test()
	await _frames(2)
	for iid in c.get("items", []):
		main._dev_add_item(str(iid), false)
	for mid in c.get("monsters", []):
		await main._dev_add_monster(str(mid), false)
	main._dev_enter()
	var w := 0
	while str(main.phase) != "ready" and w < 400:
		await _frames(1)
		w += 1
	if c.has("hp"):
		main.hp = int(c["hp"])
	# hurt: HP each monster starts short of full (never below 1), in wheel order.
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
	if main.wheel_view:
		main.wheel_view.set_meta("qa_instant", true)
	# Berserker's 50% coin: fixed per case so the copy can follow it.
	if c.has("hot"):
		main.set_meta("qa_berserker_hot", bool(c["hot"]))
	elif main.has_meta("qa_berserker_hot"):
		main.remove_meta("qa_berserker_hot")
	var steps: Array = [_state("setup")]
	_faces = c.get("faces", [int(c.get("face", 0))])
	_prime_spin()
	main._on_spin()
	await _settle()
	steps.append(_state("spin"))
	for a in c.get("actions", []):
		var what: String = str(a.get("do", ""))
		var err := ""
		match what:
			"use":
				var it := _item_of(str(a.get("item", "")))
				if it.is_empty():
					err = "item not in hand"
				else:
					# Lucky Nickel's coin: fixed by the case (the game's own test switch).
					if a.has("coin"):
						it["_force_coin"] = int(a["coin"])
					main._use_item(int(it.get("uid", -1)))
			"choose":
				var picked := {}
				for o in main.pending_choice.get("options", []):
					if typeof(o) == TYPE_DICTIONARY and str(o.get("id", "")) == str(a.get("opt", "")):
						picked = o
				if picked.is_empty():
					err = "option not offered"
				else:
					main._choose_option(picked)
			"mark":
				var n: int = main.wheel.size()
				if main.pending_mark.is_empty() or main.facing_index < 0 or n < 1:
					err = "no target prompt"
				elif a.has("pick"):
					# The k-th monster the game offers as a target for this item.
					var targets: Array = main._mark_targets(str(main.pending_mark.get("kind", "")))
					if targets.is_empty():
						err = "no target"
					else:
						_picked = int(targets[int(a["pick"]) % targets.size()])
						main._apply_mark(_picked)
				elif a.has("seat"):
					main._apply_mark(int(a["seat"]) % n)
				else:
					main._apply_mark((main.facing_index + int(a.get("side", 1)) + n) % n)
			"done":
				main._on_done()
			"move":
				main._try_move(int(a.get("dir", 1)))
			_:
				err = "unknown action"
		await _settle()
		var st := _state(what)
		if err != "":
			st["error"] = err
		steps.append(st)
		if str(main.phase) in ["defeat", "dead", "title"]:
			break
	_faces = []
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	return {"name": str(c.get("name", "")), "steps": steps}


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- in.json out.json")
		quit(2)
		return
	var f := FileAccess.open(args[0], FileAccess.READ)
	var spec: Dictionary = JSON.parse_string(f.get_as_text())
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	var out: Array = []
	for c in spec.get("cases", []):
		out.append(await _run_case(c))
		print("REFEREE case done: ", c.get("name", ""))
	var o := FileAccess.open(args[1], FileAccess.WRITE)
	o.store_string(JSON.stringify({"cases": out}, "  "))
	o.close()
	print("REFEREE wrote ", args[1])
	quit(0)
