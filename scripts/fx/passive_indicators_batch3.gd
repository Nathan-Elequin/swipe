extends Control
## Locked Batch 3 monster passive indicators (presentation only).
##
## Draws, without moving or resizing anything:
##  1. Attack-retaliation v3  hollow atk_burst relief badge up-left of the HP heart:
##                           Needleback crimson 2, Powder Keg crimson 1, Goblin muted
##                           slashed 0, Poison Frog droplet + crimson 2, Glass Asp droplet
##                           + green -N (N = player Poison, hidden at 0 Poison)
##  2. Living Armor A        ice-blue Block shield badge with a small Attack starburst;
##                           grows + dotted links from a hovered Block item
##  3. Lurker A              Exhaustion pip beside the Moves count; dotted links from
##                           each Lurker to the pip on Move hover
##  4. Wick A                round candle badge on Wick; on lethal hover of a neighbor
##                           (Defeat item, or Attack that kills it) dotted fuse + spark
##                           running to Wick with -2
##  5. Prism A               prism badge on Prism; rainbow beams split to both neighbors
##                           when hovering an Attack item while facing Prism
##  6. Cloud of Daggers A    dagger badge + swing-count tag (turns warn when the next
##                           Spin makes swings == HP)
##     Fungal Colony A       mushroom badge + poison-green dotted bonds to Neighbors
##                           (where On Spin applies Poison); hover preview of inherited
##                           Poison to the player. Do not draw copy-anywhere links.
##
## Reads game state every frame; never writes gameplay state.

const DIR := "res://assets/ui/passive/"
const OUTLINE := Color("100e0c")
const ICE_HI := Color("dcecfa")
const PURPLE_HI := Color("c8aae6")
const FLAME := Color("ffb03c")
const POIS := Color("8ac050")
const POIS_HI := Color("d0f080")
const MINUS := Color("ff9682")
const GOLD := Color("e8c36a")
const TAG_BG := Color("1c120ce8")
const RAINBOW := [Color("ec5a5a"), Color("f6aa3c"), Color("f0dc5a"), Color("78c86e"), Color("64a0e6"), Color("b478dc")]
const GLASS_ASP_MAX := 12

var _main: Node = null
var _tex: Dictionary = {}
var _t: float = 0.0
## Last computed state, read by the self-test.
var state: Dictionary = {}


func setup(main: Node) -> void:
	_main = main
	name = "PassiveIndicatorsBatch3"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_as_relative = false
	z_index = 47
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func _tex_of(file: String) -> Texture2D:
	if _tex.has(file):
		return _tex[file]
	var path := DIR + file
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex[file] = t
	return t


func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport_rect().size
	if size != vp:
		size = vp
	position = Vector2.ZERO
	queue_redraw()


# ---------------------------------------------------------------- helpers

func _live() -> bool:
	if _main == null or not is_instance_valid(_main):
		return false
	var wv = _main.wheel_view
	if wv == null or not is_instance_valid(wv) or not wv.is_visible_in_tree():
		return false
	if bool(_main.get("_unlock_screen")):
		return false
	if _main.has_method("_cabin_up") and _main._cabin_up():
		return false
	var ph: String = str(_main.phase)
	return ph == "ready" or ph == "fighting" or ph == "spinning" or ph == "slaying"


func _wheel() -> Array:
	return _main.wheel if typeof(_main.wheel) == TYPE_ARRAY else []


func _silenced(m) -> bool:
	return _main.has_method("_is_silenced") and _main._is_silenced(m)


func _alive(m) -> bool:
	if typeof(m) != TYPE_DICTIONARY:
		return false
	if str(m.get("kind", "monster")) != "monster":
		return false
	if int(m.get("hp", 0)) <= 0:
		return false
	return not _silenced(m)


func _seat_alive(i: int) -> bool:
	var w := _wheel()
	return i >= 0 and i < w.size() and _alive(w[i])


func _seats_of(id: String) -> Array:
	var out: Array = []
	var w := _wheel()
	for i in w.size():
		if typeof(w[i]) == TYPE_DICTIONARY and str(w[i].get("card_id", "")) == id and _alive(w[i]):
			out.append(i)
	return out


func _neighbors(i: int) -> Array:
	var n := _wheel().size()
	if n <= 1:
		return []
	var out: Array = []
	for off in [-1, 1]:
		var j: int = (i + off + n) % n
		if j != i and not out.has(j):
			out.append(j)
	return out


