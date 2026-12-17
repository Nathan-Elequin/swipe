extends SceneTree
## Pillar 2 — Pre-Click Hover Telegraphing selftest.
## Run: godot --headless --path . --script res://scripts/dev/hover_telegraph_selftest.gd


const HOVER := preload("res://scripts/fx/hover_telegraph.gd")
const ARROW := preload("res://scripts/ui/move_arrow.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_move_arrow_signals() or failed
	failed = _check_hover_module_lifecycle() or failed
	failed = _check_move_lurker_link() or failed
	failed = _check_minotaur_full_block_only() or failed
	failed = _check_spin_threats_only() or failed
	failed = _check_no_engine_timescale() or failed
	failed = _check_reduce_motion_path() or failed
	failed = _check_take_heal_telegraph_gates() or failed
	if failed:
		print("hover_telegraph_selftest: FAIL")
		quit(1)
		return
	print("hover_telegraph_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _check_move_arrow_signals() -> bool:
	var failed := false
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/move_arrow.gd")
	failed = _check(failed, "arrow_hovered signal declared", src.find("signal arrow_hovered(dir: int)") >= 0) or failed
	failed = _check(failed, "arrow_unhovered signal declared", src.find("signal arrow_unhovered(dir: int)") >= 0) or failed
	var arrow = ARROW.new()
	failed = _check(failed, "move_arrow has arrow_hovered", arrow.has_signal("arrow_hovered")) or failed
	failed = _check(failed, "move_arrow has arrow_unhovered", arrow.has_signal("arrow_unhovered")) or failed
	var got := {"h": -999, "u": -999}
	arrow.arrow_hovered.connect(func(d: int) -> void: got["h"] = d)
	arrow.arrow_unhovered.connect(func(d: int) -> void: got["u"] = d)
	arrow.pointing = -1
	arrow.disabled = false
	arrow.visible = true
	arrow._on_mouse_entered_arrow()
	failed = _check(failed, "left arrow hover emits +1", int(got["h"]) == 1) or failed
	arrow._on_mouse_exited_arrow()
	failed = _check(failed, "left arrow unhover emits +1", int(got["u"]) == 1) or failed
	arrow.pointing = 1
	got["h"] = -999
	arrow._on_mouse_entered_arrow()
	failed = _check(failed, "right arrow hover emits -1", int(got["h"]) == -1) or failed
	arrow.disabled = true
	got["h"] = -999
	arrow._on_mouse_entered_arrow()
	failed = _check(failed, "disabled arrow does not emit hover", int(got["h"]) == -999) or failed
	arrow.free()
	return failed


func _check_hover_module_lifecycle() -> bool:
	var failed := false
	var host := Node2D.new()
	root.add_child(host)
	var tele = HOVER.new()
	host.add_child(tele)
	failed = _check(failed, "hover_telegraph starts empty", not tele.is_showing() and tele.link_count() == 0) or failed
	tele.show_links([
		{"from": Vector2(10, 10), "to": Vector2(100, 100), "color": HOVER.WARN, "label": "−2"},
		{"from": Vector2(20, 20), "to": Vector2(80, 80), "color": HOVER.GOOD, "label": "+2"},
	], [0, 1], [{"pos": Vector2(50, 50), "color": HOVER.GOOD, "label": "+2"}])
	failed = _check(failed, "show_links activates", tele.is_showing() and tele.link_count() == 2) or failed
	failed = _check(failed, "seat pulse tracked", tele.seat_count() == 2) or failed
	tele.clear()
	failed = _check(failed, "clear drops links", not tele.is_showing() and tele.link_count() == 0 and tele.seat_count() == 0) or failed
	## No leaked children beyond the telegraph itself under host.
	failed = _check(failed, "no leaked child nodes", host.get_child_count() == 1) or failed
	tele.queue_free()
	host.queue_free()
	return failed


func _monster(id: String, hp: int = 4, atk: int = 3) -> Dictionary:
	return {"kind": "monster", "card_id": id, "hp": hp, "atk": atk, "name": id}


func _item(id: String, uid: int, extra: Dictionary = {}) -> Dictionary:
	var it := {"card_id": id, "uid": uid, "spent": false, "name": id}
	for k in extra.keys():
		it[k] = extra[k]
	return it


func _check_move_lurker_link() -> bool:
	var failed := false
	var wheel: Array = [_monster("goblin"), _monster("lurker"), _monster("quicksand_crab")]
	var hotbar: Array = [_item("shardplate", 7)]
	var spec: Dictionary = HOVER.move_links_spec(wheel, hotbar, 0, 1, 2)
	var kinds: Array = []
	for e in spec.get("entries", []):
		kinds.append(str(e.get("kind", "")))
	failed = _check(failed, "move+lurker entry", kinds.has("lurker")) or failed
	failed = _check(failed, "move+crab entry", kinds.has("quicksand_crab")) or failed
	failed = _check(failed, "left move+captain wheel", kinds.has("shardplate")) or failed
	var right: Dictionary = HOVER.move_links_spec(wheel, hotbar, 0, -1, 2)
	var rkinds: Array = []
	for e2 in right.get("entries", []):
		rkinds.append(str(e2.get("kind", "")))
	failed = _check(failed, "right move skips captain wheel", not rkinds.has("shardplate")) or failed
	## Bear Trap / Anvil on destination.
	var wheel2: Array = [_monster("goblin"), _monster("bear_trap"), _monster("anvil", 6, 6)]
	var to_trap: Dictionary = HOVER.move_links_spec(wheel2, [], 0, 1, 1)
	var tk: Array = []
	for e3 in to_trap.get("entries", []):
		tk.append(str(e3.get("kind", "")))
	failed = _check(failed, "move onto bear trap", tk.has("bear_trap")) or failed
	var to_anvil: Dictionary = HOVER.move_links_spec(wheel2, [], 1, 1, 1)
	var ak: Array = []
	for e4 in to_anvil.get("entries", []):
		ak.append(str(e4.get("kind", "")))
	failed = _check(failed, "move onto anvil", ak.has("anvil")) or failed
	return failed


func _check_minotaur_full_block_only() -> bool:
	var failed := false
	failed = _check(failed, "full block true when gain covers atk", HOVER.block_would_be_full(0, 3, 3, false)) or failed
	failed = _check(failed, "partial block false", not HOVER.block_would_be_full(0, 2, 5, false)) or failed
	failed = _check(failed, "pierce never full-block telegraph", not HOVER.block_would_be_full(10, 5, 3, true)) or failed
	var wheel: Array = [_monster("minotaur", 5, 4), _monster("eel", 3, 2)]
	var shield := _item("shield", 1)
	## Facing Minotaur, Block 3 with blk 1 → full (1+3>=4).
	var full: Dictionary = HOVER.item_links_spec(wheel, [], 0, shield, 1, true, false, 3, 0)
	var kinds: Array = []
	for e in full.get("entries", []):
		kinds.append(str(e.get("kind", "")))
	failed = _check(failed, "minotaur on full block hover", kinds.has("minotaur")) or failed
	var partial: Dictionary = HOVER.item_links_spec(wheel, [], 0, shield, 0, true, false, 2, 0)
	var pk: Array = []
	for e2 in partial.get("entries", []):
		pk.append(str(e2.get("kind", "")))
	failed = _check(failed, "minotaur skipped on partial block", not pk.has("minotaur")) or failed
	## Facing Eel always warns on Block gain.
	var eel: Dictionary = HOVER.item_links_spec(wheel, [], 1, shield, 0, true, false, 2, 1)
	var ek: Array = []
	for e3 in eel.get("entries", []):
		ek.append(str(e3.get("kind", "")))
	failed = _check(failed, "eel on block hover", ek.has("eel")) or failed
	return failed


func _check_spin_threats_only() -> bool:
	var failed := false
	var wheel: Array = [
		_monster("speed_demon"),
		_monster("plague_doctor"),
		_monster("lurker"),
		_monster("spider_queen"),
		_monster("oligarch"),
		_monster("cleric"),
	]
	var hotbar: Array = [
		_item("cursed_scroll", 2),
		_item("boomerang", 3),
		_item("marble", 4),
		_item("spinning_top", 5),
		_item("hex", 6),
		_item("exhaustion", 8),
		_item("exhaustion", 9),
	]
	var threat: Dictionary = HOVER.spin_threat_ids(wheel, hotbar, 3, 2)
	var kinds: Dictionary = threat.get("kinds", {})
	for id in ["speed_demon", "plague_doctor", "spider_queen", "oligarch", "cursed_scroll", "player_poison"]:
		failed = _check(failed, "spin includes %s" % id, kinds.has(id)) or failed
	failed = _check(failed, "is_spin_threat collector", HOVER.is_spin_threat_id("collector")) or failed
	failed = _check(failed, "spin excludes lurker", not kinds.has("lurker")) or failed
	failed = _check(failed, "is_spin_threat rejects lurker", not HOVER.is_spin_threat_id("lurker")) or failed
	for benign in ["cleric", "boomerang", "marble", "spinning_top", "hex"]:
		failed = _check(failed, "spin excludes %s" % benign, not kinds.has(benign)) or failed
		failed = _check(failed, "is_spin_threat rejects %s" % benign, not HOVER.is_spin_threat_id(benign)) or failed
	return failed


func _check_no_engine_timescale() -> bool:
	var failed := false
	for path in [
		"res://scripts/fx/hover_telegraph.gd",
		"res://scripts/ui/move_arrow.gd",
		"res://scripts/boss_wheel.gd",
	]:
		var src: String = FileAccess.get_file_as_string(path)
		failed = _check(
			failed,
			"%s never assigns Engine.time_scale" % path.get_file(),
			src.find("Engine.time_scale =") < 0 and src.find("Engine.time_scale=") < 0
		) or failed
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main wires HOVER_TELEGRAPH", main_src.find("HOVER_TELEGRAPH") >= 0) or failed
	failed = _check(failed, "main has _clear_hover_telegraph", main_src.find("func _clear_hover_telegraph") >= 0) or failed
	failed = _check(failed, "main has move arrow hover hook", main_src.find("func _on_move_arrow_hovered") >= 0) or failed
	var wheel_src: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	failed = _check(failed, "boss_wheel keeps SPIN_DURATION 1.56", wheel_src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	failed = _check(
		failed,
		"boss_wheel hover seats separate from straight shot",
		wheel_src.find("func set_hover_telegraph_seats") >= 0 and wheel_src.find("func set_straight_shot_seats") >= 0
	) or failed
	return failed


func _check_reduce_motion_path() -> bool:
	var failed := false
	var tele = HOVER.new()
	root.add_child(tele)
	tele.set_reduce_motion(true)
	tele.show_links([{"from": Vector2.ZERO, "to": Vector2(40, 40), "color": HOVER.WARN, "label": "−1"}], [0], [])
	failed = _check(failed, "reduce_motion still shows static link", tele.is_showing()) or failed
	failed = _check(
		failed,
		"JuiceUi.reduce_motion_enabled exists",
		FileAccess.get_file_as_string("res://scripts/fx/juice_ui.gd").find("static func reduce_motion_enabled") >= 0
	) or failed
	var src: String = FileAccess.get_file_as_string("res://scripts/fx/hover_telegraph.gd")
	failed = _check(failed, "hover_telegraph honors reduce_motion", src.find("reduce_motion") >= 0) or failed
	tele.clear()
	tele.queue_free()
	return failed


func _check_take_heal_telegraph_gates() -> bool:
	var failed := false
	var wheel: Array = [{"kind": "monster", "card_id": "goblin", "hp": 3, "atk": 4}]
	var hotbar: Array = [
		{"uid": 1, "card_id": "healing_potion", "spent": false},
		{"uid": 2, "card_id": "pacemaker", "spent": false},
	]
	var kinds := func(spec: Dictionary) -> Array:
		var out: Array = []
		for e in spec.get("entries", []):
			out.append(str(e.get("kind", "")))
		return out
	var lethal: Dictionary = HOVER.take_links_spec(wheel, hotbar, 0, 3, 4)
	failed = _check(failed, "revival Heal when Take would kill", kinds.call(lethal).has("revival_potion")) or failed
	var survive: Dictionary = HOVER.take_links_spec(wheel, hotbar, 0, 6, 4)
	failed = _check(failed, "no revival Heal when Take would not kill", not kinds.call(survive).has("revival_potion")) or failed
	var exact2: Dictionary = HOVER.take_links_spec(wheel, hotbar, 0, 6, 2)
	failed = _check(failed, "pacemaker Heal when Take is exactly 2", kinds.call(exact2).has("pacemaker")) or failed
	failed = _check(failed, "no pacemaker Heal when Take is 4", not kinds.call(lethal).has("pacemaker")) or failed
	return failed
