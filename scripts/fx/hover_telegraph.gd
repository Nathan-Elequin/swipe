extends Node2D
## Pillar 2 — Pre-Click Hover Telegraphing.
## Huntsman-style multi-link threat lines + pulsing portrait/hand auras.
## Never touches Straight Shot / Huntsman always-on beam. Clears on unhover.

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
## What is certain on any Spin lives in one place; the Spin hover only draws it.
const NextSpinRules := preload("res://scripts/next_spin.gd")

const WARN := Color("e07a7a")
const WARN_CORE := Color("fff0f0")
const GOOD := Color("6bb3d9")
const GOOD_CORE := Color("e8f6ff")
const GOLD := Color("FFD84A")
const GOLD_CORE := Color("fff8e8")
const POISON := Color("6ebd6e")
const POISON_CORE := Color("e8ffe8")
## Junkie (Hoarder) Decay-symmetry telegraph colors.
const KEEP := Color("9EC28E")
const KEEP_CORE := Color("e8f5e0")
const TIN := Color("C8D4E0")
const TIN_CORE := Color("f2f6fa")
const TRAVEL_S := 1.15

## One link: {from:Vector2, to:Vector2, color:Color, label:String, seat:int, hand_uid:int, kind:String}
var _links: Array = []
## Seat indices to pulse (wheel portraits).
var _seats: Array = []
## Hand card global centers to pulse: Array of {pos:Vector2, color:Color, label:String}
var _hand_marks: Array = []
var _u: float = 0.0
var _reduce_motion: bool = false
var _active: bool = false


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 26
	visible = false
	set_process(true)


func is_showing() -> bool:
	return _active


func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	queue_redraw()


func sync_reduce_motion(host: Node = null) -> void:
	_reduce_motion = JuiceUi.reduce_motion_enabled(host if host != null else self)


## links: Array of Dictionaries with from/to/color/label (optional seat/hand_uid/kind).
func show_links(links: Array, seats: Array = [], hand_marks: Array = []) -> void:
	sync_reduce_motion(get_parent())
	_links.clear()
	for raw in links:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = raw
		if not d.has("from") or not d.has("to"):
			continue
		_links.append(d)
	_seats.clear()
	for s in seats:
		_seats.append(int(s))
	_hand_marks.clear()
	for h in hand_marks:
		if typeof(h) == TYPE_DICTIONARY:
			_hand_marks.append(h)
	_active = not _links.is_empty() or not _seats.is_empty() or not _hand_marks.is_empty()
	visible = _active
	if _active and _u == 0.0:
		_u = 0.0
	queue_redraw()


func clear() -> void:
	if not _active and _links.is_empty() and _seats.is_empty() and _hand_marks.is_empty():
		visible = false
		return
	_active = false
	_links.clear()
	_seats.clear()
	_hand_marks.clear()
	_u = 0.0
	visible = false
	queue_redraw()


func link_count() -> int:
	return _links.size()


func seat_count() -> int:
	return _seats.size()