func _mouse() -> Vector2:
	return get_global_mouse_position()


func _portrait(i: int) -> Vector2:
	return _main.wheel_view.slice_portrait_global(i)


func _hp_pos(i: int) -> Vector2:
	var wv = _main.wheel_view
	if wv.has_method("hp_global"):
		return wv.hp_global(i)
	return _portrait(i)


func _atk_pos(i: int) -> Vector2:
	var wv = _main.wheel_view
	if wv.has_method("atk_global"):
		return wv.atk_global(i)
	return _portrait(i)


func _poison_of(m) -> int:
	if typeof(m) != TYPE_DICTIONARY:
		return 0
	if m.has("poison"):
		return maxi(0, int(m.get("poison", 0)))
	return 5 if bool(m.get("poisoned", false)) else 0


func _draw_tex_center(tex: Texture2D, c: Vector2, scale_px: float = 1.0, tint: Color = Color.WHITE) -> Rect2:
	if tex == null:
		return Rect2(c, Vector2.ZERO)
	var sz: Vector2 = (tex.get_size() * scale_px).round()
	var r := Rect2((c - sz * 0.5).round(), sz)
	draw_texture_rect(tex, r, false, tint)
	return r


func _dotted(p0: Vector2, p1: Vector2, col: Color, step: float = 11.0, r: float = 2.0) -> void:
	var L := p0.distance_to(p1)
	var n: int = maxi(1, int(L / step))
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		draw_rect(Rect2((p - Vector2(r + 1, r + 1)).round(), Vector2(2 * r + 2, 2 * r + 2)), OUTLINE)
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		draw_rect(Rect2((p - Vector2(r, r)).round(), Vector2(2 * r, 2 * r)), col)


func _rainbow_beam(p0: Vector2, p1: Vector2, width: float = 5.0) -> void:
	var L := p0.distance_to(p1)
	if L < 2.0:
		return
	var n: int = int(L)
	var w := width * 0.5
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		draw_rect(Rect2((p - Vector2(w + 1, w + 1)).round(), Vector2(2 * w + 2, 2 * w + 2)), OUTLINE)
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / float(n))
		var col: Color = RAINBOW[(i / 6) % RAINBOW.size()]
		draw_rect(Rect2((p - Vector2(w, w)).round(), Vector2(2 * w, 2 * w)), col)


func _font() -> Font:
	var f: Font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/ui/fonts/Nunito-ExtraBold.ttf"):
		f = load("res://assets/ui/fonts/Nunito-ExtraBold.ttf")
	return f


