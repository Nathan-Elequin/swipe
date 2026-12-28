extends SceneTree
## Live Domino-beat Reduce Motion: no AbilityLink travel arcs on the whole chain.
##   godot --headless --path . --script res://scripts/dev/domino_beat_reduce_motion_selftest.gd
## Expect: DOMINO_BEAT_REDUCE_MOTION_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const ABILITY_LINK := preload("res://scripts/fx/ability_link.gd")

var lib
var fails: int = 0
var _links_seen: int = 0
var _watching: Node = null


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _is_ability_link(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.get_script() == ABILITY_LINK:
		return true
	if node.has_meta("domino_fx"):
		return true
	var sn: String = str(node.get_script())
	return sn.find("ability_link.gd") >= 0


func _count_ability_links(host: Node) -> int:
	if host == null:
		return 0
	var n: int = 0
	for c in host.get_children():
		if c is Node and _is_ability_link(c as Node):
			n += 1
	return n


func _on_child_entered(node: Node) -> void:
	if _is_ability_link(node):
		_links_seen += 1


func _watch_start(host: Node) -> void:
	_links_seen = 0
	_watching = host
	if host != null and not host.child_entered_tree.is_connected(_on_child_entered):
		host.child_entered_tree.connect(_on_child_entered)


func _watch_stop() -> void:
	if _watching != null and is_instance_valid(_watching):
		if _watching.child_entered_tree.is_connected(_on_child_entered):
			_watching.child_entered_tree.disconnect(_on_child_entered)
	_watching = null


func _set_reduce_motion(main: Node, on: bool) -> void:
	if main.settings_ui != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = on
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = on
	if "reduce_motion" in main:
		main.reduce_motion = on


func _clear_qa_instant(main: Node) -> void:
	if main.wheel_view != null and main.wheel_view.has_meta("qa_instant"):
		main.wheel_view.remove_meta("qa_instant")


func _source_radiate_gates_rm() -> bool:
	var f := FileAccess.open("res://scripts/main.gd", FileAccess.READ)
	if f == null:
		return false
	var src: String = f.get_as_text()
	var i: int = src.find("func _radiate_line(")
	if i < 0:
		return false
	var body: String = src.substr(i, 2200)
	return body.find("skip_causal_motion") >= 0 or body.find("reduce_motion_on") >= 0


func _initialize() -> void:
	_check(_source_radiate_gates_rm(), "_radiate_line gates Reduce Motion (AbilityLink)")
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	_clear_qa_instant(main)

	## Direct radiate under Reduce Motion: no AbilityLink child.
	_set_reduce_motion(main, true)
	_check(JUICE.reduce_motion_on(main), "juice sees Reduce Motion on")
	var before: int = _count_ability_links(main)
	_watch_start(main)
	await main._radiate_line(Vector2(100, 100), Vector2(400, 200), Color.WHITE, 0.16, false, false, 0, "", 0.22, 1.0)
	await process_frame
	_watch_stop()
	_check(_links_seen == 0 and _count_ability_links(main) == before, "direct _radiate_line creates no AbilityLink under RM")

	## Direct radiate with Reduce Motion off: AbilityLink appears.
	_set_reduce_motion(main, false)
	_check(not JUICE.reduce_motion_on(main), "juice sees Reduce Motion off")
	_watch_start(main)
	await main._radiate_line(
		Vector2(120, 120), Vector2(420, 220), Color("e8c070"), 0.12, false, false, 0, "", 0.2, 1.0
	)
	await process_frame
	_watch_stop()
	_check(_links_seen > 0, "AbilityLink still draws when Reduce Motion is off (seen=%d)" % _links_seen)

	## Full 3-step On-Spin chain under Reduce Motion: never spawn AbilityLink.
	_set_reduce_motion(main, true)
	_check(JUICE.reduce_motion_on(main), "RM still on before chain")
	lib.stage(
		["golem", "hydra", "ogre", "fairweather", "poison_frog", "bandit"],
		"poison_frog",
		["cleaver", "shield", "net", "sai", "helmet", "da_boot"]
	)
	main.in_delve = true
	main.hp = 14
	main.blk = 4
	for i in main.wheel.size():
		var id: String = str(main.wheel[i].get("card_id", ""))
		if id == "golem" or id == "ogre" or id == "bandit":
			main.wheel[i]["hp"] = 40
	_clear_qa_instant(main)
	var poison_before: int = int(main.player_poison)
	_watch_start(main)
	var stuck: String = await lib.spin_onto("poison_frog", 45.0)
	for _m in 20:
		await process_frame
	_watch_stop()
	_check(stuck == "", "spin_onto settled (stuck=%s)" % stuck)
	_check(not bool(main.get("_on_spin_stack_open")), "On-Spin stack closed after RM chain")
	_check(_links_seen == 0, "3-step RM chain never created AbilityLink arcs (seen=%d)" % _links_seen)
	var log_txt: String = lib.log_text()
	var saw_rules: bool = (
		log_txt.find("Hungry Heads") >= 0
		or log_txt.find("Fairweather") >= 0
		or int(main.player_poison) > poison_before
	)
	_check(saw_rules, "On-Spin rules still ran under RM")
	_set_reduce_motion(main, false)

	print("DOMINO_BEAT_REDUCE_MOTION_OK" if fails == 0 else "DOMINO_BEAT_REDUCE_MOTION_FAIL")
	print("FAILS=", fails)
	quit(0 if fails == 0 else 1)