func _process(delta: float) -> void:
	if not _active:
		return
	if _reduce_motion:
		queue_redraw()
		return
	_u = fposmod(_u + delta / TRAVEL_S, 1.0)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var inv: Transform2D = get_global_transform().affine_inverse()
	var pulse: float = 1.0
	if not _reduce_motion:
		pulse = 0.55 + 0.45 * (0.5 + 0.5 * sin(_u * TAU))
	else:
		pulse = 1.0
	for raw in _links:
		var d: Dictionary = raw
		var from_g: Vector2 = d.get("from", Vector2.ZERO)
		var to_g: Vector2 = d.get("to", Vector2.ZERO)
		var col: Color = d.get("color", WARN) as Color
		var core: Color = _core_for(col)
		var from_l: Vector2 = inv * from_g
		var to_l: Vector2 = inv * to_g
		var glow_a: float = (0.55 if _reduce_motion else (0.35 + 0.25 * pulse))
		draw_line(from_l, to_l, Color(col.darkened(0.25).r, col.darkened(0.25).g, col.darkened(0.25).b, glow_a), 18.0, false)
		draw_line(from_l, to_l, Color(col.r, col.g, col.b, 0.95), 7.0, false)
		draw_line(from_l, to_l, Color(core.r, core.g, core.b, 1.0), 2.2, false)
		if not _reduce_motion:
			var tip: Vector2 = from_l.lerp(to_l, _u)
			var head_from: Vector2 = from_l.lerp(to_l, maxf(_u - 0.16, 0.0))
			draw_line(head_from, tip, Color(core.r, core.g, core.b, 1.0), 9.0, false)
			draw_line(head_from, tip, col, 4.0, false)
		var ring_r: float = 10.0 if _reduce_motion else (10.0 + 8.0 * _u)
		draw_arc(from_l, ring_r, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.55 if _reduce_motion else 0.55 * (1.0 - _u * 0.35)), 2.0, false)
		draw_arc(to_l, 8.0 if _reduce_motion else (8.0 + 14.0 * pulse * 0.35), 0.0, TAU, 18, Color(col.r, col.g, col.b, 0.5), 2.0, false)
		var label: String = str(d.get("label", ""))
		if label != "":
			_draw_delta_chip(to_l + Vector2(0, -18), label, col, core)
	for mark in _hand_marks:
		var md: Dictionary = mark
		var pos_g: Vector2 = md.get("pos", Vector2.ZERO)
		var pos_l: Vector2 = inv * pos_g
		var mcol: Color = md.get("color", GOOD) as Color
		var mcore: Color = _core_for(mcol)
		var rr: float = 22.0 if _reduce_motion else (18.0 + 8.0 * pulse)
		draw_arc(pos_l, rr, 0.0, TAU, 22, Color(mcol.r, mcol.g, mcol.b, 0.7), 3.0, false)
		draw_arc(pos_l, rr * 0.55, 0.0, TAU, 16, Color(mcore.r, mcore.g, mcore.b, 0.45), 2.0, false)
		var lab: String = str(md.get("label", ""))
		if lab != "":
			_draw_delta_chip(pos_l + Vector2(0, -28), lab, mcol, mcore)


func _core_for(col: Color) -> Color:
	## Sage Keep (#9EC28E) — green-dominant but softer than poison.
	if absf(col.r - KEEP.r) < 0.08 and absf(col.g - KEEP.g) < 0.08 and absf(col.b - KEEP.b) < 0.08:
		return KEEP_CORE
	## Galvanized tin (#C8D4E0).
	if absf(col.r - TIN.r) < 0.08 and absf(col.g - TIN.g) < 0.08 and absf(col.b - TIN.b) < 0.08:
		return TIN_CORE
	if col.g > col.r and col.g > col.b:
		return POISON_CORE
	if col.b > col.r and col.b >= col.g:
		return GOOD_CORE
	if col.r > 0.85 and col.g > 0.7:
		return GOLD_CORE
	return WARN_CORE


func _draw_delta_chip(at: Vector2, text: String, col: Color, core: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var fs := 16
	var tsz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pad := Vector2(8, 5)
	var rect := Rect2(at - tsz * 0.5 - pad, tsz + pad * 2.0)
	draw_rect(rect.grow(2.0), Color("100e0c", 0.92), true)
	draw_rect(rect, Color(col.r, col.g, col.b, 0.92), true)
	draw_rect(rect.grow(-2.0), Color("1a120e", 0.9), true)
	var p: Vector2 = at + Vector2(-tsz.x * 0.5, fs * 0.32)
	draw_string(font, p + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("100e0c"))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, core)


# --- Pure rule builders (selftest-friendly; no Engine.time_scale / wheel spin) ---

static func _silenced(m: Dictionary) -> bool:
	return NextSpinRules.silenced(m)


static func _living(m: Dictionary) -> bool:
	return str(m.get("kind", "")) == "monster" and int(m.get("hp", 0)) > 0 and not _silenced(m)


static func _wheel_seats_by_id(wheel: Array, card_id: String) -> Array:
	var out: Array = []
	for i in range(wheel.size()):
		var m = wheel[i]
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("card_id", "")) != card_id:
			continue
		if not _living(m):
			continue
		out.append(i)
	return out


static func _hand_uids_by_id(hotbar: Array, card_id: String) -> Array:
	var out: Array = []
	for it in hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != card_id:
			continue
		if bool(it.get("spent", false)):
			continue
		out.append(int(it.get("uid", -1)))
	return out


static func _exhaustion_n(hotbar: Array) -> int:
	var n: int = 0
	for it in hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "exhaustion":
			n += 1
	return n