func _text_outlined(p: Vector2, s: String, fs: int, col: Color) -> void:
	var f := _font()
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			draw_string(f, p + Vector2(ox, oy), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _text_centered(c: Vector2, s: String, fs: int, col: Color) -> void:
	var f := _font()
	var sz := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var asc := f.get_ascent(fs)
	var desc := f.get_descent(fs)
	_text_outlined(Vector2(c.x - sz.x * 0.5, c.y + (asc - desc) * 0.5).round(), s, fs, col)


## Game's own multi-swing tag (UxStyle.draw_multi_tag), optionally warn-tinted.
func _multi_tag(c: Vector2, tag: String, warn: bool) -> void:
	var f := _font()
	var w: float = maxf(32.0, f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0)
	var badge := Rect2((c - Vector2(w * 0.5, 8.0)).round(), Vector2(w, 16.0))
	draw_rect(badge, TAG_BG, true)
	draw_rect(badge, Color("e2483c") if warn else GOLD, false, 1.5)
	_text_centered(c, tag, 12, Color("ff9682") if warn else GOLD)


# ---------------------------------------------------------------- hover reads

func _hovered_card_item() -> Dictionary:
	var hb = _main.hotbar_box
	if hb == null or str(_main.phase) != "fighting":
		return {}
	## The game tracks the hovered hotbar card in _fly_card.
	var fly = _main.get("_fly_card")
	if fly != null and is_instance_valid(fly) and fly is Control and (fly as Control).is_visible_in_tree() and "uid" in fly:
		for it in _main.hotbar:
			if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == int(fly.uid):
				var d: Dictionary = (it as Dictionary).duplicate()
				d["_rect"] = (fly as Control).get_global_rect()
				return d
	var m := _mouse()
	for node in hb.get_children():
		if node is Control and node.visible and "uid" in node and node.has_method("set_decay_warn"):
			if (node as Control).get_global_rect().has_point(m):
				for it in _main.hotbar:
					if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == int(node.uid):
						var d: Dictionary = (it as Dictionary).duplicate()
						d["_rect"] = (node as Control).get_global_rect()
						return d
	return {}


func _kind(it: Dictionary) -> String:
	if _main.has_method("_ops_of"):
		return str(_main._ops_of(it).get("kind", ""))
	var ops: Dictionary = it.get("ops", {})
	return str(ops.get("kind", ""))


func _usable(it: Dictionary) -> bool:
	if it.is_empty() or bool(it.get("spent", false)):
		return false
	if bool(it.get("petrified", false)) or int(it.get("petrify_n", 0)) > 0 or bool(it.get("basilisk_stone", false)):
		return false
	return true


func _is_block_item(it: Dictionary) -> bool:
	if not _usable(it):
		return false
	if _main.has_method("_item_grants_block"):
		return bool(_main._item_grants_block(it))
	return _kind(it).begins_with("blk")


func _is_attack_item(it: Dictionary) -> bool:
	if not _usable(it):
		return false
	if _main.has_method("_item_deals_attack"):
		return bool(_main._item_deals_attack(it))
	return _kind(it).begins_with("atk")


func _is_defeat_item(it: Dictionary) -> bool:
	if not _usable(it):
		return false
	return _kind(it).begins_with("defeat") or _kind(it) in ["bag_hold", "cube_devour", "fangs"]


func _is_poison_item(it: Dictionary) -> bool:
	if not _usable(it):
		return false
	var k := _kind(it)
	if k.contains("poison") or k in ["miasma", "venom_veins", "blight_flight"]:
		return true
	var ops: Dictionary = it.get("ops", {})
	return JSON.stringify(ops).contains("poison")


func _attack_amount(it: Dictionary) -> int:
	var ops: Dictionary = _main._ops_of(it) if _main.has_method("_ops_of") else it.get("ops", {})
	var best := -1
	if ops.has("n") and _kind(it).begins_with("atk"):
		best = int(ops.get("n", -1))
	if ops.has("atk"):
		best = maxi(best, int(ops.get("atk", 0)))
	var ov: Variant = ops.get("options", null)
	if typeof(ov) == TYPE_ARRAY:
		for o in ov:
			if typeof(o) == TYPE_DICTIONARY and (o as Dictionary).has("atk"):
				best = maxi(best, int(o.get("atk", 0)))
	return best


func _move_hovered() -> bool:
	for b in [_main.btn_move_left, _main.btn_move_right]:
		if b != null and is_instance_valid(b) and b.has_method("pointer_over") and b.pointer_over():
			return true
	return false


func _moves_pos() -> Vector2:
	if _main.has_method("_moves_count_pos"):
		return _main._moves_count_pos()
	return Vector2.ZERO


# ---------------------------------------------------------------- state

func compute_state() -> Dictionary:
	var st := {
		"live": _live(),
		"retaliation": [],
		"living_armor": [],
		"living_armor_hover": false,
		"lurker": [],
		"lurker_hover": false,
		"wick": [],
		"wick_preview": [],
		"prism": [],
		"prism_hover": false,
		"cloud": [],
		"fungal": [],
		"fungal_bonds": [],
		"fungal_links": [],
		"fungal_inherit": [],
	}
	if not st.live:
		return st
	var w := _wheel()
	var n := w.size()
	var f: int = int(_main.facing_index)
	var hov := _hovered_card_item()
	var pp: int = maxi(0, int(_main.player_poison)) if "player_poison" in _main else 0

	# 1 Attack-retaliation
	for i in n:
		if not _seat_alive(i):
			continue
		var cid := str(w[i].get("card_id", ""))
		match cid:
			"needleback", "powder_keg", "goblin", "poison_frog":
				st.retaliation.append({"seat": i, "id": cid})
			"glass_asp":
				if pp > 0:
					st.retaliation.append({"seat": i, "id": cid, "n": mini(pp, GLASS_ASP_MAX)})

	# 2 Living Armor
	st.living_armor = _seats_of("living_armor")
	if not st.living_armor.is_empty() and _is_block_item(hov):
		st.living_armor_hover = true
		st.hover_rect = hov.get("_rect", Rect2())

	# 3 Lurker
	st.lurker = _seats_of("lurker")
	if not st.lurker.is_empty() and _move_hovered():
		st.lurker_hover = true

	# 4 Wick
	st.wick = _seats_of("wick")
	if not st.wick.is_empty() and f >= 0 and _seat_alive(f):
		var lethal := false
		if _is_defeat_item(hov):
			lethal = true
		elif _is_attack_item(hov):
			var amt := _attack_amount(hov)
			if amt > 0 and amt >= int(w[f].get("hp", 0)) and str(w[f].get("card_id", "")) != "goblin":
				lethal = true
		if lethal:
			for wi in st.wick:
				if int(wi) != f and _neighbors(int(wi)).has(f):
					st.wick_preview.append({"wick": int(wi), "target": f})

	# 5 Prism
	st.prism = _seats_of("prism")
	if f >= 0 and st.prism.has(f) and _is_attack_item(hov):
		var nb: Array = []
		for j in _neighbors(f):
			if _seat_alive(j):
				nb.append(j)
		if not nb.is_empty():
			st.prism_hover = true
			st.prism_neighbors = nb
			st.prism_from = (hov.get("_rect", Rect2()) as Rect2)

	# 6 Cloud of Daggers
	for i in _seats_of("cloud_of_daggers"):
		var swings: int = maxi(1, int(w[i].get("winded_swings", 1)))
		if _main.has_method("_hit_count"):
			swings = maxi(1, int(_main._hit_count(i)))
		var hp_i: int = int(w[i].get("hp", 0))
		st.cloud.append({"seat": i, "swings": swings, "hp": hp_i, "close": swings + 1 == hp_i})

	# 6 Fungal Colony — Neighbors only (On Spin Poison). Copy is wheel-wide; do not draw it.
	st.fungal = _seats_of("fungal_colony")
	if not st.fungal.is_empty():
		var seen_link := {}
		for fi in st.fungal:
			var src: int = int(fi)
			for j in _neighbors(src):
				if not _seat_alive(j):
					continue
				var a: int = mini(src, j)
				var b: int = maxi(src, j)
				var lk := "%d>%d" % [a, b]
				if seen_link.has(lk):
					continue
				seen_link[lk] = true
				st.fungal_links.append({"from": src, "to": j})
				if not st.fungal_bonds.has(j):
					st.fungal_bonds.append(j)
		if _is_poison_item(hov):
			st.hover_rect = hov.get("_rect", Rect2())
			for i in n:
				if not _seat_alive(i) or st.fungal.has(i):
					continue
				var pz := _poison_of(w[i])
				# Poisoned monster that the Poison would finish: its Poison jumps to you.
				if pz <= 0:
					continue
				if pz >= int(w[i].get("hp", 0)) or _kind(hov) == "mark_poison":
					st.fungal_inherit.append({"seat": i, "n": pz})
	return st


# ---------------------------------------------------------------- draw

func _draw() -> void:
	state = compute_state()
	if not bool(state.live):
		return
	_draw_fungal()
	_draw_prism()
	_draw_wick()
	_draw_living_armor()
	_draw_lurker()
	_draw_cloud()
	_draw_retaliation()


func _draw_retaliation() -> void:
	for r in state.retaliation:
		var seat: int = int(r.seat)
		var id: String = str(r.id)
		var file := "retal_%s.png" % id
		if id == "glass_asp":
			file = "retal_glass_asp_%d.png" % int(r.get("n", 1))
		var tex := _tex_of(file)
		var hp := _hp_pos(seat)
		## Up and to the left of the HP heart.
		_draw_tex_center(tex, hp + Vector2(-40.0, -44.0), 1.0)


func _seat_badge_pos(seat: int) -> Vector2:
	return _portrait(seat) + Vector2(50.0, -46.0)


func _draw_living_armor() -> void:
	var seats: Array = state.living_armor
	if seats.is_empty():
		return
	var tex := _tex_of("living_armor_shield_badge.png")
	var hov: bool = bool(state.living_armor_hover)
	for s in seats:
		var p := _seat_badge_pos(int(s))
		_draw_tex_center(tex, p, 1.15 if hov else 1.0)
		if hov:
			var hr: Rect2 = state.get("hover_rect", Rect2())
			var from := Vector2(hr.get_center().x, hr.position.y - 4.0)
			var to := _portrait(int(s)) + Vector2(-10.0, 40.0)
			_dotted(from, to, ICE_HI, 12.0, 2.0)


func _lurker_pip_pos() -> Vector2:
	var mp := _moves_pos()
	return mp + Vector2(44.0, -40.0)


func _draw_lurker() -> void:
	var seats: Array = state.lurker
	if seats.is_empty():
		return
	var mp := _moves_pos()
	if mp == Vector2.ZERO:
		return
	var pip := _lurker_pip_pos()
	var hov: bool = bool(state.lurker_hover)
	if hov:
		for s in seats:
			_dotted(_portrait(int(s)) + Vector2(-40.0, 10.0), pip + Vector2(6.0, 20.0), PURPLE_HI, 12.0, 2.0)
	_draw_tex_center(_tex_of("lurker_exhaustion_pip.png"), pip, 1.06 if hov else 1.0)


func _draw_wick() -> void:
	var seats: Array = state.wick
	if seats.is_empty():
		return
	var tex := _tex_of("wick_candle_badge.png")
	for s in seats:
		_draw_tex_center(tex, _seat_badge_pos(int(s)), 1.0)
	for pv in state.wick_preview:
		var wk: int = int(pv.wick)
		var tg: int = int(pv.target)
		var a := _portrait(tg) + Vector2(-30.0, 30.0)
		var b := _portrait(wk) + Vector2(36.0, -26.0)
		_dotted(a, b, FLAME, 11.0, 2.0)
		_draw_tex_center(_tex_of("wick_fuse_spark.png"), a.lerp(b, 0.5) + Vector2(6.0, 0.0), 1.0)
		var wp := _portrait(wk)
		_text_centered(wp + Vector2(-44.0, -40.0), "-2", 20, MINUS)


func _draw_prism() -> void:
	var seats: Array = state.prism
	if seats.is_empty():
		return
	var tex := _tex_of("prism_badge.png")
	for s in seats:
		_draw_tex_center(tex, _seat_badge_pos(int(s)), 1.0)
	if not bool(state.prism_hover):
		return
	var f: int = int(_main.facing_index)
	var pc := _portrait(f)
	for j in state.get("prism_neighbors", []):
		var np := _portrait(int(j))
		var end := np + Vector2(20.0 if np.x < pc.x else -10.0, -30.0 if np.y < pc.y else -34.0)
		_rainbow_beam(pc, end, 5.0)
		_draw_tex_center(load("res://assets/ui/icons/atk_burst.png"), np + Vector2(36.0, 40.0), 22.0 / 36.0)


func _draw_cloud() -> void:
	for c in state.cloud:
		var seat: int = int(c.seat)
		var p := _portrait(seat)
		_draw_tex_center(_tex_of("cloud_daggers_badge.png"), p + Vector2(54.0, -46.0), 1.0)
		_multi_tag(p + Vector2(54.0, -14.0), "×%d" % int(c.swings), bool(c.close))


func _draw_fungal() -> void:
	var seats: Array = state.fungal
	if seats.is_empty():
		return
	var tex := _tex_of("fungal_mushroom_badge.png")
	for raw in state.fungal_links:
		var link: Dictionary = raw
		var fc := _portrait(int(link.get("from", -1)))
		var bp := _portrait(int(link.get("to", -1)))
		var to := bp + (Vector2(-30.0, -20.0) if bp.x > fc.x else Vector2(10.0, -30.0))
		_dotted(fc + Vector2(30.0, 20.0) if bp.x > fc.x else fc + Vector2(-30.0, 20.0), to, POIS, 11.0, 2.0)
	for s in seats:
		_draw_tex_center(tex, _portrait(int(s)) + Vector2(-52.0, -46.0), 1.0)
	var hub := Vector2.ZERO
	if _main.wheel_view.has_method("hub_poison_badge_global"):
		hub = _main.wheel_view.hub_poison_badge_global()
	if hub == Vector2.ZERO and _main.has_method("_hub_hp_pos"):
		hub = _main._hub_hp_pos()
	for inh in state.fungal_inherit:
		var sp := _portrait(int(inh.seat))
		var a := sp + Vector2(10.0, -40.0)
		_dotted(a, hub + Vector2(10.0, 30.0), POIS_HI, 9.0, 2.0)
		_text_centered(hub + Vector2(44.0, 6.0), "+%d" % int(inh.n), 18, POIS_HI)
