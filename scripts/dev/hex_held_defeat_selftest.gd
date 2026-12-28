extends SceneTree
## Hex (and other Defeats that never lower HP) must still Defeat the monster,
## after this Spin's other On Spin effects and before any bonus Spin.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var fails: int = 0

func _check(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		fails += 1
		print("FAIL ", msg)

func _lines(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for raw in text.split("\n"):
		var s := str(raw).strip_edges()
		if s != "":
			out.append(s)
	return out

func _first(lines: PackedStringArray, needle: String) -> int:
	for i in lines.size():
		if lines[i].find(needle) >= 0:
			return i
	return -1

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	await _hex_case("loner", ["mimic", "minotaur", "shadow_puppet", "prism", "loner", "scorpion"])
	await _hex_case("scorpion", ["mimic", "minotaur", "shadow_puppet", "prism", "loner", "scorpion"])
	await _hex_case("goblin", ["goblin", "bandit", "bushido", "bear_trap", "skeleton", "slime"])
	await _hex_fairweather()
	await _hex_sandbag()
	await _boot_case()
	await _boot_during_stack()
	print("FAILS=", fails)
	print("HEX_HELD_DEFEAT_OK" if fails == 0 else "HEX_HELD_DEFEAT_FAIL")
	quit(0 if fails == 0 else 1)

func _prime_hex() -> void:
	for it in lib.main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "hex":
			it["hex_n"] = 1

func _hex_case(target: String, wheel: Array) -> void:
	var main: Node = lib.main
	lib.stage(wheel, target, ["hex"])
	main.in_delve = true
	_prime_hex()
	lib.log_clear()
	await lib.spin_onto(target)
	for i in 90:
		await process_frame
	var seat: int = lib.seat_of(target)
	print("HEX ", target, " seat=", seat, " phase=", main.phase)
	print(lib.log_text())
	_check(seat < 0, "Hex defeated " + target)
	_check(not main._on_spin_stack_open, "Hex stack closed " + target)
	_check(not main._on_spin_held_slay, "Hex held Defeat consumed " + target)

func _hex_fairweather() -> void:
	var main: Node = lib.main
	lib.stage(["fairweather", "bushido", "bear_trap", "bandit", "goblin", "slime"], "fairweather", ["hex"])
	main.in_delve = true
	_prime_hex()
	lib.log_clear()
	await lib.spin_onto("fairweather")
	for i in 120:
		await process_frame
	var text: String = lib.log_text()
	print("HEX FAIRWEATHER LOG")
	print(text)
	var lines := _lines(text)
	var fw := -1
	var defeated := -1
	for i in lines.size():
		if fw < 0 and lines[i].find("Fairweather") >= 0 and lines[i].find("+2 HP") >= 0:
			fw = i
		if defeated < 0 and lines[i].begins_with("Defeated"):
			defeated = i
	_check(lib.seat_of("fairweather") < 0, "Hex defeated Fairweather")
	_check(fw >= 0, "Fairweather On Spin happened")
	_check(fw >= 0 and defeated >= 0 and fw < defeated, "Fairweather On Spin before Hex Defeat")

func _hex_sandbag() -> void:
	var main: Node = lib.main
	lib.stage(["sandbag", "fairweather", "bushido", "bear_trap", "bandit", "goblin"], "sandbag", ["hex"])
	main.in_delve = true
	_prime_hex()
	var sb: int = lib.seat_of("sandbag")
	if sb >= 0:
		main.wheel[sb]["atk"] = 30
	main.hp = 20
	lib.log_clear()
	await lib.spin_onto("sandbag")
	for i in 150:
		await process_frame
	var text: String = lib.log_text()
	print("HEX SANDBAG LOG")
	print(text)
	var lines := _lines(text)
	var defeated := -1
	var flee := -1
	for i in lines.size():
		if defeated < 0 and lines[i].begins_with("Defeated"):
			defeated = i
		if flee < 0 and lines[i].find("Sandbag loses") >= 0:
			flee = i
	_check(lib.seat_of("sandbag") < 0, "Hex defeated Sandbag")
	_check(defeated >= 0, "Sandbag Defeat logged")
	if flee >= 0 and defeated >= 0:
		_check(defeated < flee, "Hex Defeat before Sandbag flee")
	_check(not main._on_spin_stack_open, "sandbag stack closed")

func _boot_case() -> void:
	var main: Node = lib.main
	lib.stage(["goblin", "bandit", "bushido", "bear_trap", "skeleton", "slime"], "goblin", ["da_boot"])
	main.in_delve = true
	await lib.spin_onto("goblin")
	await lib.settle()
	var uid: int = lib.uid_of("da_boot")
	main.hp = 99
	lib.log_clear()
	await lib.act(func() -> void: await main._use_item(uid))
	for i in 60:
		await process_frame
	print("BOOT LOG")
	print(lib.log_text())
	_check(lib.seat_of("goblin") < 0, "The Boot defeated Goblin in a normal fight")

func _boot_during_stack() -> void:
	## The Boot Defeats without lowering HP. If that Defeat is requested while
	## this Spin's On Spin stack is still open, it must land when the stack closes.
	var main: Node = lib.main
	lib.stage(["goblin", "bandit", "bushido", "bear_trap", "skeleton", "slime"], "goblin", ["da_boot"])
	main.in_delve = true
	await lib.spin_onto("goblin")
	await lib.settle()
	var uid: int = lib.uid_of("da_boot")
	main.hp = 99
	main._on_spin_stack_open = true
	main._on_spin_held_slay = false
	lib.log_clear()
	await main._use_item(uid)
	var held: bool = main._on_spin_held_slay
	var still: int = lib.seat_of("goblin")
	var hp_left := -1
	if still >= 0:
		hp_left = int(main.wheel[still].get("hp", 0))
	print("BOOT STACK held=", held, " seat=", still, " hp=", hp_left)
	_check(held, "Boot Defeat was held while On Spin stack open")
	_check(still >= 0 and hp_left > 0, "Boot left Goblin in place until the stack closed")
	main._on_spin_stack_open = false
	await main._flush_held_on_spin_slay()
	for i in 60:
		await process_frame
	print("BOOT STACK LOG")
	print(lib.log_text())
	_check(lib.seat_of("goblin") < 0, "Boot defeated Goblin after the On Spin stack closed")