static func _neighbors(wheel: Array, index: int) -> Array:
	var out: Array = []
	var n: int = wheel.size()
	if n < 2 or index < 0 or index >= n:
		return out
	var seen := {}
	for off in [n - 1, 1]:
		var j: int = (index + off) % n
		if seen.has(j) or j == index:
			continue
		seen[j] = true
		var m = wheel[j]
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("kind", "")) == "monster" and int(m.get("hp", 0)) > 0:
			out.append(j)
	return out


static func _across(wheel: Array, from: int) -> int:
	var living: Array = []
	for i in range(wheel.size()):
		var m = wheel[i]
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("kind", "")) == "monster" and int(m.get("hp", 0)) > 0:
			living.append(i)
	var n: int = living.size()
	if n < 2 or n % 2 != 0:
		return -1
	var pos: int = living.find(from)
	if pos < 0:
		return -1
	return int(living[(pos + (n >> 1)) % n])


static func _dest_seat(wheel: Array, facing: int, dir: int) -> int:
	## Same walk as main._live_neighbor_seat: step around until a living monster.
	var n: int = wheel.size()
	if n <= 0 or facing < 0 or facing >= n or dir == 0:
		return -1
	var i: int = facing
	for _step in range(n):
		i = posmod(i + dir, n)
		if i == facing:
			return -1
		var m = wheel[i]
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("kind", "")) != "monster":
			continue
		if int(m.get("hp", 0)) <= 0:
			continue
		return i
	return -1


## True when projected Block would fully soak the facing Attack (Minotaur rule).
static func block_would_be_full(blk_now: int, gain: int, face_atk: int, pierce: bool = false) -> bool:
	if pierce or face_atk <= 0:
		return false
	var after: int = maxi(0, blk_now) + maxi(0, gain)
	return after > 0 and after >= face_atk


## Spin hover: only things that hurt / punish the player.
static func spin_threat_ids(wheel: Array, hotbar: Array, player_poison: int, moves_left: int) -> Dictionary:
	var seats: Array = []
	var kinds: Dictionary = {} ## id -> Array of seat indices or meta
	## Everything here but Collector happens whichever monster the wheel lands on.
	var sure: Dictionary = NextSpinRules.facts(wheel, hotbar, player_poison, moves_left)
	var sure_seats: Dictionary = sure.get("seats", {})
	for id in ["speed_demon", "plague_doctor", "cursed_scroll", "spider_queen", "oligarch", "collector"]:
		var found: Array = _wheel_seats_by_id(wheel, id) if id == "collector" else sure_seats.get(id, [])
		if id == "cursed_scroll":
			## Cursed Scroll is an item in hand that punishes on Spin.
			var uids: Array = sure.get("scroll_uids", [])
			if not uids.is_empty():
				kinds[id] = {"seats": [], "hand_uids": uids, "label": "−1"}
			continue
		if found.is_empty():
			continue
		seats.append_array(found)
		var label := ""
		match id:
			"speed_demon":
				label = "+%d Pois" % maxi(0, moves_left) if moves_left > 0 else "Poison"
			"plague_doctor":
				label = "+1 Pois"
			"spider_queen":
				label = "+Egg"
			"collector":
				label = "Bags"
			"oligarch":
				label = "Petrify"
		kinds[id] = {"seats": found, "label": label}
	if int(sure.get("poison", 0)) > 0:
		kinds["player_poison"] = {"seats": [], "label": "−%d" % player_poison, "hub": true}
	## Benign spin counters must NEVER appear here.
	for benign in ["cleric", "boomerang", "marble", "spinning_top", "hex"]:
		kinds.erase(benign)
	return {"seats": seats, "kinds": kinds}


static func is_spin_threat_id(card_id: String) -> bool:
	match card_id:
		"speed_demon", "plague_doctor", "cursed_scroll", "spider_queen", "oligarch", "collector", "player_poison":
			return true
		_:
			return false


