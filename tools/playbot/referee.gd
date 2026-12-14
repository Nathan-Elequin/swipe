extends SceneTree
## Play-test bot referee.
## Plays scripted fights in the REAL game (no screen) and records the full
## state after every action, so the fast rules copy can be checked against it.
##
## Run (always with a throwaway save folder, see run_referee.js):
##   Godot --headless --path <repo> --script res://tools/playbot/referee.gd -- <in.json> <out.json>
##
## in.json: {"cases": [{"name": str, "hp": int, "items": [id], "monsters": [id x<=6],
##            "face": seat, "actions": [{"do": "use", "item": id} | {"do": "choose", "opt": id}
##            | {"do": "mark", "side": 1|-1} | {"do": "done"} | {"do": "move", "dir": 1|-1} | {"do": "spin", "face": seat}]}]}

var main
var _settle_cap := 4000


func _initialize() -> void:
	call_deferred("_go")


func _frames(n: int) -> void:
	for i in n:
		Engine.time_scale = 100.0
		await process_frame


func _busy() -> bool:
	return bool(main._walker_busy) or main._wheel_busy() or bool(main._slay_busy) \
		or str(main.phase) in ["spinning", "slaying"]


func _settle() -> void:
	var calm := 0
	var k := 0
	while k < _settle_cap and calm < 3:
		Engine.time_scale = 100.0
		if paused:
			paused = false
		calm = 0 if _busy() else calm + 1
		await process_frame
		k += 1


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
		})
	var hand: Array = []
	for it in main.hotbar:
		hand.append({"id": str(it.get("card_id", "")), "spent": bool(it.get("spent", false)),
			"keep_after": bool(it.get("keep_after", false))})
	var choice: Array = []
	for o in main.pending_choice.get("options", []):
		if typeof(o) == TYPE_DICTIONARY:
			choice.append(str(o.get("id", "")))
	return {
		"after": label, "phase": str(main.phase), "hp": int(main.hp), "blk": int(main.blk),
		"poison": int(main.player_poison), "facing": int(main.facing_index),
		"moves_left": int(main.moves_left), "wheel": wheel_out, "hand": hand,
		"choice": choice, "mobs_defeated": int(main.mobs_defeated),
		"hp_loss_events": int(main.hp_loss_events),
		"mark": not main.pending_mark.is_empty(),
	}


func _uid_of(item_id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == item_id and not bool(it.get("spent", false)):
			return int(it.get("uid", -1))
	return -1


func _run_case(c: Dictionary) -> Dictionary:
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
	if main.wheel_view:
		main.wheel_view.set_meta("qa_instant", true)
	# Berserker's 50% coin: fixed per case so the copy can follow it.
	if c.has("hot"):
		main.set_meta("qa_berserker_hot", bool(c["hot"]))
	elif main.has_meta("qa_berserker_hot"):
		main.remove_meta("qa_berserker_hot")
	var steps: Array = [_state("setup")]
	main.set_meta("qa_spin_idx", int(c.get("face", 0)))
	main._on_spin()
	await _settle()
	steps.append(_state("spin"))
	for a in c.get("actions", []):
		var what: String = str(a.get("do", ""))
		var err := ""
		match what:
			"use":
				var uid := _uid_of(str(a.get("item", "")))
				if uid < 0:
					err = "item not in hand"
				else:
					main._use_item(uid)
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
				if main.pending_mark.is_empty() or main.facing_index < 0 or n < 2:
					err = "no target prompt"
				else:
					main._apply_mark((main.facing_index + int(a.get("side", 1)) + n) % n)
			"done":
				main._on_done()
			"move":
				main._try_move(int(a.get("dir", 1)))
			"spin":
				main.set_meta("qa_spin_idx", int(a.get("face", 0)))
				main._on_spin()
			_:
				err = "unknown action"
		await _settle()
		var st := _state(what)
		if err != "":
			st["error"] = err
		steps.append(st)
		if str(main.phase) in ["defeat", "dead", "title"]:
			break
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
