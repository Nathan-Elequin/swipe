extends SceneTree
## On Spin effects of one Spin finish before a bonus Spin (Hydra, Sandbag, Mouse).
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

func _is_bonus_boundary(line: String) -> bool:
	return line.begins_with("Defeated") or line.begins_with("You Spin") or line.find("Sandbag loses") >= 0

## Fairweather On Spin logs Heal 1 + grow, or Heal 0 when you are already full.
func _is_fairweather_on_spin(line: String) -> bool:
	if line.find("Fairweather") < 0:
		return false
	return line.find("Heal") >= 0 or line.find("+2 HP") >= 0

func _order_ok(lines: PackedStringArray, label: String) -> void:
	## Walk each Spin segment. A Fairweather On Spin line must appear before that
	## segment ends in a defeat/flee that starts the next Spin, and Fairweather
	## must not appear twice inside one segment.
	var seg_fw: int = 0
	var seg: int = 1
	var saw_spin: bool = false
	var bonus_segments: int = 0
	for line in lines:
		if line.begins_with("Spin ") and not line.begins_with("Spin Fairweather") and not line.begins_with("Spin Hungry") and not line.begins_with("Spin Sandbag") and not line.begins_with("Spin Scurry") and not line.begins_with("Spin Venom"):
			if saw_spin:
				pass
			saw_spin = true
		if _is_fairweather_on_spin(line):
			seg_fw += 1
		if line == "You Spin" and seg_fw >= 0 and saw_spin:
			if seg_fw != 1 and seg > 0:
				# counted below
				pass
			print(label, " segment ", seg, " fairweather=", seg_fw)
			if seg_fw != 1:
				_check(false, label + " segment " + str(seg) + " Fairweather count " + str(seg_fw))
			else:
				_check(true, label + " segment " + str(seg) + " Fairweather once")
			seg += 1
			bonus_segments += 1
			seg_fw = 0
	print(label, " last segment fairweather=", seg_fw, " bonus_starts=", bonus_segments)
	if seg_fw > 1:
		_check(false, label + " last segment Fairweather count " + str(seg_fw))

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	await _hydra_case()
	await _sandbag_case()
	await _mouse_case()
	print("FAILS=", fails)
	print("ONSPIN_BONUS_ORDER_OK" if fails == 0 else "ONSPIN_BONUS_ORDER_FAIL")
	quit(0 if fails == 0 else 1)

func _hydra_case() -> void:
	var main: Node = lib.main
	var saw_bonus := false
	for attempt in 8:
		lib.stage(["scorpion", "hydra", "scorpion", "fairweather", "bushido", "bear_trap"], "fairweather", ["cleaver"])
		main.in_delve = true
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "scorpion":
				main.wheel[i]["hp"] = 1
		var h: int = lib.seat_of("hydra")
		if h >= 0:
			main.wheel[h]["atk"] = 20
		lib.log_clear()
		await lib.spin_onto("scorpion")
		for i in 120:
			await process_frame
		var text: String = lib.log_text()
		print("HYDRA LOG attempt ", attempt)
		print(text)
		var lines := _lines(text)
		var spins := 0
		for line in lines:
			if line == "You Spin":
				spins += 1
		_check(not main._on_spin_stack_open, "hydra stack closed")
		if spins >= 2:
			saw_bonus = true

			# Fairweather of the first Spin must be logged before the first Defeated that leads to the bonus Spin.
			var first_fw := -1
			var first_def := -1
			var first_bonus := -1
			var you := 0
			for i in lines.size():
				if lines[i] == "You Spin":
					you += 1
					if you == 2 and first_bonus < 0:
						first_bonus = i
				if first_fw < 0 and _is_fairweather_on_spin(lines[i]):
					first_fw = i
				if first_def < 0 and lines[i].begins_with("Defeated"):
					first_def = i
			_check(first_fw >= 0 and first_bonus >= 0 and first_fw < first_bonus, "hydra Fairweather before bonus Spin")
			if first_def >= 0:
				_check(first_fw < first_def, "hydra Fairweather before faced Defeat")
			break
	_check(saw_bonus, "hydra produced a bonus Spin")

func _sandbag_case() -> void:
	var main: Node = lib.main
	lib.stage(["sandbag", "fairweather", "bushido", "bear_trap", "bandit", "goblin"], "fairweather", ["cleaver"])
	main.in_delve = true
	var sb: int = lib.seat_of("sandbag")
	main.wheel[sb]["atk"] = 30
	main.hp = 1
	lib.log_clear()
	await lib.spin_onto("sandbag")
	for i in 150:
		await process_frame
	var text: String = lib.log_text()
	print("SANDBAG LOG")
	print(text)
	var lines := _lines(text)
	var fw := -1
	var flee := -1
	var bonus := -1
	var you := 0
	var fw_count := 0
	for i in lines.size():
		if lines[i] == "You Spin":
			you += 1
			if you == 2 and bonus < 0:
				bonus = i
		if _is_fairweather_on_spin(lines[i]):
			fw_count += 1
			if fw < 0:
				fw = i
		if flee < 0 and lines[i].find("Sandbag loses") >= 0:
			flee = i
	_check(bonus > 0, "sandbag produced a bonus Spin")
	_check(fw >= 0 and flee >= 0 and fw < flee, "sandbag Fairweather before Sandbag flee")
	_check(fw >= 0 and bonus > 0 and fw < bonus, "sandbag Fairweather before bonus Spin")
	_check(not main._on_spin_stack_open, "sandbag stack closed")


func _mouse_case() -> void:
	var main: Node = lib.main
	lib.stage(["mouse", "fairweather", "bushido", "bear_trap", "bandit", "goblin"], "fairweather", ["cleaver"])
	main.in_delve = true
	var mo: int = lib.seat_of("mouse")
	main.wheel[mo]["hp"] = 1
	main.wheel[mo]["atk"] = 1
	main.hp = 20
	lib.log_clear()
	await lib.spin_onto("mouse")
	for i in 150:
		await process_frame
	var text: String = lib.log_text()
	print("MOUSE LOG")
	print(text)
	var lines := _lines(text)
	var fw := -1
	var bonus := -1
	var you := 0
	for i in lines.size():
		if lines[i] == "You Spin":
			you += 1
			if you == 2 and bonus < 0:
				bonus = i
		if fw < 0 and _is_fairweather_on_spin(lines[i]):
			fw = i
	_check(bonus > 0, "mouse produced a bonus Spin")
	_check(fw >= 0 and bonus > 0 and fw < bonus, "mouse Fairweather before bonus Spin")
	_check(not main._on_spin_stack_open, "mouse stack closed")