## Move arrow hover threats / boosts for dir (+1 left, −1 right in main's convention).
static func move_links_spec(wheel: Array, hotbar: Array, facing: int, dir: int, moves_left: int) -> Dictionary:
	var seats: Array = []
	var hand_uids: Array = []
	var entries: Array = [] ## {kind, seat?, hand_uid?, label, color_key}
	if facing < 0 or dir == 0:
		return {"seats": seats, "hand_uids": hand_uids, "entries": entries}
	var dest: int = _dest_seat(wheel, facing, dir)
	## Lurker — any living Lurker reacts to Move.
	for i in _wheel_seats_by_id(wheel, "lurker"):
		seats.append(i)
		entries.append({"kind": "lurker", "seat": i, "label": "Exhaust", "color_key": "warn", "ghost": "exhaustion"})
	## Quicksand Crab — −2 HP per living crab (move tax).
	for i in _wheel_seats_by_id(wheel, "quicksand_crab"):
		seats.append(i)
		entries.append({"kind": "quicksand_crab", "seat": i, "label": "−2", "color_key": "warn"})
	## Captain's Wheel (shardplate) — Left move only (dir == 1).
	if dir == 1:
		for uid in _hand_uids_by_id(hotbar, "shardplate"):
			hand_uids.append(uid)
			entries.append({"kind": "shardplate", "hand_uid": uid, "label": "+2", "color_key": "good"})
	## Bear Trap — if dest is a living Bear Trap.
	if dest >= 0 and dest < wheel.size():
		var dm: Dictionary = wheel[dest]
		if _living(dm) and str(dm.get("card_id", "")) == "bear_trap":
			seats.append(dest)
			entries.append({"kind": "bear_trap", "seat": dest, "label": "Snap", "color_key": "warn"})
		if _living(dm) and str(dm.get("card_id", "")) == "anvil":
			seats.append(dest)
			entries.append({"kind": "anvil", "seat": dest, "label": "+4/+4", "color_key": "warn"})
	## Speed Demon — Moves that will convert to Poison on next Spin.
	for i in _wheel_seats_by_id(wheel, "speed_demon"):
		if moves_left > 0:
			seats.append(i)
			entries.append({"kind": "speed_demon", "seat": i, "label": "Poison", "color_key": "poison"})
	return {"seats": seats, "hand_uids": hand_uids, "entries": entries}


## Item hover telegraphs layered on existing preview.
static func item_links_spec(wheel: Array, hotbar: Array, facing: int, it: Dictionary, blk_now: int, grants_block: bool, deals_attack: bool, block_gain: int, target_seat: int = -1) -> Dictionary:
	var seats: Array = []
	var entries: Array = []
	var cid: String = str(it.get("card_id", ""))
	var face: Dictionary = {}
	if facing >= 0 and facing < wheel.size() and typeof(wheel[facing]) == TYPE_DICTIONARY:
		face = wheel[facing]
	var face_atk: int = int(face.get("atk", 0))
	var pierce: bool = bool(face.get("pierce", false)) or str(face.get("card_id", "")) == "wraith"
	## Block items → Minotaur (full Block only) + Eel.
	if grants_block:
		if block_would_be_full(blk_now, block_gain, face_atk, pierce):
			for i in _wheel_seats_by_id(wheel, "minotaur"):
				seats.append(i)
				entries.append({"kind": "minotaur", "seat": i, "label": "+2 ATK", "color_key": "warn"})
		if facing >= 0 and _living(face) and str(face.get("card_id", "")) == "eel":
			seats.append(facing)
			entries.append({"kind": "eel", "seat": facing, "label": "−%d" % maxi(0, block_gain), "color_key": "warn"})
	## Attack / targeted → Twins, Bushido, Needleback, Poison Frog, Bodyguard.
	if deals_attack:
		var aim: int = target_seat if target_seat >= 0 else facing
		if aim >= 0 and aim < wheel.size():
			var aimed: Dictionary = wheel[aim]
			if _living(aimed):
				var aid: String = str(aimed.get("card_id", ""))
				if aid == "hollow": ## Twins
					seats.append(aim)
					entries.append({"kind": "twins", "seat": aim, "label": "×2", "color_key": "warn"})
				if aid == "bushido":
					seats.append(aim)
					entries.append({"kind": "bushido", "seat": aim, "label": "Swap", "color_key": "warn"})
				if aid == "needleback":
					seats.append(aim)
					entries.append({"kind": "needleback", "seat": aim, "label": "−2", "color_key": "warn"})
				if aid == "poison_frog":
					seats.append(aim)
					entries.append({"kind": "poison_frog", "seat": aim, "label": "+2 Pois", "color_key": "poison"})
			## Bodyguard intercepts neighbor hits.
			for j in _neighbors(wheel, aim):
				if str(wheel[j].get("card_id", "")) == "bodyguard" and _living(wheel[j]):
					seats.append(j)
					entries.append({"kind": "bodyguard", "seat": j, "from_seat": aim, "label": "Intercept", "color_key": "warn"})
			## Also: if targeting a neighbor of Bodyguard, Bodyguard takes it.
			for bg in _wheel_seats_by_id(wheel, "bodyguard"):
				if _neighbors(wheel, bg).has(aim) and not seats.has(bg):
					seats.append(bg)
					entries.append({"kind": "bodyguard", "seat": bg, "from_seat": aim, "label": "Intercept", "color_key": "warn"})
	## Self-cost items.
	if cid == "cleaver":
		entries.append({"kind": "cleaver", "hub": true, "label": "repeat if more HP", "color_key": "warn"})
	if cid == "exhaustion":
		entries.append({"kind": "exhaustion", "hub": true, "label": "−2 HP / +1", "color_key": "warn"})
	return {"seats": seats, "entries": entries}


## Take button hover — monsters / hand items that trigger on Take.
static func take_links_spec(wheel: Array, hotbar: Array, facing: int, player_hp: int = -1, incoming: int = -1) -> Dictionary:
	var seats: Array = []
	var hand_uids: Array = []
	var entries: Array = []
	if facing < 0 or facing >= wheel.size():
		return {"seats": seats, "hand_uids": hand_uids, "entries": entries}
	var face: Dictionary = wheel[facing]
	if not _living(face):
		return {"seats": seats, "hand_uids": hand_uids, "entries": entries}
	var fid: String = str(face.get("card_id", ""))
	## Facing triggers.
	match fid:
		"vampire":
			seats.append(facing)
			entries.append({"kind": "vampire", "seat": facing, "label": "+1/+1", "color_key": "warn"})
		"ogre":
			seats.append(facing)
			entries.append({"kind": "ogre", "seat": facing, "label": "Self", "color_key": "warn"})
		"minotaur":
			seats.append(facing)
			entries.append({"kind": "minotaur", "seat": facing, "label": "+2?", "color_key": "warn"})
		"druid":
			seats.append(facing)
			entries.append({"kind": "druid", "seat": facing, "label": "Heal", "color_key": "good"})
		"snitch":
			seats.append(facing)
			entries.append({"kind": "snitch", "seat": facing, "label": "+2", "color_key": "warn"})
			for j in _neighbors(wheel, facing):
				seats.append(j)
				entries.append({"kind": "snitch_buff", "seat": j, "from_seat": facing, "label": "+2", "color_key": "warn"})
		"cowardly_king": ## Tyrant
			seats.append(facing)
			entries.append({"kind": "tyrant", "seat": facing, "label": "Flee", "color_key": "warn"})
		"fungal_colony":
			seats.append(facing)
			entries.append({"kind": "fungal_colony", "seat": facing, "label": "Copy", "color_key": "warn"})
		"shark", "shambling_mound", "hornet_swarm":
			var label := "×2"
			if fid == "shambling_mound":
				label = "×%d" % maxi(1, int(face.get("hp", 1)))
			elif fid == "shark":
				label = "↻"
			seats.append(facing)
			entries.append({"kind": fid, "seat": facing, "label": label, "color_key": "warn"})
	## Hand items that grow / react on Take / HP loss.
	for uid in _hand_uids_by_id(hotbar, "spiked_flail"):
		hand_uids.append(uid)
		entries.append({"kind": "spiked_flail", "hand_uid": uid, "label": "Grow", "color_key": "warn"})
	for uid in _hand_uids_by_id(hotbar, "grief_jar"):
		hand_uids.append(uid)
		entries.append({"kind": "grief_jar", "hand_uid": uid, "label": "Grow", "color_key": "warn"})
	for uid in _hand_uids_by_id(hotbar, "pacemaker"):
		## Pacemaker heals only when this Take would cost exactly 2 HP.
		if incoming >= 0 and incoming != 2:
			continue
		hand_uids.append(uid)
		entries.append({"kind": "pacemaker", "hand_uid": uid, "label": "Heal", "color_key": "good"})
	## Revival Potion ships as healing_potion. Telegraph Heal only when this Take would kill.
	for uid in _hand_uids_by_id(hotbar, "healing_potion"):
		if player_hp >= 0 and (incoming <= 0 or incoming < player_hp):
			continue
		hand_uids.append(uid)
		entries.append({"kind": "revival_potion", "hand_uid": uid, "label": "Heal", "color_key": "good"})
	## Any living Vampire elsewhere also grows on HP loss.
	for i in _wheel_seats_by_id(wheel, "vampire"):
		if i == facing:
			continue
		seats.append(i)
		entries.append({"kind": "vampire", "seat": i, "label": "+1/+1", "color_key": "warn"})
	return {"seats": seats, "hand_uids": hand_uids, "entries": entries}


## Monster slot hover — seat-to-seat links for neighbor / across effects.
static func slice_links_spec(wheel: Array, index: int) -> Dictionary:
	var seats: Array = []
	var entries: Array = []
	if index < 0 or index >= wheel.size():
		return {"seats": seats, "entries": entries}
	var m: Dictionary = wheel[index]
	if not _living(m):
		return {"seats": seats, "entries": entries}
	var id: String = str(m.get("card_id", ""))
	match id:
		"commander", "fairy", "snitch":
			seats.append(index)
			for j in _neighbors(wheel, index):
				seats.append(j)
				entries.append({"kind": id, "seat": j, "from_seat": index, "label": "", "color_key": "gold"})
		"bodyguard":
			seats.append(index)
			for j in _neighbors(wheel, index):
				seats.append(j)
				entries.append({"kind": "bodyguard", "seat": j, "from_seat": index, "label": "Cover", "color_key": "good"})
		"shadow_puppet":
			seats.append(index)
			var across: int = _across(wheel, index)
			if across >= 0:
				seats.append(across)
				entries.append({"kind": "shadow_puppet", "seat": across, "from_seat": index, "label": "Across", "color_key": "gold"})
	return {"seats": seats, "entries": entries}


## Junkie ↔ hotbar Keep / On-Spin telegraph.
## kept_uids: Common items Kept while Junkie lives.
## marked_uids: items stamped for On-Spin transform.
## last_common_name: preview label for the Marked arc (may be empty).
static func junkie_links_spec(
	wheel: Array,
	junkie_seats: Array,
	kept_uids: Array,
	marked_uids: Array,
	last_common_name: String = ""
) -> Dictionary:
	var seats: Array = []
	var entries: Array = []
	if junkie_seats.is_empty():
		return {"seats": seats, "entries": entries}
	for raw in junkie_seats:
		var ji: int = int(raw)
		if ji < 0 or ji >= wheel.size():
			continue
		if not _living(wheel[ji]):
			continue
		if str(wheel[ji].get("card_id", "")) != "junkie":
			continue
		seats.append(ji)
		for uid_v in kept_uids:
			var uid: int = int(uid_v)
			if uid < 0:
				continue
			entries.append({
				"kind": "junkie_keep",
				"from_seat": ji,
				"hand_uid": uid,
				"label": "Keep",
				"color_key": "keep",
			})
		var spin_label := "On Spin"
		var nm: String = last_common_name.strip_edges()
		if nm != "":
			spin_label = "On Spin: → %s" % nm
		for uid_m in marked_uids:
			var mid: int = int(uid_m)
			if mid < 0:
				continue
			entries.append({
				"kind": "junkie_mark",
				"from_seat": ji,
				"hand_uid": mid,
				"label": spin_label,
				"color_key": "tin",
			})
	return {"seats": seats, "entries": entries}


static func color_for_key(key: String) -> Color:
	match key:
		"good":
			return GOOD
		"poison":
			return POISON
		"gold":
			return GOLD
		"keep", "sage":
			return KEEP
		"tin", "on_spin":
			return TIN
		_:
			return WARN

## Core highlight twin for Junkie colors (used by draw when available).
static func core_for_key(key: String) -> Color:
	match key:
		"keep", "sage":
			return KEEP_CORE
		"tin", "on_spin":
			return TIN_CORE
		"good":
			return GOOD_CORE
		"poison":
			return POISON_CORE
		"gold":
			return GOLD_CORE
		_:
			return WARN_CORE
